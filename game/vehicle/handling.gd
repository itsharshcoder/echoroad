extends RefCounted
# Arcade-simulation hybrid vehicle controller at 60 Hz.
# Raycast spring/damper suspension with anti-roll, weight transfer, a torque
# curve and auto gearbox, Pacejka-style slip curves per axle sharing a friction
# circle, surface grip (asphalt, cobble, sand, grass, wet), handbrake drift,
# nitro, jumps and soft wall deflection. Wheel positions are kept for rendering.
var steering_gain:=1.
var slip_ratio:=0.
var spec:Dictionary
var free_map:Node3D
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
var slide_time:=0.
var open_coast:=false
var sinking:=0.
var jump_spot:bool
var recover:float
var wrong_way:bool
var speed_limit:float
var submerged:bool
var brake_pressure:=0.
var throttle:float
var travelled:float
var prev_transform:Transform3D
var compression:float
var accel:float
var engine_rpm:float
var gear:int=1
var distance_delta:float
var wheel_query:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO)
# New feel/telemetry values.
var surface:="asphalt"
var slip_rear:float
var slip_front:float
var squeal:float
var shift_cut:float
var body_roll:float
var lateral_g:float
var wheel_spin_rate:float
var nitro_flame:float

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
	gear=1; crash_cd=0; throttle=0; brake_pressure=0.; compression=0; jump_spot=false; engine_rpm=.18
	slide_time=0.
	sinking=0.
	steer=0; yaw_rate=0; gas=0; bounce=0; lift=0; shake=0; speed=0; lean=0; pitch=0
	body_roll=0; shift_cut=0; squeal=0; slip_rear=0; slip_front=0; lateral_g=0; nitro_flame=0
	tire_slip=0; accel=0; wheel_spin_rate=0; distance_delta=0
	velocity=Vector3.ZERO
	car.position=road.pos(along,lane,.006+road.ground_offset(along,lane))
	car.shell.rotation=Vector3.ZERO
	car.shadow.rotation=Vector3.ZERO
	car.shadow.visible=true
	car.shell.position.y=0.
	for wheel in car.wheels:wheel.position.y=wheel_y()
	car.basis=road.orient(along)
	heading=car.rotation.y
	spring.fill(0.0)
	airborne=false; drift=false; braking=false; boosting=false; submerged=false; sand=false
	wrong_way=false; recover=0; grace=1; surface="asphalt"
	car.reset_physics_interpolation()

var impact_speed:=0.
var impact_panel:=0
func crash(normal:Vector3,hard:float)->void:
	var toward:=velocity.dot(normal)
	if toward<0:velocity-=normal*toward*1.22
	if crash_cd>0 or grace>0 or hard<1.8:return
	impact_speed=hard
	var face:Vector3=car.basis.inverse()*(-normal)
	impact_panel=(0 if face.z<0 else 1) if absf(face.z)>absf(face.x) else (2 if face.x<0 else 3)
	hits+=1
	crash_cd=.83
	velocity*=.78
	shake=minf(1,hard*.08)
	yaw_rate*=.4

# Pacejka-like lateral tyre curve with a gentle breakaway and recovery.
func tyre_curve(slip:float)->float:
	# Cornering stiffness rises quickly, the tyre peaks near 5 degrees of slip and then lets go gently.
	var bs:=13.5*slip
	var f:=sin(1.5*atan(bs))
	return f*(1.0-.1*smoothstep(.25,.8,absf(slip)))

