extends Node3D
const Car=preload("res://vehicle/car.gd")
var cars:Array[Node3D]=[]
var distances:Array[float]=[]
var police:Node3D
var van:Node3D
var blue:Node3D
var rival:Node3D
var track:Node3D
var gate:Node3D
var flood_lane:MeshInstance3D
var lamps:StandardMaterial3D
var lanes:=[-5.15,5.2,1.91,-1.76,5.24,-5.18]
var forward:=[1,-1,-1,1,-1,1]
var reach:=200.
var pass_by:=Vector2.ZERO
var projected:Dictionary={}
var streaks:Dictionary={}

func exposure(cam:Camera3D,strength:float)->void:
	if strength<=.001 and projected.is_empty():return
	var view:=cam.get_camera_projection()*Projection(cam.global_transform.affine_inverse())
	for car in cars:
		var mesh:MeshInstance3D=car.body_mesh
		if strength<=.001 or not car.visible or cam.global_position.distance_squared_to(car.global_position)>1600. or cam.is_position_behind(car.global_position):
			mesh.material_overlay=null
			projected.erase(car)
			continue
		if not streaks.has(car):
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://vehicle/velocity.gdshader")
			streaks[car]=mat
		if projected.has(car):
			streaks[car].set_shader_parameter("previous",projected[car])
			streaks[car].set_shader_parameter("strength",strength)
			mesh.material_overlay=streaks[car]
		projected[car]=view*Projection(mesh.get_global_transform_interpolated())

func build(game:Node)->void:
	track=game.road
	town_specs=game.specs
	for i in 10:
		var car:=Car.new()
		add_child(car)
		var spec:String=["hatch","rally","sedan","suv","luxury","pickup","coupe","utility",game.profile.data.car,game.profile.data.car][i]
		car.build(game.specs[spec],["ffb126","015886","8d1421","fefbf9","ffbb26","25324c","182545","ffdfb0","54eeff","b8b5ff"][i],false)
		car.animate(0,0,false,0)
		if i<6:
			cars.append(car)
			distances.append(0)
		elif i==6:police=car
		elif i==7:van=car
		else:
			# Replays only need one translucent silhouette. Exclude the contact
			# shadow quad and merge wheel and body materials into one surface.
			var shape:=SurfaceTool.new()
			shape.begin(Mesh.PRIMITIVE_TRIANGLES)
			for piece in car.find_children("*","MeshInstance3D",true,false):
				piece.visible=false
				if piece==car.shadow:continue
				var local:Transform3D=car.global_transform.affine_inverse()*piece.global_transform
				for part in piece.mesh.get_surface_count():
					shape.append_from(piece.mesh,part,local)
			var echo_mesh:=MeshInstance3D.new()
			echo_mesh.mesh=shape.commit()
			var ink:=ShaderMaterial.new()
			ink.shader=preload("res://vehicle/echo.gdshader")
			ink.set_shader_parameter("hue",Color("41f6ff") if i==8 else Color("bf92ff"))
			echo_mesh.material_override=ink
			echo_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.add_child(echo_mesh)
			if i==8:blue=car
			else:rival=car
		car.visible=false
	var g:RefCounted=track.g
	lamps=g.mat("goal","ffad29",.24,0,1.6)
	for s in [-1,1]:
		g.rod("goal",Vector3(6.5*s,.12,0),Vector3(6.5*s,5,0),.11)
		g.box("goal",Vector3(5.78*s,5,0),Vector3(1.5,.18,.17))
		for level in [1.1,2.1,3.1]:
			for slope in [-1.,1.]:
				g.rod("goal",Vector3(s*6.41,level+slope*.38,0.),Vector3(s*5.8,level,0.),.085)
		g.rod("goal",Vector3(0,4.7,0),Vector3(s*1.28,5.25,0),.179)
	gate=g.finish(self,"Dispatch gate")
	# Crossing the marked sheet of water costs momentum in the storm rematch.
	g.mat("standing_water","457692",.065,.41)
	for row in 9:
		var width:float=6.95*sqrt(1.-pow((row-4.)/4.6,2.))
		g.box("standing_water",Vector3(0,.019,(row-4)*.78),Vector3(width,.02,.78))
	for i in 10:
		g.box("goal",Vector3(i*.71-3.2,.088,3.64),Vector3(.39,.05,.17))
	flood_lane=g.finish(self,"Flooded lane")
	flood_lane.visible=false

