extends Node3D
const Road=preload("res://world/road.gd")
const Car=preload("res://vehicle/car.gd")
var road:=Road.new()
var driver:Car
var camera:=Camera3D.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var review:=OS.get_cmdline_user_args().has("--review")

const Handling=preload("res://vehicle/handling.gd")
const Profile=preload("res://core/profile.gd")
const Job=preload("res://missions/run.gd")
const Cluster=preload("res://ui/cluster.gd")
const Traffic=preload("res://world/fleet.gd")
const MotorSound=preload("res://audio/motor.gd")
var profile:=Profile.new()
var run:=Job.new()
var motor:=Handling.new()
var hud:=Cluster.new()
var fleet:=Traffic.new()
var motor_audio:=MotorSound.new()
var mode:="drive"
var last_menu:="pause"
var specs:Dictionary={}
var colors:=["df0622","0b6499","ff9e19","043a32","312b43","ebddc7"]
var benchmark:bool
var report:Array[String]=[]
var timings:Array[float]=[]
var selected:int
var start_d:float
var notice:String
var warning:String
var result_note:String
var notice_time:float
var world_time:float
var rain:float
var debug:bool
var chasing:float
var garage_angle:float
var previous_hits:int
var prev_jumps:int
var rewind:Array=[]
var rewind_tick:int
var frames_since_reset:int
var time_start:int
var quality:int
var finished:bool
var split_at:float
var race_started:bool=false
var turn_count:int
var road_marks:Array[MeshInstance3D]=[]
var skid_index:int
var rng:=RandomNumberGenerator.new()

func _ready()->void:
	TranslationServer.set_locale("en")
	if not review:profile.load_profile()
	for name_id in ["sport","hatch","rally"]:
		specs[name_id]=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name_id+".json"))
	lighting()
	add_child(road)
	road.ramp=profile.data.jumps>=5
	road.build()
	add_child(camera)
	camera.current=true
	camera.near=.08
	camera.far=1750
	camera.fov=58
	load_car()
	add_child(fleet)
	fleet.build(self)
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game=self
	add_child(motor_audio)
	if review:motor_audio.volume_db=-80
	apply_quality()
	make_marks()
	start(-1)
	if profile.data.first and not review:notify("TAP",6)
	if review and DisplayServer.get_name()!="headless":shots.call_deferred()

func load_car()->void:
	if is_instance_valid(driver):driver.queue_free()
	driver=Car.new()
	add_child(driver)
	var spec:Dictionary=specs[profile.data.car]
	driver.build(spec,profile.data.paint if profile.data.paint!="" else spec.color)
	motor.setup(road,driver,spec)
	driver.animate(0,0,false,0)

func make_marks()->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("181920")
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(.208,.015,1.32)
	mesh.material=mat
	for i in 90:
		var mark:=MeshInstance3D.new()
		mark.mesh=mesh
		mark.visible=false
		add_child(mark)
		road_marks.append(mark)

func apply_quality()->void:
	quality=int(profile.data.quality)
	if quality<0:quality=0 if OS.has_feature("android") and OS.get_processor_count()<8 else 1
	if review:quality=2
	get_viewport().scaling_3d_scale=[.7,.86,1.0][quality]
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=54 if quality==1 else 108
	Engine.max_fps=30 if quality==0 else 60

func notify(key:String,sec:float=2.4)->void:
	notice=tr(key)
	notice_time=sec

func change(to:String)->void:
	mode=to
	hud.pointers.clear()
	hud.queue_redraw()
	motor_audio.stream_paused=mode!="drive"

func start(idx:int,second:bool=false)->void:
	run.begin(idx,profile.data,second)
	start_d=run.job.start*road.length
	motor.place(start_d)
	motor.hits=0;motor.jumps=0;motor.drift_time=0;motor.boost_time=0
	motor.nitro=1; motor.travelled=0;previous_hits=0;prev_jumps=0
	chasing=motor.heading
	rewind.clear()
	frames_since_reset=0;notice_time=0;warning="";finished=false
	race_started=false;turn_count=0
	fleet.reset(start_d)
	for mark in road_marks:mark.visible=false
	change("drive")
	weather()
	fleet.traffic(motor,0,run,start_d,benchmark)
	if second:notify("ROLE",4)
	follow(1,true)

