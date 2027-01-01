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
var shop_fronts:Array[Dictionary]=[]
var lanterns:Array[OmniLight3D]=[]
var tier:=1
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
var boats:MultiMesh
var moorings:Array[Vector2]=[Vector2(-75.,-7.),Vector2(-121.,-102.),Vector2(-151.,29.),Vector2(-134.,144.),Vector2(-83.,120.)]
var swell_time:=0.
var ferris:Node3D
var cabins:MultiMesh
var cabin_pose:=Transform3D.IDENTITY
var wheel_angle:=0.
var simple_rim:MeshInstance3D
var turbines:Array[Node3D]=[]
var sea_y:float=-1.6
var lamps:Array=[] 
var river:MeshInstance3D
var river_mat:ShaderMaterial
var props:Dictionary={}
var district_items:Array[MeshInstance3D]=[]
var foliage:Dictionary={}
var small_props:Array[Node3D]=[]
var town_chunks:Array[MeshInstance3D]=[]

# Oriented footprints, indexed once when coastal scenery is built.
var solids:Dictionary={}

func solid(p:Vector3,half_size:Vector2,frame:Basis=Basis.IDENTITY,detail_only:bool=false)->void:
	var center:=Vector2(p.x,p.z)
	var across:=Vector2(frame.x.x,frame.x.z).normalized()
	var radius:=Vector2.ONE*(half_size.length()+1.05)
	var first:=Vector2i(((center-radius)/16.).floor())
	var last:=Vector2i(((center+radius)/16.).floor())
	var box:=[center,across,across.orthogonal(),half_size,detail_only]
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var cell:=Vector2i(x,z)
			if not solids.has(cell):solids[cell]=[]
			solids[cell].append(box)

func resolve(m:RefCounted,p:Vector3)->Vector3:
	var center:=Vector2(p.x,p.z)
	var axis:=Vector2(sin(m.heading),cos(m.heading))
	var extent:=maxf(m.car.axle,1.36)
	for t in [0.,extent,-extent]:
		var at:Vector2=center+axis*t
		for box:Array in solids.get(Vector2i((at/16.).floor()),[]):
			if tier==0 and box[4]:continue
			var delta:Vector2=center+axis*t-box[0]
			var half_size:Vector2=box[3]
			var projected:=Vector2(delta.dot(box[1]),delta.dot(box[2]))
			var offset:=projected-projected.clamp(-half_size,half_size)
			if offset.length_squared()>=.94:continue
			var n:=offset.normalized()
			if n.is_zero_approx():
				var room:=half_size-projected.abs()
				n=Vector2.RIGHT*signf(projected.x+.0001) if room.x<room.y else Vector2.DOWN*signf(projected.y+.0001)
			var normal:Vector2=box[1]*n.x+box[2]*n.y
			center+=normal*minf(.65,.97-offset.length())
			var force:=Vector3(normal.x,0.,normal.y)
			m.crash(force,maxf(0.,-m.velocity.dot(force)))
	return Vector3(center.x,p.y,center.y)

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
	return f>.407 and f<.706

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

# ---------------------------------------------------------------- countryside valley
# A ~1 km mountain-valley stretch on the northbound coast leg (frac .044 to the
# bazaar edge .407): flowing river and towering cliffs on the left, a grassy
# slope descending into a wide basin with far ranges on the right. It blends
# into the coastal terrain at both ends.
func valley(d:float)->float:
	var f:=frac(d)
	return smoothstep(.044,.070,f)*(1.0-smoothstep(.382,.4065,f))

func river_y(d:float)->float:
	return at(d).y-2.05

func terrain_rel(d:float,x:float)->float:
	return land(d,x).y-at(d).y

