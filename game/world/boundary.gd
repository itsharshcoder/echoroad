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

func cliff(world:Node3D,node:Node3D,q:Vector2)->void:
	var g:RefCounted=world.g
	for side:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge:=q+side*60.
		if margin(edge)!=0.:continue
		var axis:=-side.orthogonal()
		var rng:=RandomNumberGenerator.new()
		rng.seed=int(edge.x*317.+edge.y*718.)
		for j in 10:
			var a:=edge+axis*(j*12.-60.)
			var b:=a+axis*12.
			var p:Vector3=world.surface(a)
			var r:Vector3=world.surface(b)
			var floor_a:=Vector3(a.x,SEA-3.,a.y)
			var floor_b:=Vector3(b.x,SEA-3.,b.y)
			g.quad("dry_river_pebbles",p,r,floor_b,floor_a,Color("a99985"),3.,(p.y-SEA+3.)/4.)
			if j%3==0 or world.low:continue
			var at:=a.lerp(b,.5)+side*rng.randf_range(2.,6.)
			g.ball("dry_river_pebbles",Vector3(at.x,SEA-.7,at.y),rng.randf_range(.68,1.67),Color("887e6e"),7,4,Vector3(1.6,1.,1.23))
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
		drift*=exp(-4.8*dt)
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