func tick(dt:float,input:Vector3,handbrake:bool,power:bool)->void:
	grace=maxf(0,grace-dt)
	crash_cd=maxf(0,crash_cd-dt)
	shift_cut=maxf(0,shift_cut-dt)
	shake=move_toward(shake,0,dt*2.9)
	var tangent:Vector3=Vector3.FORWARD if free_map else road.tangent(along)
	var right:Vector3=road.crossroad(along)
	var forward:=Vector3(-sin(heading),0,-cos(heading))
	var lateral:=Vector3(-forward.z,0,forward.x)
	speed=velocity.dot(forward)
	var sideways:=velocity.dot(lateral)
	var v:=absf(speed)
	var path:float=road.bypass(along)
	var on_path:=absf(offset-path)<4.05
	surface=road.surface_name(along,offset)
	sand=(surface=="sand" or surface=="grass") and not on_path
	var tidal:bool=road.flooding and along/road.length>.878 and along/road.length<.925
	submerged=tidal and offset> -8.2
	if open_coast and not free_map:
		var river:bool=offset< -12. and road.valley(along)>.5
		var water:float=road.river_y(along) if river else road.sea_y
		var depth:=water-car.position.y
		submerged=submerged or depth>.09
		sinking=sinking+dt if depth>1.18 else 0.
	var surf_grip:float=road.surface_grip(along,offset)
	var road_grip:float=surf_grip*(1.0-.31*wet)
	if free_map:
		sand=free_map.grass(Vector2(car.position.x,car.position.z))
		surface="grass" if sand else "asphalt"
		submerged=free_map.river_depth(Vector2(car.position.x,car.position.z))>1.94
		road_grip=(.64 if sand else 1.)*(1.-.31*wet)
	if sand and (spec.body=="rally" or spec.get("drive_type")=="4WD"):road_grip=maxf(road_grip,.9)
	grip=road_grip*float(spec.grip)
	if submerged:grip*=.72
	# Steering assistance keeps the car pointing down the chosen lane.
	var look:Vector3=road.tangent(along+clampf(v*.53,5,30))
	var aim:float=forward.signed_angle_to(look,Vector3.UP)
	# Speed-sensitive steering: the faster the car, the less lock the driver gets.
	var steer_gain:float=1.0/(1.0+v*v*.006)
	var target:=input.x*steer_gain*(1.26 if free_map or open_coast else 1.08)
	if not free_map and not open_coast and speed>1 and absf(aim)<1.0 and not handbrake:
		var lane:float=-1.8
		if absf(path)>1.0 and (absf(offset)>5.4 and offset*path>0 or (road.flooding and along/road.length>.85)):
			lane=path
			look=(road.pos(along+10,road.bypass(along+10))-road.pos(along,path)).normalized()
			aim=forward.signed_angle_to(look,Vector3.UP)
		target-=clampf(aim*2.3+(offset-lane)*.061,-.84,.84)*assist*(1.0-absf(target))
	# Filter manual corrections only. The route assist needs its calibrated
	# steering rate to hold the approach to narrow ramps and flood bypasses.
	var step_size:=dt*(4.3 if absf(target)>.05 else 6.4)
	if not is_zero_approx(input.x):
		if free_map or open_coast:step_size=dt*6.1
		var response:=1.-exp(-dt*(28. if steer*target>=0. else 38.))
		step_size=minf(step_size,absf(steer-target)*response)
	steer=move_toward(steer,clampf(target,-1,1),step_size)
	var wheel_angle:=clampf(steer*steering_gain,-1.,1.)*deg_to_rad(float(spec.steer))/(1+v*v*.00235)
	throttle=move_toward(throttle,input.y,dt*5.2)
	braking=input.z>.1 or handbrake
	boosting=power and nitro>0 and speed>2.0 and not braking
	nitro=clampf(nitro+dt*(-.3/float(spec.get("tank",1.)) if boosting else (.14 if drift else .036)),0,1)
	nitro_flame=move_toward(nitro_flame,1.0 if boosting else 0.0,dt*7.0)
	if boosting:boost_time+=dt
	# Engine: torque curve, automatic six-speed gearbox and a short shift cut.
	var vr:=clampf(v/speed_limit,0,1.12)
	var gear_f:float=vr*5.5+(1.0-throttle)*.12
	var new_gear:=clampi(1+int(gear_f),1,6)
	if new_gear!=gear:
		if new_gear>gear:shift_cut=.11
		gear=new_gear
	var mass:=float(spec.mass)
	var torque:=.78+.42*engine_rpm-.42*engine_rpm*engine_rpm
	var force:=throttle*float(spec.drive)*torque*(1.0-.1*vr*vr)*float(vr<1.04)
	if shift_cut>0:force*=.35
	# Three physics ticks to load the front axle from a digital brake press.
	brake_pressure=move_toward(brake_pressure,input.z,dt*20.) if input.z>0. else 0.
	if input.z>0:force=-mass*(14.6 if speed>1.0 else (5.0 if speed> -9 else 0.0))*brake_pressure
	if handbrake:force-=signf(speed)*mass*4.15
	if boosting:force+=mass*9.1
	var drag:=signf(speed)*(v*v*(float(spec.drive)*.56/(speed_limit*speed_limit))+.3*mass)
	if sand:drag+=speed*mass*.26
	if submerged:drag+=speed*mass*(.76 if free_map or open_coast else 1.75)
	# Aerodynamic downforce raises grip with speed squared.
	var downforce:=clampf(v*v*.00045,0,.16)
	accel=(force-drag)/mass-9.8*tangent.y*forward.dot(tangent)
	if free_map and not free_map.stunts.oriented and (v>.25 or throttle>.05):accel-=9.81*sin(car.rotation.x)
	# Longitudinal weight transfer (RWD squat, brake dive).
	load_front=lerpf(load_front,clampf(.52-.46*accel/(9.81*float(spec.wheelbase)),.26,.8),dt*9.5)
	var traction:=grip*(10.7+.0015*v*v)*(1.0+downforce)*wheel_load
	# Drive axle load and speed determine how much torque reaches the road.
	var layout:String=spec.get("drive_type","RWD")
	var driven:=1.
	if layout=="FWD":driven=load_front
	elif layout=="RWD":driven=1.-load_front
	var capacity:=traction*minf(1.,driven*1.63)
	slip_ratio=move_toward(slip_ratio,maxf(0.,accel-capacity)/maxf(1.,capacity),dt*3.6)
	if throttle>.05 and not braking:
		accel=minf(accel,capacity+(6.2 if boosting else 0.))
	elif not braking and v>2.:
		accel-=signf(speed)*(.22+.77*engine_rpm)
	if input.z>.1 and v>3. and assist>0.:accel=maxf(accel,-traction*1.07)
	var turn:=speed*tan(wheel_angle)/float(spec.wheelbase)
	# Yaw rate is limited by the lateral grip actually available, so the tyres never ask for more than the road can give.
	var max_spin:=minf(2.0,traction/maxf(v,5.0))
	turn=clampf(turn,-max_spin,max_spin)
	if handbrake:turn*=1.3
	if lift>.22:turn*=.18
	yaw_rate=lerpf(yaw_rate,-turn,1-exp(-dt*(5.6 if handbrake else 9.6)))
	# Slip angles per axle and combined traction.
	tire_slip=atan2(sideways,maxf(3.0,v))
	var available:=sqrt(maxf(.08,1.0-pow(clampf(accel/traction,-.91,.91),2)))
	var axle_speed:=yaw_rate*float(spec.wheelbase)*.5
	var steer_slip:=wheel_angle*signf(speed)*clampf(v/4.0,0,1)
	var front_slip:=atan2(sideways-axle_speed,maxf(v,3.0))-steer_slip
	var rear_slip:=atan2(sideways+axle_speed,maxf(v,3.0))
	slip_front=front_slip
	slip_rear=rear_slip
	var front:=-tyre_curve(front_slip)*load_front
	var rear:=-tyre_curve(rear_slip)*(1.0-load_front)*(.2 if handbrake else 1.0)
	var side_force:float=(front+rear)*traction*available
	if handbrake:side_force*=.56
	if lift<=.22:
		velocity+=(forward*clampf(accel,-traction*1.25,traction+float(boosting)*6.2)+lateral*side_force)*dt
		# Extra low-speed lateral damping: removes wobble while parking.
		if v<2.5 and throttle<.08 and input.z==0:
			velocity=velocity.move_toward(Vector3.ZERO,dt*3.8)
		else:
			var grip_kill:=lateral*velocity.dot(lateral)*dt*clampf(0.9-v*.02,0.2,0.9)*(1.0 if not handbrake else .2)
			velocity-=grip_kill
	heading+=yaw_rate*dt
	# Driver assists: self-align the nose with the direction of travel and counter-steer into slides.
	if not handbrake and speed>4:
		heading-=clampf(tire_slip,-.6,.6)*dt*(.7+assist*.9)*(1.25-throttle*.4)
	if absf(tire_slip)>.8 and speed>4 and not handbrake:
		heading=lerp_angle(heading,atan2(-velocity.x,-velocity.z),dt*5)
	var sliding:=speed>8. and lift<.12 and not sand and crash_cd<=0. and absf(yaw_rate)>.09 and absf(tire_slip)>(.075 if handbrake else .18)
	slide_time=slide_time+dt if sliding else 0.
	drift=slide_time>.1
	if drift:drift_time+=dt
	squeal=clampf((absf(tire_slip)-.08)*3.2,0.0,1.0)*(1.0 if not sand else .4)
	wheel_spin_rate=move_toward(wheel_spin_rate,speed/wheel_y(),dt*30.0) if wheel_y()>0 else 0.0
	# Integrate and project onto the road spline.
	var p:Vector3=car.position+velocity*dt
	if free_map:
		var moved:Vector3=free_map.stunts.drive(self,p,dt,input)
		distance_delta=moved.distance_to(car.position)
		travelled+=distance_delta
		car.position=moved
		pitch=lerpf(pitch,clampf(accel*.0026,-.037,.029),dt*8.)
		lean=lerpf(lean,clampf(-side_force*.005,-.063,.063),dt*8.)
		if not free_map.stunts.oriented:car.rotation.y=heading
		car.shell.rotation=Vector3(pitch,0,lean)
		map_suspension(dt)
		car.animate(speed,-wheel_angle,braking,dt)
		engine_rpm=lerpf(engine_rpm,clampf(.18+vr*5.5-(gear-1)*.9+throttle*.06,.14,1.),dt*10.)
		return
	if open_coast and lift<1.:
		var steps:=clampi(ceili(velocity.length()*dt/.55),1,6)
		p=car.position
		for j in steps:p=road.resolve(self,p+velocity*dt/steps)
	var old:=along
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
	# Clearance is measured to the outer corner, including the nose during a slide.
	var reach:=2.51 if spec.body=="mustang" else (2.28 if spec.body=="sport" else 2.12)
	var half_width:=1.025 if spec.body in ["mustang","sport"] else .976
	var span:=absf(forward.dot(right))*reach+absf(lateral.dot(right))*half_width
	var boundary:=7.49-span
	var low:=minf(-boundary,path-3.67)
	var high:=maxf(boundary,path+3.67)
	# In the countryside valley the right side is open: the car may roll off the
	# tarmac onto the grassy slope and back up again.
	if road.has_method("valley") and road.valley(along)>.5:high=maxf(high,34.0)
	if open_coast:
		# Keep the beach, river and slopes reachable within the terrain ribbon.
		low=-36.
		high=48.
	if offset<low or offset>high:
		var normal:Vector3=right*(1.0 if offset<low else -1.0)
		crash(normal,absf(velocity.dot(normal)))
		offset=clampf(offset,low,high)
		yaw_rate+=signf(velocity.dot(normal))*.35
	var gate_hit:bool=road.gate and absf(road.delta(along,road.length*.47))<2.8 and offset>-.5 and offset<8.45
	var shop_hit:bool=not road.shop and absf(road.delta(along,road.length*.457))<2.8 and absf(offset-road.bypass(road.length*.457))<4.93
	if gate_hit or shop_hit:
		var stop_at:float=road.length*(.47 if gate_hit else .457)
		var side:=signf(road.delta(old,stop_at))
		if is_zero_approx(side):side=-1.
		crash(tangent*side,maxf(0.,-velocity.dot(tangent)*side))
		along=stop_at+side*2.8
		distance_delta=road.delta(along,old)
	wrong_way=forward.dot(tangent)<-.35
	recover=recover+dt if wrong_way and speed<2 else 0.0
	# Vertical: ramp launch, ballistic travel and landing.
	var base:Vector3=road.pos(along,offset)
	var ramp_h:float=road.rest_height(along,offset)
	var ground:float=road.ground_offset(along,offset)
	var floor_y:=base.y+ground
	if airborne:lift+=car.position.y-.024-lift-floor_y
	if not airborne and ramp_h>1.1 and v>12 and ramp_h>=road.rest_height(along+1,offset) and not jump_spot:
		airborne=true; bounce=clampf(v*.193,3,9);jump_spot=true;jumps+=1
	if along/road.length>.05:jump_spot=false
	if airborne:
		bounce-=17.2*dt
		lift+=bounce*dt
		if lift<=0:airborne=false;lift=0;bounce=0;shake=maxf(shake,.23);velocity*=.985
	car.position=Vector3(base.x,floor_y+.024+lift,base.z)
	suspension(dt,base.y+ground-ramp_h,ramp_h)
	var grade:float=asin(clampf(road.tangent(along).y*forward.dot(tangent),-.32,.32))
	var bank:=0.0
	if absf(offset)>7.7 and (open_coast or road.valley(along)>.1):
		var slope:float=atan2(road.ground_offset(along,offset+.8)-road.ground_offset(along,offset-.8),1.6)
		bank=slope*right.dot(lateral)
		grade+=slope*right.dot(forward)
		velocity-=right*sin(slope)*dt*9.81
	lateral_g=clampf(side_force*1.0,-1.3,1.3)
	pitch=lerpf(pitch,grade+clampf(accel*.0032,-.05,.038)+bounce*.012,dt*9)
	body_roll=lerpf(body_roll,clampf(-yaw_rate*v*.0042-lateral_g*.045,-.13,.13),dt*8)
	lean=body_roll+bank
	car.rotation=Vector3(pitch,heading,lean)
	car.shadow.visible=lift<.08
	car.shadow.rotation=Vector3(grade-pitch,0,-lean)
	car.animate(speed,-wheel_angle,braking,dt)
	engine_rpm=lerpf(engine_rpm,clampf(.18+vr*5.5-(gear-1)*.9+throttle*.06,.14,1.0),dt*10)
	if not open_coast and recover>3:place(along)

