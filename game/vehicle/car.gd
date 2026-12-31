extends Node3D
# Hero car builder. Smooth Catmull-Rom body shell, clearcoat flake paint with
# dynamic planar reflections, detailed wheels with spoke blur, lights,
# interior, aero parts and animated suspension parts.
const Geo=preload("res://core/geometry.gd")
const HDR:="res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr"
var g:=Geo.new()
var wheels:Array[MeshInstance3D]=[]
var brake:StandardMaterial3D
var paint:StandardMaterial3D
var track:float
var axle:float
var body:String
var shell:Node3D
var stop_light:OmniLight3D
var blinkers:Array[MeshInstance3D]=[]
var back_up:MeshInstance3D
var turn_side:=0
var turn_time:=0.
var release_delay:=0.
var light:SpotLight3D
var spin:float=0
var coatings:Array[ShaderMaterial]=[]
var shadow:MeshInstance3D
var blur_mat:ShaderMaterial
var head_mat:StandardMaterial3D
var rim_mat:StandardMaterial3D
var wheel_y:=0.38
var custom_body:=false
const Coach=preload("res://vehicle/coach.gd")
var calipers:Array[MeshInstance3D]=[]
var body_mesh:MeshInstance3D
var full_mesh:Mesh
var mobile_mesh:Mesh
var simple_wheel:Mesh
var main_wheel:Mesh
var trim_mesh:MeshInstance3D
var cabin:MeshInstance3D
var forged:Mesh
var wheel_overlays:Array[MeshInstance3D]=[]
var window_finish:ShaderMaterial
const PAINT:=preload("res://vehicle/finish.gdshader")
const GLAZING:=preload("res://vehicle/glazing.gdshader")

func repaint(tone:String)->void:
	if paint:paint.albedo_color=Color(tone)
	if coatings.size()>0:coatings[0].set_shader_parameter("lacquer",Color(tone))

func coat(node:MeshInstance3D)->void:
	for key in ["paint","glass"]:
		var mat:=ShaderMaterial.new()
		mat.shader=PAINT
		mat.set_shader_parameter("lacquer",g.mats[key].albedo_color)
		mat.set_shader_parameter("scenery",load(HDR))
		mat.set_shader_parameter("tinted",key=="glass")
		mat.set_shader_parameter("fastback",body=="mustang")
		mat.set_shader_parameter("clubsport",body=="rally" and key=="paint")
		mat.set_shader_parameter("reflection_matrix",Transform3D.IDENTITY)
		for i in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(i)==g.mats[key]:node.set_surface_override_material(i,mat)
		coatings.append(mat)
	shadow=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.89,5.46)
	var sm:=ShaderMaterial.new()
	sm.shader=load("res://vehicle/contact.gdshader")
	plane.material=sm
	shadow.mesh=plane
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	shadow.position.y=.027

