extends Node3D
# The atlas is independent of the race spline. Tiles share materials, never collision state.
const Geo=preload("res://core/geometry.gd")
const CELL:=120.
const EDGE:=3600.
const UP:=Vector3.UP
const NAMES:=["Pinecrest","Bellavista","Ironbridge","Solana","Aurelia","Red Mesa","Laguna","Port Azure","Kingswell"]
const PLACES:=["Forest lodge","Observatory","Freight terminal","Palm court","Central exchange","Copper works","Garden pavilion","Marina market","Grand hotel"]
const FUELS:=["Evergreen","Summit","Forge","Suncrest","Meridian","Copperline","Lagoon","Harbour","Crown"]
const TONES:=["8c7257","b5b8b4","784737","cb9366","75929a","a86e50","92a985","449097","bda078"]
const TASKS:=["Park in the gold bay","Drift in the marked yard","Checkpoint sprint","Intercity delivery"]
const PAY:=[90,170,260,400]
var g:=Geo.new()
var chunks:Dictionary={}
var obstacles:Dictionary={}
var palm:Mesh
var tree:Mesh
var station:Mesh
var station_pose:Transform3D
var marker:MeshInstance3D
var last:=Vector2i(999,999)
var destination:=4
var task:=-1
var goal:=Vector2(60,60)
var clock:=0.
var progress:=0.
var stage:=0
var route:Array[Vector2]=[]
var damage:=0
var parked:=0.
var low:=false
var asphalt:ShaderMaterial

static func centre(i:int)->Vector2:
	return Vector2(i%3-1,floori(i/3.)-1)*2400.
static func nearest(q:Vector2)->int:
	return clampi(roundi(q.x/2400.),-1,1)+3*clampi(roundi(q.y/2400.),-1,1)+4
static func tile(q:Vector2)->Vector2i:
	return Vector2i(floori(q.x/CELL),floori(q.y/CELL))
static func flat(q:Vector3)->Vector2:return Vector2(q.x,q.z)
static func point(q:Vector2,h:float=0.)->Vector3:return Vector3(q.x,h,q.y)

func setup(road:Node3D)->void:
	g.mats=road.g.mats.duplicate()
	var flora:=preload("res://world/scenery.gd").new()
	flora.g=g
	flora.road=self
	flora.random.seed=616
	palm=flora.make_palm()
	tree=flora.make_tree(2)
	var depot:=road.get_node("Bay Fuel") as MeshInstance3D
	station=depot.mesh
	station_pose=Transform3D(Basis(Vector3.UP,road.orient(62.).get_euler().y),road.pos(62.,-17.3,.035))
	asphalt=ShaderMaterial.new()
	asphalt.shader=preload("res://world/avenue.gdshader")
	asphalt.set_shader_parameter("pavement",load("res://assets/tex/asphalt_02_diff_1k.jpg"))
	asphalt.set_shader_parameter("field",load("res://assets/tex/leafy_grass_diff_1k.jpg"))
	g.mats["avenue"]=asphalt
	g.mat("stripe","e6dfcb",.77)
	g.mat("gold","f4ab45",.5,0,.52)
	for j in 56:
		var a:=Vector3.RIGHT.rotated(UP,j*TAU/56.)
		var b:=Vector3.RIGHT.rotated(UP,(j+1)*TAU/56.)
		g.quad("gold",a,b,b*.91,a*.91)
	marker=g.finish(self,"Destination")
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func stream(q:Vector2)->void:
	var key:=tile(q)
	if last==key:return
	last=key
	var radius:=2
	for c:Vector2i in chunks.keys():
		if abs(c.x-key.x)>radius or abs(c.y-key.y)>radius:
			chunks[c].queue_free()
			chunks.erase(c)
			obstacles.erase(c)
	for x in range(-radius,radius+1):
		for z in range(-radius,radius+1):
			var c:=key+Vector2i(x,z)
			if not chunks.has(c):build(c)

func block(c:Vector2i,q:Vector2,s:Vector2)->void:
	obstacles[c].append(Rect2(q-s,s*2.))

