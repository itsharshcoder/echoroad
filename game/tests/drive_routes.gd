extends SceneTree

const Routes=preload("res://world/routes.gd")
const DT:=1./60.
var game:Node
var total:=0.
var completed:=0
var failures:=0
var worst:=0.

func _initialize()->void:run.call_deferred()

# Reset only at the origin of each independent drive. After launch the
# driver can only request steering, throttle and brake through Handling.tick.
func drive(origin:int,dest:int)->String:
	var world:Node3D=game.atlas
	var motor:RefCounted=game.motor
	var start:=Routes.hub(origin)
	var end:=Routes.hub(dest)
	var path:PackedVector2Array=world.roads.directions(world,start,end)
	if path.size()<2 or path[-1]!=end:return "disconnected"
	motor.place(0.)
	motor.hits=0
	motor.heading=-(path[1]-start).angle()-PI*.5
	motor.car.transform=Transform3D(Basis(Vector3.UP,motor.heading),world.surface(start,.004))
	world.stream(start)
	var progress:=0
	var stale:=0
	var km:=0.
	var max_error:=0.
	var elapsed:=0
	var at:=start
	while at.distance_to(end)>4.:
		var a:=path[progress]
		var b:=path[progress+1]
		var dir:=a.direction_to(b)
		var remain:float=(b-at).dot(dir)
		if remain<1. and progress+2<path.size():
			progress+=1
			continue
		var deviation:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))
		max_error=maxf(max_error,deviation)
		var v:float=absf(motor.speed)
		var limit:=25.
		var distance:=remain
		var j:=progress+1
		while j+1<path.size() and distance<65.:
			var next:=path[j].direction_to(path[j+1])
			var turn:=absf(dir.angle_to(next))
			if turn>.045:
				var safe:=5.5 if turn>.8 else clampf(4.6/sqrt(turn),10.,22.)
				limit=minf(limit,sqrt(safe*safe+maxf(0.,distance-10.)*12.))
			distance+=path[j].distance_to(path[j+1])
			j+=1
		var look:=clampf(v*.76,6.5,18.)
		var aim:=b+dir*(look-remain)
		if remain<look and progress+2<path.size():aim=b+b.direction_to(path[progress+2])*(look-remain)
		var heading:float=motor.heading
		var angle:=Vector2.UP.rotated(-heading).angle_to(aim-at)
		var gain:=1.45+.0028*v*v
		var control:=Vector3(clampf(angle*gain,-1.,1.),float(v<limit-.15),float(v>limit+1.2))
		motor.tick(DT,control,false,false)
		var pos:Vector2=world.flat(motor.car.position)
		var step:=at.distance_to(pos)
		stale=stale+1 if step<.008 else 0
		elapsed+=1
		if step>1.2 or stale>150 or motor.hits>0 or motor.submerged or deviation>8.7 or elapsed>95000:
			return "at %s near %s to %s, error %.2f hits %d stationary %d step %.2f water %s"%[at,a,b,deviation,motor.hits,stale,step,motor.submerged]
		km+=step*.001
		at=pos
		if elapsed%300==0:await process_frame
	completed+=1
	worst=maxf(worst,max_error)
	total+=km
	print("DRIVEN %d -> %d %.3f km / %d ticks / max error %.2f m"%[origin,dest,km,elapsed,max_error])
	return ""

func run()->void:
	game=load("res://drive.tscn").instantiate()
	game.review=true
	root.add_child(game)
	await physics_frame
	game.apply_quality(0)
	game.begin_drive()
	var first:=int(OS.get_cmdline_user_args()[0])
	for origin in range(first,first+6):
		for dest in 12:
			if dest==origin:continue
			var reason:=await drive(origin,dest)
			if reason!="":
				failures+=1
				print("BLOCKED %d -> %d "%[origin,dest]+reason)
			await process_frame
	print("NETWORK %d passed %d failed %.2f km worst %.2f m"%[completed,failures,total,worst])
	game.motor_audio.release()
	game.voice.release()
	game.sfx.release()
	game.ambience.release()
	OS.delay_msec(700)
	game.queue_free()
	await process_frame
	quit(0 if completed==66 and failures==0 else 1)
