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
var light:SpotLight3D
var spin:float=0
var coatings:Array[ShaderMaterial]=[]
var shadow:MeshInstance3D
var blur_mat:ShaderMaterial
var head_mat:StandardMaterial3D
var rim_mat:StandardMaterial3D
var wheel_y:=0.38
var body_mesh:MeshInstance3D
var full_mesh:Mesh
var mobile_mesh:Mesh
var simple_wheel:Mesh
var main_wheel:Mesh

func repaint(tone:String)->void:
	if paint:paint.albedo_color=Color(tone)
	if coatings.size()>0:coatings[0].set_shader_parameter("lacquer",Color(tone))

func coat(node:MeshInstance3D)->void:
	for key in ["paint","glass"]:
		var mat:=ShaderMaterial.new()
		mat.shader=load("res://vehicle/finish.gdshader")
		mat.set_shader_parameter("lacquer",g.mats[key].albedo_color)
		mat.set_shader_parameter("scenery",load(HDR))
		mat.set_shader_parameter("tinted",key=="glass")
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
	shadow.position.y=.034

func build(spec:Dictionary,tone:String,detail:bool=true) -> void:
	body=spec.body
	g.simplified=not detail
	wheels.clear()
	coatings.clear()
	axle=float(spec.wheelbase)*.5
	track=.90 if body=="sport" else .84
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
	g.mat("silver","f7f5ef",.22,.7)
	g.mat("alloy","72767c",.25,.68)
	g.mat("lamp","d6f4ff",.14,.25,2.8)
	# Shells are thin single-layer skins: render both faces so no panel can drop out.
	for m in g.mats.values():
		if m is StandardMaterial3D:m.cull_mode=BaseMaterial3D.CULL_DISABLED
	head_mat=g.mats.lamp
	g.mat("red","dd0208",.22,.1,1.5)
	brake=g.mats.red
	g.mat("grid","22252c",.5,.5)
	g.mat("disc","6d727a",.36,.8)
	g.mat("caliper","ffc233",.35,.4,0.4)
	g.mat("leather","2a1c18",.72,.05)
	g.mat("screen","0e2733",.1,.5,0.5)
	if detail:
		blur_mat=ShaderMaterial.new()
		blur_mat.shader=load("res://vehicle/wheel_blur.gdshader")
		g.mats["blur"]=blur_mat
	else:
		blur_mat=null

	if detail and body=="sport":
		full_mesh=import_body(preload("res://assets/suri.glb"))
		body_mesh=MeshInstance3D.new()
		body_mesh.name="Suri"
		body_mesh.mesh=full_mesh
		shell.add_child(body_mesh)
		sport_trim()
	else:
		build_panels(detail)
	finish_car(detail)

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

func set_detail(q:int)->void:
	if main_wheel:
		if q==0 and not simple_wheel:
			g.simplified=true
			simple_wheel=build_wheels(true,true)
			g.simplified=false
		for node in wheels:node.mesh=simple_wheel if q==0 else main_wheel
	if not full_mesh:return
	if q==0 and not mobile_mesh:mobile_mesh=import_body(preload("res://assets/suri_mobile.glb"))
	body_mesh.mesh=mobile_mesh if q==0 else full_mesh
	for i in body_mesh.mesh.get_surface_count():
		var source:=body_mesh.mesh.surface_get_material(i)
		if source==paint:body_mesh.set_surface_override_material(i,coatings[0])
		elif source==g.mats.glass:body_mesh.set_surface_override_material(i,coatings[1])
		else:body_mesh.set_surface_override_material(i,null)

func sport_trim()->void:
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
			g.box("carbon",Vector3(s*(.1+i*.12),.165,1.874),Vector3(.024,.105,.25))
		g.box("red",Vector3(.745*s,.364,1.892),Vector3(.18,.023,.022))
	g.box("steel",Vector3(0,.726,1.948),Vector3(.063,.063,.018),Color.WHITE,Basis(Vector3.BACK,.785))
	g.box("black",Vector3(0,.333,1.972),Vector3(.478,.133,.032))
	var plate:=Label3D.new()
	plate.text="E R   •   0 9"
	plate.position=Vector3(0,.327,1.991)
	plate.font_size=50
	plate.pixel_size=.00152
	plate.outline_size=0
	plate.modulate=Color("f2e9cf")
	shell.add_child(plate)
	g.finish(shell,"Suri trim")