func lighting(sky:Texture2D,daylight:float,wet:float,sun_dir:Vector3)->void:
	for car in cars+[police,van]+extras:
		for mat in car.coatings:
			mat.set_shader_parameter("scenery",sky)
			mat.set_shader_parameter("daylight",daylight)
			mat.set_shader_parameter("wetness",wet)
			mat.set_shader_parameter("sun_dir",sun_dir)

func reset(d:float)->void:
	projected.clear()
	reset_impacts()
	cruise.resize(6)
	for i in 6:cruise[i]=11.+(i%3)*3.
	for extra in extras:extra.visible=false
	for car in cars:car.body_mesh.material_overlay=null
	for i in cars.size():
		distances[i]=d+[36,74,156,227,302,405][i]
		cars[i].visible=false
	blue.visible=false;rival.visible=false;van.visible=false;police.visible=false

# Reuse the coastal traffic pool on the two nearest through roads. Offsetting
# east-west traffic by 75 m keeps opposing flows clear at 600 m junctions.
const Lanes=preload("res://world/lanes.gd")
var phase_m:=38.
var town_specs:Dictionary={}
var extras:Array[Node3D]=[]
var busy:=false
var delay:=PackedFloat32Array()
var flow:=PackedFloat32Array()
var recoil:=PackedVector3Array()
var displacement:=PackedVector3Array()
var stunned:=PackedFloat32Array()
var spin:=PackedFloat32Array()
var cruise:=PackedFloat32Array()

func reset_impacts()->void:
	recoil.resize(16)
	displacement.resize(16)
	spin.resize(16)
	stunned.resize(16)
	recoil.fill(Vector3.ZERO)
	displacement.fill(Vector3.ZERO)
	spin.fill(0.)
	stunned.fill(0.)
	for vehicle in cars+[police,van]+extras:
		vehicle.coatings[0].set_shader_parameter("damage",0.)

func settle(i:int,dt:float,parked:bool=false)->void:
	stunned[i]=maxf(0.,stunned[i]-dt)
	displacement[i]=(displacement[i]+recoil[i]*dt).limit_length(4.5)
	recoil[i]*=exp(-3.6*dt)
	if stunned[i]<=0. and not parked:
		displacement[i]=displacement[i].move_toward(Vector3.ZERO,dt*1.35)
		spin[i]=move_toward(spin[i],0.,dt*.43)

func collide(i:int,vehicle:Node3D,state:RefCounted,motion:Vector3)->void:
	var separation:Vector3=state.car.position-vehicle.position
	if absf(separation.y)>1.32 or separation.length_squared()>32.:return
	separation.y=0.
	var front:=Vector3(sin(state.heading),0.,cos(state.heading))
	var axis:=vehicle.basis.z
	axis.y=0.
	axis=axis.normalized()
	var closest:=separation
	for t in [-1.,0.,1.]:
		var delta:Vector3=separation+front*t*state.car.axle
		delta-=axis*clampf(delta.dot(axis),-vehicle.axle,vehicle.axle)
		if delta.length_squared()<closest.length_squared():closest=delta
	var depth:=1.92-closest.length()
	if depth<=0.:return
	var normal:=closest.normalized() if not closest.is_zero_approx() else -axis
	# Separate both bodies even when their closing speed has reached zero.
	var shift:=normal*minf(.42,depth*.5)
	state.car.position+=shift
	displacement[i]-=shift
	vehicle.position-=shift
	var closing:float=(motion+recoil[i]-state.velocity).dot(normal)
	if closing<=0.:return
	var before:Vector3=state.velocity
	if closing>1.8:state.crash(normal,closing)
	var impulse:=normal*closing*.58
	state.velocity=before+impulse
	recoil[i]-=impulse.limit_length(18.)
	state.yaw_rate+=clampf(front.cross(normal).y*closing*.026,-.62,.62)
	if closing<1.8:return
	stunned[i]=minf(2.6,.6+closing*.086)
	spin[i]=clampf(axis.cross(normal).y*closing*.031,-.56,.56)
	var side:=vehicle.basis.inverse()*normal
	var panel:=Vector4.ZERO
	panel[(0 if side.z<0 else 1) if absf(side.z)>absf(side.x) else (2 if side.x<0 else 3)]=1.
	vehicle.coatings[0].set_shader_parameter("panels",panel)
	vehicle.coatings[0].set_shader_parameter("damage",minf(.95,closing*.052))
var signals:MultiMeshInstance3D
var junction:Vector2
var light_state:=-1

