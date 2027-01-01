extends MeshInstance3D
# All four shores share a single opaque water grid. No screen or depth copy.
const MINIMUM:=Vector2(-4200.,-6600.)
const MAXIMUM:=Vector2(4200.,4200.)
const SEA:=-.74
var falling:=false
var depth_time:=0.
var vertical:=0.
var safe:=Vector2.ZERO
var drift:=Vector2.ZERO
var surf:=ShaderMaterial.new()

static func margin(q:Vector2)->float:
	return minf(minf(q.x-MINIMUM.x,MAXIMUM.x-q.x),minf(q.y-MINIMUM.y,MAXIMUM.y-q.y))

func setup()->void:
	visible=false
	name="Outer sea"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surf.shader=preload("res://world/outer_sea.gdshader")
	surf.set_shader_parameter("seabed",preload("res://assets/tex/coast_sand_01_diff_1k.jpg"))
	material_override=surf
	var grid:=PlaneMesh.new()
	grid.size=Vector2(2.,2.)
	grid.subdivide_depth=39
	grid.subdivide_width=39
	mesh=grid
	custom_aabb=AABB(Vector3(-16000.,-1.,-16000.),Vector3(32000.,2.,32000.))

func stream(q:Vector2,low:bool)->void:
	visible=margin(q)<=(300. if low else 420.)
	if visible:
		position=Vector3(q.x,SEA,q.y)
		surf.set_shader_parameter("lite",low)

# The shader, wheel contact and vertex generator use the same inlet profile.
static func inlet(t:float)->float:
	return 27.+11.*sin(t*.025)+5.*sin(t*.071)+2.*cos(t*.19)

static func shoreline(q:Vector2)->float:
	return minf(4200.-absf(q.x)-inlet(q.y),5400.-absf(q.y+1200.)-inlet(q.x))

static func terrain(world:Node3D,p:Vector2)->float:
	var h:float=world.height(p.y)
	var d:=shoreline(p)
	if d<0.:return SEA+maxf(-3.2,d*.19)
	var dune:=.6+.28*sin(p.x*.19+p.y*.15)+.16*cos(p.x*.38-p.y*.27)
	var apron:=smoothstep(12.,24.,absf(p.x-snappedf(p.x,600.)))*smoothstep(12.,24.,absf(p.y-snappedf(p.y,600.)))
	return SEA+(h-SEA)*smoothstep(0.,24.,d)+dune*apron*smoothstep(1.,14.,d)*(1.-smoothstep(22.,40.,d))

# Match the two triangles in each six-metre terrain square exactly.
static func altitude(world:Node3D,p:Vector2)->float:
	var a:Vector2=(p/6.).floor()*6.
	var f:Vector2=(p-a)/6.
	var mid:Vector2=a+Vector2(6.,0.) if f.x>f.y else a+Vector2(0.,6.)
	return terrain(world,a)*(1.-maxf(f.x,f.y))+terrain(world,mid)*absf(f.x-f.y)+terrain(world,a+Vector2.ONE*6.)*minf(f.x,f.y)

static func pier(p:Vector2)->bool:
	return absf(p.y-600.)<=3.5 and p.x>=4134. and p.x<=4198.

func drive(world:Node3D,m:RefCounted,p:Vector2)->Vector3:
	var deck:=pier(p)
	var y:=altitude(world,p)
	if deck:
		y=.24*clampf((p.x-4134.)/6.,0.,1.)
	elif shoreline(p)< -4.5 or margin(p)<0. or (world.height(p.y)>14. and shoreline(p)<22.):
		begin(m,p)
		y=maxf(SEA,float(m.car.position.y))
	else:
		var right:=Vector2(cos(m.heading),-sin(m.heading))
		var back:=Vector2(-right.y,right.x)
		var grade:=(altitude(world,p-back)-altitude(world,p+back))*.5
		var camber:=(altitude(world,p+right)-altitude(world,p-right))*.5
		m.car.rotation.x=atan(grade)
		m.car.rotation.z=atan(camber)
	if deck:
		m.car.rotation.x=0.
		m.car.rotation.z=0.
	return Vector3(p.x,y+.004,p.y)