func build_panels(detail:bool)->void:
	var h:=1.0 if body=="sport" else (1.12 if body=="rally" else 1.16)
	var w:=1.0 if body=="sport" else (0.985 if body=="rally" else .93)
	# Transverse control stations: rocker, shoulder, deck and rear haunches.
	var stations:Array=[
		[-2.31,.64*w,.345*h,.43*h,.44*h],[-2.24,.81*w,.405*h,.53*h,.5*h],[-2.02,.93*w,.52*h,.64*h,.58*h],
		[-1.72,.985*w,.64*h,.73*h,.66*h],[-1.38,1.0*w,.72*h,.80*h,.73*h],[-1.05,1.0*w,.755*h,.835*h,.775*h],
		[-.72,.985*w,.74*h,.82*h,.815*h],[-.2,.975*w,.71*h,.80*h,.835*h],[.42,.98*w,.72*h,.82*h,.855*h],
		[.95,1.03*w,.78*h,.90*h,.875*h],[1.38,1.075*w,.82*h,.95*h,.9*h],[1.78,1.06*w,.80*h,.93*h,.89*h],
		[2.12,.99*w,.755*h,.88*h,.855*h],[2.28,.88*w,.70*h,.82*h,.80*h],[2.31,.78*w,.66*h,.78*h,.76*h]
	]
	if body!="sport":
		stations=[[-2.2,.66,.44*h,.56*h,.56*h],[-2.12,.82,.5*h,.66*h,.62*h],[-1.9,.93,.62*h,.78*h,.7*h],
			[-1.58,.985,.72*h,.86*h,.76*h],[-1.3,1.0,.78*h,.9*h,.8*h],[-1.02,1.0,.8*h,.92*h,.82*h],
			[-.6,.99,.8*h,.92*h,.84*h],[0.0,.985,.79*h,.92*h,.86*h],[.6,.99,.8*h,.93*h,.88*h],
			[1.15,1.03,.82*h,.96*h,.9*h],[1.55,1.055,.85*h,1.0*h,.92*h],[1.98,1.02,.82*h,.96*h,.9*h],
			[2.18,.93,.76*h,.88*h,.84*h],[2.24,.8,.7*h,.8*h,.78*h]]
	var rows:Array=[]
	for row in stations:
		var z:float=row[0]
		var r:float=row[1]
		var y:float=row[2]
		var top:float=row[3]
		var mid:float=row[4]
		var gap:=absf(absf(z)-axle)
		# Wheel wells: the body side rises into a round arch opening over each wheel
		# while the sill stays low between the wheels.
		var arch_top:float=0.0
		if gap<=.5:arch_top=.3+sqrt(maxf(0,.25-gap*gap))
		var side_low:float=maxf(.2,arch_top)
		var side_y:float=maxf(y,arch_top)
		rows.append([
			Vector3(r*.84,.165,z),Vector3(.985*r,side_low,z),Vector3(r,side_y,z),
			Vector3(.985*r,maxf(top-.05,side_y),z),Vector3(.9*r,top,z),Vector3(.75*r,top-.018,z),
			Vector3(.61*r,mid,z),Vector3(0,mid+.03,z)])
	rows=sub_rows(rows,4)
	skin(rows,["carbon","paint","paint","paint","paint","paint","paint"])
	# Greenhouse: windscreen, roof, side glass and pillars.
	var cap:=1.24 if body=="sport" else (1.48 if body=="rally" else 1.54)
	var cabin:Array
	if body=="sport":
		cabin=[[-.99,.755,.80*h],[-.84,.746,.885*h],[-.2,.653,cap-.05],[.056,.64,cap],[.56,.65,cap+.004],[.78,.671,cap-.03],[1.22,.73,.995*h],[1.52,.78,.875*h]]
	else:
		cabin=[[-1.12,.74,.85*h],[-.95,.73,1.05*h],[-.32,.685,cap-.048],[.04,.683,cap],[.91,.69,cap],[1.32,.72,cap-.054],[1.66,.77,1.1*h],[1.8,.8,.96*h]]
	var roof:Array=[]
	for row in cabin:
		var z:float=row[0]
		var x:float=row[1]*w
		var y:float=row[2]
		roof.append([Vector3(.838*w,.72*h,z),Vector3(.815*w,.79*h,z),Vector3(x+.045,maxf(.815*h,y-.07),z),Vector3(x,y-.03,z),Vector3(x-.066,y,z),Vector3(0,y+.032,z)])
	roof=sub_rows(roof,4)
	skin(roof,["paint","glass","paint","paint","paint"],true)
	# Mirrors, door lines, handles, skirts, intakes.
	for side in [-1.0,1.0]:
		var s:float=side*w
		g.rod("carbon",Vector3(s*.85,.785*h,-.56),Vector3(s*1.05,.96*h,-.48),.026)
		g.box("paint",Vector3(s*1.075,.962*h,-.5),Vector3(.215,.09,.14))
		g.box("glass",Vector3(s*1.075,.96*h,-.427),Vector3(.185,.064,.016))
		g.box("carbon",Vector3(s*.975,.27,.28),Vector3(.03,.09,1.25))
		g.rod("carbon",Vector3(s*.92,.167,-.92),Vector3(s*.975,.16,.864),.058)
		g.rod("paint",Vector3(s*.88,.205,-.94),Vector3(s*.992,.203,.8),.02)
		g.box("carbon",Vector3(s*.985,.62*h,.1),Vector3(.03,.028,.19))
		g.rod("black",Vector3(s*.814,.8*h,.566),Vector3(s*.65,cap-.028,.43),.038)
		# Door shut lines.
		g.rod("black",Vector3(s*.995,.74*h,-.52),Vector3(s*.997,.5*h,-.5),.01)
		g.rod("black",Vector3(s*.99,.5*h,-.5),Vector3(s*.982,.34*h,-.52),.01)
		if detail:
			for i in 9:
				var a:=PI*i/9
				var b:=PI*(i+1)/9
				for sign_z in [-1,1]:
					var x:float=s*(1.03 if sign_z<0 else 1.062)
					g.rod("carbon",Vector3(x,.37+.4*sin(a),axle*sign_z+.42*cos(a)),Vector3(x,.37+.4*sin(b),axle*sign_z+.42*cos(b)),.024,-1,Color.WHITE,4)
		# Headlight blades on the nose face, with a slim daytime strip under each.
		g.box("lamp",Vector3(s*.56,.615*h,-2.305),Vector3(.38,.07,.045),Color.WHITE,Basis(Vector3.UP,s*.32)*Basis(Vector3.RIGHT,-.2))
		g.box("lamp",Vector3(s*.66,.475*h,-2.27),Vector3(.2,.028,.03),Color.WHITE,Basis(Vector3.UP,s*.4))
		g.box("black",Vector3(s*.8,.335*h,-2.12),Vector3(.28,.15,.34),Color.WHITE,Basis(Vector3.UP,s*.18))
		g.box("grid",Vector3(s*.8,.335*h,-2.295),Vector3(.2,.1,.03),Color.WHITE,Basis(Vector3.UP,s*.18))
	# Front fascia: grille, splitter, badge.
	g.box("black",Vector3(0,.3*h,-2.275),Vector3(1.0,.2,.07))
	for i in 7:
		g.box("grid",Vector3((i-3)*.13,.3*h,-2.313),Vector3(.035,.16,.02))
	g.box("carbon",Vector3(0,.11,-2.27),Vector3(1.88,.045,.44))
	g.box("paint",Vector3(0,.095,-2.44),Vector3(1.72,.03,.07))
	g.box("chrome",Vector3(0,.5*h,-2.325),Vector3(.1,.075,.025))
	# Hood vents.
	for side in [-1.0,1.0]:
		g.box("carbon",Vector3(side*.3*w,.775*h,-1.62),Vector3(.26,.014,.46),Color.WHITE,Basis(Vector3.RIGHT,-.1))
	# Rear fascia: blade tail lights, mesh grille, diffuser, quad exhausts.
	for side in [-1.0,1.0]:
		var s:float=side*w
		g.quad("carbon",Vector3(0,.16,2.36),Vector3(.66*s,.2,2.28),Vector3(.86*s,.21,2.16),Vector3(0,.09,1.76))
		g.quad("carbon",Vector3(.01*s,.17,2.355),Vector3(.64*s,.17,2.3),Vector3(.54*s,.3,2.225),Vector3(0,.25,2.23))
		g.rod("red",Vector3(s*.06,.63*h,2.235),Vector3(s*.84,.66*h,2.225),.024,.028)
		g.rod("red",Vector3(s*.84,.66*h,2.225),Vector3(s*.63,.545*h,2.232),.026,.012)
		g.rod("red",Vector3(s*.63,.545*h,2.232),Vector3(s*.32,.55*h,2.236),.012,.008)
		g.rod("red",Vector3(s*.84,.66*h,2.215),Vector3(s*1.005,.73*h,2.02),.026,.014)
		for ex in [.44,.66]:
			g.rod("chrome",Vector3(s*ex,.235,2.16),Vector3(s*ex,.235,2.35),.052,.048,Color.WHITE,12)
			g.rod("black",Vector3(s*ex,.235,2.352),Vector3(s*ex,.235,2.358),.038,.034,Color.WHITE,12)
		if detail:
			for i in 9:
				g.box("grid",Vector3(s*(.25+i*.055),.54*h,2.236),Vector3(.008,.075,.01))
			for i in 4:g.box("grid",Vector3((i-1.5)*s*.14,.18,2.12),Vector3(.026,.1,.24))
			for i in 5:
				g.box("carbon",Vector3((i-2)*.26,.135,2.1),Vector3(.03,.16,.42))
	g.rod("carbon",Vector3(0,.85*h,2.19),Vector3(0,.87*h,1.86),.035,.025)
	g.rod("carbon",Vector3(-.82*w,.865*h,2.17),Vector3(.82*w,.865*h,2.17),.032,.032)
	# Rear wing.
	if body=="sport" or body=="rally":
		var wy:=1.02 if body=="sport" else 1.34
		var wz:=2.02 if body=="sport" else 2.0
		for side in [-1.0,1.0]:
			g.rod("carbon",Vector3(side*.5,wy-.22,wz),Vector3(side*.5,wy+.03,wz-.04),.03,.028)
			g.box("carbon",Vector3(side*(.93 if body=="sport" else .98),wy+.05,wz-.02),Vector3(.04,.2,.5))
		g.box("carbon",Vector3(0,wy+.06,wz-.02),Vector3(1.86 if body=="sport" else 2.0,.055,.42),Color.WHITE,Basis(Vector3.RIGHT,-.12))
	# Interior visible through glass.
	if detail:
		g.box("leather",Vector3(.38,.62,.1),Vector3(.48,.9,.16),Color.WHITE,Basis(Vector3.RIGHT,-.25))
		g.box("leather",Vector3(.38,1.05,.26),Vector3(.3,.24,.14))
		g.box("leather",Vector3(-.38,.62,.1),Vector3(.48,.9,.16),Color.WHITE,Basis(Vector3.RIGHT,-.25))
		g.box("leather",Vector3(-.38,1.05,.26),Vector3(.3,.24,.14))
		g.box("carbon",Vector3(0,.86,-.52),Vector3(1.36,.1,.36))
		g.box("screen",Vector3(-.36,.92,-.6),Vector3(.3,.1,.05))
		g.rod("black",Vector3(-.38,.82,-.34),Vector3(-.38,1.0,-.16),.03,.025)
		g.box("black",Vector3(-.38,1.0,-.16),Vector3(.3,.06,.04))
	g.box("grid",Vector3(0,.52,2.132),Vector3(1.7,.51,.114))
	g.box("carbon",Vector3(0,.268,-2.1),Vector3(1.72,.241,.18))
	body_mesh=g.finish(shell,"Coachwork")