func weather()->void:
	var phase:=fposmod(world_time,720)
	if run.index>=0:phase=run.job.weather*180.0+20
	if benchmark:phase=30
	var golden:=smoothstep(130,205,phase)*(1.0-smoothstep(315,370,phase))
	var night:=smoothstep(490,565,phase)*(1.0-smoothstep(670,720,phase))
	rain=smoothstep(345,394,phase)*(1.0-smoothstep(484,542,phase))
	motor.wet=rain
	road.flooding=(phase>=360 and phase<540) if run.index<0 else (run.index==2 and run.rescued)
	road.sea.position.y=0.45 if road.flooding else -1.6
	warning=""
	if phase>=300 and phase<360 and run.index<0:warning=tr("TIDE_WARN")
	if road.flooding and motor.along/road.length>.814 and motor.along/road.length<.925:warning=tr("WATER")
	for barricade in road.closed:barricade.visible=road.flooding
	road.gate=profile.data.care<30 and run.index!=4 and not benchmark
	road.shop=profile.data.help>=3 or run.index==4 or benchmark
	road.market_gate.visible=not road.shop
	road.obstacles.visible=road.gate
	sun.light_color=Color("ffe9ca").lerp(Color("ff9953"),golden).lerp(Color("93bcfe"),night)
	sun.light_energy=.94-.66*rain-.78*night
	sun.rotation_degrees=Vector3(-34+golden*21,-67+126*golden,0)
	env.background_energy_multiplier=1.38-1.1*rain-1.35*night
	for mat in driver.coatings:mat.set_shader_parameter("daylight",1.0-.87*night-.64*rain)
	env.ambient_light_energy=.29-.20*night-.06*rain
	env.fog_density=.00054+rain*.0032+night*.0009
	env.fog_light_color=Color("7596b5").lerp(Color("e89463"),golden).lerp(Color("142637"),night)
	road.route_road.roughness=.78-rain*.56
	road.water.set_shader_parameter("brightness",1.0-night*.84-rain*.43)
	driver.light.visible=night+rain>.29

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_P:command("pause" if mode=="drive" else "back")
			KEY_R:command("reset")
			KEY_C:command("camera")
			KEY_M:command("map")
			KEY_ENTER:
				if mode=="result":command("restart")
				elif mode=="brief":command("launch")
				else:command("resume")

func _notification(what:int)->void:
	if not is_node_ready():return
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode=="drive" and not review:command("pause")
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:command("pause" if mode=="drive" else "back")

