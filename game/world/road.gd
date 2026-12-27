extends Node3D
# Coastal circuit: swept road strip, lane paint, kerbs, terrain ribbons, sea,
# ramp, tide barriers and district surface data. Geometry is generated from
# data/route.json and the photoscanned materials in assets/tex.
const Geo=preload("res://core/geometry.gd")
const Forest=preload("res://world/scenery.gd")
const SEA_HDR:="res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr"
var curve:=Curve3D.new()
var length:float
var g:=Geo.new()
var settings:Dictionary
var rng:=RandomNumberGenerator.new()
var terrain:=FastNoiseLite.new()
var sea:MeshInstance3D
var sea_far:MeshInstance3D
var details:Array[MeshInstance3D]=[]
var ramp:bool=false
var shop:bool=false
var gate:bool=false
var flooding:bool=false
var obstacles:MeshInstance3D
var ground:StaticBody3D
var closed:Array[MeshInstance3D]=[]
var route_road:Material
var water:ShaderMaterial
var ramp_node:MeshInstance3D
var market_gate:MeshInstance3D
var ferris:Node3D
var turbines:Array[Node3D]=[]
var sea_y:float=-1.6
var lamps:Array=[] 

func at(d:float)->Vector3:
	return curve.sample_baked(fposmod(d,length),true)

func tangent(d:float)->Vector3:
	return (at(d+.7)-at(d-.7)).normalized()

func crossroad(d:float)->Vector3:
	return tangent(d).cross(Vector3.UP).normalized()

func pos(d:float,side:float=0.0,y:float=0.0)->Vector3:
	return at(d)+crossroad(d)*side+Vector3.UP*y

func orient(d:float)->Basis:
	return Basis.looking_at(tangent(d),Vector3.UP)

func delta(d:float,p:float)->float:
	return fposmod(d-p+length*.5,length)-length*.5

func frac(d:float)->float:
	return fposmod(d,length)/length

func is_town(d:float)->bool:
	var f:=frac(d)
	return f>.327 and f<.706

func bypass(d:float)->float:
	for path in settings.bypasses:
		if d>=path[0]*length and d<=path[1]*length:
			var t:float=(d/length-path[0])/(path[1]-path[0])
			return path[2]*sin(t*PI)*sin(t*PI)
	return 0

func rest_height(d:float,x:float)->float:
	if d/length>.029 and d/length<.041 and x>2.0 and x<6.7:
		return clampf((d/length-.029)*length/18,0,1)*(2.4 if ramp else 1.3)
	return 0

# Surface grip multiplier for the tyre model.
func surface_grip(d:float,x:float)->float:
	if absf(x)>7.7:
		var path:=bypass(d)
		if absf(x-path)<3.9:return 1.0
		if is_town(d) and absf(x)<11.4 and not flooding:return 0.94
		if x<0 and (frac(d)<.327 or frac(d)>.706) and x>-26.0:return 0.6
		return 0.66
	return 1.0

func surface_name(d:float,x:float)->String:
	if absf(x)>7.7:
		var path:=bypass(d)
		if absf(x-path)<3.9:return "asphalt"
		if is_town(d) and absf(x)<11.4 and not flooding:return "cobble"
		if x<0 and (frac(d)<.327 or frac(d)>.706) and x>-26.0:return "sand"
		return "grass"
	return "asphalt"

func land(d:float,x:float)->Vector3:
	var p:=pos(d,x)
	var a:=absf(x)-8.3
	var hill:=terrain.get_noise_2d(p.x*.69,p.z*.69)
	var coast:=frac(d)<.327 or frac(d)>.706
	var h:=minf(a,48.0)*(.5+hill*.6)+hill*minf(13,a*.42)
	if not coast:h=.014*a+hill*minf(2.6,a*.12)
	if coast and x<0:
		# Gentle sandy shelf that becomes a beach, then slides under the sea.
		var shelf:=clampf((a-5.0)/14.0,0.0,1.0)
		var dune:=hill*0.55*sin(clampf(a/16.0,0.0,1.0)*PI)
		h=0.16*shelf+dune-maxf(0.0,a-19.0)*(.42+hill*.12)
	if frac(d)>.75 and x>0:h*=.32
	var f:=smoothstep(1.0,9.0,absf(x-bypass(d))-4.0)
	if is_town(d) and absf(x)<30.0:f*=.06
	p.y+=-.23+h*f
	return p