func build(spec:Dictionary,tone:String,detail:bool=true) -> void:
	body=spec.body
	g.simplified=not detail
	g.preserve_finish=not detail
	wheels.clear()
	coatings.clear()
	axle=float(spec.wheelbase)*.5
	track=float(spec.track) if spec.has("track") else .83
	if body=="sport":track=.90
	shell=Node3D.new()
	add_child(shell)
	paint=g.mat("paint",tone,.16,.6)
	paint.clearcoat_enabled=true
	paint.clearcoat=.9
	paint.clearcoat_roughness=.1
	g.mat("glass","1c3042",.07,.8)
	g.mat("carbon","0e1116",.4,.35)
	g.mat("rubber","0f1013",.86)
	g.mat("sidewall","1a1b1f",.9)
	g.mat("black","040508",.62)
	g.mat("steel","9aa0a8",.26,.8)
	g.mat("chrome","888f96",.08,.9)
	g.mat("silver","cfd3d4",.24,.55,.055)
	g.mat("alloy","9ea8b3",.31,.44)
	g.mat("lamp","d6f4ff",.14,.25,2.8)
	# Shells are thin single-layer skins: render both faces so no panel can drop out.
	for m in g.mats.values():
		if m is StandardMaterial3D:m.cull_mode=BaseMaterial3D.CULL_DISABLED
	head_mat=g.mats.lamp
	g.mat("red","dd0208",.22,.1,1.5)
	brake=g.mats.red
	g.mat("grid","22252c",.5,.5)
	g.mat("disc","484951",.48,.55,.022)
	g.mat("caliper","ef8531",.35,.4,0.12)
	g.mat("leather","121921",.75,.035)
	g.mat("seat","49484a",.8)
	g.mat("suede","813735" if body=="sport" else "534a42",.73)
	g.mat("screen","0e2733",.1,.5,0.5)
	if detail:
		blur_mat=ShaderMaterial.new()
		blur_mat.shader=load("res://vehicle/wheel_blur.gdshader")
		g.mats["blur"]=blur_mat
	else:
		blur_mat=null

	mobile_mesh=Coach.mesh(body,0,g.mats)
	custom_body=mobile_mesh!=null
	if custom_body:
		var fit:Array=Coach.FIT[body]
		axle=fit[0]
		track=fit[1]
		wheel_y=fit[2]
		full_mesh=Coach.mesh(body,1,g.mats) if detail else mobile_mesh
		if not full_mesh:full_mesh=mobile_mesh
		body_mesh=MeshInstance3D.new()
		body_mesh.mesh=full_mesh
		shell.add_child(body_mesh)
		head_mat.emission_energy_multiplier=1.1
	elif body=="mustang":
		brake.albedo_color=Color("810510")
		brake.emission=Color("ec0016")
		track=.816
		wheel_y=.336
		g.mats.rubber.albedo_color=Color("17181b")
		g.mats.chrome.roughness=.21
		g.mats.silver.emission_enabled=false
		g.mats.silver.albedo_color=Color("858b90")
		g.mats.silver.roughness=.36
		head_mat.emission_energy_multiplier=1.13
		var lens:=g.mat("lens","a5c2d6",.07,.24)
		lens.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		lens.albedo_color.a=.19
		mobile_mesh=import_body(preload("res://assets/mustang_mobile.glb"))
		full_mesh=import_body(preload("res://assets/mustang.glb")) if detail else mobile_mesh
		body_mesh=MeshInstance3D.new()
		body_mesh.name="Mustang"
		body_mesh.mesh=full_mesh
		shell.add_child(body_mesh)
		if detail:
			fastback_trim()
			var tag:=Label3D.new()
			tag.text="ER  •  50"
			tag.position=Vector3(0,.605,2.471)
			tag.font_size=54
			tag.pixel_size=.00139
			tag.outline_size=0
			tag.modulate=Color("faedcf")
			shell.add_child(tag)
	elif detail and body=="sport":
		full_mesh=import_body(preload("res://assets/suri.glb"))
		body_mesh=MeshInstance3D.new()
		body_mesh.name="Suri"
		body_mesh.mesh=full_mesh
		shell.add_child(body_mesh)
		sport_trim()
	else:
		mount_coachwork(detail)
	finish_car(detail)
	if detail:signal_lenses(spec)
	if detail and spec.get("bronze",0)>0:
		var bronze:Color=[Color("885937"),Color("bc8142"),Color("dcac67")][int(spec.bronze)-1]
		g.mats.alloy.albedo_color=bronze
		for i in forged.get_surface_count():
			var mat:=forged.surface_get_material(i) as StandardMaterial3D
			if mat and mat.metallic>.74:mat.albedo_color=bronze