func valley_land(d:float,x:float)->float:
	var y0:=at(d).y
	var n:=terrain.get_noise_2d(d*.27+31.0,x*.31-17.0)
	var n2:=terrain.get_noise_2d(d*1.21-7.0,x*1.9+5.0)
	if x>0.0:
		var a:=x-8.3
		var floor_h:=2.5+maxf(0.0,y0-8.0)*.34
		var drop:=smoothstep(1.8,65.0+n*6.0,a)
		var shoulder:=y0-.23-maxf(0.0,a-.4)*.23
		var h:=lerpf(shoulder,floor_h+n*1.7+n2*.5,drop)
		h+=smoothstep(60.0,230.0,a)*(n*5.0+2.0)
		h+=maxf(0.0,a-230.0)*.045
		return h
	var a2:=-x-8.3+n2*2.5*smoothstep(1.4,5.7,-x-8.3)
	var vy:=y0-2.05
	if a2<2.4:
		return y0-.23-a2*.25
	if a2<5.7:
		return lerpf(y0-.23-2.4*.25,vy-.12,smoothstep(2.4,5.7,a2))
	if a2<27.7:
		var t:=(a2-5.7)/22.0
		return vy-.12-2.1*sin(t*PI)*(.82+.18*cos(d*.05))
	if a2<30.7:
		return lerpf(vy-.12,y0+.25,smoothstep(27.7,30.7,a2))
	# Towering rugged cliff wall with eroded flutes, ledges and a rocky shore step.
	var t2:=clampf((a2-30.7)/92.3,0.0,1.0)
	var flute:=sin(d*.049+n*3.2)*.34+.68*terrain.get_noise_2d(d*.36,x*.5+9.0)
	var ledge:=terrain.get_noise_2d(d*.75+3.0,x*1.4)
	var fold:=1.-absf(terrain.get_noise_2d(d*1.1+x*.38,x*.48))
	var escarpment:=smoothstep(.2,.61,t2+flute*.14)
	var h2:=pow(t2,1.37)*(52.+49.*n)+t2*(flute-.4)*21.+ledge*t2*17.+sin(t2*PI)*n2*8.
	h2+=escarpment*(12.+21.*fold*fold)
	h2+=smoothstep(0.0,.12,t2)*2.2*(1.0-smoothstep(.1,.25,t2))
	return y0+.25+maxf(0.0,h2)*smoothstep(.048,.117,frac(d))*(1.-smoothstep(.35,.403,frac(d)))

# Surface grip multiplier for the tyre model.
func surface_grip(d:float,x:float)->float:
	if absf(d-EXIT_D)<5.5 and x>7.7:return 1.
	if absf(x)>7.7:
		var path:=bypass(d)
		if absf(x-path)<3.9:return 1.0
		if valley(d)>.5:return 0.7
		if is_town(d) and absf(x)<11.4 and not flooding:return 0.94
		if x<0 and (frac(d)<.407 or frac(d)>.706) and x>-26.0:return 0.6
		return 0.66
	return 1.0

func surface_name(d:float,x:float)->String:
	if absf(d-EXIT_D)<5.5 and x>7.7:return "asphalt"
	if absf(x)>7.7:
		var path:=bypass(d)
		if absf(x-path)<3.9:return "asphalt"
		if valley(d)>.5:return "grass"
		if is_town(d) and absf(x)<11.4 and not flooding:return "cobble"
		if x<0 and (frac(d)<.407 or frac(d)>.706) and x>-26.0:return "sand"
		return "grass"
	return "asphalt"

# Wide ribbons projected along the road normal can intersect on tight
# bends. Continue past the far bank along the broad sweep of the range.
func range_axis(d:float)->Vector3:
	var phase:=frac(d)
	var turn:=smoothstep(.159,.24,phase)+smoothstep(.356,.438,phase)
	return Vector3.RIGHT.rotated(Vector3.UP,-turn*PI*.5)

func land(d:float,x:float)->Vector3:
	var p:=pos(d,x)
	if x< -38. and valley(d)>0.:
		p=pos(d,-38.)+range_axis(d)*(x+38.)
	var a:=absf(x)-8.3
	var hill:=terrain.get_noise_2d(p.x*.69,p.z*.69)
	var coast:=frac(d)<.407 or frac(d)>.706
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
	# Cut a level bench into the coastal hill beneath the balconies.
	if x>8.3 and d<158.:
		var bench:=smoothstep(8.3,11.8,x)*(1.-smoothstep(28.,46.,x))
		bench*=smoothstep(0.,7.,d)*(1.-smoothstep(125.,158.,d))
		p.y=lerpf(p.y,at(d).y-.24+smoothstep(10.7,14.7,x)*1.62,bench)
	var v:=valley(d)
	if v>0.0 and absf(x)>8.3:
		var e:=smoothstep(8.3,8.9,absf(x))
		p.y=lerpf(p.y,valley_land(d,x),e*v)
	if v>0.0 and x>8.3 and bypass(d)>0:
		var bank:=smoothstep(0.,3.,bypass(d))*(1.-smoothstep(4.5,11.,absf(x-bypass(d))))
		p.y=lerpf(p.y,at(d).y-.12,bank)
	if x>7.7 and absf(d-EXIT_D)<12.:
		p.y=lerpf(at(d).y+exit_grade(x)-.14,p.y,smoothstep(7.,12.,absf(d-EXIT_D)))
	return p