# One shared draw for all four approaches. Each half-cycle includes an
# amber interval and an all-red clearance before the other axis opens.
func update_signals(world:Node3D,hub:Vector2,driver:Vector2)->void:
	var active:bool=not world.low and hub.distance_squared_to(driver)<142.*142.
	if signals:signals.visible=active
	if not active:return
	if not signals:
		signals=MultiMeshInstance3D.new()
		signals.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(signals)
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=BoxMesh.new()
		batch.instance_count=20
		signals.multimesh=batch
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		signals.material_override=mat
	var t:=fposmod(phase_m,150.)
	var state:=(0 if phase_m<150. else 3)+(2 if t<108. else (1 if t<132. else 0))
	if junction==hub and state==light_state:return
	junction=hub
	light_state=state
	var mm:=signals.multimesh
	for i in 4:
		var b:=Basis(Vector3.UP,i*PI*.5)
		var corner:=hub+Vector2(b.z.x,b.z.z)*14.4-Vector2(b.x.x,b.x.z)*9.65
		var base:Vector3=world.surface(corner)
		var lamp:=base+Vector3.UP*3.46
		var k:=i*5
		mm.set_instance_transform(k,Transform3D(b*Basis.from_scale(Vector3(.13,3.3,.13)),base+Vector3.UP*1.65))
		mm.set_instance_color(k,Color("586164"))
		mm.set_instance_transform(k+1,Transform3D(b*Basis.from_scale(Vector3(.52,1.42,.38)),lamp))
		mm.set_instance_color(k+1,Color("192124"))
		var lit:=state%3 if i%2==int(state>=3) else 0
		for j in 3:
			mm.set_instance_transform(k+2+j,Transform3D(b*Basis.from_scale(Vector3(.3,.3,.06)),lamp+b.z*.21+Vector3.UP*(1-j)*.43))
			mm.set_instance_color(k+2+j,[Color("ff3524"),Color("ffae12"),Color("23ed98")][j] if j==lit else Color("343b3c"))


# Per-car following distance. Through traffic gets priority over side streets.
func approach(index:int,driver:Vector2,dt:float,velocity:Vector2=Vector2.ZERO)->void:
	var vehicle:=street_pool[index]
	if not vehicle.visible or dt<=0.:return
	var here:=Vector2(vehicle.position.x,vehicle.position.z)
	var axis:=Vector2(-vehicle.basis.z.x,-vehicle.basis.z.z).normalized()
	var gap:=32.
	if signals and signals.visible:
		var to_centre:=junction-here
		var distance:=to_centre.dot(axis)
		var light:=light_state%3 if int(absf(axis.x)>.71)==int(light_state>=3) else 0
		if light!=2 and distance>13. and absf(to_centre.cross(axis))<8.5:
			if light==0 or distance>17.+flow[index]*.72:
				gap=minf(gap,distance-10.9)
	var delta:=driver-here
	if absf(delta.cross(axis))<2.16 and delta.dot(axis)>0.:
		gap=minf(gap,delta.dot(axis))
	var eta:=clampf(delta.dot(axis)/maxf(1.,flow[index]-velocity.dot(axis)),0.,1.65)
	if delta.dot(axis)>0. and absf((delta+velocity*eta).cross(axis))<2.65:
		gap=minf(gap,delta.dot(axis)-maxf(0.,-velocity.dot(axis))*.52)
	for other in street_pool:
		if other==vehicle or not other.visible:continue
		var diff:=Vector2(other.position.x,other.position.z)-here
		if diff.length_squared()>1024. or diff.dot(axis)<=0.:continue
		var facing:=Vector2(-other.basis.z.x,-other.basis.z.z)
		if absf(facing.dot(axis))<.55 and absf(axis.x)>.76:
			# Yield when crossing traffic will reach this lane first.
			var crossing:=diff.dot(axis)/maxf(4.,flow[index])
			var predicted:=diff+facing*12.*crossing
			if absf(predicted.cross(axis))<4.6:gap=minf(gap,diff.dot(axis))
		if absf(diff.cross(axis))<2.1:gap=minf(gap,diff.dot(axis))
	var target:=minf(12.,maxf(0.,gap-5.9)*.94)
	if stunned[index]>0.:target=0.
	flow[index]=move_toward(flow[index],target,dt*(9. if target<flow[index] else 3.1))
	delay[index]=fposmod(delay[index]+(12.-flow[index])*dt,300.)


func populate()->void:
	if not extras.is_empty():return
	for i in 8:
		var car:=Car.new()
		add_child(car)
		car.build(town_specs[["trail","exotic","rally","sedan","pickup","coupe","suv","luxury"][i]],["b0bbb9","365047","ac503c","d4ccc1","304c6b","ba2119","9a998d","382433"][i],false)
		car.visible=false
		extras.append(car)
		street_pool.append(car)

var street_pool:Array[Node3D]=[]

