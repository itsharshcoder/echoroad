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
var light:SpotLight3D
var spin:float=0
var coatings:Array[ShaderMaterial]=[]
var shadow:MeshInstance3D
var blur_mat:ShaderMaterial
var head_mat:StandardMaterial3D
var rim_mat:StandardMaterial3D
var wheel_y:=0.38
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
	track=.90 if body=="sport" else (.855 if body=="rally" else .794)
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

	if body=="mustang":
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
		build_panels(detail)
	finish_car(detail)
	if detail and spec.get("bronze",0)>0:
		var bronze:Color=[Color("885937"),Color("bc8142"),Color("dcac67")][int(spec.bronze)-1]
		g.mats.alloy.albedo_color=bronze
		for i in forged.get_surface_count():
			var mat:=forged.surface_get_material(i) as StandardMaterial3D
			if mat and mat.metallic>.74:mat.albedo_color=bronze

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
		cabin.scale=Vector3(.807,1.17 if body=="rally" else 1.23,.658)
		cabin.position=Vector3(0,.078,.13)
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

func set_detail(q:int)->void:
	if main_wheel:
		if q==0 and not simple_wheel:
			g.simplified=true
			simple_wheel=build_wheels(true,true)
			g.simplified=false
		# Keep the lightweight wheels on lower tiers.
		for node in wheels:
			node.mesh=simple_wheel if q==0 else (forged if q==2 else main_wheel)
			node.scale=Vector3.ONE*.908 if body=="mustang" and q==0 else Vector3.ONE
	if not cabin:return
	cabin.visible=q>0
	if trim_mesh:trim_mesh.visible=q>0
	for caliper in calipers:caliper.visible=q>0
	for overlay in wheel_overlays:overlay.visible=q==2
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

# Segment long parts before bending. A single chord cuts through the
# middle of the curved body panel and hides the grille or lamp strip.
func fascia(key:String,at:Vector3,size:Vector3)->void:
	var slices:=maxi(1,ceili(size.x/(.32 if g.simplified else .13)))
	var w:=size.x/slices
	for i in slices:
		g.box(key,at+Vector3.RIGHT*(w*(i+.5)-size.x*.5),Vector3(w,size.y,size.z))

