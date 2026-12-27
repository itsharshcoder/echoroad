extends RefCounted
# Longitudinal power and lateral slip share the available traction at each axle.
var spec:Dictionary
var road:Node3D
var car:Node3D
var along:float
var offset:float
var steer:float
var gas:float
var velocity:=Vector3.ZERO
var speed:float
var yaw_rate:float
var heading:float
var lift:float
var bounce:float
var nitro:float=1
var tire_slip:float
var load_front:=.52
var wheel_load:=1.0
var drift:bool
var boosting:bool
var wet:float
var assist:float=.62
var shake:float
var lean:float
var pitch:float
var grip:float
var contact:int=4
var spring:Array[float]=[0.,0.,0.,0.]
var airborne:bool
var crash_cd:float
var grace:float
var braking:bool
var jumped:bool
var boost_time:float
var sand:bool
var jumps:int
var ghost_target:=Vector3.ZERO
var hits:int
var drift_time:float
var jump_spot:bool
var recover:float
var wrong_way:bool
var speed_limit:float
var submerged:bool
var throttle:float
var travelled:float
var prev_transform:Transform3D
var compression:float
var accel:float
var engine_rpm:float
var gear:int=1
var distance_delta:float
var wheel_query:=PhysicsRayQueryParameters3D.new()

func setup(track:Node3D,vehicle:Node3D,data:Dictionary)->void:
	road=track
	car=vehicle
	spec=data
	speed_limit=float(data.top)/3.6
	wheel_query.hit_back_faces=true

func place(at:float,lane:float=-1.8)->void:
	along=fposmod(at,road.length)
	offset=lane
	load_front=.52; wheel_load=1
	gear=1; crash_cd=0; throttle=0; compression=0; jump_spot=false; engine_rpm=0
	steer=0; yaw_rate=0; gas=0; bounce=0; lift=0; shake=0; speed=0; lean=0; pitch=0
	velocity=Vector3.ZERO
	car.position=road.pos(along,lane,.04+road.rest_height(along,lane))
	car.basis=road.orient(along)
	heading=car.rotation.y
	spring.fill(0.0)
	airborne=false; drift=false; braking=false; boosting=false; submerged=false
	wrong_way=false; recover=0; grace=1; distance_delta=0
	car.reset_physics_interpolation()

func crash(normal:Vector3,hard:float)->void:
	var toward:=velocity.dot(normal)
	if toward<0:velocity-=normal*toward*1.22
	if crash_cd>0 or grace>0 or hard<1.8:return
	hits+=1
	crash_cd=.83
	velocity*=.78
	shake=minf(1,hard*.08)
	yaw_rate*=.4