func enter_district(city:int)->void:
	# The two mission vehicles are available during open-world driving.
	if street_pool.is_empty():
		street_pool.assign(cars)
		street_pool.append(police)
		street_pool.append(van)
	reset_impacts()
	delay.resize(16)
	flow.resize(16)
	delay.fill(0.)
	flow.fill(12.)
	phase_m=18.+posmod(city*29,62)
func city_traffic(state:RefCounted,world:Node3D,dt:float,benchmark:bool=false)->void:
	gate.visible=false
	flood_lane.visible=false
	pass_by=Vector2.ZERO
	visible=true
	var driver:=Vector2(state.car.position.x,state.car.position.z)
	var town:int=world.nearest(driver)
	var centre:Vector2=world.centre(town)
	var hub:=Lanes.origin(world,town)
	var downtown:=driver.distance_squared_to(hub-Vector2(0,120))<87000.
	phase_m=fposmod(phase_m+dt*12.,300.)
	if street_pool.is_empty():enter_district(town)
	update_signals(world,hub,driver)
	if downtown and not world.low:populate()
	for i in street_pool.size():
		var car:=street_pool[i]
		if i>=12 and (not busy or not downtown):
			car.visible=false
			continue
		var parked:=i==4 or i==5
		var axis:=Vector2.UP if i<2 or (i>=6 and i<10) or i in [12,13] else Vector2.RIGHT
		if i%2:axis=-axis
		var side:=axis.orthogonal()
		var along:=driver.dot(axis)
		var phase:=phase_m+((-105. if i==7 else 57.) if i>=6 else (75. if i>=2 else 0.))
		var lane:=snappedf(driver.dot(side),600.)-(2. if i>=6 else 5.75)
		if i>=8:
			phase=phase_m+float([126.,-48.,34.,-22.,-73.,104.,-97.,78.][i-8])
			lane=(hub if i<10 or i in [12,13] else hub-Vector2(0.,120.)).dot(side)-2.
		if not parked:
			approach(i,driver,dt,Vector2(state.velocity.x,state.velocity.z))
			phase-=delay[i]
		var q:=axis*(phase+snappedf(along-phase,300.))+side*lane
		var depth:=hub.y-q.y
		var x:=q.x-hub.x
		if not parked and axis.y!=0. and absf(x)<8. and depth>0. and depth<240.:
			q=hub+Lanes.lane_point(town,depth,x)
			axis=(Lanes.lane_point(town,depth-axis.y*.5,x)-Lanes.lane_point(town,depth+axis.y*.5,x)).normalized()
		if parked:
			q=centre+Vector2(40.2 if i==4 else 79.8,101.)
			axis=Vector2.UP
			if centre==Vector2(-2400,0) and driver.y>205.:
				q=centre+(Vector2(-6.98,280.) if i==4 else Vector2(6.98,316.))
				if i==5:axis=Vector2.DOWN
			if centre==Vector2(-2400,0) and driver.y>475. and driver.y<830.:
				q=Vector2(-2374.65 if i==4 else -2368.45,650.)
				axis=Vector2.UP
		settle(i,dt,parked)
		q+=Vector2(displacement[i].x,displacement[i].z)
		var diff:=driver-q
		var dist:=diff.length()
		var was_visible:=car.visible
		var reserve:int=world.Trips.kind(q)
		var interior:=reserve!=0 and absf(q.x-(3300. if reserve==1 else -3300.))<290. and absf(q.y-(-3600. if reserve==1 else 0.))<590.
		car.visible=not interior and world.Boundary.margin(q)>68. and (parked or world.task not in [4,5,6]) and (i<6 or (downtown if i>=8 else driver.distance_squared_to(centre)<250000.)) and dist<(64. if world.low else 139.) and (not world.low or i<2)
		if not car.visible:continue
		var v:=0. if parked else flow[i]
		var direction:=Vector3(axis.x,0,axis.y)
		car.position=world.surface(q,.008)
		car.rotation=Vector3(atan(world.height(q.y+axis.y)-world.height(q.y)),atan2(-axis.x,-axis.y)+spin[i],0.)
		if not was_visible:car.reset_physics_interpolation()
		if dist<72.:car.animate(v,0,not parked and v<10.,dt)
		for wheel in car.wheels:wheel.visible=dist<72. or i in [6,7]
		if dt==0. or benchmark:continue
		# A parked chassis is solid, but makes no passing engine noise.
		var loudness:=0. if parked else clampf(1.-dist/36.,0,1)
		if loudness>pass_by.x:pass_by=Vector2(loudness*loudness,signf(diff.dot(axis))*(state.velocity.dot(direction)-v)*.55)
		if dist<5.7:collide(i,car,state,direction*v)

