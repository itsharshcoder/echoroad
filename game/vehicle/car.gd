extends Node3D
const Geo=preload("res://core/geometry.gd")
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

func repaint(tone:String)->void:
	paint.albedo_color=Color(tone)
	coatings[0].set_shader_parameter("lacquer",Color(tone))

func coat(node:MeshInstance3D)->void:
	for key in ["paint","glass"]:
		var mat:=ShaderMaterial.new()
		mat.shader=load("res://vehicle/finish.gdshader")
		mat.set_shader_parameter("lacquer",g.mats[key].albedo_color)
		mat.set_shader_parameter("scenery",load("res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr"))
		mat.set_shader_parameter("tinted",key=="glass")
		for i in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(i)==g.mats[key]:node.set_surface_override_material(i,mat)
		coatings.append(mat)
	shadow=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(3.24,6.56)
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
	g.mat("batch","ffffff",.48,.15)
	axle=float(spec.wheelbase)*.5
	track=.914 if body=="sport" else .82
	shell=Node3D.new()
	add_child(shell)
	paint=g.mat("paint",tone,.18,.64)
	paint.clearcoat_enabled=true
	paint.clearcoat=.9
	paint.clearcoat_roughness=.12
	g.mat("glass","0c1823",.095,.72)
	g.mat("carbon","101419",.43,.28)
	g.mat("rubber","111215",.84)
	g.mat("black","040509",.64)
	g.mat("steel","767b80",.26,.81)
	g.mat("silver","f4f2e5",.28,.38)
	g.mat("lamp","c7f5ff",.16,.2,2.2)
	brake=g.mat("red","f6000c",.18,.12,1.45)
	g.mat("grid","292c33",.48,.59)
	var h:=1.0 if body=="sport" else 1.16
	var w:=1.0 if body=="sport" else .91
	# Transverse stations define the rocker, shoulder, deck, glasshouse and rear haunches.
	var stations:Array=[
	[-2.29,.73,.38,.41,.43],[-2.18,.89,.48,.52,.52],[-1.95,.983,.61,.66,.61],
	[-1.65,1.02,.73,.76,.68],[-1.32,1.03,.79,.82,.72],[-1.06,1.0,.74,.79,.76],
	[-.82,.975,.69,.75,.8],[-.55,.969,.65,.74,.79],[.2,.96,.62,.79,.79],
	[.69,1.02,.73,.865,.82],[1.07,1.07,.8,.915,.845],[1.4,1.08,.805,.94,.851],
	[1.76,1.066,.795,.926,.87],[2.08,1.0,.77,.891,.872],[2.22,.897,.724,.845,.841]]
	var rings:Array=[]
	for row in stations:
		var z:float=row[0]
		var r:float=row[1]*w
		var y:float=row[2]*h
		var top:float=row[3]*h
		var mid:float=row[4]*h
		var gap:=absf(absf(z)-axle)
		var arch:=.17 if gap>.48 else .37+sqrt(maxf(0,.46*.46-gap*gap))
		rings.append([Vector3(r*.84,.156,z),Vector3(.975*r,arch,z),Vector3(r,maxf(y,.95*arch),z),Vector3(.985*r,maxf(top-.048,arch),z),Vector3(.9*r,top,z),Vector3(.75*r,top-.018,z),Vector3(.61*r,mid,z),Vector3(0,mid+.029,z)])
	skin(rings,["carbon","paint","paint","paint","paint","paint","paint"])
	var roof:Array=[]
	var cap:=1.254 if body=="sport" else (1.50 if body=="rally" else 1.56)
	var cabin:Array=[[-.96,.755,.796*h],[-.82,.746,.866*h],[-.18,.653,cap-.069],[.056,.64,cap],[.56,.65,cap+.004],[.78,.671,cap-.034],[1.23,.73,.99],[1.53,.78,.87]]
	if body!="sport":
		cabin=[[-1.12,.74,.86],[-.95,.73,1.06],[-.32,.685,cap-.048],[.04,.683,cap],[.91,.69,cap],[1.32,.72,cap-.054],[1.68,.77,1.12],[1.81,.8,.98]]
	for row in cabin:
		var z:float=row[0]
		var x:float=row[1]*w
		var y:float=row[2]
		roof.append([Vector3(.838*w,.72*h,z),Vector3(.815*w,.79*h,z),Vector3(x+.045,maxf(.815*h,y-.07),z),Vector3(x,y-.03,z),Vector3(x-.066,y,z),Vector3(0,y+.032,z)])
	skin(roof,["paint","glass","carbon","paint","glass"],true)
	for side in [-1.0,1.0]:
		var s:float=side*w
		g.rod("carbon",Vector3(s*.85,.785*h,-.56),Vector3(s*1.04,.961*h,-.48),.026)
		g.box("paint",Vector3(s*1.065,.964*h,-.5),Vector3(.207,.089,.138))
		g.box("glass",Vector3(s*1.065,.962*h,-.427),Vector3(.177,.063,.015))
		g.quad("black",Vector3(s*.97,.27,.28),Vector3(s*1.017,.364,.73),Vector3(s*1.041,.746,.85),Vector3(s*.983,.58,.45))
		g.rod("carbon",Vector3(s*.92,.167,-.92),Vector3(s*.972,.16,.864),.058)
		g.rod("paint",Vector3(s*.88,.205,-.94),Vector3(s*.984,.203,.8),.018)
		g.rod("black",Vector3(s*.814,.8*h,.566),Vector3(s*.65,cap-.028,.43),.039)
		g.box("carbon",Vector3(s*.97,.63*h,.1),Vector3(.025,.028,.173))
		for i in (9 if detail else 0):
			var a:=PI*i/9
			var b:=PI*(i+1)/9
			for sign_z in [-1,1]:
				var x:float=s*(1.032 if sign_z<0 else 1.064)
				g.rod("carbon",Vector3(x,.365+.399*sin(a),axle*sign_z+.41*cos(a)),Vector3(x,.365+.399*sin(b),axle*sign_z+.41*cos(b)),.021,-1,Color.WHITE,4)
		# Recessed rear fascia with blade-shaped running lights.
		g.quad("black",Vector3(0,.36*h,2.21),Vector3(s*.89,.31*h,2.165),Vector3(s*.948,.79*h,2.204),Vector3(0,.836*h,2.236))
		g.quad("paint",Vector3(0,.76*h,2.235),Vector3(s*.94,.748*h,2.213),Vector3(s*.93,.852*h,2.224),Vector3(0,.87*h,2.22))
		g.quad("paint",Vector3(s*.75,.357,2.204),Vector3(s*.967,.246,2.097),Vector3(s*.96,.75*h,2.212),Vector3(s*.83,.52*h,2.23))
		g.quad("paint",Vector3(0,.44*h,2.244),Vector3(s*.834,.468*h,2.229),Vector3(s*.931,.57*h,2.213),Vector3(0,.504*h,2.24))
		g.rod("red",Vector3(s*.07,.657*h,2.247),Vector3(s*.82,.706*h,2.242),.015,.035)
		g.rod("red",Vector3(s*.82,.706*h,2.242),Vector3(s*.63,.581*h,2.24),.035,.011)
		g.rod("red",Vector3(s*.63,.581*h,2.24),Vector3(s*.31,.59*h,2.24),.011,.007)
		g.rod("red",Vector3(s*.82,.705*h,2.229),Vector3(s*1.014,.762*h,2.016),.031,.017)
		g.rod("carbon",Vector3(0,.858*h,2.21),Vector3(s*.96,.878*h,2.194),.035)
		g.rod("steel",Vector3(s*.655,.296,2.076),Vector3(s*.655,.296,2.259),.103,.092,Color.WHITE,14)
		g.rod("black",Vector3(s*.655,.296,2.26),Vector3(s*.655,.296,2.268),.076,.074,Color.WHITE,14)
		g.rod("lamp",Vector3(.43*s,.478,-2.213),Vector3(.916*s,.631,-1.96),.024,.053)
		g.rod("lamp",Vector3(.43*s,.444,-2.22),Vector3(.788*s,.476,-2.18),.015)
		if detail:
			for i in 11:
				g.box("grid",Vector3(s*(.23+i*.052),.56*h,2.225),Vector3(.008,.086,.011))
			for i in 5:
				g.box("carbon",Vector3(s*(.17+i*.073),.886*h+i*.002,1.83),Vector3(.048,.02,.362))
			for i in 4:g.box("grid",Vector3(i*s*.14,.173,2.13),Vector3(.026,.104,.255))
		if body=="rally":
			g.box("carbon",Vector3(.547*s,1.109,2.01),Vector3(.056,.42,.116))
	g.box("carbon",Vector3(0,.294,2.089),Vector3(1.80*w,.244,.241))
	g.box("black",Vector3(0,.307,2.219),Vector3(.55,.164,.02))
	g.box("grid",Vector3(0,.306,2.232),Vector3(.424,.096,.008))
	for i in 7:
		g.box("steel",Vector3((i-3)*.049,.306,2.238),Vector3(.024,.059,.005))
	for sign_x in [-1.0,1.0]:
		var s:float=sign_x*w
		g.quad("carbon",Vector3(0,.14,2.38),Vector3(.61*s,.18,2.27),Vector3(.83*s,.19,2.16),Vector3(0,.08,1.74))
		g.quad("carbon",Vector3(.01*s,.15,2.374),Vector3(.605*s,.155,2.31),Vector3(.51*s,.29,2.232),Vector3(0,.23,2.233))
		g.quad("paint",Vector3(.77*s,.26,2.238),Vector3(.98*s,.236,2.045),Vector3(.94*s,.667,2.217),Vector3(.812*s,.441,2.28))
		g.rod("carbon",Vector3(.80*s,.207,2.286),Vector3(1.003*s,.182,1.98),.042,.056)
		g.quad("carbon",Vector3(.5*s,.17,2.24),Vector3(.948*s,.182,2.122),Vector3(.87*s,.395,2.233),Vector3(.517*s,.439,2.243))
		g.rod("paint",Vector3(0,.815*h,2.26),Vector3(.8*s,.824*h,2.221),.055,.066)
		g.rod("carbon",Vector3(.04*s,.552*h,2.251),Vector3(.61*s,.547*h,2.247),.034,.017)
		for i in 6:
			var x:=.408+float(i)*.041
			g.rod("red",Vector3(x*s,.591*h,2.241),Vector3((x+.047)*s,.635*h,2.251),.007)
		for i in 3:
			g.rod("carbon",Vector3((.24+i*.104)*s,.142,2.27),Vector3((.24+i*.104)*s,.261,2.21),.016)
	g.box("steel",Vector3(0,.674*h,2.256),Vector3(.085,.085,.02),Color.WHITE,Basis(Vector3.BACK,.785))
	g.box("carbon",Vector3(0,.275,-2.191),Vector3(1.71*w,.254,.17))
	g.box("black",Vector3(0,.164,-2.167),Vector3(1.851*w,.071,.3))
	if body=="rally":g.box("carbon",Vector3(0,1.335,2.013),Vector3(2.0,.065,.22))
	var node:=g.finish(shell,"Coachwork")
	if detail:coat(node)
	var disc:MeshInstance3D
	for z in [-axle,axle]:
		for x in [-track,track]:
			if wheels.is_empty():
				for band in [[-.158,.347,"rubber"],[-.114,.379,"rubber"],[.095,.379,"rubber"],[.145,.348,"rubber"],[.154,.288,"grid"],[.158,.272,"steel"],[.163,.253,"black"]]:
					g.rod(band[2],Vector3(band[0]-.048,0,0),Vector3(band[0],0,0),band[1],-1,Color.WHITE,detail_count(detail))
				g.rod("rubber",Vector3(-.123,0,0),Vector3(.105,0,0),.38,-1,Color.WHITE,detail_count(detail))
				for i in (10 if detail else 0):
					var rot:=Basis(Vector3.RIGHT,i*TAU/10)
					g.box("steel",rot*Vector3(.166,.137,0),Vector3(.021,.218,.022),Color.WHITE,rot)
				g.rod("grid",Vector3(.151,0,0),Vector3(.181,0,0),.06)
				disc=g.finish(self,"Wheel")
			else:
				disc=MeshInstance3D.new()
				disc.mesh=wheels[0].mesh
				add_child(disc)
			disc.position=Vector3(x,.379,z)
			wheels.append(disc)
	if detail:
		light=SpotLight3D.new()
		light.position=Vector3(0,.78,-2.31)
		light.rotation.x=-.088
		light.spot_range=62
		light.spot_angle=35
		light.light_energy=7
		light.visible=false
		add_child(light)