func tick(dt:float,input:Vector3,handbrake:bool,power:bool)->void:
	grace=maxf(0,grace-dt)
	crash_cd=maxf(0,crash_cd-dt)
	shake=move_toward(shake,0,dt*2.9)
	var tangent:Vector3=road.tangent(along)
	var right:Vector3=road.crossroad(along)
	var forward:=Vector3(-sin(heading),0,-cos(heading))
	var lateral:=Vector3(-forward.z,0,forward.x)
	speed=velocity.dot(forward)
	var sideways:=velocity.dot(lateral)
	var v:=absf(speed)
	var path:float=road.bypass(along)
	var on_path:=absf(offset-path)<4.05
	sand=absf(offset)>7.22 and not on_path
	var tidal:bool=road.flooding and along/road.length>.878 and along/road.length<.925
	submerged=tidal and offset> -8.2
	var road_grip:float=(.63 if sand else (1.0-.31*wet))
	if sand and spec.body=="rally":road_grip=.9
	grip=road_grip*float(spec.grip)
	var look:Vector3=road.tangent(along+clampf(v*.53,5,30))
	var aim:float=forward.signed_angle_to(look,Vector3.UP)
	var target:=input.x
	if speed>1 and absf(aim)<1.0 and not handbrake:
		var lane:=-1.8
		if absf(path)>1.0 and (absf(offset)>5.4 and offset*path>0 or (road.flooding and along/road.length>.85)):
			lane=path
			look=(road.pos(along+10,road.bypass(along+10))-road.pos(along,path)).normalized()
			aim=forward.signed_angle_to(look,Vector3.UP)
		target-=clampf(aim*2.3+(offset-lane)*.061,-.84,.84)*assist*(1.0-absf(target))
	steer=move_toward(steer,clampf(target,-1,1),dt*(4.3 if absf(target)>.05 else 6.4))
	var wheel_angle:=steer*deg_to_rad(float(spec.steer))/(1+v*v*.00235)
	throttle=move_toward(throttle,input.y,dt*5)
	braking=input.z>.1 or handbrake
	boosting=power and nitro>0 and speed>2.0 and not braking
	nitro=clampf(nitro+dt*(-.32 if boosting else (.12 if drift else .032)),0,1)
	if boosting:boost_time+=dt
	var mass:=float(spec.mass)
	var force:=throttle*float(spec.drive)*(1.0-.46*pow(minf(v/speed_limit,1),2))
	if input.z>0:force=-mass*(13.8 if speed>1.0 else (4.8 if speed> -9 else 0.0))*input.z
	if handbrake:force-=signf(speed)*mass*3.9
	if boosting:force+=mass*8.8
	var drag:=signf(speed)*(v*v*(float(spec.drive)*.54/(speed_limit*speed_limit))+.31*mass)
	if sand:drag+=speed*mass*.24
	if submerged:drag+=speed*mass*1.75
	accel=(force-drag)/mass-9.8*tangent.y*forward.dot(tangent)
	# Weight transfers to the nose under braking. Wheel travel reduces grip at a crest.
	load_front=lerpf(load_front,clampf(.52-.45*accel/(9.81*float(spec.wheelbase)),.28,.79),dt*9)
	var traction:=grip*(10.8+.0015*v*v)*wheel_load
	var turn:=speed*tan(wheel_angle)/float(spec.wheelbase)
	var max_spin:=minf(1.95,traction/maxf(v,5)*1.72)
	turn=clampf(turn,-max_spin,max_spin)
	if handbrake:turn*=1.36
	if lift>.22:turn*=.2
	yaw_rate=lerpf(yaw_rate,-turn,1-exp(-dt*(5.4 if handbrake else 9.5)))
	tire_slip=atan2(sideways,maxf(3,v))
	var available:=sqrt(maxf(.08,1.0-pow(clampf(accel/traction,-.91,.91),2)))
	var axle_speed:=yaw_rate*float(spec.wheelbase)*.5
	var steer_slip:=wheel_angle*signf(speed)*clampf(v/4,0,1)
	var front_slip:=atan2(sideways-axle_speed,maxf(v,3))-steer_slip
	var rear_slip:=atan2(sideways+axle_speed,maxf(v,3))
	var front:float=-tanh(front_slip*11.5)*load_front
	var rear:float=-tanh(rear_slip*12.5)*(1.-load_front)*(.22 if handbrake else 1.)
	var side_force:float=(front+rear)*traction*available
	if handbrake:side_force*=.55
	if lift<=.22:
		velocity+=(forward*clampf(accel,-traction*1.2,traction+float(boosting)*6)+lateral*side_force)*dt
		if v<.4 and throttle<.05 and input.z==0:velocity=velocity.move_toward(Vector3.ZERO,dt*3.8)
	heading+=yaw_rate*dt
	if not handbrake and speed>4:heading-=clampf(tire_slip,-.6,.6)*dt*(.9+assist)
	if absf(tire_slip)>.84 and speed>4 and not handbrake:
		heading=lerp_angle(heading,atan2(-velocity.x,-velocity.z),dt*5)
	drift=v>8.0 and (absf(tire_slip)>.153 or (handbrake and absf(steer)>.35))
	if drift:drift_time+=dt
	var p:Vector3=car.position+velocity*dt
	var old:=along
	# Project onto the local spline; keep lateral freedom at split roads.
	along=fposmod(along+velocity.dot(tangent)*dt,road.length)
	for i in 2:
		var error:Vector3=p-road.at(along)
		error.y=0
		along=fposmod(along+error.dot(road.tangent(along)),road.length)
	distance_delta=road.delta(along,old)
	travelled+=absf(distance_delta)
	right=road.crossroad(along)
	offset=(p-road.at(along)).dot(right)
	path=road.bypass(along)
	var boundary:=7.05
	var low:=minf(-boundary,path-3.67)
	var high:=maxf(boundary,path+3.67)
	if offset<low or offset>high:
		var normal:Vector3=right*(1.0 if offset<low else -1.0)
		crash(normal,absf(velocity.dot(normal)))
		offset=clampf(offset,low,high)
	if absf(path)>14 and absf(offset)>boundary and absf(offset-path)>3.67:
		offset=(path-signf(path)*3.67 if absf(offset-path)<absf(offset) else signf(offset)*boundary)
		velocity-=right*velocity.dot(right)*.7
	if (road.gate and absf(road.delta(along,road.length*.47))<2.8 and offset>-.5) or (not road.shop and absf(road.delta(along,road.length*.457))<2.8 and offset< -12):
		crash(-tangent,absf(speed))
		offset=-2
		velocity*=.4
	wrong_way=forward.dot(tangent)<-.35
	recover=recover+dt if wrong_way and speed<2 else 0.0
	var base:Vector3=road.pos(along,offset)
	var ramp_h:float=road.rest_height(along,offset)
	var floor_y:=base.y+ramp_h
	if airborne:lift+=car.position.y-.024-lift-floor_y
	if not airborne and ramp_h>1.1 and v>12 and ramp_h>=road.rest_height(along+1,offset) and not jump_spot:
		airborne=true; bounce=clampf(v*.193,3,9);jump_spot=true;jumps+=1
	if along/road.length>.05:jump_spot=false
	if airborne:
		bounce-=16.5*dt
		lift+=bounce*dt
		if lift<=0:airborne=false;lift=0;bounce=0;shake=maxf(shake,.23)
	car.position=Vector3(base.x,floor_y+.024+lift,base.z)
	suspension(dt,base.y,ramp_h)
	var grade:float=asin(clampf(road.tangent(along).y*forward.dot(tangent),-.32,.32))
	pitch=lerpf(pitch,grade+clampf(accel*.003,-.043,.033)+bounce*.012,dt*9)
	lean=lerpf(lean,clampf(-yaw_rate*v*.004,-.105,.105),dt*7)
	car.rotation=Vector3(pitch,heading,lean)
	car.shadow.visible=lift<.08
	car.shadow.rotation=Vector3(grade-pitch,0,-lean)
	car.animate(speed,-wheel_angle,braking,dt)
	gear=clampi(1+int(v/speed_limit*5.6),1,6)
	engine_rpm=lerpf(engine_rpm,clampf(.19+v/speed_limit*5.6-(gear-1)*.9,.15,1),dt*9)
	if recover>3:place(along)