# Anchor pairs are authored with the light housings, in body-local metres.
# Only the active lens mesh is submitted, independent of the brake material.
func signal_lenses(spec:Dictionary)->void:
	var front:=Vector3(spec.front_lens[0],spec.front_lens[1],spec.front_lens[2])
	var rear:=Vector3(spec.rear_lens[0],spec.rear_lens[1],spec.rear_lens[2])
	if custom_body:
		front=Coach.FIT[body][3]
		rear=Coach.FIT[body][4]
	g.mat("turn_led","ff7809",.23,.18,2.8)
	g.mat("reverse_led","e4f6ff",.18,.16,1.75)
	for side in [-1.,1.]:
		var mirror:=Vector3(side,1.,1.)
		for centre in [front,rear]:
			var at:Vector3=centre*mirror
			var tilt:=Basis(Vector3.UP,side*signf(at.z)*.25)
			g.box("turn_led",at,Vector3(.129,.028,.021),Color.WHITE,tilt)
		var lens:=g.finish(shell,"Amber")
		lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.visible=false
		blinkers.append(lens)
	for side in [-1.,1.]:
		var at:=Vector3(side*(rear.x-.102),rear.y-.041,rear.z+.031)
		if body=="mustang":at=Vector3(side*.49,.852,2.481)
		g.box("reverse_led",at,Vector3(.094,.032,.015),Color.WHITE,Basis(Vector3.UP,side*.25))
	back_up=g.finish(shell,"Reverse")
	back_up.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back_up.visible=false

func update_signals(speed:float,steer:float,dt:float)->void:
	if not back_up:return
	back_up.visible=speed<-.34
	var angle:=absf(steer)
	if angle>.118:
		var side:=-1 if steer>0. else 1
		if turn_side!=side:turn_time=0.
		turn_side=side
		release_delay=.37
	elif angle<.062:
		release_delay-=dt
		if release_delay<=0.:turn_side=0
	turn_time=fposmod(turn_time+dt,.72)
	blinkers[0].visible=turn_side<0 and turn_time<.36
	blinkers[1].visible=turn_side>0 and turn_time<.36

func fastback_trim()->void:
	# Recessed handles, painted rockers and a rolled edge on each exhaust.
	for side in [-1.,1.]:
		var flank:Vector3=Vector3.RIGHT*side
		var handle:=flank*.938+Vector3(0,.869,.552)
		g.ball("carbon",handle,.08,Color.WHITE,24,9,Vector3(.096,.39,1.16))
		g.ball("steel",handle+flank*.012+Vector3.UP*.006,.078,Color.WHITE,24,8,Vector3(.177,.155,1.04))
		g.box("carbon",flank*.944+Vector3(0,.217,-.012),Vector3(.072,.048,2.08))
		g.box("carbon",flank*.979+Vector3(0,.216,-.016),Vector3(.004,.007,1.95))
		for offset in [.45,.528]:
			var end:Vector3=flank*offset+Vector3(0,.307,2.37)
			g.rod("chrome",end-Vector3.BACK*.078,end,.038,.039,Color.WHITE,28)
			g.rod("black",end,end+Vector3.BACK*.002,.035,.034,Color.WHITE,28)
	# A thin, flared air dam with a shadow gap.
	for j in 28:
		var a:=float(j)/14.-1.
		var b:=a+1./14.
		var left:=Vector3(.899*a,.203,-2.326+.224*pow(a,4))
		var right:=Vector3(.899*b,.203,-2.326+.224*pow(b,4))
		var rise:=Vector3.UP*.033
		var inset:=Vector3.BACK*.212
		g.quad("carbon",left,right,right+rise,left+rise)
		g.quad("carbon",left+rise,right+rise,right+rise+inset,left+rise+inset)
	# Two solid bars and an inset badge across the centre of the grille.
	g.box("carbon",Vector3(0,.698,-2.193),Vector3(.249,.109,.024))
	for sign_x in [-1.,1.]:
		var corner:=Vector3(sign_x*.089,.725,-2.207)
		g.rod("silver",corner,Vector3(0,.67,-2.211),.009,.008,Color.WHITE,8)
		g.rod("steel",corner+Vector3.UP*.014,Vector3(0,.696,-2.211),.006,.005,Color.WHITE,8)
	# Shallow smoked covers follow the chevron of the three rear lamps.
	for side in [-1.,1.]:
		for centre in [.488,.608,.728]:
			var prev_a:=Vector3.ZERO
			var prev_b:=Vector3.ZERO
			for row in [Vector2(.818,2.5),Vector2(.86,2.47),Vector2(.94,2.42),Vector2(1.012,2.448)]:
				var h:float=row.x
				var x:float=centre+absf(h-.925)*.33
				var a:=Vector3(side*(x-.034),h,row.y-1.41*pow(maxf(0.,x-.599),2))
				var c:=Vector3(side*(x+.034),h,row.y-1.41*pow(maxf(0.,x-.531),2))
				if prev_a!=Vector3.ZERO:g.quad("lens",prev_a,prev_b,c,a)
				prev_a=a
				prev_b=c
	trim_mesh=g.finish(shell,"Fastback trim")