func command(k:String)->void:
	if mode=="result" and k=="reset":return
	if k=="layout":change("layout");return
	if k=="defaults":profile.data.layout={};hud.queue_redraw();return
	if mode=="layout" and k=="back":
		if not review:profile.save()
		change("settings");return
	if k in ["camera","reset"] and mode!="drive" and mode!="settings":return
	var data:=profile.data
	if mode=="garage":
		fleet.visible=true
		driver.rotation=Vector3(0,motor.heading,0)
	match k:
		"pause":change("pause");return
		"back":
			if mode=="result" or mode=="report":command("coast")
			elif mode=="pause" or mode=="home":command("resume")
			elif mode=="brief":change("map")
			else:change(last_menu)
			return
		"resume":
			if finished:command("coast");return
			change("drive");follow(1,true);return
		"home":change("home");return
		"jobs":change("map");last_menu="drive";return
		"garage","credits","settings","map":
			last_menu="home" if mode=="home" else "pause"
			change(k);return
		"launch":
			benchmark=false;start(selected);return
		"restart":
			if benchmark:timings.clear()
			start(run.index);return
		"coast","bazaar":
			benchmark=false
			start(-1)
			if k=="bazaar":
				motor.place(road.length*.51)
				fleet.reset(motor.along)
				follow(1,true)
			return
		"reset","checkpoint":
			var d:float=motor.along if run.index<0 else start_d+run.checkpoint
			motor.place(d,road.bypass(d) if road.flooding else -1.8)
			run.distance=run.checkpoint
			rewind.clear()
			command("resume")
			notify("RESET")
			return
		"rewind":
			if rewind.size()>0 and not run.rewind_used:
				var frame:Array=rewind[0]
				motor.place(frame[0],frame[1])
				motor.velocity=frame[2]
				motor.heading=frame[3]
				run.distance=frame[4]
				run.rewind_used=true
			else:notify("WAIT")
			command("resume")
			return
		"benchmark":
			benchmark=true;timings.clear();start(-1);race_started=true;return
		"copy":DisplayServer.clipboard_set("\n".join(report));return
		"quality":data.quality=(int(data.quality)+2)%4-1;apply_quality()
		"camera":
			data.camera=(int(data.camera)+1)%3
			if mode=="drive":follow(1,true)
		"size":data.size=1.12 if data.size==1.0 else (.85 if data.size>1 else 1.0)
		"difficulty":data.difficulty=(int(data.difficulty)+1)%3
		"debug":debug=not debug
		"sport","rally","hatch":
			data.car=k;data.paint=""
			replace_car()
		_:
			if k.begins_with("job"):
				selected=k.right(1).to_int()
				change("brief");return
			if k.begins_with("color"):
				data.paint=colors[k.right(1).to_int()]
				driver.repaint(data.paint)
			elif data.has(k):data[k]=not data[k]
	if not review:profile.save()
	hud.queue_redraw()

func replace_car()->void:
	var d:=motor.along
	var lane:=motor.offset
	load_car()
	motor.place(d,lane)
	if run.index>=0:
		start(run.index)
		change("garage")
	driver.light.visible=rain>.3

func preference(k:String)->String:
	var n:int=int(profile.data.get(k,0))
	match k:
		"debug":return tr("ON" if debug else "OFF")
		"camera":return tr(["CHASE","HOOD","AERIAL"][n])
		"quality":return tr(["ON","LOW","MEDIUM","HIGH"][n+1]) if n>=0 else "Auto"
		"size":return str(roundi(profile.data.size*100))+"%"
		"difficulty":return tr(["EASY","NORMAL","HARD"][n])
	return tr("ON" if n else "OFF")

func objective()->String:
	match run.index:
		0:return tr("DELIVER")+" "+str(run.stage+1)+"/3"
		1:return tr("HOT")
		2:return tr("ESCORT" if run.rescued else "VAN")
		3:return tr("PARCEL" if run.role else "DECOY")
	return tr("DAILY")

func help_text()->String:
	return tr("HELP") if not OS.has_feature("android") else tr("DRIFT_HELP")

func goal_copy(key:String)->String:
	var text:=tr(key+"_GOAL")
	if selected==4:return text
	var ref:float=run.jobs[selected].par
	return text.replace(str(int(ref))+" seconds","%.1f s"%(ref*[1.32,1.0,.9][int(profile.data.difficulty)]))

func status_text()->String:
	var s:="%.1f s   /   %.1f s"%[run.elapsed,run.par]
	if run.index==1:s=tr("SPILL")+" %d%%    %.1f s"%[run.spilled*100,run.time_left()]
	if run.index==2:s="%.1f s"%run.time_left()+"   ·   "+tr("TIDE")
	if run.index==3 and run.role==1:s=tr("POLICE")+"  %d m"%int(run.distance-run.chase)
	if run.delta!=0:s+="    %+.2f s"%run.delta
	return s

func _physics_process(dt:float)->void:
	if mode!="drive" or review:return
	step_game(dt)

