extends Node3D
# All local distances are in metres. The shuttle deck and its driving surface
# use the same height function, including the two 1:8 approach ramps.
const Geo=preload("res://core/geometry.gd")
const UP:=Vector3.UP
const INK:=Color("243441")
const AMBER:=Color("fdb336")
const RED:=Color("d54433")
const FINISH:=30.
var shutters:Array[Node3D]=[]
var elapsed:=0.
var delay:=3.
var returning:=false
var passed:=0
var strikes:=0
var local_speed:=0.
var opponent:Node3D
var path:Array[Vector2]=[]
var leg:=1
var departed:=false
var rival_speed:=0.
var limit:=0.

func deck(z:float)->float:
	return 1.5*clampf((22.-absf(z))/12.,0.,1.)

func build_course(materials:Dictionary)->void:
	var g:=Geo.new()
	g.mats=materials
	for i in 60:
		var z:=float(i)-30.
		var a:=Vector3(0,deck(z)+.025,z)
		var b:=Vector3(0,deck(z+1.)+.025,z+1.)
		var x:=Vector3.RIGHT*3.8
		g.quad("metal",a-x,b-x,b+x,a+x,Color("a2b0b6"))
		for s in [-1.,1.]:
			var edge:Vector3=x*s
			var trim:=edge*.946
			g.quad("stripe",a+edge+UP*.01,b+edge+UP*.01,b+trim+UP*.01,a+trim+UP*.01,AMBER)
			g.box("stripe",edge+Vector3(0,deck(z+.5)*.5+.14,z+.5),Vector3(.31,deck(z+.5)+.28,1.),INK if i%4<2 else AMBER)
	for z in [-6.,6.]:
		for s in [-1.,1.]:
			var post:=Vector3(4.09*s,1.42,z)
			g.box("stripe",post,Vector3(.63,3.6,.87),INK)
			g.box("stripe",post+UP*1.42,Vector3(.68,.26,.9),AMBER)
	g.finish(self,"Ramp and rails")
	for i in 2:
		g.box("stripe",Vector3.ZERO,Vector3(6.92,1.23,.54),RED)
		for k in 8:
			g.box("stripe",Vector3(k*.9-3.15,0,0),Vector3(.31,1.22,.59),Color.WHITE,Basis(Vector3.BACK,.29))
		g.box("bulb",UP*.62,Vector3(6.81,.085,.51),RED)
		shutters.append(g.finish(self,"Sliding gate"))
	move_gates()

func move_gates()->void:
	for i in 2:
		var openness:=smoothstep(-.81,.61,sin(elapsed*1.49+i*2.16))
		shutters[i].position=Vector3((1. if i==0 else -1.)*openness*7.65,2.15,6.-i*12.)

func reset_car(m:RefCounted)->void:
	m.car.position=position+Vector3(0,.032,FINISH if not returning else -FINISH)
	m.car.rotation=Vector3.ZERO
	m.heading=0.
	m.speed=0.
	m.velocity=Vector3.ZERO
	m.yaw_rate=0.
	m.throttle=0.
	m.car.reset_physics_interpolation()
	passed=0

func course_step(m:RefCounted,dt:float)->int:
	elapsed+=dt
	move_gates()
	var v:Vector3=m.car.position-position
	var failed:=absf(v.x)>2.71 or absf(v.z)>36.
	for i in 2:
		var gate:=shutters[i].position
		if absf(v.z-gate.z)<2.65 and absf(v.x-gate.x)<4.52:failed=true
	if failed:
		strikes+=1
		m.shake=.72
		reset_car(m)
		return -1
	var direction:float=-1. if returning else 1.
	if passed<2 and v.z*direction<3.-12.*passed and m.speed*direction>.1:passed+=1
	if passed==2 and v.z*direction< -27. and m.speed*direction>.1:
		if returning:return 2
		returning=true
		passed=0
		m.velocity=Vector3.ZERO
		m.speed=0.
		return 1
	return 0

func race(game:Node,points:Array[Vector2],top:float)->void:
	path=points.duplicate()
	limit=top
	opponent=preload("res://vehicle/car.gd").new()
	add_child(opponent)
	opponent.build(game.specs.rally,"d65b21",false)
	opponent.position=Vector3(-2.,.008,0.)
	opponent.animate(0.,0.,false,0.)

func race_step(dt:float,world:Node3D)->bool:
	if delay>0.:
		delay-=dt
		return false
	elapsed+=dt
	var q:=Vector2(opponent.global_position.x,opponent.global_position.z)
	var gap:=q.distance_to(path[leg])
	var speed:=limit if leg==path.size()-1 else minf(limit,10.+gap*.22)
	rival_speed=move_toward(rival_speed,speed,dt*(5.2 if rival_speed<speed else 9.6))
	var next:=q.move_toward(path[leg],rival_speed*dt)
	var dir:=next-q
	if dir.length_squared()>.000001:
		opponent.rotation.y=lerp_angle(opponent.rotation.y,atan2(-dir.x,-dir.y),minf(1.,dt*6.))
	opponent.global_position=Vector3(next.x,world.height(next.y)+.006,next.y)
	opponent.animate(rival_speed,0,false,dt)
	if next.distance_to(path[leg])<.65:leg+=1
	return leg>=path.size()