func cliff(world:Node3D,node:Node3D,q:Vector2)->void:
	var g:RefCounted=world.g
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(q.x*317.+q.y*718.)
	var points:=PackedVector3Array()
	for z in 21:
		for x in 21:
			var p:=q+Vector2(x*6.-60.,z*6.-60.)
			points.append(Vector3(p.x,terrain(world,p),p.y))
	for z in 20:
		for x in 20:
			var i:=z*21+x
			var center:=q+Vector2(x*6.-57.,z*6.-57.)
			var d:=shoreline(center)
			if d< -8.:continue
			var rock:bool=world.height(center.y)>2. and d<25.
			var kind:="gravel" if rock else ("sand" if d<33.+3.*sin(center.y*.17+center.x*.12) else "avenue")
			var tint:=Color.BLACK if kind=="avenue" else Color("b7a086").lerp(Color("f2ebd8"),smoothstep(-2.,9.,d))
			g.quad(kind,points[i],points[i+21],points[i+22],points[i+1],tint,2.,2.)
	var plants:=MultiMesh.new()
	plants.transform_format=MultiMesh.TRANSFORM_3D
	plants.mesh=world.tree if q.y< -3400. else world.palm
	plants.instance_count=5 if world.low else 14
	var used:=0
	for j in (29 if world.low else 60):
		var p:=q+Vector2(rng.randf_range(-56.,56.),rng.randf_range(-56.,56.))
		var d:=shoreline(p)
		var road:Vector2=(p-p.snapped(Vector2.ONE*240.)).abs()
		var highway:Vector2=(p-p.snapped(Vector2.ONE*600.)).abs()
		if minf(road.x,road.y)<5. or minf(highway.x,highway.y)<11.:continue
		var at:=Vector3(p.x,altitude(world,p),p.y)
		if d<5. and d> -7.:
			var r:=rng.randf_range(.63,1.95)
			g.ball("gravel",at-Vector3.UP*.34,r,Color("897665"),8,4,Vector3(1.,.76,1.44))
			if d>0.:world.block(world.tile(q),p,Vector2.ONE*r*.73)
		elif d>24. and d<64. and used<plants.instance_count:
			var size:=rng.randf_range(.72,1.27)
			plants.set_instance_transform(used,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),at-Vector3.UP*.21))
			world.block(world.tile(q),p,Vector2.ONE*.29)
			used+=1
	plants.visible_instance_count=used
	var row:=MultiMeshInstance3D.new()
	row.multimesh=plants
	row.visibility_range_end=105. if world.low else 170.
	node.add_child(row)
	if q==Vector2(4140.,660.) or q==Vector2(4140.,540.):
		var curb:=603.5 if q.y>600. else 596.5
		world.block(world.tile(q),Vector2(4169.,curb),Vector2(29.,.14))
	if q==Vector2(4140.,660.):harbour(world)
	g.finish(node,"Shoreline")