func step_game(dt:float)->void:
	var input_x:float=float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or hud.held("right"))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or hud.held("left"))
	if profile.data.tilt:input_x=clampf(input_x+Input.get_gravity().x*.22,-1,1)
	var gas:bool=hud.held("gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var stop:bool=hud.held("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var drift:bool=hud.held("drift") or Input.is_key_pressed(KEY_SPACE)
	var boost:bool=hud.held("nitro") or Input.is_key_pressed(KEY_SHIFT)
	if gas or stop or profile.data.auto:race_started=true
	if not race_started:return
	if profile.data.first and not review:
		profile.data.first=false;notice_time=0;profile.save()
	if benchmark:
		run.elapsed+=dt
		motor.place(run.elapsed*road.length/60)
		motor.speed=road.length/60
		motor.velocity=-driver.basis.z*motor.speed
		if run.elapsed>=60:finish_benchmark();return
	else:
		motor.assist=.62 if profile.data.assist else 0.0
		motor.tick(dt,Vector3(input_x,float((gas or profile.data.auto) and not stop),float(stop)),drift,boost)
	fleet.traffic(motor,dt,run,start_d,benchmark)
	frames_since_reset+=1
	world_time+=dt
	notice_time-=dt
	if frames_since_reset%12==0:weather()
	if benchmark:return
	if frames_since_reset%6==0:
		rewind.append([motor.along,motor.offset,motor.velocity,motor.heading,run.distance])
		if rewind.size()>30:rewind.pop_front()
	if motor.drift and frames_since_reset%2==0:
		for x in [-.79,.79]:
			var mark:=road_marks[skid_index]
			skid_index=(skid_index+1)%road_marks.size()
			mark.visible=true;mark.basis=road.orient(motor.along)
			mark.position=road.pos(motor.along-1.27,motor.offset+x,.042)
	if motor.hits!=previous_hits:
		motor_audio.hit=1
		previous_hits=motor.hits
		if profile.data.vibrate and OS.has_feature("android"):Input.vibrate_handheld(43)
		memory(-7,0,0,0)
	if motor.jumps!=prev_jumps:
		prev_jumps=motor.jumps
		memory(0,7,1,0)
	if run.index<0 and motor.submerged:
		motor.place(motor.along,road.bypass(motor.along))
		notify("RESET")
	if run.index<0 and motor.travelled>float(turn_count+1)*500:
		turn_count+=1;memory(4,int(motor.drift_time),0,0)
	if run.index<0:
		for i in 2:
			if int(profile.data.secrets)&(1<<i):continue
			if absf(road.delta(motor.along,road.length*[.213,.645][i]))<9 and absf(motor.offset)>13:
				profile.data.secrets=int(profile.data.secrets)|(1<<i)
				profile.data.coins+=100;notify("HIDDEN")
				if not review:profile.save()
	var event:=run.tick(dt,motor,profile.data)
	if event=="GATE":
		rewind.clear()
		notify("DRIFT_HELP" if run.index==0 and run.stage==1 else ("NITRO_HELP" if run.index==0 else "GATE"))
	if event=="ROLE":start(3,true)
	if event=="WIN" or event=="FAIL":
		if run.solved:memory(6,int(motor.drift_time),0,1 if run.index in [0,1,2] else 0)
		result_note=tr("PRIZE")+"   "+str(mini(int(profile.data.help),3))+"/3    ·    "+tr("COINS")+"   "+str(int(profile.data.coins))
		finished=true
		if not review:profile.save()
		change("result")

func memory(c:int,s:int,j:int,h:int)->void:
	var note:=profile.remember(c,s,j,h)
	if note!="":notify(note)
	if note=="RAMP_OK":road.ramp=true;road.update_ramp()
	if not review:profile.save()

func follow(dt:float,snap:bool=false)->void:
	var cam:int=profile.data.camera
	driver.visible=cam!=1
	chasing=lerp_angle(chasing,motor.heading,1.0 if snap else 1.0-exp(-dt*7))
	var rear:=Basis(Vector3.UP,chasing).z
	var p:=driver.position
	var fov:=58+absf(motor.speed)*.24+(6 if motor.boosting else 0)
	camera.fov=lerpf(camera.fov,minf(80,fov),minf(1,dt*6))
	if cam==0:
		var target:=p+rear*6.42+Vector3.UP*(2.25+motor.pitch*-.9)
		camera.position=target
		var look:Vector3=p-rear*2.5+Vector3.UP*(.96+motor.pitch*5)+road.tangent(motor.along+12)*.3
		if profile.data.shake:look+=Vector3(rng.randf_range(-.22,.22),rng.randf_range(-.16,.16),0)*motor.shake
		camera.look_at(look)
	elif cam==1:
		camera.position=p-rear*.62+Vector3.UP*1.18
		camera.look_at(camera.position-rear*10+Vector3.UP*(motor.pitch*9-.78))
	else:
		camera.position=p+Vector3.UP*21+rear*6.5
		camera.look_at(p-rear*6)
	if snap:camera.reset_physics_interpolation()

func _process(dt:float)->void:
	if review:return
	if mode=="drive":
		fleet.visible=true
		follow(dt)
		if benchmark:timings.append(dt)
		if profile.data.audio:
			motor_audio.volume_db=-5
			motor_audio.update(motor.engine_rpm,motor.spec.pitch,motor.throttle,motor.drift,rain,motor.sand,fleet.pass_by)
		else:motor_audio.volume_db=-80
	elif mode=="garage" or mode=="home":
		garage_angle+=dt*.34
		driver.visible=true;fleet.visible=false
		camera.position=driver.position+Vector3(sin(garage_angle)*5.65,1.72,cos(garage_angle)*5.65)
		camera.look_at(driver.position+Vector3.UP*.61)
	hud.queue_redraw()

func finish_benchmark()->void:
	if timings.is_empty():timings.append(1.0)
	benchmark=false
	timings.sort()
	var total:=0.0
	for t in timings:total+=t
	var low:=0.0
	var n:=maxi(1,ceili(.01*timings.size()))
	for i in n:low+=timings[-1-i]
	report=[OS.get_model_name(),"%.1f FPS  ·  1%% low %.1f FPS"%[timings.size()/total,n/low],"%.1f MB  ·  Engine"%[OS.get_static_memory_usage()/1048576.0]]
	change("report")

func lighting()->void:
	var w:=WorldEnvironment.new()
	add_child(w)
	w.environment=env
	var sky:=Sky.new()
	var pano:=PanoramaSkyMaterial.new()
	pano.panorama=load("res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr")
	sky.sky_material=pano
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.97
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.41
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("b3d2e4")
	env.fog_density=.0006
	env.fog_sky_affect=.03
	add_child(sun)
	sun.rotation_degrees=Vector3(-34,69,0)
	sun.light_color=Color("ffe0bc")
	sun.light_energy=1.17
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=105
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func shots()->void:
	profile.data.auto=true
	motor_audio.update(.45,1,.75,true,0)
	start(0)
	for i in 161:step_game(1.0/60)
	await take("coast")
	for i in 58:step_game(1.0/60)
	await take("highway")
	start(1)
	for i in 185:step_game(1.0/60)
	await take("market")
	start(3)
	for i in 127:step_game(1.0/60)
	await take("rain")
	start(-1)
	motor.place(road.length*.018)
	change("garage")
	fleet.visible=false
	camera.position=driver.position+driver.basis*Vector3(4.12,1.59,4.27)
	camera.look_at(driver.position+Vector3.UP*.62)
	await take("garage")
	change("map")
	await take("map")
	change("settings")
	await take("settings")
	command("layout")
	await take("controls")
	motor_audio.release()
	for i in 4:await get_tree().process_frame
	get_tree().quit()

func take(id:String)->void:
	if mode=="drive":follow(1,true)
	hud.queue_redraw()
	for j in 5:await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("res://../out/"+id+".png"))