func build()->void:
	rng.seed=947
	terrain.frequency=.016
	terrain.fractal_octaves=5
	settings=JSON.parse_string(FileAccess.get_file_as_string("res://data/route.json"))
	var pts:Array[Vector3]=[]
	for a in settings.points:pts.append(Vector3(a[0],a[1],a[2]))
	curve.bake_interval=1.8
	for i in pts.size():
		var arm:Vector3=(pts[(i+1)%pts.size()]-pts[i-1])*.165
		curve.add_point(pts[i],-arm,arm)
	curve.add_point(pts[0],curve.get_point_in(0),curve.get_point_out(0))
	length=curve.get_baked_length()
	materials()
	var n:=ceili(length/4.2)
	var step:=length/n
	# Carriageway, cobbled bazaar paving and sewers.
	for i in n:
		var d:=step*i
		var e:=d+step
		var town:=is_town(d) and is_town(e)
		var wear:=Color(.88,.88,.9).lerp(Color(1,1,1),rng.randf())
		strip("asphalt",d,e,-7.8,7.8,0,0,step/9,step/9,wear)
		if town and absf(bypass(d))<.6 and absf(bypass(e))<.6:
			# Cobbled drain channel along both kerbs adds relief and POM detail.
			for s in [-1.0,1.0]:
				strip("cobble",d,e,7.02*s,7.78*s,.028,.028,step/2,1.3,Color(.86,.82,.78))
		if bypass(d)!=0 or bypass(e)!=0:
			g.quad("asphalt",pos(d,bypass(d)-4.4,-.014),pos(d,bypass(d)+4.4,-.014),pos(e,bypass(e)+4.4,-.014),pos(e,bypass(e)-4.4,-.014),Color("c7bdb6"),step/9,1.0)
	g.finish(self,"Coastal Highway",true)
	# Lane paint, kerbs, sidewalks, guardrails and street furniture.
	for i in n:
		var d:=step*i
		var e:=d+step
		var town:=is_town(d) and is_town(e)
		var on_bypass:=absf(bypass(d))>.6 or absf(bypass(e))>.6
		for sign_x in [-1.0,1.0]:
			var s:float=sign_x
			if not on_bypass:
				strip("line",d,e,.085*s,.2*s,.02,.02)
				strip("white",d,e,6.74*s,6.9*s,.021,.021)
				if i%3==0:strip("white",d,e,3.54*s,3.66*s,.02,.02)
				if i%9==0:strip("white",d,e,1.1*s,1.9*s,.021,.021)
			if town and not on_bypass:
				# Raised kerb and POM cobblestone sidewalk.
				strip("kerb",d,e,7.78*s,8.18*s,-.002,.1)
				strip("kerb",d,e,8.18*s,8.2*s,.1,.1)
				strip("cobble",d,e,8.2*s,11.6*s,.1,.1,step/1.6,2.1,Color(.95,.9,.86))
				if i%2==0:
					strip("kerb",d,e,11.58*s,11.72*s,.1,.04)
			elif not town and not on_bypass:
				strip("kerb",d,e,7.8*s,8.55*s,-.015,-.16)
				# Coastal guardrail with posts and reflectors.
				if i%2==0:
					g.box("metal",pos(d,7.62*s,.34),Vector3(.12,.95,.13),Color.WHITE,orient(d))
					g.box("white",pos(d,7.62*s,.84),Vector3(.15,.15,.16),Color.WHITE,orient(d))
					g.box("rust",pos(d,7.62*s,.845),Vector3(.14,.085,.18),Color.WHITE,orient(d))
				for h in [.5,.69]:
					g.quad("metal",pos(d,7.56*s,h),pos(d,7.61*s,h+.15),pos(e,7.61*s,h+.15),pos(e,7.56*s,h))
				strip("white",d,e,7.56*s,7.71*s,.8,.8)
			if not town and frac(d)>.32 and frac(d)<.72 and i%3==0 and not on_bypass:
				g.box("line",pos(d,7.42*s,.02),Vector3(.1,.012,1.5),Color.WHITE,orient(d))
			if not town and frac(d)>.02 and frac(d)<.3 and i%4==0 and s>0 and not on_bypass:
				# Beach side bollards and lamp posts.
				pass
	g.finish(self,"Lane paint and rails")
	# Terrain ribbons hug the road and descend into the ocean on the seaward edge.
	var bands:=11
	for i in n:
		var d:=step*i
		var e:=d+step
		for sign_x in [-1.0,1.0]:
			var s:float=sign_x
			for j in bands:
				var a:=8.3+float(j*j)*1.02
				var b:=8.3+float((j+1)*(j+1))*1.02
				var p:=land(d,a*s)
				var q:=land(d,b*s)
				var r:=land(e,b*s)
				var t:=land(e,a*s)
				if s<0:g.quad("rock",q,p,t,r,Color.WHITE,(b-a)/7,step/7)
				else:g.quad("rock",p,q,r,t,Color.WHITE,(b-a)/7,step/7)
	g.terrain(self,"Cliff cut")
	build_gantries()
	var scenery:=Forest.new()
	scenery.populate(self,g)
	make_water()
	build_barriers()
	update_ramp()