func detail_count(detail:bool)->int:
	return 24 if detail else 12

func animate(speed:float,steer:float,stopping:bool,dt:float)->void:
	spin=fmod(spin-speed*dt/.38,TAU)
	for i in 4:
		wheels[i].basis=Basis(Vector3.UP,(steer if i<2 else 0.0)+(PI if i%2==0 else 0.0))*Basis(Vector3.RIGHT,spin if i%2 else -spin)
	brake.emission_energy_multiplier=4.0 if stopping else 1.15

func skin(rows:Array,keys:Array,cabin:bool=false)->void:
	for sign_x in [-1.0,1.0]:
		var mirror:=Vector3(sign_x,1,1)
		for i in rows.size()-1:
			for j in keys.size():
				var k:String=keys[j]
				if cabin and j==4 and (i==2 or i==4):k="paint"
				var st:=g.batch(k)
				for v in ([[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]] if sign_x<0 else [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]):
					var a:int=i+v[0]
					var b:int=j+v[1]
					var along:Vector3=rows[mini(a+1,rows.size()-1)][b]-rows[maxi(a-1,0)][b]
					var across:Vector3=rows[a][mini(b+1,keys.size())]-rows[a][maxi(b-1,0)]
					var normal:=across.cross(along).normalized()
					g.point(st,rows[a][b]*mirror,normal*mirror,Vector2.ZERO,Color.WHITE)