var flood_mat:ShaderMaterial
const EXIT_D:=340.
func exit_grade(x:float)->float:
	return -16.*smoothstep(7.7,100.,x)

func tide_width(d:float)->float:
	var t:=clampf((frac(d)-.878)/.047,0.,1.)
	return (8.6+.52*sin(d*.36))*smoothstep(0.,.13,minf(t,1.-t))

func ground_offset(d:float,x:float)->float:
	if absf(x)<=7.7 or absf(x-bypass(d))<=4.4:return rest_height(d,x)
	if x>7.7 and absf(d-EXIT_D)<5.5:return exit_grade(x)+.028
	if is_town(d) and absf(bypass(d))<.6 and absf(x)<11.6:return .1*smoothstep(7.78,8.18,absf(x))
	if absf(d-62.)<9.3 and x< -13. and x> -26.:return 0.
	var drop:=terrain_rel(d,x)
	if x< -12. and valley(d)>.5:drop=maxf(drop,-2.54)
	return drop*smoothstep(7.7,8.5,absf(x))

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
	g.pack_solids=true
	var n:=ceili(length/4.2)
	var step:=length/n
	# Carriageway, cobbled bazaar paving and sewers.
	for i in n:
		var d:=step*i
		var e:=d+step
		var town:=is_town(d) and is_town(e)
		var wear:=Color(.91,.91,.92)
		strip("asphalt",d,e,-7.8,7.8,0,0,step/9,step/9,wear)
		if valley(d)>.5 or (not town and i%19==1):valley_asphalt(d,e,step,i)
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
			if valley(d)>.5:
				var fade:=Color(.76,.72,.67)
				if s<0 and i%3==0:strip("white",d,e,-.073,.073,.018,.018,1,1,fade)
				if not on_bypass:strip("white",d,e,5.44*s,5.56*s,.02,.02,1,1,fade)
				if not on_bypass:strip("gravel",d,e,5.74*s,7.79*s,.004,.004,1,2,Color(.66,.64,.57))
			elif not on_bypass:
				strip("line",d,e,.085*s,.2*s,.02,.02,1.,1.,Color(.76,.69,.51))
				strip("white",d,e,6.74*s,6.9*s,.021,.021,1.,1.,Color(.72,.71,.65))
				if i%3==0:strip("white",d,e,3.54*s,3.66*s,.02,.02,1.,1.,Color(.78,.77,.7))

			if town and not on_bypass:
				# Raised kerb and POM cobblestone sidewalk.
				strip("kerb",d,e,7.78*s,8.18*s,-.002,.1)
				strip("kerb",d,e,8.18*s,8.2*s,.1,.1)
				strip("cobble",d,e,8.2*s,11.6*s,.1,.1,step/1.6,2.1,Color(.95,.9,.86))
				if i%2==0:
					strip("kerb",d,e,11.58*s,11.72*s,.1,.04)
			elif not town and not on_bypass and valley(d)<.5:
				strip("kerb",d,e,7.8*s,8.55*s,-.015,-.16)
				# Short guardrail sections protect the steeper inland cuts.
				if s<0. or i%60>=6:continue
				solid(pos((d+e)*.5,7.61*s),Vector2(.08,step*.51),orient((d+e)*.5))
				if i%2==0:
					var post:=pos(d,7.62*s,.34)
					var horizontal:=crossroad(d)*.062
					var along:=tangent(d)*.066
					var up:=Vector3.UP
					for offset in [horizontal,along]:
						g.quad("metal",post-offset-up*.52,post+offset-up*.52,post+offset+up*.48,post-offset+up*.48)
						g.quad("white",post-offset+up*.48,post+offset+up*.48,post+offset+up*.605,post-offset+up*.605)
				for h in [.5,.69]:
					g.quad("metal",pos(d,7.56*s,h),pos(d,7.61*s,h+.15),pos(e,7.61*s,h+.15),pos(e,7.56*s,h))
				strip("white",d,e,7.56*s,7.71*s,.8,.8)
			if not town and frac(d)>.41 and frac(d)<.72 and i%3==0 and not on_bypass:
				g.box("line",pos(d,7.42*s,.02),Vector3(.1,.012,1.5),Color.WHITE,orient(d))
		if valley(d)>.5 and not on_bypass:
			valley_shoulders(d,e,i)
	g.finish(self,"Lane paint and rails")
	# Terrain ribbons hug the road and descend into the ocean on the seaward edge.
	var bands:=11
	for i in n:
		var d:=step*i
		var e:=d+step
		var skip_left:bool=valley(d)>0.0 or valley(e)>0.0
		for sign_x in [-1.0,1.0]:
			var s:float=sign_x
			if s<0 and skip_left:continue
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
	valley_banks(step)
	valley_slope_collision()
	build_exit()
	build_gantries()
	var scenery:=Forest.new()
	scenery.populate(self,g)
	make_water()
	build_river()
	build_barriers()
	update_ramp()