func suspension(dt:float,y:float,ramp_h:float)->void:
	var space:PhysicsDirectSpaceState3D=car.get_world_3d().direct_space_state
	contact=0
	var sum:=0.0
	for i in 4:
		var wheel:Node3D=car.wheels[i]
		var origin:Vector3=car.position+car.basis*Vector3(wheel.position.x,0,wheel.position.z)
		wheel_query.from=origin+Vector3.UP*.91
		wheel_query.to=origin-Vector3.UP*1.08
		var hit:=space.intersect_ray(wheel_query)
		var dist:float=clampf(hit.position.y+ramp_h-origin.y,-.13,.13) if hit else clampf(y+ramp_h-origin.y,-.13,.13)
		if hit and lift<.23:contact+=1
		var travel:=wheel.position.y-.379
		var anti_roll:float=(car.wheels[i^1].position.y-wheel.position.y)*51.0
		spring[i]+=((dist-travel)*210+anti_roll-spring[i]*24)*dt
		wheel.position.y=clampf(wheel.position.y+spring[i]*dt,.238,.521)
		sum+=travel
	compression=lerpf(compression,sum*.25,dt*11)
	wheel_load=lerpf(wheel_load,clampf(.99+compression*.54-maxi(0,3-contact)*.055,.76,1.09),dt*10)
	car.shell.position.y=compression+.02