func signboard(parent:Node,p:Vector3,title:String,side:float=0.)->void:
	var label:=Label3D.new()
	label.text=title.to_upper()
	label.position=p
	label.rotation.y=side
	label.font_size=60
	label.pixel_size=.011
	label.outline_size=3
	label.modulate=Color("fff1cc")
	label.visibility_range_end=94.
	parent.add_child(label)

func line(p:Vector3,w:float,d:float,tint:Color=Color.WHITE)->void:
	var a:=Vector3.RIGHT*w*.5
	var b:=Vector3.BACK*d*.5
	g.quad("stripe",p-a-b,p-a+b,p+a+b,p+a-b,tint)

func court(c:Vector2i,p:Vector3,parent:Node3D,n:int)->void:
	for j in 15:
		for s in [-1.,1.]:
			line(p+Vector3((j-7)*3.6,.014,s*41.),.124,6.3)
	for s in [-1.,1.]:
		line(p+Vector3(0,.014,s*44.1),50.5,.13)
		for j in 14:
			g.box("kerb",p+Vector3((j-6.5)*3.6,.073,s*44.7),Vector3(1.75,.15,.28))
	for j in 72:
		var a:=Vector3.RIGHT.rotated(UP,j*TAU/72.)
		var b:=Vector3.RIGHT.rotated(UP,(j+1)*TAU/72.)
		for r in [18.,29.]:
			if j%3!=0:g.quad("stripe",p+a*r+UP*.018,p+b*r+UP*.018,p+b*(r+.19)+UP*.018,p+a*(r+.19)+UP*.018,Color("d3a569"))
	# Distinct central landmark with a ribbed crown.
	var base:=p+Vector3(39,0,-22)
	var height:float=[12.,37.,22.,15.,54.,27.,11.,20.,43.][n]
	tower(base,Vector2(7.,11.),height,n,2+n%3)
	block(c,flat(base),Vector2(7.,11.))
	signboard(parent,base+Vector3(-7.18,4.,0),PLACES[n],-PI*.5)
	var depot:=MeshInstance3D.new()
	depot.mesh=station
	depot.transform=Transform3D(Basis.IDENTITY,p+Vector3(-37,.013,0))*station_pose.affine_inverse()
	depot.layers|=4
	depot.visibility_range_end=122.
	parent.add_child(depot)
	signboard(parent,p+Vector3(-33.17,4.57,0),FUELS[n]+" Fuel",PI*.5)
	block(c,flat(p)+Vector2(-40.,0.),Vector2(6.,8.))
	for side in [-1.,1.]:
		block(c,flat(p)+Vector2(0,side*44.7),Vector2(25.,.16))

func tower(p:Vector3,s:Vector2,height:float,n:int,style:int)->void:
	var tone:=Color(TONES[n]).lerp(Color("e7dbc1"),.12*style)
	var steps:=4 if style>1 else 2
	var radius:=minf(s.x,s.y)*(.12+.18*style)
	var rim:Array[Vector3]=[]
	for i in 4:
		var a:=i*PI*.5
		var pos:=Vector3(signf(cos(a+.7))*(s.x-radius),0.,signf(sin(a+.7))*(s.y-radius))
		for j in steps+1:
			var t:=a+PI*.5*j/steps
			rim.append(pos+Vector3(cos(t),0,sin(t))*radius)
	var floors:=maxi(1,roundi(height/3.36))
	var h:=UP*height
	var station_u:=0.
	for i in rim.size():
		var u:=rim[i]
		var v:=rim[(i+1)%rim.size()]
		var end:=station_u+u.distance_to(v)/2.7
		g.quad_uv("loggia",p+v,p+u,p+u+h,p+v+h,Vector2(end,0),Vector2(station_u,0),Vector2(station_u,floors),Vector2(end,floors),tone)
		g.tri("stripe",p+h,p+h+v,p+h+u,tone.darkened(.27))
		for y in [0.,height-.38,3.12]:
			var a:Vector3=p+u*1.013+UP*y
			var b:Vector3=p+v*1.013+UP*y
			g.quad("stripe",b,a,a+UP*.39,b+UP*.39,tone.darkened(.34 if y<4 else .07))
		if i%(steps+1)==0:
			g.box("stripe",p+u+h*.5,Vector3(.43,height,.43),tone)
		station_u=end
	g.box("stripe",p+h+UP*.73,Vector3(s.x,.73*2,s.y*.77),tone.darkened(.4))
	if style>=3:
		g.rod("stripe",p+h,p+h+UP*4.,s.x*.39,s.x*.28,tone,16)
		g.rod("stripe",p+h,p+h+UP*10.,.19,.05,Color("4b5656"),8)

