extends RefCounted
# Coordinates are east and metres north of the district entrance.
const UP:=Vector3.UP
const Profile=preload("res://world/districts.gd")
const SWEEP:=[21.,-27.,13.,-18.,24.,-29.,17.,-22.,27.,-25.,20.,-19.]
const WIDTH:=[4.45,5.8,6.3,4.95,6.8,4.1,4.8,5.3,5.65,4.18,4.38,4.47]
const TRIM:=Color("d9cdb1")
const IRON:=Color("354144")
var mat:=ShaderMaterial.new()

func setup(g:RefCounted)->void:
	mat.shader=preload("res://world/lanes.gdshader")
	mat.set_shader_parameter("asphalt",preload("res://assets/tex/asphalt_02_diff_1k.jpg"))
	mat.set_shader_parameter("paving",preload("res://assets/tex/cobblestone_floor_08_diff_1k.jpg"))
	g.mats["lanes"]=mat

static func origin(world:Node3D,n:int)->Vector2:
	return world.centre(n)+Vector2(600. if n==10 else 0.,0.)

static func bend(n:int,d:float)->float:
	if d<=0. or d>=240.:return 0.
	var t:=fposmod(d,120.)/120.
	var wave:=sin(t*PI)
	var scale:float=SWEEP[n] if d<120. else -SWEEP[n]*(.65+.1*(n%4))
	return scale*wave*wave*(1.+.18*sin(t*TAU)*((n%3)-1))

static func width(n:int,d:float)->float:
	var opening:=absf(fposmod(d+60.,120.)-60.)
	return lerpf(9.,WIDTH[n],smoothstep(4.,24.,opening))

static func branch(n:int,d:float)->float:
	return -signf(bend(n,60. if d<120. else 180.))

static func lane_point(n:int,d:float,offset:float)->Vector2:
	var w:=width(n,d)
	var lane:=minf(absf(offset),w*.47)
	if absf(offset)>4.:lane=lerpf(5.75,w*.47,smoothstep(0.,20.,minf(d,240.-d)))
	return Vector2(bend(n,d)+signf(offset)*lane,-d)

func ground(world:Node3D,hub:Vector2,n:int,side:float,start:float)->void:
	for j in 30:
		var d:=start+j*4.
		var lo:=minf(0.,120.*side)
		var hi:=maxf(0.,120.*side)
		var a:=Vector2(lo,d)
		var b:=Vector2(hi,d)
		var c:=Vector2(hi,d+4.)
		var e:=Vector2(lo,d+4.)
		var st:SurfaceTool=world.g.batch("lanes")
		for uv:Vector2 in [a,c,b,a,e,c]:
			var tint:=Color(.5+bend(n,uv.y)/80.,width(n,uv.y)/10.,1. if branch(n,start+60.)>0. else 0.)
			world.g.point(st,world.surface(hub+Vector2(uv.x,-uv.y)),UP,uv,tint)

func sidewalk(world:Node3D,hub:Vector2,n:int,side:float,start:float)->void:
	var g:RefCounted=world.g
	for j in range(7,53):
		var d:=start+j*2.
		if side==branch(n,d) and absf(d+1.-start-60.)<6.:continue
		var a:Vector3=world.surface(hub+Vector2(bend(n,d)+side*width(n,d),-d))
		var b:Vector3=world.surface(hub+Vector2(bend(n,d+2.)+side*width(n,d+2.),-d-2.))
		if side<0.:
			var temp:=a
			a=b
			b=temp
		var lip:=UP*.135
		var edge:=Vector3.RIGHT*side
		g.quad("kerb",a,a+lip,b+lip,b,TRIM)
		g.quad("kerb",a+lip,a+lip+edge*.24,b+lip+edge*.24,b+lip,TRIM)
		g.quad("cobble",a+lip+edge*.24,a+lip+edge*5.,b+lip+edge*5.,b+lip+edge*.24,Color("ccc1ae"))