func materials()->void:
	g.pbr("asphalt","asphalt_02",Color(.84,.85,.88),{"tile":.34,"pom":true,"pom_depth":.02,"pom_steps":8,"normal_strength":.9,"roughness_mul":.92,"weathering":.16,"dirt_base":.4})
	route_road=g.mats.asphalt
	g.pbr("cobble","cobblestone_floor_08",Color(.96,.92,.88),{"tile":.52,"pom":true,"pom_depth":.055,"pom_steps":8,"normal_strength":1.0,"weathering":.3,"dirt_base":.55})
	g.pbr("kerb","clay_plaster",Color(.82,.8,.77),{"tile":.9,"normal_strength":.5,"weathering":.5,"dirt_base":.5})
	g.pbr("plaster","clay_plaster",Color.WHITE,{"tile":.42,"pom":true,"pom_depth":.03,"pom_steps":6,"normal_strength":.85,"weathering":.42,"dirt_base":1.0})
	g.pbr("brick","brick_wall_001",Color(1.0,.95,.9),{"tile":.55,"pom":true,"pom_depth":.04,"pom_steps":6,"normal_strength":1.0,"weathering":.38,"dirt_base":.9})
	g.pbr("roof","clay_roof_tiles_02",Color(1.0,.93,.86),{"tile":.62,"pom":true,"pom_depth":.05,"pom_steps":6,"normal_strength":1.0,"weathering":.28,"dirt_base":99.0})
	g.pbr("wood","wood_planks",Color(.86,.76,.62),{"tile":.62,"normal_strength":.85,"weathering":.48,"dirt_base":.8})
	g.pbr("fabric","fabric_pattern_07",Color.WHITE,{"tile":.9,"weathering":.06,"dirt_base":0.0,"translucency":.55,"sway":.09,"roughness_mul":1.0,"specular":.25})
	g.pbr("iron","corrugated_iron_02",Color(.92,.84,.8),{"tile":.5,"normal_strength":.85,"weathering":.55,"dirt_base":1.2,"metalness":.25})
	g.pbr("metal","metal_plate",Color(.78,.8,.84),{"tile":.7,"weathering":.25,"dirt_base":1.0,"metalness":.6})
	g.pbr("sand","coast_sand_01",Color(1.0,.96,.86),{"tile":.3,"weathering":0.02,"dirt_base":0.0,"roughness_mul":1.0})
	g.pbr("bark","bark_brown_02",Color(.88,.8,.7),{"tile":.75,"normal_strength":.95,"weathering":.18,"dirt_base":1.0})
	g.pbr("window","clay_plaster",Color(.12,.18,.24),{"tile":.3,"roughness_mul":.22,"weathering":0.0,"dirt_base":0.0,"emission_color":Color(1.0,.72,.38),"emission_energy":0.0,"night_glow":true})
	g.pbr("window_cool","clay_plaster",Color(.14,.2,.26),{"tile":.3,"roughness_mul":.25,"weathering":0.0,"dirt_base":0.0,"emission_color":Color(.62,.86,1.0),"emission_energy":0.0,"night_glow":true})
	g.pbr("sign","clay_plaster",Color(.9,.9,.9),{"tile":.4,"normal_strength":.2,"weathering":.1,"dirt_base":0.0,"emission_color":Color(1.0,.55,.2),"emission_energy":.0,"night_glow":true})
	g.mat("white","e9e4d6",.55)
	g.mat("line","efaa26",.55)
	g.mat("tar","1c1e26",.6)
	g.mat("rust","c4471f",.6,.3)
	g.mat("glass","16242f",.08,.55)
	g.mat("bulb","ffd08a",.3,0,2.6)
	g.mat("bulb_cool","cfeaff",.3,0,2.2)
	g.mat("red","ff2a1c",.3,0,1.8)
	g.mat("rubber","15161a",.85)
	g.mat("black","0a0b0f",.7)
	g.mat("steel","8d9299",.3,.8)
	g.mat("gold","ffc14d",.3,.6,1.0)