func import_body(scene:PackedScene)->Mesh:
	var source:=scene.instantiate()
	var part:=source as MeshInstance3D
	if not part:part=source.find_children("*","MeshInstance3D",true,false)[0]
	var result:Mesh=part.mesh.duplicate()
	for i in result.get_surface_count():
		var key:=result.surface_get_material(i).resource_name
		result.surface_set_material(i,g.mats[key])
	source.free()
	return result

func build_interior()->void:
	cabin=MeshInstance3D.new()
	cabin.name="Cockpit"
	cabin.mesh=import_body(preload("res://assets/cockpit.glb"))
	cabin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body=="sport":
		cabin.scale=Vector3(.925,.984,.96)
	elif body=="mustang":
		cabin.scale=Vector3(.833,.987,.855)
		cabin.position=Vector3(0,.053,.23)
	else:
		var tall:=body in ["suv","trail","utility","pickup"]
		var low_roof:=body in ["exotic","coupe","rally"]
		var depth:=.544 if body=="pickup" else (.821 if tall or body=="luxury" else .688)
		cabin.scale=Vector3(track*.96,1.33 if tall else (1.014 if low_roof else 1.161),depth)
		cabin.position=Vector3(0,.133 if tall else .055,-.14 if body=="pickup" else .08)
	shell.add_child(cabin)
	window_finish=coatings[1].duplicate() as ShaderMaterial
	window_finish.shader=GLAZING
	window_finish.set_shader_parameter("tinted",true)
	window_finish.set_shader_parameter("fastback",body=="mustang")
	window_finish.set_shader_parameter("lacquer",Color("1c3042"))
	window_finish.set_shader_parameter("scenery",load(HDR))
	coatings.append(window_finish)
	# Keep the imported shadow geometry in sync with its original five surfaces.
	forged=main_wheel if body=="mustang" else import_body(preload("res://assets/forged.glb"))
	var machined:=StandardMaterial3D.new()
	machined.albedo_color=Color("484f58" if body!="hatch" else "686562")
	if body=="mustang":machined.albedo_color=Color("34383e")
	machined.metallic=.78
	machined.roughness=.3
	for i in forged.get_surface_count():
		if forged.surface_get_material(i)==g.mats.alloy:
			forged.surface_set_material(i,machined)
	g.quad("blur",Vector3(.154,-.294,-.294),Vector3(.154,-.294,.294),Vector3(.154,.294,.294),Vector3(.154,.294,-.294))
	var disc:SurfaceTool=g.batches["blur"]
	var blur_mesh:=disc.commit()
	g.batches.clear()
	for wheel in wheels:
		var cover:=MeshInstance3D.new()
		cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cover.mesh=blur_mesh
		if body=="mustang":cover.scale=Vector3(.853,.86,.86)
		wheel.add_child(cover)
		wheel_overlays.append(cover)

func set_detail(q:int,rapid:bool=false)->void:
	var compact:=q==0
	if main_wheel:
		if compact and not simple_wheel:
			g.simplified=true
			simple_wheel=build_wheels(true,true)
			g.simplified=false
		# Keep the lightweight wheels on lower tiers.
		for node in wheels:
			node.mesh=simple_wheel if compact else (forged if q==2 else main_wheel)
			node.scale=Vector3.ONE*.908 if body=="mustang" and compact else Vector3.ONE
	if not cabin:return
	cabin.visible=q>0
	if trim_mesh:trim_mesh.visible=q>0
	for caliper in calipers:caliper.visible=q>0
	for overlay in wheel_overlays:overlay.visible=q==2 and not rapid
	if full_mesh:
		if q==0 and not mobile_mesh:mobile_mesh=import_body(preload("res://assets/suri_mobile.glb"))
		body_mesh.mesh=mobile_mesh if q==0 else full_mesh
	for i in body_mesh.mesh.get_surface_count():
		var source:=body_mesh.mesh.surface_get_material(i)
		if source==paint:body_mesh.set_surface_override_material(i,coatings[0])
		elif source==g.mats.glass:body_mesh.set_surface_override_material(i,window_finish if q>0 else coatings[1])
		else:body_mesh.set_surface_override_material(i,null)