func materials()->void:
	g.pbr("asphalt","asphalt_02",Color(.84,.85,.88),{"tile":.34,"pom":true,"pom_depth":.02,"pom_steps":8,"normal_strength":.24,"roughness_mul":1.13,"specular":.21,"weathering":.16,"dirt_base":.4})
	route_road=g.mats.asphalt
	route_road.set_shader_parameter("roadway",true)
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
	g.pbr("gravel","coast_land_rocks_01",Color(.86,.82,.74),{"tile":.27,"normal_strength":1.0,"weathering":.05,"dirt_base":0.0})
	var rooms:=ShaderMaterial.new()
	rooms.shader=preload("res://world/rooms.gdshader")
	g.mats["window"]=rooms
	g.pbr("sign","clay_plaster",Color(.83,.81,.78),{"tile":.4,"normal_strength":.2,"weathering":.1,"emission_color":Color.WHITE})
	for i in 5:
		var lamp:=OmniLight3D.new()
		lamp.omni_range=6.6
		lamp.omni_attenuation=1.25
		lamp.light_specular=.25
		lamp.visible=false
		add_child(lamp)
		lanterns.append(lamp)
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

# Weathered valley asphalt: repair patches, fine cracks and a gravelly sheen.
func valley_asphalt(d:float,e:float,step:float,i:int)->void:
	if i%3==0:
		var a0:float=rng.randf_range(-7.2,1.5)
		var b0:float=a0+rng.randf_range(.8,3.4)
		var z0:float=rng.randf_range(0,step)
		g.quad("tar",pos(d,a0,.007)+tangent(d)*z0,pos(d,b0,.007)+tangent(d)*z0,pos(d,b0+.5,.007)+tangent(d)*(z0+.06),pos(d,a0+.5,.007)+tangent(d)*(z0+.06),Color(1.45,1.4,1.35))
	# Winding cracks.
	if i%2==1:
		var lat:float=rng.randf_range(-6.8,6.8)
		var u:=rng.randf()*step
		for k in 4:
			var du:=rng.randf_range(.5,1.4)
			var dl:float=rng.randf_range(-.55,.55)
			var w0:=.012+.016*rng.randf()
			var t0:=tangent(d)
			var p0:=pos(d,lat,.008)+t0*u
			var p1:=pos(d,lat+w0,.008)+t0*u
			var p2:=pos(d,lat+dl+w0,.008)+t0*(u+du)
			var p3:=pos(d,lat+dl,.008)+t0*(u+du)
			g.quad("tar",p0,p1,p2,p3,Color(1.5,1.45,1.4))
			lat+=dl;u+=du