func foliage_mat(key:String,tint:Color,shape:float,opts:Dictionary={})->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=load("res://world/foliage.gdshader")
	m.set_shader_parameter("leaf_tint",tint)
	m.set_shader_parameter("leaf_shape",shape)
	for k in opts:m.set_shader_parameter(k,opts[k])
	g.mats[key]=m
	return m

func build_gantries()->void:
	for i in 12:
		var d:float=i*length/12
		if absf(bypass(d))>1.0:continue
		var b:=orient(d)
		for s in [-1,1]:g.box("metal",pos(d,s*8.6,3.2),Vector3(.24,6.6,.24),Color.WHITE,b)
		for s in [-1.0,1.0]:g.box("steel",pos(d,0,6.55+s*.32),Vector3(17.6,.1,.14),Color.WHITE,b)
		g.box("sign",pos(d,2.9,6.32),Vector3(6.8,1.42,.2),Color(0.1,0.32,0.42),b)
		var label:=Label3D.new()
		label.text=tr("COAST" if frac(d)<.32 or frac(d)>.68 else "BAZAAR")+"   >"
		label.font_size=80
		label.pixel_size=.009
		label.outline_size=4
		label.modulate=Color(1,.86,.5)
		label.position=pos(d,2.9,6.36)+b.z*.125
		label.basis=b
		label.visibility_range_end=130
		add_child(label)
	g.finish(self,"Sign frames")

func strip(k:String,d:float,e:float,l:float,r:float,h:float,j:float,u:float=1,v:float=1,color:Color=Color.WHITE)->void:
	if l<r:g.quad(k,pos(d,l,h),pos(d,r,j),pos(e,r,j),pos(e,l,h),color,u,v)
	else:g.quad(k,pos(d,r,j),pos(d,l,h),pos(e,l,h),pos(e,r,j),color,u,v)

