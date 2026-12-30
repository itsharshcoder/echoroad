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

func shoal(t:float)->float:
	return smoothstep(8.,25.,absf(t-snappedf(t,600.)))*(3.6+1.95*sin(t*.14)+.85*sin(t*.52))

func cliff(world:Node3D,node:Node3D,q:Vector2)->void:
	var g:RefCounted=world.g
	for side:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge:=q+side*60.
		if margin(edge)!=0.:continue
		var axis:=-side.orthogonal()
		var rng:=RandomNumberGenerator.new()
		rng.seed=int(edge.x*317.+edge.y*718.)
		var count:=20 if world.low else 40
		var length_m:=120./float(count)
		for j in count:
			var a:=edge+axis*(j*length_m-60.)
			var b:=a+axis*length_m
			var p:Vector3=world.surface(a)
			var r:Vector3=world.surface(b)
			var floor_a:=Vector3(a.x,SEA-3.,a.y)
			var floor_b:=Vector3(b.x,SEA-3.,b.y)
			g.quad("gravel",p,r,floor_b,floor_a,Color("a99985"),length_m/4.,(p.y-SEA+3.)/4.)
			var t:=a.y if side.x!=0. else a.x
			var u:=b.y if side.x!=0. else b.x
			var width:=shoal(t)
			var next_width:=shoal(u)
			var outward:=Vector3(side.x,0.,side.y)
			var toe_a:=Vector3(a.x,SEA+.04,a.y)+outward*(width+.1)
			var toe_b:=Vector3(b.x,SEA+.04,b.y)+outward*(next_width+.1)
			var ledge_a:=Vector3(a.x,SEA+.47,a.y)
			var ledge_b:=Vector3(b.x,SEA+.47,b.y)
			g.quad("sand",ledge_a,ledge_b,toe_b,toe_a,Color("d9c0a1"))
			g.quad("gravel",toe_a,toe_b,floor_b+outward*(next_width+4.),floor_a+outward*(width+4.),Color("79695e"))
			if absf(t-snappedf(t,600.))<9.:continue
			var at:=a.lerp(b,.5)+side*(width+rng.randf_range(-.2,2.))
			if j%3==0 or width>3.9:
				var stone_size:=rng.randf_range(.65,1.68)
				g.ball("gravel",Vector3(at.x,SEA-.31,at.y),stone_size,Color("978674"),7,4,Vector3(1.32,.79,1.54))
			if not world.low and width>3.:
				var base:=p-outward*1.45
				g.ball("gravel",base-Vector3.UP*.42,1.,Color("aba091"),8,4,Vector3(1.39,.91,1.39))
				world.block(world.tile(q),world.flat(base),Vector2.ONE*.89)
	g.finish(node,"Rock shelf")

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
	safe=q.clamp(MINIMUM+Vector2.ONE*27.,MAXIMUM-Vector2.ONE*27.)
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
			game.notify("Car submerged • Returning to shore")
			game.motor_audio.hit=.65
			surf.set_shader_parameter("impact",Vector3(p.x,p.z,.001))
	else:
		depth_time+=dt
		drift*=exp(-5.5*dt)
		p.y=SEA-depth_time*1.23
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