func aerofoil()->void:
	# A swept, cambered carbon wing supported by two pairs of uprights.
	for s in [-1.,1.]:
		var x:float=s*.48
		var foot:=Vector3(x,.967,1.521)
		g.box("carbon",foot,Vector3(.107,.049,.266))
		g.rod("carbon",foot-Vector3.BACK*.087,Vector3(x,1.206,1.86),.036,.026,Color.WHITE,6)
		g.rod("carbon",foot+Vector3.BACK*.102,Vector3(x,1.203,1.93),.03,.035,Color.WHITE,6)
		for j in 8:
			var t:=j/8.
			var u:=(j+1)/8.
			var a:=Vector3(t*s*1.046,1.213+.049*t*t,1.676+.106*t*t)
			var b:=Vector3(u*s*1.046,1.213+.049*u*u,1.676+.106*u*u)
			var rear:=Vector3(0,.041,.294)
			var lip:=Vector3(0,.064,.296)
			var under:=Vector3(0,-.041,.027)
			g.quad("carbon",a,b,b+rear,a+rear)
			g.quad("carbon",a+under,b+under,b,a)
			g.quad("carbon",a+rear,b+rear,b+under,a+under)
			g.quad("grid",a+rear,b+rear,b+lip,a+lip)
		var end:=Vector3(s*1.044,1.26,1.767)
		g.quad("carbon",end-Vector3.UP*.073,end+Vector3.UP*.027,end+Vector3(0,.095,.342),end+Vector3(0,-.098,.316))
		g.rod("grid",end+Vector3.UP*.026,end+Vector3(0,.095,.342),.011,.008,Color.WHITE,4)

func sport_trim()->void:
	aerofoil()
	# Wrap the light strip, dark rear valance and air intakes to the body.
	for side in [-1.0,1.0]:
		var s:float=side
		for i in 12:
			var a:=i/12.0
			var b:=(i+1)/12.0
			var x:=a*.906*s
			var u:=b*.906*s
			var z:=1.959-.101*a*a
			var w:=1.959-.101*b*b
			var h:=.77+.037*a
			var j:=.77+.037*b
			g.quad("black",Vector3(x,h-.102,z-.013),Vector3(u,j-.102,w-.013),Vector3(u,j,w-.033),Vector3(x,h,z-.033))
			g.rod("red",Vector3(x,h-.032,z-.018),Vector3(u,j-.032,w-.018),.006+a*.006,.006+b*.006,Color.WHITE,5)
			g.quad("carbon",Vector3(x,.252,z-.016),Vector3(u,.252,w-.016),Vector3(u,.409+.072*b*b,w+.01),Vector3(x,.409+.072*a*a,z+.01))
			g.quad("black",Vector3(x,.205,-2.206+.235*a*a),Vector3(u,.205,-2.206+.235*b*b),Vector3(u,.377-.072*b,-2.246+.215*b*b),Vector3(x,.377-.072*a,-2.246+.215*a*a))
		for i in 4:
			g.box("carbon",Vector3(s*(.1+i*.12),.189,1.872),Vector3(.019,.126,.258),Color.WHITE,Basis(Vector3.RIGHT,-.2))
		g.box("red",Vector3(.745*s,.364,1.892),Vector3(.18,.023,.022))
		for i in 3:
			var tilt:=Basis(Vector3.UP,s*.168)
			var slot:=Vector3(.65*s,.482+i*.041,1.912-i*.002)
			g.box("black",slot-Vector3.BACK*.009,Vector3(.265,.042,.042),Color.WHITE,tilt)
			g.box("grid",slot+Vector3(.002*s,.014,.023),Vector3(.25,.009,.016),Color.WHITE,tilt)
		var pipe:=Vector3(s*.612,.255,1.944)
		g.rod("chrome",pipe-Vector3.BACK*.156,pipe,.069,.071,Color.WHITE,16)
		g.rod("black",pipe,pipe+Vector3.BACK*.004,.057,.057,Color.WHITE,16)
		for j in 5:
			var a:=j*.062
			g.box("grid",Vector3(s*(.42+a),.271,-2.19+a*.35),Vector3(.015,.086,.014),Color.WHITE,Basis(Vector3.UP,s*.4))
	g.box("steel",Vector3(0,.726,1.948),Vector3(.063,.063,.018),Color.WHITE,Basis(Vector3.BACK,.785))
	g.box("chrome",Vector3(0,.333,1.972),Vector3(.504,.155,.031))
	g.box("black",Vector3(0,.333,1.977),Vector3(.486,.138,.031))
	var plate:=Label3D.new()
	plate.text="E R   •   0 9"
	plate.position=Vector3(0,.33,1.997)
	plate.font_size=50
	plate.pixel_size=.00152
	plate.outline_size=0
	plate.modulate=Color("f2e9cf")
	shell.add_child(plate)
	g.finish(shell,"Suri trim")