# Gravel shoulders, mossy rocks and a low dry-stone edge on the river side.
func valley_shoulders(d:float,e:float,i:int)->void:
	strip("gravel",d,e,-8.45,-7.72,-.06,-.012,1.0,1.0,Color(.92,.88,.8))
	strip("gravel",d,e,7.72,8.45,-.012,-.06,1.0,1.0,Color(.92,.88,.8))
	# Uneven worn edge: random dark nibbles at the tarmac lip.
	if i%2==0:
		for s in [-1.0,1.0]:
			var w:float=rng.randf_range(.12,.3)
			strip("tar",d,e,s*7.78,s*(7.78-w),-.004,-.004,1,1,Color(.9,.9,.9))
	if i%5==0:
		var side:=1. if i%2==0 else -1.
		for k in 6:
			var x:=side*rng.randf_range(7.15,8.22)
			var r:=rng.randf_range(.045,.19)
			var p:=pos(d+rng.randf_range(.2,2.2),x,-.032 if absf(x)>7.8 else .0)
			var top:=p+Vector3.UP*r*.62
			for j in 5:
				var a:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)*r
				var b:=Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/5.)*r
				g.tri("gravel",p+a*1.23,top,p+b*.99,Color(.77,.73,.65))

func valley_banks(step:float)->void:
	var xs:Array[float]=[-8.3,-9.2,-10.0,-10.8,-11.6,-12.4,-13.2,-14.0,-15.5,-17.0,-18.5,-20.0,-21.5,-23.0,-24.5,-26.0,-27.5,-29.0,-30.5,-32.0,-33.5,-35.0,-36.0,-37.0,-38.0,-39.0,-40.5,-42.0,-44.0,-46.5,-49.5,-53.0,-57.0,-62.0,-68.0,-75.0,-83.0,-92.0,-103.0,-115.0,-131.7]
	var n:=ceili(length/step)
	for i in n:
		var d:=step*i
		var e:=d+step
		if valley(d)<=0.0 and valley(e)<=0.0:continue
		for k in xs.size()-1:
			var x0:float=xs[k]
			var x1:float=xs[k+1]
			var a:=land(d,x1)
			var b:=land(d,x0)
			var c:=land(e,x0)
			var f:=land(e,x1)
			var tint:=Color(.92,.95,.86) if x0>-40.0 else Color(.96,.95,.92)
			g.quad("rock",a,b,c,f,tint,(x0-x1)/7.0,step/7.0)
		# Fold the exposed outer edge back to sea level, keeping the skyline continuous.
		var a0:=land(d,-131.7)
		var a1:=land(e,-131.7)
		for j in 5:
			var factor:=float(j+1)/5.
			var b0:=land(d,-131.7)-range_axis(d)*112.*factor
			var b1:=land(e,-131.7)-range_axis(e)*112.*factor
			b0.y=lerpf(b0.y,-12.,pow(factor,1.35))
			b1.y=lerpf(b1.y,-12.,pow(factor,1.35))
			g.quad("rock",b0,a0,a1,b1)
			a0=b0
			a1=b1
	g.terrain(self,"Valley banks")

# Collidable right-side slope so the car can leave the tarmac and roll into the valley.
func valley_slope_collision()->void:
	var xs:Array[float]=[7.9,9.0,10.4,12.2,14.5,17.2,20.4,24.0,28.0,32.0,36.0,42.,50.,58.,68.,79.,91.,104.,118.,131.7]
	var step:=2.1
	var n:=ceili(length/step)
	for i in n:
		var d:=step*i
		var e:=d+step
		if valley(d)<.02 and valley(e)<.02:continue
		if frac(d)>.41 and frac(e)>.41:continue
		for k in xs.size()-1:
			var p:=land(d,xs[k]);p.y+=.02
			var q:=land(d,xs[k+1]);q.y+=.02
			var r:=land(e,xs[k+1]);r.y+=.02
			var t:=land(e,xs[k]);t.y+=.02
			g.quad("rock",p,q,r,t,Color.WHITE)
	var col:=g.finish(self,"Valley slope",true)
	col.visible=false
	col.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Flowing river ribbon that follows the road curve below the left bank.