func update_ramp()->void:
	if ramp_node:ramp_node.queue_free()
	var d:=length*.029
	var h:=2.4 if ramp else 1.3
	var end:=length*.041
	for i in 13:
		var a:=lerpf(d,end,i/13.0)
		var b:=lerpf(d,end,(i+1)/13.0)
		var y:=.027+h*clampf((a-d)/18,0,1)
		var z:=.027+h*clampf((b-d)/18,0,1)
		g.quad("tar",pos(a,2,y),pos(a,6.7,y),pos(b,6.7,z),pos(b,2,z))
		for side in [2.,6.7]:
			g.quad("tar",pos(a,side),pos(b,side),pos(b,side,z),pos(a,side,y))
			var inner:float=side+.11*signf(4.-side)
			g.quad("line",pos(a,side,y+.012),pos(a,inner,y+.012),pos(b,inner,z+.012),pos(b,side,z+.012))
	for i in 4:
		var a:=d+3+i*4
		var y:=h*(a-d)/18+.055
		for side in [2.22,6.48]:
			g.quad("line",pos(a,side,y),pos(a+1.12,4.35,y+h*1.12/18),pos(a+1.79,4.35,y+h*1.79/18),pos(a+.67,side,y+h*.67/18))
	g.quad("rust",pos(end,2),pos(end,2,h),pos(end,6.7,h),pos(end,6.7))
	ramp_node=g.finish(self,"Jump")

func barrier(d:float,x:float)->MeshInstance3D:
	for i in 8:g.box("white" if i%2 else "rust",pos(d,x+i-3.5,.55),Vector3(1,.83,.57),Color.WHITE,orient(d))
	for i in 8:g.box("rust" if i%2 else "white",pos(d,x+i-3.5,.12),Vector3(.2,.22,.44),Color.WHITE,orient(d))
	return g.finish(self,"Detour")

func build_barriers()->void:
	obstacles=barrier(.47*length,3.5)
	market_gate=barrier(.457*length,bypass(.457*length))
	for i in 24:
		var d:=length*(.878+.047*i/24)
		var e:=length*(.878+.047*(i+1)/24)
		strip("tar",d,e,-8.2,8.2,.23,.23)
	var flood:=g.finish(self,"High tide")
	flood.material_override=water
	closed.append(flood)
	for f in [.878,.925]:
		closed.append(barrier(f*length,0))

func make_water()->void:
	water=ShaderMaterial.new()
	water.shader=load("res://world/sea.gdshader")
	water.set_shader_parameter("sky_tex",load(SEA_HDR))
	water.set_shader_parameter("sun_dir",Vector3(0.35,0.55,0.75).normalized())
	var ripples:Array=[]
	for i in 8:ripples.append(Vector4(0,0,0,0))
	water.set_shader_parameter("ripples",ripples)
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(520,520)
	mesh.subdivide_width=64
	mesh.subdivide_depth=64
	sea=MeshInstance3D.new()
	sea.mesh=mesh
	sea.position.y=sea_y
	sea.material_override=water
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.extra_cull_margin=4.0
	add_child(sea)
	var far_mesh:=PlaneMesh.new()
	far_mesh.size=Vector2(3800,3800)
	sea_far=MeshInstance3D.new()
	sea_far.mesh=far_mesh
	sea_far.position.y=sea_y-0.02
	sea_far.material_override=water
	sea_far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea_far)

func sea_level(y:float)->void:
	sea_y=y
	sea.position.y=y
	sea_far.position.y=y-0.02

func follow_sea(p:Vector3)->void:
	sea.position.x=snapped(p.x,8.0)
	sea.position.z=snapped(p.z,8.0)

func apply_quality(q:int)->void:
	var steps:float=float([4.0,6.0,9.0][clampi(q,0,2)])
	for m in g.weather_mats:
		m.set_shader_parameter("pom_steps",steps)

func set_weather(rain:float,night:float,golden:float)->void:
	for m in g.weather_mats:
		m.set_shader_parameter("wetness",rain)
	water.set_shader_parameter("rain",rain)
	water.set_shader_parameter("brightness",1.0-night*.8-rain*.35)
	water.set_shader_parameter("sun_dir",Vector3(0.85,0.42+golden*.25,0.3).normalized())
	water.set_shader_parameter("sun_color",Color("ffe9c4").lerp(Color("ff9a4d"),golden).lerp(Color("9db8ff"),night))
	for m in g.glow_mats:
		var base:=float(m.get_meta("day_energy",0.0))
		m.set_shader_parameter("emission_energy",base*(1.0-night*0.75)+night*(2.4 if m.get_meta("night_glow",false) else 0.4))