func build(c:Vector2i)->void:
	var node:=Node3D.new()
	add_child(node)
	chunks[c]=node
	obstacles[c]=[]
	var q:=Vector2(c)*CELL+Vector2(60,60)
	var p:=point(q)
	var n:=nearest(q)
	var rel:=q-centre(n)
	var city:=maxf(absf(rel.x),absf(rel.y))<480.
	var lot:=rel==Vector2(60,60)
	var rng:=RandomNumberGenerator.new()
	rng.seed=9881+c.x*2113+c.y
	var a:=Vector3.RIGHT*60
	var b:=Vector3.BACK*60
	g.quad("avenue",p-a-b,p-a+b,p+a+b,p+a-b,Color(float(city),float(lot),0))
	if lot: court(c,p,node,n)
	elif city:
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				var pos:=p+Vector3(x*25.,0.,z*25.)
				var s:=Vector2(rng.randf_range(12.,19.),rng.randf_range(12.,19.))
				var high:float=[15.,34.,20.,22.,71.,17.,18.,39.,48.][n]
				var h:=rng.randf_range(8.,high)
				tower(pos,s,h,n,rng.randi_range(0,4))
				block(c,flat(pos),s)
				if z>0 and x<0:signboard(node,pos+Vector3(0,2.1,s.y+.21),["Timber & Co","Alto","Forge Works","Citrus","Arcade","Foundry","The Orangery","Pier Nine","The Regent"][n])
		for j in 10:line(p+Vector3((j-4.5)*3.6,.016,1),.108,5.7)
	else:
		for j in 4:
			var base:=p+Vector3(rng.randf_range(-34,34),0,rng.randf_range(-34,34))
			var size:=rng.randf_range(4.,13.)
			g.ball("gravel",base-UP*2.,size,Color("968572"),10,6,Vector3(1.,rng.randf_range(.53,1.48),1.))
			block(c,flat(base),Vector2.ONE*size*.86)
	var mesh:MeshInstance3D=g.finish(node,"District")
	mesh.layers|=4
	var grove:=MultiMesh.new()
	grove.transform_format=MultiMesh.TRANSFORM_3D
	grove.mesh=palm if n in [3,4,6,7] else tree
	grove.instance_count=4 if lot else (8 if city else 16)
	for j in grove.instance_count:
		var loc:=Vector2(rng.randf_range(-44,44),rng.randf_range(-44,44))
		if city:loc=Vector2((-47 if j%2 else 47),(-35. if j%4<2 else 35.)+(j/4)*8.)
		var tr:=q+loc
		var size:=rng.randf_range(.73,1.27)
		grove.set_instance_transform(j,Transform3D(Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*size),point(tr,-.11)))
		block(c,tr,Vector2.ONE*.18)
	var trees:=MultiMeshInstance3D.new()
	trees.multimesh=grove
	trees.layers|=4
	trees.visibility_range_end=108. if low else 176.
	node.add_child(trees)

func grass(q:Vector2)->bool:
	var rel:Vector2=(q-centre(nearest(q))).abs()
	var road:Vector2=(q-q.snapped(Vector2.ONE*600.)).abs()
	return maxf(rel.x,rel.y)>480. and minf(road.x,road.y)>10.

