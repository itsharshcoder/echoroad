extends SceneTree
var failed:=false

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		print("FAIL ",what)

func _initialize()->void:
	verify.call_deferred()

func verify()->void:
	var game=load("res://drive.tscn").instantiate()
	game.review=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.update_heat_limit(2)
	for i in 5:game.update_heat_limit(0)
	check(game.heat_limit,"Auto holds through transient cooling")
	game.update_heat_limit(1)
	check(not game.heat_limit,"Auto releases after sustained cooling")
	var narrow:=Rect2(3.06,-.5,.03,1.)
	check(is_equal_approx(game.camera_hit(Vector2.ZERO,Vector2(6.,0.),narrow),.51),"thin camera obstacle")
	check(game.camera_hit(Vector2(0.,2.),Vector2(6.,0.),narrow)==1.,"parallel camera miss")
	check(game.camera_hit(Vector2(3.07,0.),Vector2(-6.,0.),narrow)==0.,"camera starts inside")
	check(game.boom_step(1.,.3,.008)==.3,"immediate camera contraction")
	var half:float=game.boom_step(.3,1.,1./120.)
	check(is_equal_approx(game.boom_step(half,1.,1./120.),game.boom_step(.3,1.,1./60.)),"camera release independent of refresh")
	var trips:=preload("res://world/trips.gd").new()
	trips.anticipate(trips.RIDGE)
	trips.join_grid()
	for point:Vector2 in [trips.RIDGE,trips.RIDGE+Vector2(66.,120.),trips.RIDGE+Vector2(-300.,600.)]:
		check(absf(trips.sample_grid(point)-trips.raised(point))<.0001,"threaded terrain agrees with physics")
	game.apply_render_budget(true,false)
	check(game.high_refresh and game.refl_viewport.size.x<=320,"high refresh reflection budget")
	game.apply_render_budget(false,false)
	var m=game.motor
	var road=game.road
	var data=game.profile.data
	var run=game.run
	print("Track ",road.length)
	var hotels=road.get_node("Hillside hotels")
	game.start(0)
	check(game.dawn>.95 and road.route_road.get_shader_parameter("residual_water")>.9,"dawn after rain")
	game.start(-1)
	check(road.town_chunks.size()>=6 and road.length*.3625>=1000,"river length and town batching")
	check(game.driver.full_mesh!=null,"Suri body")
	game.driver.set_detail(0)
	check(game.driver.body_mesh.mesh==game.driver.mobile_mesh,"low model")
	check(not game.driver.cabin.visible and game.driver.wheels[0].mesh==game.driver.simple_wheel,"Low cabin and wheels")
	game.driver.set_detail(2)
	check(game.driver.body_mesh.mesh==game.driver.full_mesh,"restore high model")
	check(game.driver.cabin.visible and game.driver.cabin.mesh.get_surface_count()>=3,"cockpit materials")
	check(game.driver.wheel_overlays.size()==4 and game.driver.wheel_overlays[0].visible,"separate blur overlays")
	check(road.boats.instance_count==road.moorings.size() and road.boats.instance_count>=3,"anchored boats")
	check(game.driver.wheels[0].mesh==game.driver.forged and game.driver.forged.get_surface_count()>=5,"forged rims")
	check(game.camera.current and game.sun.visible and game.env.sky!=null,"live camera sun and sky")
	check(road.shop_fronts.size()>20 and road.lanterns.size()==5,"market light pool")
	check(road.g.mats.cedar.get_shader_parameter("canopy")!=null,"cedar canopy")
	# New rendering, audio and asset checks.
	check(ResourceLoader.exists("res://assets/tex/cobblestone_floor_08_diff_1k.jpg"),"photoscanned textures")
	for asset in ["cobblestone_floor_08","brick_wall_001","clay_roof_tiles_02","coast_sand_01","coast_land_rocks_01","leafy_grass","wood_planks","corrugated_iron_02","bark_brown_02"]:
		check(ResourceLoader.exists("res://assets/tex/"+asset+"_diff_1k.jpg") and ResourceLoader.exists("res://assets/tex/"+asset+"_nor_gl_1k.jpg"),"texture set "+asset)
	check(game.driver.coatings.size()>=2,"clearcoat paint and glass shaders")
	check(game.driver.wheels.size()==4,"four animated wheels")
	check(game.driver.wheels[0].mesh!=null,"wheel mesh built")
	check(game.road.water!=null and game.road.water.shader!=null,"water shader")
	check(game.frame_limit(120.,120)==120 and game.frame_limit(60.,120)==60 and game.frame_limit(90.,60)==60 and game.frame_limit(120.,30)==30,"requested frame limits")
	check(game.display_limit(-1.)==60 and game.display_limit(59.94)==60 and game.display_limit(90.)==90 and game.display_limit(144.)==120,"refresh caps")
	check(game.post_mat.shader!=null,"post process shader")
	var shutter_model=preload("res://vehicle/car.gd")
	check(shutter_model.shutter(59./3.6)==0. and is_zero_approx(shutter_model.shutter(60./3.6)),"clear through 60 km/h")
	check(shutter_model.shutter(61./3.6)>0. and shutter_model.shutter(61./3.6)<shutter_model.shutter(90./3.6) and shutter_model.shutter(90./3.6)<shutter_model.shutter(150./3.6) and shutter_model.shutter(200./3.6)==1.,"progressive capped blur")
	game.air.quality(2)
	game.air.update(road,road.lamps[0].d,1.,0.,0.,.4,21.)
	check(game.air.drops.visible and game.air.beams[0].visible,"rain and local lamp volume")
	game.air.quality(0)
	check(not game.air.drops.visible and not game.air.beams[0].visible,"Low skips volumes and 3D rain")
	game.air.quality(game.quality)
	check(game.refl_viewport.size.x>0,"planar reflection viewport")
	check((road.town_chunks[0].layers & 4) != 0 and (road.get_node("Coastal Highway").layers & 4) == 0,"reflections exclude asphalt")
	check(game.smoke_l!=null and game.smoke_r!=null,"smoke emitters")
	check(ResourceLoader.exists("res://audio/voice/intro_shift.ogg") and ResourceLoader.exists("res://audio/voice/tide_warn.ogg"),"voice lines")
	check(ResourceLoader.exists("res://audio/sfx/horn.ogg") and ResourceLoader.exists("res://audio/sfx/rain.ogg") and ResourceLoader.exists("res://audio/sfx/waves.ogg"),"sound effects")
	check(ResourceLoader.exists("res://audio/sfx/river.ogg"),"river ambience loop")
	# Countryside valley, scanned models, skies and wildlife.
	check(ResourceLoader.exists("res://assets/models/rock_09/rock_09_2k.gltf") and road.props.has("rock") and road.props.has("lamp") and road.props.has("bench") and road.props.has("crate"),"scanned models instanced")
	check(road.valley(road.length*.15)>.9 and road.valley(road.length*.02)<.05 and road.valley(road.length*.455)<.05,"valley district bounds")
	check(road.river!=null and road.river.mesh!=null and road.river_mat!=null and road.river_mat.get_shader_parameter("flow")!=null,"river mesh and flow shader")
	check(road.cabins.instance_count==18,"wheel gondolas")
	for car in game.fleet.cars:check(car.coatings.size()==2 and car.shadow!=null,"traffic finish and shadow")
	check(game.birds!=null and game.birds.mm.size()>=3,"bird flocks")
	check(ResourceLoader.exists("res://assets/sky/belfast_sunset_puresky_2k.hdr") and ResourceLoader.exists("res://assets/sky/qwantani_night_puresky_2k.hdr"),"sky panoramas")
	check(road.terrain_rel(road.length*.15,14.0)<-1.0,"valley slope descends")
	game.world_time=160
	game.weather()
	check(game.sky_key==game.HDR_SUNSET,"sunset sky swap")
	game.world_time=610
	game.weather()
	check(game.sky_key==game.HDR_NIGHT,"night sky swap")
	road.apply_quality(2)
	check(hotels.visible and (hotels.layers & 4)!=0,"hotels in mirror pass")
	var joinery:Node3D=road.get_node("Market joinery")
	check(joinery.visible and road.g.mats.window.get_shader_parameter("interior"),"market detail on High")
	road.shop_lights(road.length*.52,1.)
	check(road.lanterns[0].visible,"pool illuminates night market")
	road.apply_quality(0)
	check(not hotels.visible,"Low excludes second skyline")
	check(not joinery.visible and not road.g.mats.window.get_shader_parameter("interior"),"cheap windows on Low")
	road.shop_lights(road.length*.52,1.)
	for lamp in road.lanterns:check(not lamp.visible,"no local lamps on Low")
	road.apply_quality(game.quality)
	game.world_time=120
	game.weather()
	check(game.sky_key==game.HDR,"day sky")
	game.world_time=0
	for time in [301,361,545]:
		game.world_time=time
		game.weather()
		check(road.flooding==(time==361) and (time!=301 or game.warning!=""),"tide timing")
	game.world_time=0
	game.command("settings")
	game.command("layout")
	game.hud.ratio=1
	game.hud.pointers[1]="gas"
	game.hud.touch(1,Vector2(1000,535),true,true)
	check(data.layout.has("gas"),"move pedal")
	game.command("defaults")
	game.command("back")
	check(data.layout.is_empty() and game.mode=="settings","reset pedal")
	game.command("jobs")
	game.command("job0")
	game.command("launch")
	check(game.mode=="drive" and run.index==0,"menu flow")
	for model in ["hatch","rally","sport"]:
		game.command(model)
		game.start(-1)
		game.hud.pointers[0]="gas"
		for i in 150:game.step_game(1.0/60)
		check(m.speed>8 and m.contact>=2,model+" drive and wheel contact")
		check(m.surface=="asphalt" and m.gear>=1,"surface and gearbox")
		game.hud.pointers[1]="nitro"
		game.hud.pointers[2]="right"
		for i in 12:game.step_game(1.0/60)
		check(m.nitro<1 and m.steer>.1,"simultaneous steering + boost")
		game.hud.pointers.clear()
		game.hud.pointers[1]="brake"
		var initial:float=m.speed
		for i in 38:game.step_game(1.0/60)
		check(m.speed<initial,"brake")
		game.command("pause")
		check(game.hud.pointers.is_empty(),"pause releases controls")
		game.command("rewind")
		check(run.rewind_used and run.distance<10,"rewind")
	check(run.daily("2026-04-05")==run.daily("2026-04-05"),"daily")
	for idx in 5:
		game.start(idx)
		print("Care before mission ",idx,": ",data.care," gate ",road.gate)
		for leg in (2 if idx==3 else 1):
			var f:=0
			var _h0:int=m.hits
			while game.mode=="drive" and run.role==leg and f<5400:
				var target:float=clampf(12.0+run.elapsed,12,18 if idx==2 else 21)
				var d:float=m.along+clampf(m.speed*.64,6,15)
				var lane:float=road.bypass(d)-1.4 if idx==2 and road.flooding else -1.6
				var vector:Vector3=road.pos(d,lane)-game.driver.position
				var angle:float=(-game.driver.basis.z).signed_angle_to(vector,Vector3.UP)
				game.hud.pointers[1]="gas" if m.speed<target else ""
				game.hud.pointers[2]=("left" if angle>0 else "right") if absf(angle)>.045 else ""
				game.step_game(1.0/60)
				if m.hits>_h0:
					print("  HIT frac %.3f offset %.2f speed %.1f care %d" % [m.along/road.length,m.offset,m.speed,int(data.care)])
					_h0=m.hits
				f+=1
			print("Mission ",idx," leg ",leg," ",run.reason," time ",run.elapsed," hits ",m.hits," distance ",run.distance)
		check(run.solved,"mission "+str(idx))
		if run.solved:
			if idx==0:
				check(run.cash==200,"first shift pays 200 HM")
				var dry=run.tape
				var record=data.best[run.name]
				game.command("storm")
				check(run.storm and run.rival==dry and run.storm_lane()<0 and run.par>0,"race the latest drive")
				var target:float=run.par
				m.velocity=Vector3(0,0,-20)
				m.offset=4.
				m.distance_delta=129.
				check(run.tick(8.,m,data)=="GATE" and run.missed==1 and m.velocity.length()<13.,"deep water slows car")
				game.weather()
				check(game.rain>.99 and run.storm_lane()>0,"storm builds and shifts gate")
				game.command("restart")
				check(run.rival==dry and run.missed==0 and run.elapsed==0.,"retry keeps reference")
				for k in 3:
					m.offset=run.storm_lane()
					m.distance_delta=run.goal()-run.distance+.1
					run.tick(target*.32,m,data)
				check(run.solved and run.missed==0 and run.cash>0 and data.best.shift_pass2==record,"storm win preserves dry record")
				game.command("restart")
				for k in 3:
					m.offset=run.storm_lane()
					m.distance_delta=run.goal()-run.distance+.1
					run.tick(target*.35,m,data)
				check(not run.solved and run.reason=="ECHO_WON" and run.cash==0,"storm loss")
			game.start(idx)
			check(run.rival.count_frames()>80,"tape read")
			run.rival.playback(1.1,game.fleet.rival)
			check(game.fleet.rival.position.distance_to(road.at(game.start_d))<24,"echo playback")
	game.start(1)
	m.hits=6
	check(run.tick(.02,m,data)=="FAIL" and run.reason=="SPILLED","spill")
	# Probe the entire tidal detour, including the two outer wheel tracks.
	for sample in range(84):
		var d:float=road.length*(.861+sample*.001)
		for side in [-1.6,0.,1.6]:
			var lane:float=road.bypass(d)+side
			m.place(d,lane)
			var forward:Vector3=road.pos(d+1.,road.bypass(d+1.))-road.pos(d-1.,road.bypass(d-1.))
			m.heading=atan2(-forward.x,-forward.z)
			var resolved:Vector3=road.resolve(m,m.car.position)
			check(resolved.distance_to(m.car.position)<.01,"rescue bypass obstructed at %.3f / %.1f"%[d/road.length,lane])
	game.start(2)
	road.flooding=true
	m.place(road.length*.9)
	m.tick(.016,Vector3.ZERO,false,false)
	check(run.tick(.02,m,data)=="FAIL" and run.reason=="FLOODED","flood")
	game.start(3,true)
	check(run.tick(8,m,data)=="FAIL","caught")
	game.start(-1)
	m.place(road.length*.027,4.2)
	m.velocity=-game.driver.basis.z*22
	for i in 90:m.tick(1./60,Vector3.ZERO,false,false)
	check(m.jumps==1,"jump")
	game.start(-1)
	m.velocity=-game.driver.basis.z*20
	for i in 32:m.tick(1./60,Vector3(-1,0,0),true,false)
	check(m.drift_time>0,"handbrake slide")
	var station_axis:Vector3=road.crossroad(62.)
	m.place(62.,-21.25)
	m.heading=road.orient(62.).get_euler().y
	m.velocity=-station_axis*15.
	m.grace=0.
	var shop_hits:int=m.hits
	road.resolve(m,m.car.position-station_axis*.32)
	check(m.hits>shop_hits and m.velocity.dot(station_axis)>=0.,"coastal fuel shop collision")
	m.place(road.length*.15,-13.)
	m.tick(1./60,Vector3.ZERO,false,false)
	check(m.offset< -12.,"coastal free drive reaches the river bank")
	m.place(road.length*.15,0.)
	m.velocity=-m.car.basis.z*18.
	m.drift_time=0.
	for j in 12:m.tick(1./60,Vector3.ZERO,false,false)
	check(not m.drift and m.drift_time==0.,"straight line is not a drift")
	# The countryside slope is real terrain: the car can leave the tarmac and sit on it.
	game.start(-1)
	m.place(road.length*.15,12.0)
	game.hud.pointers[0]="gas"
	for i in 40:game.step_game(1.0/60)
	check(absf(m.offset-12.0)<6.0 and not m.airborne and m.surface=="grass","valley slope drive")
	check(absf(m.car.position.y-road.land(m.along,m.offset).y)<.12 and m.car.position.y<road.at(m.along).y-.45,"slope contact height")
	game.hud.pointers.clear()
	game.start(-1)
	game.command("map")
	check(game.mode=="atlas","coastal map shows regions")
	game.command("map")
	game.race_started=true
	m.place(road.EXIT_D,87.)
	m.velocity=road.crossroad(road.EXIT_D)*14.
	m.heading=atan2(-m.velocity.x,-m.velocity.z)
	for frame in 36:
		game.step_game(1./60.)
		if game.atlas:break
	check(game.atlas!=null,"drive downhill into Pinecrest")
	if game.atlas:
		m.velocity=Vector3.LEFT*15.
		m.heading=PI*.5
		for frame in 60:
			game.step_game(1./60.)
			if not game.atlas:break
		check(not game.atlas and m.offset>70.,"return to the coastal descent")
	game.start(-1)
	game.begin_drive()
	check(game.atlas.goal==game.Atlas.BRIDGE and game.city==11,"start facing Shivghat bridge")
	var eastbound:Vector3=m.car.position
	m.velocity=Vector3.RIGHT*17.
	for frame in 780:
		m.tick(1./60.,Vector3(0.,1.,0.),false,false)
		if m.car.position.x>2665.:break
	check(m.car.position.x>2665. and absf(m.car.position.z-eastbound.z)<1. and m.hits==0,"cross Shivghat bridge on the road")
	for direction in [-1.,1.]:
		m.car.position=eastbound
		m.heading=-PI*.5
		m.velocity=Vector3.RIGHT*11.
		m.steer=0.
		m.yaw_rate=0.
		for frame in 30:m.tick(1./60.,Vector3(direction,0.,0.),false,false)
		check((m.car.position.z-eastbound.z)*direction>.24,"manual steering response "+str(direction))
	for origin in 12:
		for target in 12:
			var source:Vector2=game.Atlas.centre(origin)
			var destination:Vector2=game.Atlas.centre(target)
			var route:PackedVector2Array=game.atlas.roads.directions(game.atlas,source,destination)
			check(route[-1]==destination,"connected cities %d to %d"%[origin,target])
			for j in range(1,route.size()):
				if route[j-1].distance_to(route[j])>120.1:
					check(false,"gap in highway")
					break
	game.start(-1)
	game.command("explore")
	check(game.atlas!=null and m.free_map!=null and not road.visible,"open world entry")
	var atlas:Node3D=game.atlas
	for i in 12:
		await process_frame
		game.city=i
		game.command("travel")
		var target:Vector2=atlas.CLOCK if i==10 else atlas.centre(i)
		var layout=preload("res://world/lanes.gd")
		var hub:Vector2=layout.origin(atlas,i)
		if i==10:atlas.stream(hub-Vector2(0,120))
		for d in range(3,240,3):
			for lane in [-2.,2.]:
				var here:Vector2=hub+layout.lane_point(i,d,lane)
				for box:Rect2 in atlas.nearby_blocks(here):
					check(not box.grow(1.).has_point(here),"clear main bend "+str(i))
		if i==10:atlas.stream(atlas.flat(m.car.position))
		check(atlas.chunks.size()==25 and m.car.position.distance_to(atlas.surface(target))<112.,"city "+str(i))
		if i==10:
			var origin:Vector3=m.car.position
			for j in 180:m.tick(1./60,Vector3(0,1,0),false,false)
			check(m.car.position.distance_to(origin)>10. and m.hits==0,"clock approach")
	game.fleet.city_traffic(m,atlas,0.)
	var other:Node3D=game.fleet.cars[1]
	var before_flow:Vector3=other.position
	game.fleet.city_traffic(m,atlas,.25)
	check(other.visible and absf(other.position.distance_to(before_flow)-3.)<.01,"moving traffic")
	var before_world:Vector3=m.car.position
	for i in 180:m.tick(1./60,Vector3(0,1,0),false,false)
	check(m.car.position.distance_to(before_world)>10.,"free travel")
	game.command("contract_0")
	var balance:int=data.coins
	m.velocity=Vector3.ZERO
	m.car.position=atlas.surface(atlas.goal,.004)
	for i in 130:atlas.update_job(game,1./60)
	check(data.coins==balance+40,"park once")
	game.command("contract_1")
	m.car.position=atlas.surface(atlas.goal,.004)
	m.drift=true
	m.speed=12.
	for i in 490:atlas.update_job(game,1./60)
	check(data.coins==balance+115,"drift zone")
	game.command("contract_2")
	for i in 5:
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,.1)
	check(data.coins==balance+235,"sprint gates")
	game.command("contract_3")
	m.car.position=atlas.surface(atlas.goal,.004)
	atlas.update_job(game,.1)
	m.hits+=3
	atlas.update_job(game,.1)
	check(atlas.task==-1 and data.coins==balance+235,"damaged delivery")
	game.command("contract_4")
	check(not other.visible,"ramp closed to traffic")
	var ramp:Node3D=atlas.trial
	ramp.elapsed=3.
	m.car.position=ramp.position+Vector3(0,1.53,6.)
	atlas.update_job(game,.01)
	check(ramp.strikes==1 and ramp.passed==0 and m.speed==0.,"gate collision")
	for direction in [1.,-1.]:
		for z in [6.,2.,-6.,-10.,-28.]:
			var offset:=float(z)*float(direction)
			ramp.elapsed=(1.57 if offset>0. else TAU+1.57-2.16)/1.49
			m.car.position=ramp.position+Vector3(0,ramp.deck(offset)+.03,offset)
			m.speed=4.*direction
			atlas.update_job(game,.01)
	check(atlas.task==-1 and data.coins==balance+400,"reverse and clean bonus")
	game.command("contract_5")
	atlas.update_job(game,3.1)
	for i in 4:
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,.1)
	check(atlas.task==-1 and data.coins==balance+480,"drag gates")
	game.command("contract_6")
	for i in 180:
		if atlas.task<0:break
		atlas.update_job(game,1.)
	check(atlas.task==-1 and data.coins==balance+480,"rival can win")
	var fare_start:int=data.coins
	for incidents in 3:
		game.command("contract_7")
		m.velocity=Vector3.ZERO
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,1.1)
		check(atlas.stage==1,"VIP pickup")
		m.hits+=incidents
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,1.1)
		check(atlas.task==-1 and data.coins==fare_start+(250 if incidents==0 else 410),"VIP fare "+str(incidents))
	game.command("contract_8")
	for i in 4:
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,1.1)
	check(data.coins==fare_start+555,"shuttle paid")
	game.command("contract_9")
	m.speed=10.
	m.car.position=atlas.surface(atlas.goal,.004)
	atlas.update_job(game,.1)
	check(atlas.stage==0,"slow gate blocked")
	m.speed=24.
	for i in 4:
		m.car.position=atlas.surface(atlas.goal,.004)
		atlas.update_job(game,.1)
	check(data.coins==fare_start+660,"speed traps paid")
	game.command("contract_7")
	atlas.crossing.start(atlas,atlas.flat(m.car.position),Vector2.RIGHT,false)
	atlas.crossing.tick(atlas,game,.01)
	check(atlas.crossing.fallen and atlas.task==-1 and data.coins==fare_start+660,"crossing cancels trip")
	check(not atlas.verge.loose.is_empty(),"movable props")
	for item in atlas.verge.loose:
		if not is_instance_valid(item.owner) or item.owner.is_queued_for_deletion():continue
		var item_start:Vector3=item.pose.origin
		m.car.rotation=Vector3.ZERO
		m.car.position=item_start+Vector3.BACK*2.
		m.velocity=Vector3.FORWARD*9.
		atlas.verge.tick(atlas,game,.016)
		check(item.pose.origin.distance_to(item_start)>.05 and m.velocity.length()<9.,"prop impact transfers momentum")
		break
	var before_hit:int=m.hits
	m.grace=0.
	m.crash_cd=0.
	m.heading=-PI*.5
	m.velocity=Vector3.RIGHT*20.
	var contact:Vector3=atlas.surface(atlas.centre(3)+Vector2(92.,38.))
	var stopped:Vector3=atlas.drive(m,contact-Vector3.RIGHT*2.22)
	check(m.hits>before_hit and stopped.x<=contact.x-2.4 and m.velocity.x<=0.,"wall collision response")
	check(not atlas.damage_fx.scars.is_empty() and atlas.damage_fx.scars.back().mesh.get_surface_count()==1,"fracture mesh")
	game.change("garage")
	data.coins=999
	check(not game.profile.buy("hatch") and data.coins==999,"shop blocks debt")
	data.coins=1000
	check(game.profile.buy("hatch") and game.profile.buy("hatch") and data.coins==0,"permanent unlock charged once")
	game.profile.impact(12.)
	check(not game.profile.repair(),"no free repairs")
	data.coins=game.profile.condition_loss()*2
	game.command("repair")
	check(game.profile.condition_loss()==0 and data.coins==0,"repair charged once")
	data.coins=150
	var stock:float=game.specs[data.car].drive
	game.command("fit_0")
	check(m.spec.drive>stock and data.coins==0 and game.profile.level(0)==1 and m.free_map==atlas,"engine fitted")
	check(not game.profile.install(1) and game.profile.level(1)==0,"insufficient balance")
	data.coins=950
	check(game.profile.install(0) and game.profile.install(0) and not game.profile.install(0) and data.coins==0,"upgrade cap")
	game.go_park()
	check(atlas.stunts.self_test(m),"stunt loop, drop and flight")
	for frame in 720:
		m.tick(1./60.,Vector3.UP,false,false)
		if atlas.stunts.score>=500:break
	check(atlas.stunts.score>=500 and not atlas.stunts.air,"loop completed from park spawn on throttle")
	game.park_events(.016)
	var earned:int=data.coins
	game.park_events(.016)
	check(earned>=22 and earned==data.coins,"loop paid once")
	var traffic_car:Node3D=game.fleet.street_pool[0]
	traffic_car.transform=Transform3D.IDENTITY
	traffic_car.visible=true
	for frame in 100:game.fleet.approach(0,Vector2(0,-5.),1./60.)
	check(game.fleet.flow[0]<.01,"traffic stops behind driver")
	m.car.position=Vector3(0,0,4.)
	m.heading=0.
	m.velocity=Vector3.FORWARD*17.
	m.grace=0.
	m.crash_cd=0.
	game.fleet.collide(0,traffic_car,m,Vector3.ZERO)
	check(m.velocity.z> -16. and game.fleet.recoil[0].z< -1. and game.fleet.stunned[0]>0.,"both cars react")
	for cell in range(-44,-36):
		var mid:=Vector2(2580.,cell*120.+60.)
		var water:float=(atlas.height(mid.y-50.)+atlas.height(mid.y+50.))*.5-1.94
		check(atlas.river_depth(mid)>2. and atlas.river_depth(mid+Vector2(0.,60.))==0.,"open water and bridge deck")
		check(absf(water-atlas.wheel_ground(mid)-.54)<.002,"river depth follows water grade")
		check(absf(atlas.wheel_ground(mid+Vector2(0.,60.))-atlas.height(mid.y+60.))<.002,"bridge stays at road height")
	m.car.position=atlas.point(Vector2(2580.,-4740.),atlas.wheel_ground(Vector2(2580.,-4740.)))
	game.ripple_timer=0.
	game.wheel_water(.016,9.)
	check(game.jets.all(func(j):return j.emitting) and game.ripples[0].w>0.,"river wheel spray and wakes")
	m.car.position=atlas.surface(Vector2(2580.,-4800.))
	game.wheel_water(.016,9.)
	check(game.jets.all(func(j):return not j.emitting),"dry bridge has no spray")
	data.coins=650
	for shore:Vector2 in [Vector2(4201.,600.),Vector2(-4201.,-4201.),Vector2(0.,-6601.),Vector2(0.,4201.),Vector2(4201.,4201.)]:
		m.velocity=Vector3.ZERO
		m.car.position=atlas.drive(m,atlas.point(shore))
		check(atlas.coast.visible and atlas.coast.falling,"sea boundary "+str(shore))
		var prior_hm:int=data.coins
		var went_under:=false
		for frame in 520:
			atlas.coast.tick(game,1./60.)
			if m.submerged:went_under=true
			if not atlas.coast.falling:break
		check(data.coins==maxi(0,prior_hm-500),"single rescue charge")
		check(went_under and not atlas.coast.falling and atlas.Boundary.margin(atlas.flat(m.car.position))>15.,"shore recovery "+str(shore))
	atlas.spawn(m,3)
	check(not atlas.coast.visible,"no inland sea draw")
	game.command("ridge_run")
	for sample in 301:
		var route_site:Vector2=atlas.Trips.route(-3000.-sample*4.)
		var expected_y:float=atlas.wheel_ground(route_site)
		var driven:Vector3=atlas.drive(m,atlas.point(route_site,expected_y))
		check(atlas.flat(driven).distance_to(route_site)<.02 and absf(driven.y-expected_y)<.01 and not atlas.grass(route_site),"unbroken ridge lane")
	m.car.position=atlas.point(Vector2(3300.,-3600.),atlas.wheel_ground(Vector2(3300.,-3600.)))
	game.fleet.city_traffic(m,atlas,.016)
	for vehicle:Node3D in game.fleet.street_pool:
		if vehicle.visible:check(absf(vehicle.position.x-3300.)>290.,"no traffic below pass")
	game.command("airstrip")
	atlas.stream(Vector2(-3300.,505.))
	for n in 6:atlas.anticipate(Vector2(-3300.,505.),Vector2(0.,-80.))
	check(atlas.chunks.size()==30,"bounded high-speed preload")
	atlas.stream(Vector2(-3300.,475.))
	check(atlas.chunks.size()==25,"predicted row activated")
	for chunk:Node3D in atlas.chunks.values():check(chunk.visible,"no hidden gaps")
	for sample in 141:
		var runway_site:=Vector2(-3300.,560.-8.*sample)
		var here:Vector3=atlas.drive(m,atlas.point(runway_site))
		check(atlas.flat(here).distance_to(runway_site)<.01 and not atlas.grass(runway_site),"clear runway")
	m.car.position=Vector3(-3300.,.004,475.)
	m.velocity=Vector3.FORWARD*m.speed_limit
	for frame in 480:
		atlas.anticipate(atlas.flat(m.car.position),atlas.flat(m.velocity))
		m.tick(1./60.,Vector3.UP,false,false)
		if frame%30==0:await process_frame
	check(m.car.position.z<200. and absf(m.car.position.x+3300.)<1. and m.car.position.is_finite(),"high speed runway stream")
	var initial_credit:int=data.coins
	for ridge:bool in [false,true]:
		game.go_trip(ridge)
		var course:RefCounted=atlas.sprint
		var gates:Array=course.PASS if ridge else course.STRIP
		for z:float in gates:
			var test_pos:Vector2=atlas.Trips.route(z-.05) if ridge else Vector2(-3300.,z-.05)
			m.car.position=atlas.point(test_pos)
			course.tick(game,5.)
		var paid:int=data.coins
		course.tick(game,5.)
		check(not course.active and course.record>0. and paid==data.coins,"sprint saved and paid once")
		game.go_trip(ridge)
		check(course.record>0. and course.gate==0,"personal best restored on retry")
		m.car.position.x+=45.
		course.tick(game,.1)
		check(not course.active and paid==data.coins,"shortcut cancels sprint")
	check(data.coins==initial_credit+290,"both new course rewards")
	game.command("benchmark")
	check(game.benchmark and game.atlas!=null,"open world benchmark selected")
	game.run.elapsed=30.
	game.step_game(1./60.)
	check(game.driver.position.distance_to(game.Atlas.surface(game.city_sample(game.run.elapsed),.004))<.01,"market benchmark route")
	game.command("coast")
	check(game.atlas==null and road.visible and m.free_map==null,"return to original route")
	var path:="user://check.json"
	data.coins=234
	game.profile.save(path)
	data.coins=766
	game.profile.save(path)
	data.coins=0
	game.profile.load_profile(path)
	check(game.profile.data.owned.has("hatch") and game.profile.data.coins==766 and game.profile.level(0)==3,"save reload")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	game.profile.load_profile(path)
	check(game.profile.data.coins==234,"backup recovery")
	game.command("benchmark")
	game.step_game(1./60.)
	check(game.benchmark and game.motor.speed>1.,"continuous benchmark")
	game.timings.assign([.008,.009,.012,.014])
	game.benchmark_budget=120
	game.benchmark_draws.append(70)
	game.benchmark_primitives.append(24000)
	game.finish_benchmark()
	check(game.report.size()==6 and "8.33" in game.report[1] and "14.00" in game.report[2],"refresh-aware report")
	print("RESULT ", "FAIL" if failed else "PASS")
	game.motor_audio.release()
	game.voice.release()
	game.sfx.release()
	game.ambience.release()
	# Block briefly so the audio thread drops every stopped playback before ending the scene tree.
	OS.delay_msec(700)
	game.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit(1 if failed else 0)