# The dense and reduced meshes share material names and wheel hardpoints.
# Loading by model keeps inactive garage variants out of memory on Android.
func mount_coachwork(detail:bool)->void:
	var prefix:="res://assets/motor/"+body
	mobile_mesh=import_body(load(prefix+"_mobile.glb") as PackedScene)
	full_mesh=import_body(load(prefix+".glb") as PackedScene) if detail else mobile_mesh
	body_mesh=MeshInstance3D.new()
	body_mesh.mesh=full_mesh
	body_mesh.name="Coachwork"
	shell.add_child(body_mesh)

func finish_car(detail:bool)->void:
	coat(body_mesh)
	if detail:
		light=SpotLight3D.new()
		light.position=Vector3(0,.78,-2.33)
		light.rotation.x=-.075
		light.spot_range=64
		light.spot_angle=36
		light.light_energy=7
		light.light_color=Color("eaf4ff")
		light.visible=false
		add_child(light)
		stop_light=OmniLight3D.new()
		stop_light.position=Vector3(0,.68,2.49)
		stop_light.light_color=Color("ff2414")
		stop_light.omni_range=3.25
		stop_light.light_energy=1.42
		stop_light.visible=false
		add_child(stop_light)
	# Wheels (one shared mesh, symmetric, with rim, spokes, disc, caliper, blur disc).
	var wheel_mesh:=import_body(preload("res://assets/mustang_wheel.glb")) if body=="mustang" and detail else build_wheels(detail)
	if detail:main_wheel=wheel_mesh
	for z in [-axle,axle]:
		for x in [-track,track]:
			var disc:=MeshInstance3D.new()
			disc.mesh=wheel_mesh
			if not detail and body=="mustang":simple_wheel=wheel_mesh
			disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(disc)
			disc.position=Vector3(x,wheel_y,z)
			wheels.append(disc)
			if detail and body=="mustang":
				# Each upright follows suspension and steering without spinning with the rotor.
				var mount:=Vector3(.027,0,.15)
				g.box("caliper",mount,Vector3(.054,.151,.063))
				for h in [-.072,.072]:
					var cap:Vector3=mount+Vector3.UP*h
					g.rod("caliper",cap-Vector3.RIGHT*.027,cap+Vector3.RIGHT*.027,.032,.032,Color.WHITE,12)
				calipers.append(g.finish(self,"Upright"))
			elif detail:
				# Brake calipers mount on the upright, independent of rim rotation.
				var at:=disc.position+Vector3(signf(x)*.103,.042,.181)
				g.box("caliper",at-Vector3(signf(x)*.074,0,0),Vector3(.046,.15,.064),Color.WHITE,Basis(Vector3.RIGHT,.21))
	if detail:
		if body!="mustang":g.finish(self,"Brake calipers")
		build_interior()