func build_panels(detail:bool)->void:
	# Wheelbase fixes the axle openings. Length, belt line and roof are independent.
	var coupe:=body=="sport"
	var rally:=body=="rally"
	var width:=1.01 if coupe else (.99 if rally else .93)
	var nose:=axle+(.88 if coupe else .81)
	var tail:=axle+(.93 if rally else .76)
	var belt:=.81 if coupe else (.933 if rally else .964)
	var height:=1.24 if coupe else (1.359 if rally else 1.46)
	var rows:Array=[]
	var sections:Array[float]=[-nose,-nose+.06,-nose+.18]
	var steps:=18 if detail else 7
	for sign_z in [-1.,1.]:
		var center:float=sign_z*axle
		for j in steps+1:sections.append(center-.446*cos(PI*j/steps))
		if sign_z<0:sections.append_array([-.65,-.33,.0,.4,.68])
	sections.append_array([tail-.21,tail-.08,tail])
	for z in sections:
		var gap:=absf(absf(z)-axle)
		var arch:=.175
		if gap<.4459:arch=.345+sqrt(maxf(0.,.446*.446-gap*gap))
		var f:=smoothstep(nose-.62,nose,-z)
		var r:=smoothstep(tail-.43,tail,z)
		var flare:=1.-smoothstep(.22,.81,gap)
		var x:=width*(.968+(.057 if rally else .042)*flare-.083*f-.062*r)
		var y:=maxf(arch+.058,belt-.171*f-.061*r+.029*flare+.026*z)
		var taper:=1.-smoothstep(.25,.69,arch)
		var relief:=(.036+.023*flare)*taper
		# Undercut sill, convex doors, a continuous shoulder and hood channels.
		rows.append([Vector3(x-.078,arch,z),Vector3(x-.011,arch+.014,z),
			Vector3(x-.48*relief,lerpf(arch,y,.23),z),
			Vector3(x+.006,lerpf(arch,y,.61),z),
			Vector3(x+.016,lerpf(arch,y,.81),z),
			Vector3(x+.003,lerpf(arch,y,.88),z),
			Vector3(x-.025,y,z),Vector3(x-.092,y+.037,z),
			Vector3(x*.75,y+.039,z),Vector3(x*.62,y+.019,z),
			Vector3(0,y+.047,z)])
	if detail:
		rows=sub_rows(rows,2)
		for row in rows:
			for i in 2:
				row[i].y=maxf(.175,row[i].y)
	var panels:Array=[]
	panels.resize(rows[0].size()-1)
	panels.fill("paint")
	panels[0]="carbon"
	skin(rows,panels)
	var rear_post:=.63 if coupe else (.79 if rally else 1.17)
	var roof_end:=tail-(.42 if coupe else .22)
	var crown:=height-belt
	var roof:Array=[]
	for p in [[-1.18,.035],[-1.03,.177],[-.35,.899],[-.12,.99],[.27,1.038],[rear_post,.947],[rear_post+.2,.818],[roof_end,.151],[roof_end+.07,.04]]:
		var z:float=p[0]
		var y:float=belt+crown*p[1]+.043
		var edge:=width*(.905-.22*float(p[1]))
		var sill:=belt-.015+.027*z
		roof.append([Vector3(.938*width,sill-.051,z),Vector3(.912*width,sill+.061,z),
			Vector3(edge+.035,maxf(y-.045,sill+.067),z),Vector3(edge,y-.018,z),
			Vector3(edge-.067,y,z),Vector3(0,y+.052,z)])
	skin(sub_rows(roof,4),["paint","glass","paint","paint","paint"],true)
	# Close both ends down to the floor and wrap the bumpers around the corners.
	for end in [-1.,1.]:
		var row:Array=rows[0] if end<0 else rows[-1]
		var z:float=row[0].z
		for side in [-1.,1.]:
			var flip:=Vector3(side,1.,1.)
			for k in row.size()-1:
				var a:Vector3=row[k]*flip
				var b:Vector3=row[k+1]*flip
				var c:=Vector3(0,.18,z)
				if end*side>0:g.tri("paint",a,b,c)
				else:g.tri("paint",b,a,c)
		fascia("carbon",Vector3(0,.181,z),Vector3(width*1.65,.081,.126))
	fascia("black",Vector3(0,.39,-nose-.016),Vector3(.987,.284,.046))
	fascia("carbon",Vector3(0,.717,tail+.009),Vector3(width*1.55,.167,.046))
	fascia("red",Vector3(0,.761,tail+.038),Vector3(width*1.4,.016,.014))
	g.box("chrome",Vector3(0,.695,tail+.049),Vector3(.072,.072,.016),Color.WHITE,Basis(Vector3.BACK,.785))
	for j in (5 if detail else 2):
		fascia("grid",Vector3(0,.303+j*.044,-nose-.046),Vector3(.97,.014,.019))
	g.box("chrome",Vector3(0,.47,-nose-.055),Vector3(.083,.079,.024),Color.WHITE,Basis(Vector3.BACK,.785))
	g.box("black",Vector3(0,.54,tail+.012),Vector3(.57,.185,.034))
	g.box("steel",Vector3(0,.537,tail+.034),Vector3(.455,.119,.014))
	if detail:
		var tag:=Label3D.new()
		tag.text="ER • 04" if rally else "ER • 15"
		tag.modulate=Color("101e2a")
		tag.outline_size=0
		tag.position=Vector3(0,.537,tail+.049)
		tag.pixel_size=.0022
		shell.add_child(tag)
	fascia("carbon",Vector3(0,.273,tail+.01),Vector3(width*1.45,.144,.086))
	for side in [-1.,1.]:
		var s:float=side
		var x:=width*s
		var head:=belt-.347
		var back:=.716 if not coupe else .621
		g.box("black",Vector3(x*.639,head,-nose-.015),Vector3(.332,.116,.05))
		g.box("lamp",Vector3(x*.637,head+.026,-nose-.048),Vector3(.301,.028,.018))
		g.box("lamp",Vector3(x*.778,head-.005,-nose-.048),Vector3(.025,.071,.018))
		var vent:=Vector3(x*.679,.324,-nose-.036)
		g.box("black",vent,Vector3(.239,.143,.038))
		if detail:
			for j in 3:
				g.box("grid",vent+Vector3(0,(j-1)*.04,-.025),Vector3(.218,.012,.021))
			for j in 4:
				var beam:=Vector3(x*(.534+j*.054),head-.012,-nose-.041)
				g.rod("chrome",beam,beam-Vector3.BACK*.019,.021,.019,Color.WHITE,8)
				g.rod("lamp",beam-Vector3.BACK*.02,beam-Vector3.BACK*.022,.011,.011,Color.WHITE,8)
		fascia("black",Vector3(x*.62,back,tail+.03),Vector3(.446,.154,.04))
		g.box("red",Vector3(x*.62,back+.023,tail+.061),Vector3(.426,.036,.017))
		g.box("red",Vector3(x*.71,back-.03,tail+.061),Vector3(.236,.023,.017))
		g.rod("black",Vector3(x*.814,head,-nose),Vector3(x*.99,head+.161,-nose+.376),.055,.036,Color.WHITE,6)
		g.rod("lamp",Vector3(x*.813,head+.027,-nose-.055),Vector3(x*1.013,head+.17,-nose+.342),.016,.008,Color.WHITE,6)
		g.rod("red",Vector3(x*.829,back+.024,tail+.062),Vector3(x*.973,back+.045,tail-.13),.019,.017,Color.WHITE,5)
		g.rod("red",Vector3(x*.973,back+.045,tail-.13),Vector3(x*1.017,back+.092,tail-.43),.017,.013,Color.WHITE,5)
		g.rod("chrome",Vector3(.563*s,.248,tail+.038),Vector3(.563*s,.248,tail+.124),.071,.063,Color.WHITE,10)
		g.rod("black",Vector3(.563*s,.248,tail+.125),Vector3(.563*s,.248,tail+.13),.052,.052,Color.WHITE,10)
		g.rod("carbon",Vector3(.872*x,belt+.07,-.63),Vector3(x*1.047,belt+.164,-.56),.029)
		g.ball("paint",Vector3(1.07*x,belt+.162,-.56),.111,Color.WHITE,14 if detail else 8,7 if detail else 4,Vector3(1.08,.55,.64))
		g.box("glass",Vector3(1.07*x,belt+.17,-.496),Vector3(.151,.064,.012))
		g.rod("black",Vector3(.917*x,belt+.032,.24),Vector3(.69*x,height+.046,.204),.036,.042)
		if detail:
			g.rod("chrome",Vector3(.915*x,belt+.038,-.995),Vector3(.915*x,belt+.11,roof_end-.14),.008,.009)
			g.box("grid",Vector3(.994*x,belt-.136,.075),Vector3(.015,.056,.23))
			for i in 3:
				var p:=Vector3(x*(.618+i*.04),back-.031,tail+.071)
				g.box("red",p,Vector3(.017,.038,.012))
		g.box("carbon",Vector3(.982*x,.204,0),Vector3(.06,.102,1.62))
		g.box("chrome",Vector3(1.002*x,belt-.14,.078),Vector3(.038,.031,.165))
		if detail:
			for k in [-.7,.29]:
				g.rod("grid",Vector3(.99*x,belt-.064,k),Vector3(.978*x,.215,k+.027),.006,.005,Color.WHITE,4)
			for axle_z in [-axle,axle]:
				for i in 16:
					var a:=PI*i/16.
					var b:=PI*(i+1)/16.
					var center:=Vector3(x*1.018,.345,axle_z)
					g.rod("carbon",center+Vector3(0,.443*sin(a),.443*cos(a)),center+Vector3(0,.443*sin(b),.443*cos(b)),.02,.02,Color.WHITE,4)
	if rally:
		for side in [-1.,1.]:
			g.rod("carbon",Vector3(side*.566,belt+.06,tail-.16),Vector3(side*.611,1.28,tail-.06),.036)
			g.box("paint",Vector3(side*.973,1.29,tail-.06),Vector3(.035,.165,.29))
		g.box("carbon",Vector3(0,1.31,tail-.05),Vector3(1.96,.052,.251),Color.WHITE,Basis(Vector3.RIGHT,-.13))
		g.box("carbon",Vector3(0,belt+.074,-1.46),Vector3(.51,.082,.29),Color.WHITE,Basis(Vector3.RIGHT,-.1))
	elif not coupe:
		g.box("carbon",Vector3(0,height+.025,rear_post+.1),Vector3(1.44,.059,.268))
		g.box("red",Vector3(0,height+.018,rear_post+.235),Vector3(.54,.024,.012))
	# Roll the front and rear fascias around the corners. Apply the same
	# curvature to lamps and trim so the seams follow the paint.
	var mesh:=ArrayMesh.new()
	for key in g.batches:
		var st:SurfaceTool=g.batches[key]
		var arrays:=st.commit_to_arrays()
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			var p:=vertices[i]
			var end:=signf(p.z)
			var edge:=nose if end<0 else tail
			var weight:=smoothstep(edge-.42,edge,absf(p.z))
			if weight<=0.:continue
			var bend:=(.123 if end<0 else .092)*weight
			p.z-=end*(bend*p.x*p.x+.077*weight*absf(p.y-.46))
			p.x*=1.-.064*weight*pow(absf(p.y-.47)*2.4,2.)
			var n:=normals[i]
			n.x+=2.*end*bend*p.x*n.z
			n.y+=.077*end*weight*signf(p.y-.46)*n.z
			normals[i]=n.normalized()
			vertices[i]=p
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,g.mats[key])
	g.batches.clear()
	body_mesh=MeshInstance3D.new()
	body_mesh.mesh=mesh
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
	spin=fmod(spin-speed*dt/wheel_y,TAU)
	for i in wheels.size():
		wheels[i].basis=Basis(Vector3.UP,steer if i<2 else 0.0)*Basis(Vector3.RIGHT,spin)*Basis(Vector3.UP,PI if i%2==0 else 0.)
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