func build_river()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d0:=length*.052
	var d1:=length*.412
	var steps:=ceili((d1-d0)/3.0)
	for i in steps:
		var a:=d0+(d1-d0)*float(i)/steps
		var b:=d0+(d1-d0)*float(i+1)/steps
		var la:=pos(a,-12.1);la.y=river_y(a)
		var ra:=pos(a,-38.5);ra.y=river_y(a)
		var lb:=pos(b,-12.1);lb.y=river_y(b)
		var rb:=pos(b,-38.5);rb.y=river_y(b)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0,0));st.add_vertex(la)
		st.set_uv(Vector2(1,0));st.add_vertex(lb)
		st.set_uv(Vector2(1,1));st.add_vertex(rb)
		st.set_uv(Vector2(0,0));st.add_vertex(la)
		st.set_uv(Vector2(1,1));st.add_vertex(rb)
		st.set_uv(Vector2(0,1));st.add_vertex(ra)
	var mesh:=ArrayMesh.new()
	st.commit(mesh)
	river=MeshInstance3D.new()
	river.name="River"
	river.mesh=mesh
	var mid:=length*.19
	var flow_dir:=road_tangent_2d(mid)
	if river_mat==null and water!=null:
		river_mat=water.duplicate() as ShaderMaterial
		river_mat.set_shader_parameter("swell",.4)
		river_mat.set_shader_parameter("flow",1.0)
		river_mat.set_shader_parameter("flow_dir",flow_dir)
		var ripples:Array=[]
		for i in 8:ripples.append(Vector4(0,0,0,0))
		river_mat.set_shader_parameter("tyre_hits",ripples)
	if river_mat!=null:
		river_mat.set_shader_parameter("shallow_color",Color(0.09,0.54,0.48))
		river_mat.set_shader_parameter("deep_color",Color(0.012,0.24,0.25))
		river.material_override=river_mat
	river.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)

func road_tangent_2d(d:float)->Vector2:
	var t:=tangent(d)
	return Vector2(-t.x,-t.z).normalized()

func build_gantries()->void:
	for i in 12:
		var d:float=i*length/12
		if absf(bypass(d))>1.0:continue
		if frac(d)>.044 and frac(d)<.41:continue
		var b:=orient(d)
		for s in [-1,1]:g.box("metal",pos(d,s*8.6,3.2),Vector3(.24,6.6,.24),Color.WHITE,b)
		for s in [-1.0,1.0]:g.box("steel",pos(d,0,6.55+s*.32),Vector3(17.6,.1,.14),Color.WHITE,b)
		g.box("sign",pos(d,2.9,6.32),Vector3(6.8,1.42,.2),Color(0.1,0.32,0.42),b)
		var label:=Label3D.new()
		label.text=tr("COAST" if frac(d)<.41 or frac(d)>.68 else "BAZAAR")+"   >"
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
		g.quad("metal",pos(a,2,y),pos(a,6.7,y),pos(b,6.7,z),pos(b,2,z),Color("79736f"))
		for side in [2.,6.7]:
			g.quad("metal",pos(a,side),pos(b,side),pos(b,side,z),pos(a,side,y),Color("484549"))
			if i>0:
				var crossbar:Vector3=pos(a,side,y*.5)
				g.box("tar",crossbar,Vector3(.061,y,.096),Color.WHITE,orient(a))
			var inner:float=side+.11*signf(4.-side)
			g.quad("line",pos(a,side,y+.012),pos(a,inner,y+.012),pos(b,inner,z+.012),pos(b,side,z+.012))
	for i in 2:
		var a:=d+9+i*3
		var y:=h*(a-d)/18+.055
		for side in [2.22,6.48]:
			g.quad("line",pos(a,side,y),pos(a+1.12,4.35,y+h*1.12/18),pos(a+1.31,4.35,y+h*1.31/18),pos(a+.19,side,y+h*.19/18),Color("ab9577"))
	g.quad("rust",pos(end,2),pos(end,2,h),pos(end,6.7,h),pos(end,6.7))
	ramp_node=g.finish(self,"Jump")

func barrier(d:float,x:float)->MeshInstance3D:
	for i in 8:g.box("white" if i%2 else "rust",pos(d,x+i-3.5,.55),Vector3(1,.83,.57),Color.WHITE,orient(d))
	for i in 8:g.box("rust" if i%2 else "white",pos(d,x+i-3.5,.12),Vector3(.2,.22,.44),Color.WHITE,orient(d))
	return g.finish(self,"Detour")