func lane_at(i:int)->float:
	var x:float=lanes[i]
	var frac:float=fposmod(distances[i],track.length)/track.length
	if track.valley(distances[i])>.5:
		x=signf(x)*(3.85 if absf(x)>3. else 1.42)
	if track.flooding and frac>.85 and frac<.95:
		x=track.bypass(frac*track.length)+signf(x)*1.65
	elif frac>.026 and frac<.044 and x>3:x=1.45
	return x

func traffic(state:RefCounted,dt:float,run:RefCounted,start:float,benchmark:bool)->void:
	if signals:signals.hide()
	var d:float=state.along
	pass_by=Vector2.ZERO
	for i in cars.size():
		var car:=cars[i]
		var sign_z:int=forward[i]
		settle(i,dt)
		var target:=11.+(i%3)*3.
		var ahead:float=track.delta(d,distances[i])*sign_z
		if ahead>0. and ahead<50. and absf(state.offset-lane_at(i))<2.36:
			target=minf(target,maxf(0.,ahead-5.8-maxf(0.,-state.speed*sign_z)*.65)*.89)
		for j in cars.size():
			if j==i or forward[i]!=forward[j]:continue
			var gap_to_car:float=track.delta(distances[j],distances[i])*sign_z
			if gap_to_car>0. and gap_to_car<32. and absf(lane_at(i)-lane_at(j))<2.1:
				target=minf(target,maxf(0.,gap_to_car-5.8))
		if stunned[i]>0.:target=0.
		cruise[i]=move_toward(cruise[i],target,dt*(11. if target<cruise[i] else 3.))
		var v:float=sign_z*cruise[i]
		distances[i]+=v*dt
		var gap:float=track.delta(distances[i],d)
		if gap< -76 or gap>470:
			distances[i]=d+210+i*32
			gap=210+i*32
		var newly_visible:=not car.visible
		car.visible=gap<reach and not benchmark
		if not car.visible:continue
		var x:=lane_at(i)
		var loudness:=clampf(1.-absf(gap)/36.,0,1)
		if loudness>pass_by.x:pass_by=Vector2(loudness*loudness,signf(gap)*(state.speed-v)*.55)
		car.position=track.pos(distances[i],x,.036)+displacement[i]
		car.basis=track.orient(distances[i])*Basis(Vector3.UP,(PI if sign_z<0 else 0.)+spin[i])
		if newly_visible:car.reset_physics_interpolation()
		if absf(gap)<68:car.animate(absf(v),0,target<cruise[i] or stunned[i]>0.,dt)
		for w in car.wheels:w.visible=absf(gap)<(42. if reach<150. else 64.)
		if dt>0. and state.lift<1.1 and state.grace<=0.:
			collide(i,car,state,track.tangent(distances[i])*v)
	gate.visible=run.index>=0
	flood_lane.visible=run.storm
	if gate.visible:
		var goal:float=start+run.goal()
		var lane:float=track.bypass(goal) if track.flooding else 0
		if run.storm:
			lane=run.storm_lane()
			flood_lane.position=track.pos(goal,-lane,.022)
			flood_lane.basis=track.orient(goal)
		gate.position=track.pos(goal,lane,.02)
		gate.basis=track.orient(goal).scaled_local(Vector3(.53,1.,1.) if run.storm else Vector3.ONE)
	blue.visible=run.index==3 and run.role==1
	if blue.visible:
		run.leg.playback(run.elapsed,blue)
		state.ghost_target=blue.position
		if blue.position.distance_to(state.car.position)<3.35:blue.visible=false
	rival.visible=run.rival.count_frames()>0 and run.elapsed*20<run.rival.count_frames()
	if rival.visible:
		run.rival.playback(run.elapsed,rival)
		if rival.position.distance_to(state.car.position)<3.35:rival.visible=false
	police.visible=run.index==3
	if police.visible:
		var f:float=start+(run.distance-13 if run.role==0 else run.chase)
		police.position=track.pos(f,-1.7)
		police.basis=track.orient(f)
		police.animate(absf(state.speed),0,false,dt)
	van.visible=run.index==2
	if van.visible:
		var z:float=start+(130.0 if not run.rescued else maxf(130,run.distance-9))
		var van_lane:=lerpf(5.0,float(track.bypass(z))-1.1,smoothstep(130,166,run.distance))
		van.position=track.pos(z,van_lane)
		van.basis=track.orient(z)
		van.animate(absf(state.speed) if run.rescued else 0.,0,false,dt)