func sub_rows(rows:Array,sub:int)->Array:
	var out:Array=[]
	var n:=rows.size()
	for i in n-1:
		var r0:Array=rows[maxi(i-1,0)]
		var r1:Array=rows[i]
		var r2:Array=rows[i+1]
		var r3:Array=rows[mini(i+2,n-1)]
		var cols:Array=r1
		for s in sub:
			var t:=float(s)/sub
			var row:Array=[]
			for c in cols.size():
				row.append(r1[c].cubic_interpolate(r2[c],r0[c],r3[c],t))
			out.append(row)
	out.append(rows[n-1])
	return out

func skin(rows:Array,keys:Array,greenhouse:bool=false)->void:
	for sign_x in [-1.0,1.0]:
		var mirror:=Vector3(sign_x,1,1)
		for i in rows.size()-1:
			for j in keys.size():
				var k:String=keys[j]
				if not greenhouse and j==keys.size()-1 and not g.simplified:
					var z:float=rows[i][0].z
					if z>-.97 and z<1.21:continue
				if greenhouse:
					if j==1 and i>=22:k="paint"
					if i<=8 or i>=23:
						# Windscreen (front rows) and rear window (back rows): glass across the width with painted pillars.
						if j==0 or j==2 or (j==1 and i>=23):k="paint"
						else:k="glass"
					elif j==4:
						k="paint"
				var st:=g.batch(k)
				for v in ([[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]] if sign_x<0 else [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]):
					var a:int=i+v[0]
					var b:int=j+v[1]
					var along:Vector3=rows[mini(a+1,rows.size()-1)][b]-rows[maxi(a-1,0)][b]
					var across:Vector3=rows[a][mini(b+1,keys.size())]-rows[a][maxi(b-1,0)]
					var normal:=across.cross(along)
					if normal.length()<.0001:normal=Vector3.UP
					normal=normal.normalized()*mirror
					# Point every vertex normal outward (up on the deck, sideways on the flanks).
					var outward:=Vector3(sign_x*(.6 if j<3 else .2),(.3 if j<3 else 1.0),0.0)
					if normal.dot(outward)<0.0:normal=-normal
					g.point(st,rows[a][b]*mirror,normal,Vector2.ZERO,Color.WHITE)