func build_exit()->void:
	for i in 52:
		var x:=7.6+i*2.
		var h:=exit_grade(x)+.028
		var end_h:=exit_grade(x+2.)+.028
		strip("asphalt",EXIT_D-5.5,EXIT_D+5.5,x,x+2.,h,end_h, .5,2.75)
		if i%3==0:strip("white",EXIT_D-.075,EXIT_D+.075,x,x+2.,h+.018,end_h+.018)
		for side in [-5.2,5.2]:
			strip("white",EXIT_D+side,EXIT_D+side+.12,x,x+2.,h+.016,end_h+.016)
	g.finish(self,"Pinecrest descent",true)
	for side in [-1.,1.]:
		var sign_post:=Label3D.new()
		sign_post.position=pos(EXIT_D-side*10.,8.6,2.65)
		sign_post.basis=orient(EXIT_D).rotated(Vector3.UP,0. if side>0. else PI)
		var frame:=sign_post.basis
		var board:=sign_post.position
		g.box("metal",board-Vector3.UP*1.6,Vector3(.14,3.3,.14),Color.WHITE,frame)
		g.box("sign",board,Vector3(5.8,1.14,.16),Color("125964"),frame)
		sign_post.position+=frame.z*.096
		sign_post.text="PINECREST   >" if side>0. else "<   PINECREST"
		sign_post.font_size=52
		sign_post.pixel_size=.012
		sign_post.visibility_range_end=90.
		add_child(sign_post)
	g.finish(self,"Descent signs")

func build_barriers()->void:
	obstacles=barrier(.47*length,3.5)
	market_gate=barrier(.457*length,bypass(.457*length))
	for i in 48:
		var d:=length*(.878+.047*i/48)
		var e:=length*(.878+.047*(i+1)/48)
		var x:=tide_width(d)
		var b:=tide_width(e)
		var h:=.024+.018*x
		var k:=.024+.018*b
		g.quad("tar",pos(d,-x,h),pos(d,x,h),pos(e,b,k),pos(e,-b,k),Color.WHITE)
	var flood:=g.finish(self,"High tide")
	flood_mat=ShaderMaterial.new()
	flood_mat.shader=preload("res://world/tide.gdshader")
	flood_mat.set_shader_parameter("sky_tex",water.get_shader_parameter("sky_tex"))
	flood_mat.set_shader_parameter("tyre_hits",water.get_shader_parameter("tyre_hits"))
	flood.material_override=flood_mat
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
	water.set_shader_parameter("tyre_hits",ripples)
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
	# A ring around the animated surface prevents double shading in the bay.
	var rim:=SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		var rot:=Basis(Vector3.UP,j*PI*.5)
		for v in [Vector3(-260,0,260),Vector3(260,0,260),Vector3(1900,0,1900),Vector3(-260,0,260),Vector3(1900,0,1900),Vector3(-1900,0,1900)]:
			rim.set_normal(Vector3.UP)
			rim.add_vertex(rot*v)
	var far_mesh:=rim.commit()
	sea_far=MeshInstance3D.new()
	sea_far.mesh=far_mesh
	sea_far.position.y=sea_y
	sea_far.material_override=water
	sea_far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea_far)

func sea_level(y:float)->void:
	sea_y=y
	sea.position.y=y
	sea_far.position.y=y

func follow_sea(p:Vector3)->void:
	sea.position.x=snappedf(p.x,520./65.)
	sea.position.z=snappedf(p.z,520./65.)
	sea_far.position=sea.position

func show_district(d:float)->void:
	var f:=frac(d)
	for item in district_items:
		item.visible=f<.102 or f>.66

func swing_at_anchor(dt:float)->void:
	if not boats or tier==0:return
	swell_time+=dt
	for i in moorings.size():
		var p:=moorings[i]
		var t:=swell_time+i*2.7
		var spin:=Basis(Vector3.UP,i*1.36+.31+.07*sin(t*.21))
		var roll:=Basis(Vector3.BACK,.055*sin(t*1.25))
		var basis:Basis=(spin*roll).scaled(Vector3.ONE*(1.-.075*i))
		boats.set_instance_transform(i,Transform3D(basis,Vector3(p.x,sea_y+.19*sin(t),p.y)))