func build(world:Node3D,node:Node3D,c:Vector2i,hub:Vector2,n:int,rel:Vector2)->void:
	var side:=signf(rel.x)
	var start:float=-rel.y-60.
	var g:RefCounted=world.g
	var rng:=RandomNumberGenerator.new()
	rng.seed=c.x*743+c.y*239+n*11
	ground(world,hub,n,side,start)
	# Leave the alley at 66 m and the cross street at 60 m driveable.
	for j in 4:
		var d:=start+22.5+j*23.+(6. if j>=2 else 0.)
		for row in 2:
			var x:=side*(89.+rng.randf_range(-1.5,1.5)) if row==0 else side*49.
			var room:=absf(x-bend(n,d))-width(n,d)-13.
			if room<7.:continue
			var size:=Vector2(14. if row==0 else minf(room,9.8),9.84)
			var site:Vector3=world.surface(hub+Vector2(x,-d))
			var h:=rng.randf_range(7.,maxf(9.,Profile.HEIGHT[n]))*(.66 if row else 1.)
			world.tower(site,size,h,n,rng.randi_range(0,4))
			world.block(c,world.flat(site),size)
	var base:MeshInstance3D=g.finish(node,"Market blocks")
	base.layers|=4
	if not world.low:sidewalk(world,hub,n,side,start)
	for j in 8:
		var d:=start+18.+12.*j
		if side==branch(n,d) and absf(d-start-60.)<10.:continue
		var tangent:=Vector3(bend(n,d+1.)-bend(n,d-1.),0,-2.).normalized()
		var face:=tangent.cross(UP)*(-side)
		var frame:=Basis(UP,atan2(face.x,face.z))
		var loc:Vector3=world.surface(hub+Vector2(bend(n,d)+side*(width(n,d)+4.78),-d))
		var store:=loc-face*2.
		var index:=posmod(j+int(side)*2+c.y,5)
		var word:String=Profile.SHOPS[n][index] if j<5 else world.streets.MARKET[posmod(n+j+int(side),12)]
		# Small boxes follow the wall instead of blocking the inside of a bend.
		for k in 4:
			var at:=store+frame.x*(k-1.5)*2.12
			world.block(c,world.flat(at),Vector2(2.05,1.27))
		var tone:=Color(Profile.COLORS[n][j%2])
		if world.low:
			g.box("stripe",store+UP*1.78,Vector3(8.91,3.77,4.36),tone,frame)
			g.box("stripe",loc+UP*2.89+face*.92,Vector3(9.,.32,1.81),TRIM,frame)
			g.box("stripe",loc+UP*1.51+face*.21,Vector3(7.71,2.22,.12),IRON,frame)
			continue
		world.streets.shopfront(node,loc+UP*.116,frame,j+n,word)
		if j%3!=1:
			var upper:=store+UP*6.55
			var wall:="japanese_cedar_planks" if n in [0,9] else ("brick" if n in [2,10] else "plaster")
			g.box(wall,upper,Vector3(8.8,5.57,4.21),tone.lerp(TRIM,.28),frame)
			g.box("metal",upper+UP*2.91,Vector3(9.41,.23,5.01),IRON,frame)
			for k in 3:
				var pane:=upper+frame.x*(k-1)*2.69+face*2.17+UP*.92
				g.box("window",pane,Vector3(1.94,1.99,.12),Color("9eafbd9a"),frame)
				g.box("kerb",pane-UP*1.04,Vector3(2.15,.13,.52),TRIM,frame)
			g.box("kerb",upper-UP*.37+face*2.65,Vector3(9.,.19,1.3),TRIM,frame)
			g.box("metal",upper+UP*.58+face*3.26,Vector3(8.91,.07,.09),IRON,frame)
			for k in 14:g.box("metal",upper+UP*.08+face*3.26+frame.x*(k-6.5)*.67,Vector3(.059,.97,.06),IRON,frame)
		var pole:=loc+face*3.96+frame.x*2.42
		if j%3==0:
			g.rod("metal",pole,pole+UP*5.1,.083,.054,IRON,7)
			g.rod("metal",pole+UP*4.76,pole+UP*5.26+face,.062,.04,IRON,7)
			g.box("bulb",pole+UP*5.21+face,Vector3(.52,.109,.56),TRIM,frame)
			world.life.register(c,pole+UP*5.+face)
			world.block(c,world.flat(pole),Vector2.ONE*.12)
		if j%2==0:
			world.verge.add("potted",loc+face*2.46-frame.x*3.41+UP*.14,0.,1.32)
			world.verge.add("basket",loc+face*2.08+frame.x*2.09+UP*.14,0.,.62)
		if j%2==1 and n in [0,3,5,6,9,10,11] and side<0.:
			var last:=loc+UP*5.85
			for k in 18:
				var t:float=(k+1.)/18.
				var end:=loc+Vector3.RIGHT*(width(n,d)+4.78)*2.*t+UP*(5.85-1.11*sin(t*PI))
				g.rod("metal",last,end,.021,.021,IRON,4)
				if k%2==0:g.tri("fabric",last,end,last.lerp(end,.5)-UP*.62,Color(Profile.COLORS[n][k/2%2]))
				else:g.ball("bulb",end-UP*.087,.08,TRIM,5,3)
				last=end
	if not world.low:
		world.verge.reach=32.
		world.verge.flush(node)
	var fronts:MeshInstance3D=g.finish(node,"Lane frontages")
	fronts.layers|=4
	fronts.visibility_range_end=122. if not world.low else 89.