func build_wheels(detail:bool,compact:bool=false)->Mesh:
	# Sweep an open annulus. Capped cylinders hide the brake disc and spokes.
	var segments:=(40 if not compact else 16) if detail else 12
	var contour:=[[.029,-.106],[.277,-.106],[.349,-.117],[.37,-.083],[.37,.088],[.359,.114],[.332,.13],[.282,.134],[.279,.143],[.262,.143],[.259,.074],[.224,.08],[.069,.08],[.059,.141],[.006,.147]]
	var keys:=["black","rubber","rubber","rubber","rubber","sidewall","sidewall","chrome","alloy","steel","black","disc","steel","alloy"]
	for j in segments:
		var t0:=TAU*j/segments
		var t1:=TAU*(j+1)/segments
		var a:=Vector3(0,cos(t0),sin(t0))
		var b:=Vector3(0,cos(t1),sin(t1))
		for i in keys.size():
			var u:Array=contour[i]
			var v:Array=contour[i+1]
			g.quad(keys[i],Vector3.RIGHT*u[1]+a*u[0],Vector3.RIGHT*u[1]+b*u[0],Vector3.RIGHT*v[1]+b*v[0],Vector3.RIGHT*v[1]+a*v[0])
	var count:=5 if body=="sport" else (8 if body=="rally" else 6)
	for i in count:
		var rot:=Basis(Vector3.RIGHT,TAU*i/count)
		for split in ([-1.,1.] if detail and not compact and body!="rally" else [0.]):
			var start:=rot*Vector3(.143,.046,0)
			var end:=rot*Vector3(.136,.265,split*.054+.017)
			var crossbar:=rot.z*(.014 if detail else .022)
			g.quad("silver",start-crossbar,end-crossbar*.67,end+crossbar*.67,start+crossbar)
			g.quad("alloy",start+crossbar,end+crossbar*.67,end+crossbar-Vector3.RIGHT*.024,start+crossbar-Vector3.RIGHT*.024)
		if detail and not compact:
			var nut:=rot*Vector3(.145,.04,0)
			g.rod("black",nut,nut+Vector3.RIGHT*.006,.008,.008,Color.WHITE,5)
	g.rod("alloy",Vector3(.141,0,0),Vector3(.156,0,0),.033,.03,Color.WHITE,10)
	if detail and not compact:
		g.quad("blur",Vector3(.16,-.27,-.27),Vector3(.16,-.27,.27),Vector3(.16,.27,.27),Vector3(.16,.27,-.27))
	var mesh:=ArrayMesh.new()
	for k in g.batches:
		var wst:SurfaceTool=g.batches[k]
		wst.commit(mesh)
	g.batches.clear()
	return mesh

static func shutter(speed_mps:float)->float:
	# Smooth onset just past 60 km/h, reaching full exposure at 165.
	return smoothstep(60.,165.,absf(speed_mps)*3.6)

func animate(speed:float,steer:float,stopping:bool,dt:float)->void:
	update_signals(speed,steer,dt)
	spin=fmod(spin-speed*dt/wheel_y,TAU)
	for i in wheels.size():
		wheels[i].basis=Basis(Vector3.UP,steer if i<2 else 0.0)*Basis(Vector3.RIGHT,spin)*Basis(Vector3.UP,PI if i%2==0 else 0.)
		if custom_body:wheels[i].scale=Vector3.ONE*(wheel_y/.37)
		if body=="mustang" and simple_wheel and wheels[i].mesh==simple_wheel:
			wheels[i].scale=Vector3.ONE*.908
		if i<calipers.size():
			calipers[i].position=wheels[i].position
			calipers[i].basis=Basis(Vector3.UP,steer if i<2 else 0.)*Basis.from_scale(Vector3(-1 if i%2==0 else 1,1,1))
	if stop_light:stop_light.visible=stopping and light.visible
	if body=="mustang":brake.emission_energy_multiplier=.91 if stopping else .32
	elif brake:brake.emission_energy_multiplier=4.2 if stopping else 1.15
	if blur_mat:
		var b:=shutter(speed)
		blur_mat.set_shader_parameter("blur",b)