func map_suspension(dt:float)->void:
	# Sample the streamed height field at each hub without four physics queries.
	# The stunt solver and parking decks already provide their own contact frame.
	var flight:bool=free_map.stunts.air
	var terrain:bool=not flight and not free_map.stunts.oriented and free_map.task!=4
	var rest:=wheel_y()
	var total:=0.
	var force:=clampf(1300./float(spec.mass),.76,1.24)
	for i in 4:
		var hub:Node3D=car.wheels[i]
		var travel:=hub.position.y-rest
		var target:=-.078 if flight else 0.
		if terrain:
			var foot:Vector3=car.transform*Vector3(hub.position.x,0.,hub.position.z)
			target=clampf(float(free_map.wheel_ground(Vector2(foot.x,foot.z)))+.004-foot.y,-.09,.09)
		var opposite:Node3D=car.wheels[i^1]
		var bar:float=(opposite.position.y-hub.position.y)*38.
		spring[i]+=((target-travel)*268.*force+bar-spring[i]*27.)*dt
		hub.position.y=rest+clampf(travel+spring[i]*dt,-.092,.073)
		total+=hub.position.y-rest
	compression=lerpf(compression,0. if flight else total*.25,minf(dt*13.,1.))
	car.shell.position.y=.009+compression-.038*clampf(free_map.stunts.landing,0.,1.)

func wheel_y()->float:
	return car.wheel_y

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
		var travel:=wheel.position.y-wheel_y()+.001
		var anti_roll:float=(car.wheels[i^1].position.y-wheel.position.y)*53.0
		spring[i]+=((dist-travel)*215+anti_roll-spring[i]*25)*dt
		wheel.position.y=clampf(wheel.position.y+spring[i]*dt,wheel_y()-.142,wheel_y()+.141)
		sum+=travel
	compression=lerpf(compression,sum*.25,dt*11)
	wheel_load=lerpf(wheel_load,clampf(.99+compression*.55-maxi(0,3-contact)*.055,.76,1.09),dt*10)
	car.shell.position.y=compression+.02
	if spec.body=="mustang":
		# Bump stops keep the outer tyre shoulder below the lip, even at full steering lock.
		for i in 4:
			var wheel:Node3D=car.wheels[i]
			var top:float=wheel_y()+car.shell.position.y+.022
			if wheel.position.y>top:
				wheel.position.y=top
				spring[i]=minf(0.,spring[i])
