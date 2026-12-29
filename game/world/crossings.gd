extends Node3D
# One articulated animal per crossing. Resolve against the same capsule as the car.
const Geo=preload("res://core/geometry.gd")
const UP:=Vector3.UP
const INK:=Color("262327")
var animator:AnimationPlayer
var legs:Array[Node3D]=[]
var tail:Node3D
var direction:=Vector3.RIGHT
var progress:=0.
var wait_time:=5.
var dog:=false
var fallen:=false
var phase:=0.

func clear()->void:
	visible=false
	wait_time=7.
	fallen=false
	progress=0.

func start(world:Node3D,at:Vector2,side:Vector2,is_dog:bool)->void:
	for child in get_children():child.queue_free()
	legs.clear()
	dog=is_dog
	if dog:
		var shepherd:Node3D=preload("res://assets/lane/german-shepherd.glb").instantiate()
		add_child(shepherd)
		shepherd.rotation.y=PI
		animator=shepherd.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
		if animator:
			for clip in ["Trot","Run"]:
				if animator.has_animation(clip):animator.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
			animator.play("Trot")
	else:build_cat(world)
	reset_pose(world,at,side)

func build_cat(world:Node3D)->void:
	var geo:=Geo.new()
	geo.mats=world.g.mats
	var coat:=Color("76452b") if dog else Color("83786b")
	var bib:=Color("f4e4c6")
	geo.ball("stripe",UP*.53,.227,coat,24,14,Vector3(.76,.89,1.88))
	geo.ball("stripe",UP*.62,.172,Color("342824"),20,12,Vector3(.86,.75,2.19))
	geo.ball("stripe",Vector3(0,.5,.265),.187,coat,18,12,Vector3(.96,1.14,1.07))
	geo.ball("stripe",Vector3(0,.56,-.3),.2,bib,12,8,Vector3(.84,1.24,1.))
	var head:=Vector3(0,.78,-.46)
	geo.ball("stripe",head,.196,coat,14,10)
	geo.rod("stripe",head-UP*.17,head-UP*.12,.159,.173,Color("167679"),12)
	var nose:=head+Vector3(0,-.046,-.235 if dog else -.164)
	geo.ball("stripe",nose,.097,bib,10,7,Vector3(1.,.87,1.4 if dog else .7))
	geo.ball("stripe",nose+Vector3(0,.037,-.115 if dog else -.067),.045,INK)
	for s in [-1.,1.]:
		var ear:Vector3=head+Vector3(.133*s,.112,0)
		if dog:geo.ball("stripe",ear-UP*.098,.104,INK,10,6,Vector3(.69,1.46,.9))
		else:geo.rod("stripe",ear,ear+Vector3(.024*s,.157,0),.096,.012,coat)
		geo.ball("stripe",head+Vector3(.086*s,.043,-.169),.032,INK)
	geo.finish(self,"Body")
	for s in [-1.,1.]:
		for z in [-.27,.27]:
			var knee:=Vector3(0,-.195,.06 if z>0 else -.016)
			geo.ball("stripe",Vector3.ZERO,.107,coat,14,9,Vector3(.81,1.49,1.24))
			geo.rod("stripe",Vector3.ZERO,knee,.086,.056,coat,12)
			geo.rod("stripe",knee,-UP*.375,.055,.043,bib,12)
			geo.ball("stripe",Vector3(0,-.386,-.026),.078,bib,8,5,Vector3(.87,.79,1.21))
			var leg:=geo.finish(self,"Paw")
			leg.position=Vector3(s*.112,.44,z)
			legs.append(leg)
	geo.rod("stripe",Vector3.ZERO,Vector3(0,.21,.32),.062,.045,coat)
	geo.rod("stripe",Vector3(0,.21,.32),Vector3(0,.44,.38),.045,.018,bib)
	tail=geo.finish(self,"Tail")
	tail.position=Vector3(0,.56,.37)

func reset_pose(world:Node3D,at:Vector2,side:Vector2)->void:
	direction=world.point(side.normalized())
	position=world.surface(at)
	basis=Basis.looking_at(direction,UP).scaled(Vector3.ONE*(1. if dog else .63))
	visible=true
	progress=0.
	fallen=false
	phase=0.

func tick(world:Node3D,game:Node,dt:float)->void:
	var m:RefCounted=game.motor
	if world.task in [4,5,6]:
		clear()
		return
	if not visible:
		wait_time-=dt
		if wait_time>0. or m.speed<4.:return
		wait_time=2.
		var a:Vector2=world.flat(-m.car.basis.z)
		var q:Vector2=world.flat(m.car.position)+a*clampf(m.speed*3.4,34.,88.)
		var street:=Vector2.UP if absf(a.y)>.975 else Vector2.RIGHT
		if absf(a.dot(street))<.975:return
		var side:=street.orthogonal()*(1. if dog else -1.)
		var gap:=q.dot(side)-snappedf(q.dot(side),120.)
		if absf(gap)>8.5:return
		q-=side*gap
		if world.grass(q+side*14.) or q.distance_to(world.CLOCK)<22.:return
		start(world,q-side*9.7,side,not dog)
		game.notify("Dog crossing • Slow down" if dog else "Cat crossing • Slow down",2.2)
		return
	if fallen:
		wait_time-=dt
		if wait_time<=0.:clear();wait_time=25.
		return
	var delta:Vector3=position-m.car.position
	var near:=delta.length()<10.
	var stride:=dt*(4.5 if near else 2.75)
	progress+=stride
	phase+=stride*5.
	position+=direction*stride
	position.y=world.height(position.z)+.01
	if dog:
		if animator:
			var clip:="Run" if near else "Trot"
			if animator.current_animation!=clip:animator.play(clip,.12)
	else:
		for i in 4:legs[i].rotation.x=sin(phase)*(.62 if i in [0,3] else -.62)
		tail.rotation.y=.48*sin(phase*.8)
	if progress>20. or delta.length()>120.:
		clear()
		wait_time=21.
		return
	var axis:Vector3=m.car.basis.z
	delta-=axis*clampf(delta.dot(axis),-1.57,1.57)
	if delta.length()<1.16 and absf(m.speed)>1.:
		if dog and animator:animator.pause()
		fallen=true
		wait_time=3.
		rotation.z=PI*.5
		position.y+=.12
		m.hits+=1
		if world.task>=0:world.finish_job(game,false,"Animal hit • Job cancelled")
		else:game.notify("Animal hit • Watch for crossings",3.)