func turn_wheel(dt:float)->void:
	if not ferris or not cabins:return
	wheel_angle=fposmod(wheel_angle+dt*.054,TAU)
	ferris.rotation.x=wheel_angle
	for i in cabins.instance_count:
		var a:=wheel_angle+i*TAU/cabins.instance_count
		var p:=ferris.position+Vector3.UP.rotated(Vector3.RIGHT,a)*13.6
		var pose:=Transform3D(Basis(Vector3.RIGHT,.019*sin(a*4.+i)),p)
		cabins.set_instance_transform(i,pose)
		if i==0:cabin_pose=pose

func shop_lights(d:float,evening:float)->void:
	for lamp in lanterns:lamp.visible=false
	if tier==0 or evening<.04 or not is_town(d):return
	var count:=0
	for shop in shop_fronts:
		var gap:=float(shop.d)-d
		if gap < -6. or gap > 27.:continue
		var lamp:=lanterns[count]
		lamp.position=shop.p
		lamp.light_color=shop.color
		lamp.light_energy=evening*shop.energy*smoothstep(-6.,-1.,gap)*(1.-smoothstep(18.,27.,gap))
		lamp.visible=true
		count+=1
		if count>=(5 if tier==2 else 3):break

func apply_quality(q:int)->void:
	tier=q
	g.mats.window.set_shader_parameter("interior",q>0)
	simple_rim.visible=q==0
	var steps:float=float([4.0,6.0,9.0][clampi(q,0,2)])
	for m in g.weather_mats:
		m.set_shader_parameter("pom_steps",steps)
		m.set_shader_parameter("compact_surface",q==0)
	for obj in small_props:
		if obj is Label3D:
			obj.visible=q>0 or not obj.has_meta("promenade")
			obj.visibility_range_end=30. if q==0 else 58.
		else:obj.visible=q>0
	for obj in foliage:
		obj.visible=q>0 or foliage[obj]>65.
		obj.visibility_range_end=foliage[obj]*(.63 if q==0 else 1.)
		var count:=ceili(obj.multimesh.instance_count*.54) if q==0 else -1
		if obj.has_node("TreeBudget"):obj.get_node("TreeBudget").set_limit(count,obj.visibility_range_end)
		else:obj.multimesh.visible_instance_count=count
	for block in town_chunks:block.visibility_range_end=[89.,151.,211.][q]

func set_weather(rain:float,night:float,golden:float)->void:
	for m in g.weather_mats:
		m.set_shader_parameter("wetness",rain)
	water.set_shader_parameter("rain",rain)
	water.set_shader_parameter("brightness",1.0-night*.8-rain*.35)
	water.set_shader_parameter("sun_dir",Vector3(0.85,0.42+golden*.25,0.3).normalized())
	water.set_shader_parameter("sun_color",Color("ffe9c4").lerp(Color("ff9a4d"),golden).lerp(Color("9db8ff"),night))
	if flood_mat:
		for key in ["rain","brightness","sun_dir","sun_color"]:
			flood_mat.set_shader_parameter(key,water.get_shader_parameter(key))
	if river_mat:
		river_mat.set_shader_parameter("wetness",rain)
		river_mat.set_shader_parameter("rain",rain)
		river_mat.set_shader_parameter("brightness",1.0-night*.78-rain*.32)
		river_mat.set_shader_parameter("sun_dir",(water.get_shader_parameter("sun_dir") as Vector3))
		river_mat.set_shader_parameter("sun_color",water.get_shader_parameter("sun_color"))
	g.mats.sign.set_shader_parameter("emission_energy",night*.52+golden*.085)
	g.mats.loggia.set_shader_parameter("evening",night+.19*golden)
	g.mats.window.set_shader_parameter("evening",night*.88+golden*.33+rain*.14+.066)
	for m in g.glow_mats:
		var base:=float(m.get_meta("day_energy",0.0))
		m.set_shader_parameter("emission_energy",base*(1.0-night*0.75)+night*(2.4 if m.get_meta("night_glow",false) else 0.4))