func finish_car(detail:bool)->void:
	if detail:
		coat(body_mesh)
		light=SpotLight3D.new()
		light.position=Vector3(0,.78,-2.33)
		light.rotation.x=-.075
		light.spot_range=64
		light.spot_angle=36
		light.light_energy=7
		light.light_color=Color("eaf4ff")
		light.visible=false
		add_child(light)
	# Wheels (one shared mesh, symmetric, with rim, spokes, disc, caliper, blur disc).
	var wheel_mesh:=build_wheels(detail)
	if detail:main_wheel=wheel_mesh
	for z in [-axle,axle]:
		for x in [-track,track]:
			var disc:=MeshInstance3D.new()
			disc.mesh=wheel_mesh
			add_child(disc)
			disc.position=Vector3(x,wheel_y,z)
			wheels.append(disc)

func build_wheels(detail:bool,compact:bool=false)->Mesh:
	var segs:=(16 if compact else 36) if detail else 10
	var bands:Array=[[-.135,.335,"rubber"],[.135,.335,"rubber"],[-.112,.362,"rubber"],[-.08,.368,"rubber"],[.08,.368,"rubber"],[.112,.362,"rubber"]]
	# Tread and shoulders.
	for i in 5:
		var a0:Array=bands[i]
		var a1:Array=bands[i+1]
		g.rod("rubber",Vector3(a0[0]-.02,0,0),Vector3(a1[0]+.02,0,0),a1[1],a1[1],Color.WHITE,segs)
	g.rod("rubber",Vector3(-.14,0,0),Vector3(-.134,0,0),.37,.325,Color.WHITE,segs)
	g.rod("rubber",Vector3(.134,0,0),Vector3(.14,0,0),.325,.37,Color.WHITE,segs)
	# Sidewalls and rim lips: the tyre opens onto a visible alloy face.
	for sx in [-1.0,1.0]:
		var x:float=sx*.138
		g.rod("sidewall",Vector3(x,0,0),Vector3(x+sx*.006,0,0),.368,.305,Color.WHITE,segs)
		g.rod("chrome",Vector3(x+sx*.006,0,0),Vector3(x+sx*.014,0,0),.308,.298,Color.WHITE,segs)
		g.rod("black",Vector3(x+sx*.014,0,0),Vector3(x+sx*.018,0,0),.298,.292,Color.WHITE,segs)
	# Rim barrel (recessed), brake disc, hub and caliper visible behind the spokes.
	g.rod("steel",Vector3(-.115,0,0),Vector3(.115,0,0),.286,.286,Color(.8,.82,.86),segs)
	g.rod("disc",Vector3(-.07,0,0),Vector3(.07,0,0),.215,.215,Color.WHITE,segs)
	g.rod("steel",Vector3(-.1,0,0),Vector3(.1,0,0),.075,.075,Color.WHITE,10)
	if detail:
		g.box("caliper",Vector3(-.082,.17,.06),Vector3(.04,.15,.1),Color.WHITE,Basis(Vector3.RIGHT,.5))
		g.box("caliper",Vector3(.082,.17,.06),Vector3(.04,.15,.1),Color.WHITE,Basis(Vector3.RIGHT,.5))
	# Five twin spokes fanning out to the rim lip on both faces.
	var spokes:=5 if detail else 0
	for i in spokes:
		for twin in [-1.0,1.0]:
			for sx in [-1.0,1.0]:
				var rot:=Basis(Vector3.RIGHT,i*TAU/spokes+twin*.115)
				var mid:Vector3=rot*Vector3(0,.165,0)+Vector3(sx*.142,0,0)
				g.box("alloy",mid,Vector3(.036,.24,.031),Color.WHITE,rot)
				var lip:Vector3=rot*Vector3(0,.262,0)+Vector3(sx*.146,0,0)
				g.box("alloy",lip,Vector3(.03,.075,.051),Color.WHITE,rot)
	# Hub cap and badge.
	for sx in [-1.0,1.0]:
		g.rod("chrome",Vector3(sx*.15,0,0),Vector3(sx*.17,0,0),.07,.05,Color.WHITE,12)
		g.rod("red",Vector3(sx*.17,0,0),Vector3(sx*.176,0,0),.036,.03,Color.WHITE,10)
	# Spoke motion-blur discs.
	if detail and not compact:
		for sx in [-1.0,1.0]:
			var x:float=sx*.164
			g.quad_uv("blur",Vector3(x,-.28,-.28),Vector3(x,-.28,.28),Vector3(x,.28,.28),Vector3(x,.28,-.28),Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1),Color.WHITE)
	# Commit the wheel batch into a standalone mesh resource.
	var mesh:=ArrayMesh.new()
	for k in g.batches:
		var wst:SurfaceTool=g.batches[k]
		wst.commit(mesh)
	g.batches.clear()
	return mesh

func animate(speed:float,steer:float,stopping:bool,dt:float)->void:
	spin=fmod(spin-speed*dt/wheel_y,TAU)
	for i in wheels.size():
		wheels[i].basis=Basis(Vector3.UP,steer if i<2 else 0.0)*Basis(Vector3.RIGHT,spin)
	if brake:brake.emission_energy_multiplier=4.2 if stopping else 1.15
	if blur_mat:
		var b:=clampf((absf(speed)-3.0)/20.0,0.0,1.0)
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

func skin(rows:Array,keys:Array,cabin:bool=false)->void:
	for sign_x in [-1.0,1.0]:
		var mirror:=Vector3(sign_x,1,1)
		for i in rows.size()-1:
			for j in keys.size():
				var k:String=keys[j]
				if cabin:
					if i<=8 or i>=20:
						# Windscreen (front rows) and rear window (back rows): glass across the width with painted pillars.
						if j==0 or j==2:k="paint"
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