func harbour(world:Node3D)->void:
	var g:RefCounted=world.g
	var up:=Vector3.UP
	var light:=Color("e8e0c9")
	var timber:=Color("997451")
	var red:=Color("9a4331")
	var tip:=Vector3(4198.,.24,600.)
	var start:=Vector3(4140.,.24,600.)
	var side:=Vector3.BACK*3.5
	var ramp:=Vector3(4134.,.007,600.)
	g.quad("wood",ramp-side,ramp+side,start+side,start-side,timber,2.,2.)
	g.box("wood",start.lerp(tip,.5)-up*.14,Vector3(58.,.28,7.),timber)
	for sign_z:float in [-1.,1.]:
		for j in 11:
			var p:Vector3=start.lerp(tip,j*.1)+side*sign_z
			g.rod("wood",p-up*2.5,p+up*.91,.20,.17,timber,8)
			g.rod("stripe",p+up*.76,p+up*.86,.182,.182,light,8)
			if j%4==2:
				g.rod("metal",p+up*.88,p+up*1.13,.15,.105,red,7)
				g.ball("bulb",p+up*1.23,.137,light,7,4)
				world.life.register(world.tile(Vector2(4140.,660.)),p+up*1.32)
			if j==10:continue
			g.rod("wood",p+up*.64,p+up*.64+Vector3.RIGHT*5.8,.072,.072,timber,6)
	var base:=Vector3(4210.,0.,621.)
	g.ball("gravel",base-up*1.9,5.,Color("8b8170"),11,5,Vector3(1.5,.71,1.5))
	for k in 4:
		g.rod("plaster",base+up*(k*3.+1.),base+up*(k*3.+4.),2.68-.23*k,2.45-.23*k,light if k%2==0 else red,14)
	g.rod("metal",base+up*13.,base+up*13.49,2.14,2.14,red,16)
	g.rod("window",base+up*13.49,base+up*15.2,1.32,1.32,Color("d8c69b99"),14)
	for k in 8:
		var bar:=base+Vector3(cos(k*TAU/8.),0.,sin(k*TAU/8.))*1.35
		g.rod("metal",bar+up*13.48,bar+up*15.2,.071,.071,red,5)
	g.rod("metal",base+up*15.2,base+up*16.5,1.84,.18,red,14)
	g.ball("bulb",base+up*16.6,.17,light,8,5)

func clear_fall(m:RefCounted)->void:
	falling=false
	depth_time=0.
	vertical=0.
	m.submerged=false
	m.car.shadow.visible=true
	surf.set_shader_parameter("impact",Vector3.ZERO)

func begin(m:RefCounted,q:Vector2)->void:
	falling=true
	vertical=0.
	depth_time=0.
	drift=Vector2(m.velocity.x,m.velocity.z).limit_length(39.)
	safe=q.clamp(MINIMUM+Vector2.ONE*94.,MAXIMUM-Vector2.ONE*94.)
	m.car.shadow.visible=false
	m.drift=false
	m.boosting=false
	m.throttle=0.

func tick(game:Node,dt:float)->void:
	var m:RefCounted=game.motor
	var car:Node3D=m.car
	var world:Node3D=game.atlas
	var p:=car.position
	if not m.submerged:
		vertical-=9.81*dt
		p.y+=vertical*dt
		car.rotation.x=move_toward(car.rotation.x,-.38,dt*.5)
		if p.y<=SEA:
			m.submerged=true
			surf.set_shader_parameter("age",0.)
			m.shake=.37
			game.notify("Sea rescue • −%d HM"%game.profile.tow())
			if not game.review:game.profile.save()
			game.motor_audio.hit=.65
			surf.set_shader_parameter("impact",Vector3(p.x,p.z,.001))
	else:
		depth_time+=dt
		drift*=exp(-5.5*dt)
		p.y=SEA+sin(depth_time*7.)*.16*exp(-depth_time*1.7)-depth_time*1.23
		car.rotation.x=move_toward(car.rotation.x,-.68,dt*.44)
		car.rotation.z=move_toward(car.rotation.z,.19,dt*.16)
		surf.set_shader_parameter("age",depth_time)
	p+=Vector3(drift.x,0.,drift.y)*dt
	car.position=p
	m.velocity=Vector3(drift.x,0.,drift.y)
	m.speed=drift.length()
	if depth_time<2.35:return
	var inward:Vector2=(safe-world.flat(p)).normalized()
	clear_fall(m)
	m.place(0.)
	m.heading=atan2(-inward.x,-inward.y)
	car.transform=Transform3D(Basis(Vector3.UP,m.heading),world.surface(safe,.004))
	car.reset_physics_interpolation()
	world.stream(safe)
	game.chasing=m.heading
	game.race_started=false
	game.follow(1.,true)
	game.notify("Back on shore")