func drive(m:RefCounted,p:Vector3)->Vector3:
	var pos:=flat(p)
	stream(pos)
	var axis:=Vector2(sin(m.heading),cos(m.heading))
	# Three discs follow the chassis, including the front and rear overhang.
	for t in [0.,1.42,-1.42]:
		var at:Vector2=pos+axis*t
		var bound:=at.clamp(Vector2.ONE*(-EDGE+1.),Vector2.ONE*(EDGE-1.))
		if at!=bound:
			var normal:Vector2=(bound-at).normalized()
			m.crash(point(normal),absf(flat(m.velocity).dot(normal)))
			pos+=bound-at
			at=bound
		for box:Rect2 in obstacles[tile(at)]:
			var diff:=at-at.clamp(box.position,box.end)
			if diff.length_squared()>=1. or diff.is_zero_approx():continue
			var n:=diff.normalized()
			pos+=n-diff
			m.crash(point(n),absf(flat(m.velocity).dot(n)))
	return point(pos,.004)

func spawn(m:RefCounted,i:int)->void:
	m.place(0)
	var pos:=centre(i)+Vector2(3.5,91.)
	m.heading=0.
	m.car.transform=Transform3D(Basis.IDENTITY,point(pos,.004))
	m.car.reset_physics_interpolation()
	stream(pos)

func choose(i:int,job:int,hits:int)->void:
	destination=i
	task=job
	stage=0
	progress=0.
	clock=0.
	parked=0.
	damage=hits
	var q:=centre(i)
	route.clear()
	match job:
		0:route.append(q+Vector2(61.8,101))
		1:route.append(q+Vector2(60,60))
		2:
			for delta in [Vector2(0,-120),Vector2(360,-120),Vector2(360,240),Vector2(0,240),Vector2(0,0)]:route.append(q+delta)
		3:
			route.append(q+Vector2(32,60))
			destination=(i+1 if i%3!=2 else i-1)
			route.append(centre(destination)+Vector2(61.8,101))
		_:route.append(q+Vector2(60,60))
	aim()

func aim()->void:
	goal=route[stage]
	marker.position=point(goal,.041)
	var r:=1.55 if parking() else (27. if task==1 else 7.)
	marker.scale=Vector3(r,1,r*1.8 if parking() else r)
	marker.visible=true

func parking()->bool:return task==0 or (task==3 and stage==1)

func summary(q:Vector2)->String:
	var d:=q.distance_to(goal)
	var dist:="%.1f km"%(d/1000.) if d>999 else "%d m"%roundi(d)
	if not marker.visible:return "Select a city or a job on the map"
	if parking() and d<16.:return "Centre the car in the bay and stop for 2 s"
	if task==1 and d<30.:return "Slide above 30 km/h    %.1f / 8 s"%progress
	if task==2:return "Gate %d/5    %s    %s"%[stage+1,dist,"%.1f s"%clock if stage>0 else "Start"]
	if task==3 and stage==0:return "Pick up the parcel    "+dist
	return NAMES[destination]+"    "+dist

func update_job(game:Node,dt:float)->void:
	if not marker.visible:return
	var m:RefCounted=game.motor
	var delta:=flat(m.car.position)-goal
	var dist:=delta.length()
	if task==2 and stage>0 or task==3 and stage>0:
		clock-=dt
		if clock<=0. or (task==3 and m.hits-damage>=3):
			game.notify("Time expired" if clock<=0. else "Parcel damaged")
			task=-1
			marker.visible=false
			return
	if parking():
		var square:=absf(delta.x)<.82 and absf(delta.y)<1.25 and absf(sin(m.heading))<.32
		parked=parked+dt if square and m.velocity.length()<.4 else 0.
		if parked<2.:return
	elif task==1:
		if dist<27. and m.drift and absf(m.speed)>8.33:progress+=dt
		if progress<8.:return
	elif dist>7.:return
	if stage+1<route.size():
		stage+=1
		if task==2:clock+=26. if stage==1 else 18.
		else:
			clock=155.
			damage=m.hits
		aim()
		game.sfx.play("chime",-4.)
		return
	if task>=0:
		game.profile.data.coins+=PAY[task]
		if not game.review:game.profile.save()
		game.notify("Job complete   +%d coins"%PAY[task],4.)
		game.sfx.play("chime",-3.)
	else:game.notify(PLACES[destination])
	marker.visible=false
	task=-1
