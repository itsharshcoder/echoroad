extends Node3D
const Road=preload("res://world/road.gd")
const Car=preload("res://vehicle/car.gd")
const Handling=preload("res://vehicle/handling.gd")
const Profile=preload("res://core/profile.gd")
const Job=preload("res://missions/run.gd")
const Cluster=preload("res://ui/cluster.gd")
const Traffic=preload("res://world/fleet.gd")
const MotorSound=preload("res://audio/motor.gd")
const VoiceLines=preload("res://audio/voice.gd")
const SfxBank=preload("res://audio/sfx.gd")
const AmbienceBed=preload("res://audio/ambience.gd")
const HDR:="res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr"
const HDR_SUNSET:="res://assets/sky/belfast_sunset_puresky_2k.hdr"
const HDR_NIGHT:="res://assets/sky/qwantani_night_puresky_2k.hdr"
const Birds=preload("res://world/birds.gd")

const Atlas=preload("res://world/atlas.gd")
var atlas:Atlas
var city:=10
var road:=Road.new()
var driver:Car
var camera:=Camera3D.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var moon:=DirectionalLight3D.new()
var world_env:WorldEnvironment
var review:=OS.get_cmdline_user_args().has("--review")
var profile:=Profile.new()
var run:=Job.new()
var motor:=Handling.new()
var hud:=Cluster.new()
var fleet:=Traffic.new()
var motor_audio:=MotorSound.new()
var voice:=VoiceLines.new()
var sfx:=SfxBank.new()
var ambience:=AmbienceBed.new()
var mode:="drive"
var last_menu:="pause"
const CATALOG:=["sport","hatch","rally","mustang","sedan","suv","exotic","luxury","pickup","trail","coupe","utility"]
var garage_page:=0
var stunt_paid:=0
var stunt_stuck:=0.
var ultra:=false
var specs:Dictionary={}
var colors:=["df0622","0b6499","ff9e19","043a32","312b43","ebddc7"]
var web_ready:=false
var benchmark:bool
var report:Array[String]=[]
var timings:Array[float]=[]
var benchmark_draws:Array[int]=[]
var benchmark_primitives:Array[int]=[]
var missed_deadlines:=0
var benchmark_budget:=60
var initial_budget:=60
var last_sample_usec:=0
var previous_pose:=Vector4.ZERO
var previous_motion:=Vector3.ZERO
var boom_fraction:=1.
var reset_view:=true
var frame_count:=0
var sample_seconds:=0.
var power_checked:=false
var power_service:Variant
var heat_limit:=false
var refresh_clock:=0.
var requested_hz:=0
var auto_ceiling:=120
var mobile_limit:=120
var thermal_clock:=0.
var predicted_heat:=0.
var high_refresh:=false
var capture_pressure:=false
var next_capture:=0
var cool_samples:=0
var late_frames:=0
var slow_windows:=0
var fast_windows:=0
var selected:int
var start_d:float
var notice:String
var warning:String
var result_note:String
var notice_time:float
var world_time:float
var rain:float
var night:float
var golden:float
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
var flash:float=0.0
var dirt:=0.08
var drift_announced:bool=false
var nitro_low:bool=false
var rain_warned:bool=false
var tide_warned:bool=false
var radio_greeted:bool=false
var jets:Array[CPUParticles3D]=[]
var ripple_clock:float=0.0
var ripple_timer:float=0.0
var ripples:Array=[]
var ripple_next:int=0

# Post-process
var post_layer:=CanvasLayer.new()
var post_rect:=ColorRect.new()
var post_mat:=ShaderMaterial.new()
var sky_alt:=""
var dawn:=0.
var air:=preload("res://world/weather_fx.gd").new()
# Planar reflection for the hero car paint
var refl_viewport:=SubViewport.new()
var refl_cam:=Camera3D.new()
var refl_on:=true
# Tyre smoke / spray
var smoke_l:CPUParticles3D
var smoke_r:CPUParticles3D
var smoke_mat_l:ShaderMaterial
var smoke_mat_r:ShaderMaterial
var sea_pulse:float=0.0
# Sky and wildlife
var pano_ref:Texture2D
var atmosphere:=ShaderMaterial.new()
var sky_ref:Sky
var sky_key:=""
var birds:Node3D

func _ready()->void:
	TranslationServer.set_locale("en")
	if not review:profile.load_profile()
	for name_id in CATALOG:
		specs[name_id]=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name_id+".json"))
	lighting()
	add_child(road)
	road.ramp=profile.data.jumps>=5
	road.build()
	add_child(camera)
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.current=true
	camera.near=.08
	camera.far=1750
	camera.fov=60
	load_car()
	add_child(fleet)
	fleet.build(self)
	birds=Birds.new()
	add_child(birds)
	setup_post()
	setup_reflection()
	setup_smoke()
	add_child(air)
	var layer:=CanvasLayer.new()
	layer.layer=5
	add_child(layer)
	layer.add_child(hud)
	hud.game=self
	voice.spoke.connect(_on_voice)
	for node in [motor_audio,voice,sfx,ambience]:
		add_child(node)
	if review:
		motor_audio.volume_db=-80
		ambience.live=false
	apply_quality()
	make_marks()
	setup_jets()
	for i in 8:ripples.append(Vector4(0,0,0,0))
	road.water.set_shader_parameter("tyre_hits",ripples)
	if review:start(-1)
	else:begin_drive()
	if review and DisplayServer.get_name()!="headless":shots.call_deferred()

func _on_voice(who:String,line:String)->void:
	hud.say(who,line,4.8)

func setup_post()->void:
	post_layer.layer=2
	add_child(post_layer)
	post_mat.shader=load("res://world/rays.gdshader")
	post_rect.material=post_mat
	post_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	post_layer.add_child(post_rect)
	post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

var breeze:=ShaderMaterial.new()
var leaves:=MultiMeshInstance3D.new()
func setup_reflection()->void:
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(.185,.084)
	breeze.shader=preload("res://world/leaf_drift.gdshader")
	sheet.material=breeze
	var scatter:=MultiMesh.new()
	scatter.transform_format=MultiMesh.TRANSFORM_3D
	scatter.mesh=sheet
	scatter.instance_count=12
	for i in scatter.instance_count:scatter.set_instance_transform(i,Transform3D.IDENTITY)
	leaves.multimesh=scatter
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)
	# Mirror only geometry above the road. Omit terrain and water under it.
	for node in road.get_children():
		if node is GeometryInstance3D and ((node is MeshInstance3D and node in road.town_chunks) or node in road.foliage or node is Label3D or node.name in ["Street furniture","Marina terraces and kiosks","Clock and skyline","Sign frames"]):
			node.layers|=4
	for node in fleet.find_children("*","MeshInstance3D",true,false):
		node.layers|=4
	refl_viewport.size=Vector2i(320,180)
	refl_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	refl_viewport.msaa_3d=Viewport.MSAA_DISABLED
	refl_viewport.disable_3d=false
	refl_viewport.positional_shadow_atlas_size=0
	add_child(refl_viewport)
	refl_cam.cull_mask=1
	refl_cam.near=.1
	refl_cam.far=185
	refl_cam.current=true
	refl_viewport.add_child(refl_cam)

func setup_smoke()->void:
	var quad:=QuadMesh.new()
	quad.size=Vector2(1,1)
	smoke_mat_l=ShaderMaterial.new()
	smoke_mat_l.shader=load("res://world/smoke.gdshader")
	smoke_mat_l.set_shader_parameter("tint",Color(.9,.9,.93,.6))
	smoke_mat_l.set_shader_parameter("density",1.0)
	quad.material=smoke_mat_l
	smoke_l=make_smoke(quad)
	# The second emitter uses its own material so weather can tint it independently.
	var quad2:=QuadMesh.new()
	quad2.size=Vector2(1,1)
	smoke_mat_r=ShaderMaterial.new()
	smoke_mat_r.shader=load("res://world/smoke.gdshader")
	smoke_mat_r.set_shader_parameter("tint",Color(.9,.9,.93,.6))
	quad2.material=smoke_mat_r
	smoke_r=make_smoke(quad2)

func make_smoke(quad:QuadMesh)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.mesh=quad
	p.amount=26
	p.lifetime=1.15
	p.preprocess=0.0
	var ramp:=Gradient.new()
	ramp.colors=PackedColorArray([Color(1,1,1,.05),Color.WHITE,Color(1,1,1,0)])
	ramp.offsets=PackedFloat32Array([0,.13,1])
	p.color_ramp=ramp
	p.local_coords=false
	p.emitting=false
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius=.3
	p.direction=Vector3(0,1,0)
	p.spread=52.0
	p.gravity=Vector3(0,.7,0)
	p.initial_velocity_min=.5
	p.initial_velocity_max=2.6
	p.scale_amount_min=.8
	p.scale_amount_max=2.3
	p.damping_min=.9
	p.damping_max=1.8
	p.angle_min=0.0
	p.angle_max=360.0
	p.color=Color(1,1,1,1)
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func load_car()->void:
	if is_instance_valid(driver):driver.queue_free()
	driver=Car.new()
	add_child(driver)
	var spec:Dictionary=profile.tuned(specs[profile.data.car])
	driver.build(spec,profile.data.paint if profile.data.paint!="" else spec.color)
	for node in driver.find_children("*","MeshInstance3D",true,false):
		node.layers=2
	motor.setup(road,driver,spec)
	driver.set_detail(quality,high_refresh or capture_pressure)
	driver.animate(0,0,false,0)

func make_marks()->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("15161c")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a=.82
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(.215,.014,1.36)
	mesh.material=mat
	for i in 90:
		var mark:=MeshInstance3D.new()
		mark.mesh=mesh
		mark.visible=false
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		road_marks.append(mark)

static func display_limit(hz:float)->int:
	return clampi(roundi(hz),60,120)

static func frame_limit(hz:float,choice:int)->int:
	var limit:=display_limit(hz)
	return mini(limit,choice) if choice in [30,60,120] else limit

# Android 10+ exposes thermal pressure without requesting a permission.
# The existing Auto controller samples this once per three-second window.
func thermal_status()->int:
	if not power_checked:
		power_checked=true
		if Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper"):
			var version:Variant=JavaClassWrapper.wrap("android.os.Build$VERSION")
			if version and int(version.SDK_INT)>=29:
				var runtime:Variant=Engine.get_singleton("AndroidRuntime")
				power_service=runtime.getApplicationContext().getSystemService("power")
	if not power_service:return -1
	var now:=Time.get_ticks_msec()*.001
	if now>=thermal_clock and int(JavaClassWrapper.wrap("android.os.Build$VERSION").SDK_INT)>=30:
		thermal_clock=now+12.
		var headroom:=float(power_service.getThermalHeadroom(10))
		predicted_heat=headroom if is_finite(headroom) else 0.
	return maxi(int(power_service.getCurrentThermalStatus()),2 if predicted_heat>=.86 else 0)

func request_rate()->void:
	if review or not OS.has_feature("android"):return
	var choice:=int(profile.data.frame_cap)
	var target:=choice if choice>0 else mini(mobile_limit,auto_ceiling)
	if requested_hz==target:return
	if preload("res://core/display_rate.gd").request(target):requested_hz=target

func update_display(dt:float)->void:
	if not OS.has_feature("android") or review:return
	refresh_clock-=dt
	if refresh_clock>0.:return
	refresh_clock=2.
	request_rate()
	var choice:=int(profile.data.frame_cap)
	var active:=frame_limit(DisplayServer.screen_get_refresh_rate(),choice)
	if choice==0:active=mini(active,mini(mobile_limit,auto_ceiling))
	if active!=Engine.max_fps:
		Engine.max_fps=active
		apply_render_budget(active>60,capture_pressure)
		sample_seconds=0.;frame_count=0;late_frames=0;slow_windows=0;fast_windows=0

func apply_render_budget(rapid:bool,pressure:bool)->void:
	high_refresh=rapid
	capture_pressure=pressure
	var lean:=rapid or pressure
	driver.set_detail(quality,lean)
	get_tree().call_group("tree_batches","set_rapid",lean)
	var full:=quality==2 and not lean
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if full else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=(146. if ultra else 118.) if full else (46. if lean else 60.)
	var size:=Vector2i(576,324) if ultra else (Vector2i(384,216) if quality==2 else Vector2i(192,108))
	if lean:size=Vector2i(320,180) if quality==2 and not pressure else Vector2i(160,90)
	if refl_viewport.size!=size:
		refl_viewport.size=size
		next_capture=0
	if post_mat:post_mat.set_shader_parameter("economy",lean)


func update_heat_limit(status:int)->void:
	if status>=2:
		heat_limit=true
		cool_samples=0
	elif heat_limit:
		cool_samples+=1
		if cool_samples>=6:heat_limit=false

# Auto lowers rendering cost only after sustained missed frames. Leave the
# controls, the 60 Hz vehicle simulation and explicit quality choices alone.
func tune_android(dt:float)->void:
	if not OS.has_feature("android") or profile.data.quality>=0 or not race_started:return
	if dt>.25:return
	sample_seconds+=dt
	if dt*maxi(30,Engine.max_fps)>1.32:late_frames+=1
	frame_count+=1
	if sample_seconds<3.:return
	update_heat_limit(thermal_status())
	var rate:=frame_count/sample_seconds
	var missed_ratio:=float(late_frames)/maxi(frame_count,1)
	late_frames=0
	sample_seconds=0.
	frame_count=0
	var target:=float(maxi(30,Engine.max_fps))
	slow_windows=slow_windows+1 if rate<target*.934 or missed_ratio>.085 else 0
	fast_windows=fast_windows+1 if rate>target*.977 and missed_ratio<.013 else 0
	var viewport:=get_viewport()
	var floor_scale:=.62 if quality==0 else .75
	var ceiling:=.79 if quality==0 else .9
	var pressure:=heat_limit or slow_windows>=2 or (capture_pressure and fast_windows<4)
	if pressure!=capture_pressure:apply_render_budget(high_refresh,pressure)
	if heat_limit:
		fast_windows=0
		if profile.data.frame_cap==0 and target>60.:
			auto_ceiling=60
			refresh_clock=0.
		viewport.scaling_3d_scale=maxf(floor_scale,viewport.scaling_3d_scale-.055)

	if slow_windows>=2:
		slow_windows=0
		if target>60. and profile.data.frame_cap==0 and rate<target*.76:
			auto_ceiling=60
			refresh_clock=0.
		elif viewport.scaling_3d_scale>floor_scale+.001:
			viewport.scaling_3d_scale=maxf(floor_scale,viewport.scaling_3d_scale-.075)
		elif quality>0:
			apply_quality(0)
			if target<=60.:Engine.max_fps=int(target)
	elif fast_windows>=10 and auto_ceiling<mobile_limit and viewport.scaling_3d_scale>=ceiling-.001:
		auto_ceiling=120
		refresh_clock=0.
		fast_windows=0
	elif fast_windows>=4 and viewport.scaling_3d_scale<ceiling-.001:
		fast_windows=0
		viewport.scaling_3d_scale=minf(ceiling,viewport.scaling_3d_scale+.035)

func apply_quality(override_tier:int=-1)->void:
	ultra=int(profile.data.quality)==3 and override_tier<0
	quality=mini(2,int(profile.data.quality))
	var mobile_budget:=OS.has_feature("android") and (OS.get_processor_count()<8 or RenderingServer.get_video_adapter_name().to_lower().contains("mali-g68"))
	if quality<0:quality=0 if mobile_budget else 1
	if (review or OS.has_feature("web")) and profile.data.quality<0:quality=2
	if override_tier>=0:quality=override_tier
	late_frames=0;slow_windows=0;fast_windows=0;frame_count=0;sample_seconds=0.
	get_viewport().mesh_lod_threshold=[4.,2.1,1.25][quality]
	get_viewport().scaling_3d_scale=[.79,.9,1.0][quality]
	get_viewport().msaa_3d=Viewport.MSAA_4X if ultra else (Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED)
	sun.shadow_enabled=quality>0
	if env:
		env.ssao_enabled=quality==2
		env.glow_enabled=quality>=1
	if post_rect:
		post_rect.visible=quality>=1
	air.quality(quality)
	road.route_road.set_shader_parameter("mirror_active",false)
	road.route_road.set_shader_parameter("mirror_tex",null)
	if atlas:set_street_mirror(false,Projection.IDENTITY)
	clear_water_capture()
	refl_on=quality>=1
	refl_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for m in driver.coatings:m.set_shader_parameter("use_planar",false)
	fleet.reach=118.0 if quality==0 else 200.0
	road.apply_quality(quality)
	if atlas:
		camera.far=141. if quality==0 else 252.
		get_viewport().use_occlusion_culling=quality>0
		atlas.set_detail(quality==0,Atlas.flat(driver.position))
	for mat in [smoke_mat_l,smoke_mat_r]:
		if mat:mat.set_shader_parameter("volume",quality==2)
	if smoke_l:smoke_l.amount=[12,18,26][quality]
	if smoke_r:smoke_r.amount=[12,18,26][quality]
	Engine.max_fps=60 if review else frame_limit(DisplayServer.screen_get_refresh_rate(),int(profile.data.frame_cap))
	mobile_limit=60 if mobile_budget else 120
	if override_tier<0:auto_ceiling=120
	if profile.data.frame_cap==0:Engine.max_fps=mini(Engine.max_fps,mini(mobile_limit,auto_ceiling))
	apply_render_budget(Engine.max_fps>60,heat_limit and profile.data.quality<0)
	refresh_clock=0.
	request_rate()

func notify(key:String,sec:float=2.4)->void:
	notice=tr(key)
	notice_time=sec

func change(to:String)->void:
	if to=="drive":reset_view=true
	else:
		for jet in jets:jet.emitting=false
	if benchmark:last_sample_usec=0
	mode=to
	if atlas and atlas.trial and atlas.trial.opponent:
		atlas.trial.opponent.visible=to not in ["garage","home"]
	if to=="garage":fleet.visible=false
	hud.pointers.clear()
	hud.queue_redraw()
	if is_instance_valid(motor_audio):motor_audio.stream_paused=mode!="drive"

func begin_drive()->void:
	city=11
	enter_world(-1,true,false,Atlas.centre(city)+Vector2(66.,3.))
	atlas.route[0]=Atlas.BRIDGE
	atlas.aim()
	notify("Shivghat Bridge    /    M   World Map",5.)

func cross_region()->bool:
	if run.index>=0 or benchmark:return false
	var speed:=motor.velocity.length()
	if atlas:
		var delta:=Atlas.flat(driver.position)-Atlas.COAST_EXIT
		if atlas.task>=0 or absf(delta.y)>5.4 or delta.x>0. or delta.x< -4. or motor.velocity.x>=0.:return false
		start(-1)
		motor.place(Road.EXIT_D-delta.y,86.)
		var forward:Vector3=-road.crossroad(Road.EXIT_D)
		motor.heading=atan2(-forward.x,-forward.z)
		driver.rotation=Vector3(0,motor.heading,0)
		notify("Coastal Highway",3.)
	else:
		if absf(motor.along-Road.EXIT_D)>5.4 or motor.offset<90. or motor.offset>94. or motor.velocity.dot(road.crossroad(motor.along))<=0.:return false
		city=0
		enter_world(-1,true,false,Atlas.COAST_EXIT+Vector2(5.,Road.EXIT_D-motor.along))
		notify("Pinecrest    /    M   World Map",3.)
	race_started=true
	motor.velocity=-driver.basis.z*speed
	motor.speed=speed
	chasing=motor.heading
	driver.reset_physics_interpolation()
	follow(1,true)
	return true

func enter_world(job:int,travel:bool=false,measuring:bool=false,entry:=Vector2.INF)->void:
	benchmark=measuring
	if not atlas:
		start(-1)
		voice.stop_all()
		hud.subtitle_time=0.
		get_viewport().use_occlusion_culling=quality>0
		atlas=Atlas.new()
		add_child(atlas)
		atlas.low=quality==0
		atlas.setup(road)
		road.visible=false
		fleet.visible=false
		camera.far=141. if quality==0 else 252.
		motor.free_map=atlas
		travel=true
	if atlas.task==4 and not travel and job not in [4,5,6]:
		driver.position.y=Atlas.height(driver.position.z)+.004
		driver.rotation.x=0.
	if travel or job in [4,5,6]:
		atlas.spawn(motor,city,entry)
		fleet.enter_district(city)
		for mark in road_marks:mark.visible=false
		race_started=false
		chasing=motor.heading
	atlas.sprint.active=false
	atlas.choose(city,job,motor.hits)
	if job in [4,5,6]:atlas.trial_start(self,city)
	fleet.reset(0.)
	fleet.city_traffic(motor,atlas,0.)
	change("drive")
	weather()
	follow(1,true)

func start(idx:int,second:bool=false,storm:bool=false)->void:
	for jet in jets:jet.emitting=false
	if atlas:
		atlas.visible=false
		get_viewport().use_occlusion_culling=false
		atlas.queue_free()
		atlas=null
		motor.free_map=null
		road.visible=true
		camera.far=1750.
	fleet.visible=true
	voice.stop_all()
	hud.subtitle_time=0
	hud.popup_time=0
	if storm:run.start_storm(profile.data)
	else:run.begin(idx,profile.data,second)
	start_d=run.job.start*road.length
	motor.open_coast=run.index<0
	motor.place(start_d)
	motor.hits=0;motor.jumps=0;motor.drift_time=0;motor.boost_time=0
	motor.nitro=1; motor.travelled=0;previous_hits=0;prev_jumps=0
	chasing=motor.heading
	rewind.clear()
	frames_since_reset=0;notice_time=0;warning="";finished=false
	race_started=false;turn_count=0
	fleet.reset(start_d)
	for mark in road_marks:mark.visible=false
	flash=0.0;drift_announced=false;nitro_low=false;ripple_timer=0.0
	change("drive")
	weather()
	fleet.traffic(motor,0,run,start_d,benchmark)
	if storm:notify("STORM_TIP",4.)
	if second:notify("ROLE",4)
	follow(1,true)
	if not review:
		if storm:voice.say("echo_ready")
		elif idx>=0 and idx<5:voice.say("intro_"+str(run.job.id))
		elif not radio_greeted:radio_greeted=true;voice.say("radio_hello")


func weather()->void:
	leaves.visible=quality>0 and not atlas and mode=="drive" and road.valley(motor.along)>.8 and rain<.1 and fposmod(world_time,48.)<5.
	leaves.custom_aabb=AABB(driver.position-Vector3(28.,3.,28.),Vector3(56.,20.,56.))
	breeze.set_shader_parameter("focus",driver.position)
	breeze.set_shader_parameter("storm",rain)
	var phase:=fposmod(world_time,720.0)
	if run.index>=0:phase=run.job.weather*180.0+20
	if run.storm:phase=352.+smoothstep(0.,8.,run.elapsed)*68.
	if benchmark:phase=(350.+run.elapsed*1.6 if atlas else 30.)
	golden=maxf(.52,smoothstep(115,191,phase))*(1.0-smoothstep(315,370,phase))*(1.-smoothstep(590.,675.,phase))
	night=smoothstep(490,565,phase)*(1.0-smoothstep(670,720,phase))
	rain=smoothstep(345,394,phase)*(1.0-smoothstep(484,542,phase))
	dawn=1.-smoothstep(22.,83.,minf(phase,720.-phase))
	motor.wet=rain
	road.flooding=(phase>=360 and phase<540) if run.index<0 else (run.index==2 and run.rescued)
	road.sea_level(0.45 if road.flooding else -1.6)
	warning=""
	if phase>=300 and phase<360 and run.index<0:
		warning=tr("TIDE_WARN")
		if not tide_warned and not review:tide_warned=true;voice.say("tide_warn")
	elif phase<280:tide_warned=false
	if phase>=283 and phase<343 and run.index<0:
		if not rain_warned and not review:rain_warned=true;voice.say("rain_warn")
	elif phase<270:rain_warned=false
	if phase>=283 and phase<343 and run.index<0 and warning=="":warning=tr("RAIN")
	if road.flooding and motor.along/road.length>.814 and motor.along/road.length<.925:warning=tr("WATER")
	for barricade in road.closed:barricade.visible=road.flooding and (run.index>=0 or barricade==road.closed[0])
	road.gate=run.index>=0 and profile.data.care<30 and run.index!=4 and not benchmark
	road.shop=run.index<0 or profile.data.help>=3 or run.index==4 or benchmark
	road.market_gate.visible=not road.shop
	road.obstacles.visible=road.gate
	sun.light_color=Color("fffbf4").lerp(Color("ffe8d4"),dawn).lerp(Color("ffd7af"),golden).lerp(Color("b4c6eb"),night)
	sun.light_energy=lerpf(.92-.63*rain-.18*golden,.12,night)
	var canyon:=smoothstep(.021,.08,road.frac(motor.along))*(1.-smoothstep(.381,.432,road.frac(motor.along)))
	var solar:=sin(phase*TAU/720.)
	sun.rotation_degrees=Vector3(lerpf(-39+golden*19,-14+golden*3,canyon)-solar*3.,-67+126*golden+night*14+canyon*(-118-126*golden)+solar*8.,0)
	# Early sun crosses the promenade from over the bay.
	sun.rotation_degrees=sun.rotation_degrees.lerp(Vector3(-15.,-137.,0.),dawn*(1.-canyon))
	# Cool moon fill so the city stays readable at night.
	moon.light_energy=lerpf(.23-.12*rain,.67,night)
	moon.rotation_degrees=Vector3(-56,sun.rotation_degrees.y+150.0,0)
	moon.visible=true
	sun.light_angular_distance=.68+rain*1.42
	sun.shadow_opacity=.74-.14*golden-.29*rain
	sun.shadow_blur=1.16+.42*golden+.64*rain
	env.background_energy_multiplier=lerpf(1.17-.67*rain-.58*golden-.16*dawn,.046,night)
	env.ambient_light_color=Color("c2ccd6").lerp(Color("e1d6d0"),golden).lerp(Color("6d88bc"),night)
	env.ambient_light_sky_contribution=.56-.21*night-.12*golden
	env.ambient_light_energy=.72-.43*night-.085*rain+.08*golden
	env.tonemap_exposure=1.075-.14*golden-.11*rain
	env.fog_density=.00081+rain*.00242+night*.0011+dawn*.00019
	env.fog_light_color=Color("acbac1").lerp(Color("b9b7b5"),dawn).lerp(Color("b9a698"),golden).lerp(Color("16283e"),night)
	env.glow_intensity=.24+night*.095
	env.adjustment_saturation=.968-golden*.042-rain*.051
	env.adjustment_contrast=1.01-golden*.025
	if atlas:
		env.fog_density=(.0056 if quality==0 else .00168)+rain*.0021+night*.0006
		env.ambient_light_energy=.59-.39*night+.045*golden
		env.ambient_light_color=Color("c7d1d8").lerp(Color("a3adc2"),night)
		env.tonemap_exposure=1.03-.055*golden-.11*rain
		env.adjustment_contrast=1.043
		env.adjustment_saturation=.98-.055*rain
		sun.light_energy=(1.24-.73*rain-.11*golden)*(1.-night)+.13*night
		sun.shadow_opacity=.86-.27*rain
		sun.rotation_degrees=Vector3(-48.+golden*21.,-73.+golden*99.,0.)
		atlas.bazaar.mat.set_shader_parameter("evening",night+.17*golden+.21*rain)
		atlas.asphalt.set_shader_parameter("evening",night)
		atlas.asphalt.set_shader_parameter("wetness",rain)
		atlas.bridges.pavement.set_shader_parameter("wet",rain)
		atlas.trips.material.set_shader_parameter("wetness",rain)
		atlas.lanes.mat.set_shader_parameter("wetness",rain)
		atlas.lanes.mat.set_shader_parameter("evening",night*.92+golden*.25+rain*.21)
		warning=""
	if not atlas:road.show_district(motor.along)
	road.set_weather(rain,night,golden)
	road.route_road.set_shader_parameter("residual_water",dawn*.93 if quality>0 else 0.)
	if not atlas:road.shop_lights(motor.along,night+.66*golden+.35*rain+.16*(1.-night))
	# Sky panorama follows the time of day: blue day sky, warm sunset, starry night.
	var want:String=HDR
	if night>.55:want=HDR_NIGHT
	elif golden>.55:want=HDR_SUNSET
	# Fade into each exposure over the approaching weather interval.
	var sky_b:String=HDR_SUNSET
	var weight:=maxf(golden,dawn*.374)
	if sky_b!=sky_alt:
		sky_alt=sky_b
		atmosphere.set_shader_parameter("alternate",load(sky_b))
	atmosphere.set_shader_parameter("blend",smoothstep(.1,.95,weight))
	if pano_ref!=null and sky_key!=want:
		sky_key=want
		pano_ref=load(want)
	var sun_dir:=sun.global_transform.basis.z.normalized()
	atmosphere.set_shader_parameter("sun_dir",sun_dir)
	atmosphere.set_shader_parameter("foothills",lerpf(.48,1.,smoothstep(2800.,4350.,-camera.position.z)) if atlas else 0.)
	atmosphere.set_shader_parameter("dark",night)
	atmosphere.set_shader_parameter("night_sky",preload(HDR_NIGHT))
	if night>0.:env.background_energy_multiplier=lerpf(1.17-.67*rain-.58*golden-.16*dawn,.79,night)
	atmosphere.set_shader_parameter("cloud",rain)
	atmosphere.set_shader_parameter("ridge_offset",Vector2(camera.position.x,camera.position.z) if atlas else Vector2.ZERO)
	atmosphere.set_shader_parameter("wind_phase",.026*sin(Time.get_ticks_msec()*.000023))
	atmosphere.set_shader_parameter("dusk",golden+dawn*.29)
	road.water.set_shader_parameter("sun_dir",sun_dir)
	if atlas and atlas.coast.visible:
		var sea:ShaderMaterial=atlas.coast.surf
		sea.set_shader_parameter("sky_map",pano_ref)
		sea.set_shader_parameter("sun_vec",sun_dir)
		sea.set_shader_parameter("storm",rain)
		sea.set_shader_parameter("daylight",1.-.85*night-.24*rain+.18*rain*night)
	road.river_mat.set_shader_parameter("sun_dir",sun_dir)
	if atlas:atlas.bazaar.mat.set_shader_parameter("sky_tex",pano_ref)
	for surface in [road.water,road.river_mat,road.flood_mat,road.g.mats.loggia,road.g.mats.window]:surface.set_shader_parameter("sky_tex",pano_ref)
	fleet.busy=quality>=1 and night<.82 and rain<.85
	fleet.lighting(pano_ref,1.-.8*night-.5*rain,rain,sun_dir)
	if is_instance_valid(driver):
		for mat in driver.coatings:
			mat.set_shader_parameter("damage",sqrt(profile.condition_loss()*.01))
			mat.set_shader_parameter("panels",profile.panels())
			mat.set_shader_parameter("scenery",pano_ref)
			mat.set_shader_parameter("daylight",1.0-.8*night-.5*rain)
			mat.set_shader_parameter("dirt",dirt)
			mat.set_shader_parameter("wetness",rain)
			mat.set_shader_parameter("sun_dir",sun_dir)
		driver.light.visible=night+rain>.29

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_P:command("pause" if mode=="drive" else "back")
			KEY_R:command("reset")
			KEY_C:command("camera")
			KEY_M:command("map")
			KEY_H:command("horn")
			KEY_ENTER:
				if mode=="result":command("restart")
				elif mode=="brief":command("launch")
				else:command("resume")

func _notification(what:int)->void:
	if not is_node_ready():return
	if what==NOTIFICATION_APPLICATION_RESUMED:
		requested_hz=0
		refresh_clock=0.
		reset_view=true
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode=="drive" and not review:command("pause")
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:command("pause" if mode=="drive" else "back")

var garage_note:=""
var confirm_car:=""
func command(k:String)->void:
	if k!=confirm_car:confirm_car=""
	if k=="repair" and mode=="garage":
		if profile.repair():
			garage_note="Bodywork restored"
			weather()
			if not review:profile.save()
		else:garage_note="Need %d more HM"%maxi(0,profile.condition_loss()*2-int(profile.data.coins))
		hud.queue_redraw()
		return
	if k=="garage":
		garage_note=""
		garage_page=maxi(0,CATALOG.find(profile.data.car))/4
	if k in ["next_class","prev_class"]:
		garage_page=posmod(garage_page+(1 if k=="next_class" else -1),3)
		hud.queue_redraw()
		return
	if k in ["ridge_run","airstrip"]:
		go_trip(k=="ridge_run")
		return
	if k=="stunt_park":
		go_park()
		return
	if k.begins_with("fit_") and mode=="garage":
		var part:=k.get_slice("_",1).to_int()
		if profile.install(part):
			replace_car()
			garage_note=Profile.PARTS[part]+" fitted • Level "+str(profile.level(part))
			sfx.play("chime",-3.)
			if not review:profile.save()
		elif profile.level(part)<3:
			garage_note="Earn %d more HM"%(Profile.PRICES[profile.level(part)]-profile.data.coins)
		else:garage_note="Already fully upgraded"
		hud.queue_redraw()
		return
	if (k=="map" and mode in ["drive","atlas","pause","home","map"]) or (k=="back" and mode=="atlas"):
		if mode=="atlas":command("resume")
		else:change("atlas")
		return
	if k=="coastal_jobs":last_menu="atlas";change("map");return
	if k=="travel":enter_world(-1,true);return
	if k=="route":
		if not atlas:enter_world(-1,true,false,Atlas.COAST_EXIT+Vector2(5.,3.))
		else:enter_world(-1)
		return
	if k in ["bridge_route","coast_route"]:
		city=11 if k=="bridge_route" else 0
		command("route")
		atlas.route[0]=Atlas.BRIDGE if city==11 else Atlas.COAST_EXIT
		atlas.aim()
		return
	if k=="explore":
		if atlas:change("atlas")
		else:enter_world(-1,true)
		return
	if k.begins_with("city_"):
		city=k.get_slice("_",1).to_int()
		hud.queue_redraw()
		return
	if k.begins_with("contract_"):
		enter_world(k.get_slice("_",1).to_int())
		return
	if atlas:
		match k:
			"map","jobs":change("atlas");return
			"coastal_jobs":last_menu="atlas";change("map");return
			"travel":enter_world(-1,true);return
			"route":enter_world(-1);return
			"restart":
				var reserve:=Atlas.Trips.kind(Atlas.flat(driver.position))
				if reserve!=0 and atlas.task<0:
					go_trip(reserve==1);return
				if atlas.stunts.contains(Atlas.flat(driver.position)):
					go_park();return
				enter_world(atlas.task,true)
				return
			"reset","checkpoint","rewind":
				var reserve:=Atlas.Trips.kind(Atlas.flat(driver.position))
				if reserve!=0 and atlas.task<0:
					go_trip(reserve==1);return
				if atlas.stunts.contains(Atlas.flat(driver.position)):
					go_park();return
				if atlas.task==4:
					atlas.trial.reset_car(motor)
					command("resume");return
				city=Atlas.nearest(Atlas.flat(driver.position))
				enter_world(-1,true)
				return
			"back":
				if mode=="atlas":command("resume");return
	if mode=="result" and k=="reset":return
	if k=="horn":
		if mode=="drive":
			sfx.play("horn",-3.0)
			if atlas:atlas.life.horn_time=1.6
		return
	if k=="layout":sfx.play("click",-6.0);change("layout");return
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
		"pause":sfx.play("click",-8.0);change("pause");return
		"back":
			sfx.play("click",-8.0)
			if mode=="report" and atlas:enter_world(-1,true)
			elif mode=="result" or mode=="report":command("coast")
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
			sfx.play("click",-8.0)
			last_menu="atlas" if mode=="atlas" else ("home" if mode=="home" else "pause")
			change(k);return
		"launch":
			benchmark=false;start(selected);return
		"storm":
			if run.can_rematch():start(0,false,true)
			return
		"restart":
			if benchmark:
				command("benchmark")
				return
			start(run.index,false,run.storm);return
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
			benchmark=true
			timings.clear()
			benchmark_draws.clear()
			benchmark_primitives.clear()
			missed_deadlines=0
			last_sample_usec=0
			if atlas:
				city=4
				enter_world(-1,true,true)
				run.elapsed=0.
				benchmark_pose(0.)
				driver.reset_physics_interpolation()
				follow(1.,true)
			else:start(-1)
			benchmark_budget=maxi(30,Engine.max_fps)
			initial_budget=benchmark_budget
			race_started=true
			return
		"copy":DisplayServer.clipboard_set("\n".join(report));return
		"quality":data.quality=(int(data.quality)+2)%5-1;apply_quality()
		"camera":
			data.camera=(int(data.camera)+1)%4
			if mode=="drive":follow(1,true)
		"opacity":data.opacity=[.4,.6,.8,1.][(roundi(data.opacity*5.)-1)%4]
		"frame_cap":
			var caps:=[0,30,60,120]
			data.frame_cap=caps[(caps.find(int(data.frame_cap))+1)%caps.size()]
			apply_quality()
		"size":data.size=1.12 if data.size==1.0 else (.85 if data.size>1 else 1.0)
		"difficulty":data.difficulty=(int(data.difficulty)+1)%3
		"debug":debug=not debug
		"steering":data.steering=1.25 if data.steering==1. else (.75 if data.steering>1. else 1.)
		"fov_gain":data.fov_gain=1.25 if data.fov_gain==1. else (.5 if data.fov_gain>1. else 1.)
		var id when id in CATALOG:
			if not data.owned.has(k):
				var cost:int=Profile.COST[k]
				if mode!="garage":return
				if data.coins<cost:
					garage_note="Earn %d more HM"%(cost-data.coins)
					hud.queue_redraw()
					return
				if confirm_car!=k:
					confirm_car=k
					garage_note="Tap again to buy • %d HM"%cost
					hud.queue_redraw()
					return
				if not profile.buy(k):return
				sfx.play("chime",-3.)
			confirm_car=""
			garage_note=""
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
			if k=="audio":
				voice.enabled=data.audio
				ambience.live=data.audio
	if not review:profile.save()
	hud.queue_redraw()

func replace_car()->void:
	var old_pose:=driver.transform
	var d:=motor.along
	var lane:=motor.offset
	load_car()
	motor.place(d,lane)
	if atlas:
		if atlas.stunts.oriented:
			atlas.stunts.spawn(motor)
			stunt_paid=0
		else:
			driver.transform=old_pose
			driver.reset_physics_interpolation()
			motor.heading=driver.rotation.y
		fleet.visible=false
	if run.index>=0:
		start(run.index,false,run.storm)
		change("garage")
	driver.light.visible=rain>.3 or night>.3

func preference(k:String)->String:
	var n:int=int(profile.data.get(k,0))
	match k:
		"debug":return tr("ON" if debug else "OFF")
		"camera":return tr(["CHASE","HOOD","AERIAL","BUMPER"][n])
		"quality":return tr(["ON","LOW","MEDIUM","HIGH","ULTRA"][n+1]) if n>=0 else "Auto"
		"frame_cap":return "Auto" if int(profile.data.frame_cap)==0 else str(int(profile.data.frame_cap))
		"steering","fov_gain":return str(roundi(profile.data[k]*100))+"%"
		"opacity":return str(roundi(profile.data.opacity*100))+"%"
		"size":return str(roundi(profile.data.size*100))+"%"
		"difficulty":return tr(["EASY","NORMAL","HARD"][n])
	return tr("ON" if n else "OFF")

func objective()->String:
	if run.storm:return tr("STORM_LEFT" if run.storm_lane()<0. else "STORM_RIGHT")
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
	if run.storm:return tr("STORM_TIME")%[run.elapsed,run.par]
	var s:="%.1f s   /   %.1f s"%[run.elapsed,run.par]
	if run.index==1:s=tr("SPILL")+" %d%%    %.1f s"%[run.spilled*100,run.time_left()]
	if run.index==2:s="%.1f s"%run.time_left()+"   ·   "+tr("TIDE")
	if run.index==3 and run.role==1:s=tr("POLICE")+"  %d m"%int(run.distance-run.chase)
	if run.delta!=0:s+="    %+.2f s"%run.delta
	return s

func hud_visible()->bool:
	return mode=="drive"

func _physics_process(dt:float)->void:
	if mode!="drive" or review:return
	previous_pose=Vector4(motor.heading,motor.pitch,motor.compression,world_time)
	previous_motion=Vector3(motor.speed,motor.shake,motor.along)
	var previous_position:=driver.global_position
	step_game(dt)
	if driver.global_position.distance_squared_to(previous_position)>64.:reset_view=true

static func city_sample(seconds:float)->Vector2:
	var depth:=seconds*14.-360.
	return Atlas.centre(4)+Vector2(Atlas.Lanes.bend(4,depth)+3.5,-depth)

func benchmark_pose(dt:float)->void:
	if atlas:
		# Follow the curved market through seven streaming seams in changing rain.
		var at:=city_sample(run.elapsed)
		var forward:=city_sample(run.elapsed+.025)-city_sample(run.elapsed-.025)
		atlas.stream(at)
		motor.heading=atan2(-forward.x,-forward.y)
		driver.transform=Transform3D(Basis(Vector3.UP,motor.heading),Atlas.surface(at,.004))
		motor.speed=forward.length()*20.
	else:
		# A repeatable coast lap. Never teleport or reset interpolation mid-lap.
		motor.along=fposmod(start_d+run.elapsed*road.length/60.,road.length)
		motor.speed=road.length/60.
		driver.position=road.pos(motor.along,motor.offset,.006+road.ground_offset(motor.along,motor.offset))
		driver.basis=road.orient(motor.along)
		motor.heading=driver.rotation.y
		motor.pitch=driver.rotation.x
	motor.velocity=-driver.basis.z*motor.speed
	driver.animate(motor.speed,0.,false,dt)

func step_game(dt:float)->void:
	if atlas and atlas.coast.falling:
		for jet in jets:jet.emitting=false
		flash=move_toward(flash,0.,dt*2.4)
		notice_time-=dt
		atlas.coast.tick(self,dt)
		return
	var input_x:float=float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or hud.held("right"))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or hud.held("left"))
	if profile.data.tilt:input_x=clampf(input_x+Input.get_gravity().x*.22,-1,1)
	var gas:bool=hud.held("gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var stop:bool=hud.held("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var drift:bool=hud.held("drift") or Input.is_key_pressed(KEY_SPACE)
	var boost:bool=hud.held("nitro") or Input.is_key_pressed(KEY_SHIFT)
	var auto_drive:bool=profile.data.auto and (not atlas or atlas.task not in [0,3,4,7,8])
	if atlas and atlas.trial and atlas.task>=5 and atlas.trial.delay>0.:
		gas=false
		stop=false
		auto_drive=false
		boost=false
	if gas or stop or auto_drive:race_started=true
	if not race_started:return
	if profile.data.first and not review:
		profile.data.first=false;notice_time=0;profile.save()
	if benchmark:
		run.elapsed+=dt
		benchmark_pose(dt)
		if run.elapsed>=60:finish_benchmark();return
	else:
		motor.assist=.62 if profile.data.assist else 0.0
		motor.steering_gain=profile.data.steering
		motor.tick(dt,Vector3(input_x,float((gas or auto_drive) and not stop),float(stop)),drift,boost)
	if cross_region():return
	if atlas:
		if atlas.coast.falling:
			if atlas.task>=0:atlas.finish_job(self,false,"Vehicle lost at sea")
			return
		if frames_since_reset%3==0:
			atlas.anticipate(Atlas.flat(driver.position),Atlas.flat(motor.velocity))
		fleet.city_traffic(motor,atlas,dt,benchmark)
		atlas.life.tick(atlas,driver.position,night,quality,dt)
		if not benchmark:
			atlas.verge.tick(atlas,self,dt)
			atlas.crossing.tick(atlas,self,dt)
			atlas.life.react(self,dt)
		if atlas.sprint.active:atlas.sprint.tick(self,dt)
		if atlas.stunts.contains(Atlas.flat(driver.position)):park_events(dt)
	else:fleet.traffic(motor,dt,run,start_d,benchmark)
	frames_since_reset+=1
	world_time+=dt
	ripple_clock+=dt
	notice_time-=dt
	flash=maxf(0.0,flash-dt*2.4)
	dirt=clampf(dirt+ (0.012 if motor.sand else 0.0)*dt*(1.0+absf(motor.speed)*.04),0.06,0.95)
	if frames_since_reset%12==0:weather()
	if benchmark:return
	if not atlas and frames_since_reset%6==0:
		rewind.append([motor.along,motor.offset,motor.velocity,motor.heading,run.distance])
		if rewind.size()>30:rewind.pop_front()
	if motor.drift and frames_since_reset%2==0:
		for x in [-.79,.79]:
			var mark:=road_marks[skid_index]
			skid_index=(skid_index+1)%road_marks.size()
			mark.visible=true;mark.basis=road.orient(motor.along)
			mark.position=road.pos(motor.along-1.27,motor.offset+x,.042)
			if atlas:
				mark.basis=driver.basis
				mark.position=driver.transform*Vector3(x,.018,driver.axle)
	fx_update(dt)
	if motor.hits!=previous_hits:
		if motor.hits>previous_hits:
			profile.impact(motor.impact_speed if motor.impact_speed>0. else 4.,motor.impact_panel)
			motor.impact_speed=0.
			motor.impact_panel=0
			if not review:profile.save()
		motor_audio.hit=1.0
		previous_hits=motor.hits
		flash=.65
		sfx.play("crash",-2.0,rng.randf_range(.92,1.08))
		if profile.data.vibrate and OS.has_feature("android"):Input.vibrate_handheld(43)
		memory(-7,0,0,0)
	if motor.jumps!=prev_jumps:
		prev_jumps=motor.jumps
		sfx.play("nitro",-6.0,1.3)
		memory(0,7,1,0)
	if motor.drift and not drift_announced and motor.slide_time>.45:
		drift_announced=true
		hud.popup("DRIFT")
		profile.data.style=clampi(int(profile.data.style)+2,0,100)
		voice.say("drift_good")
	elif not motor.drift:drift_announced=false
	if motor.nitro<.2:nitro_low=true
	elif nitro_low and motor.nitro>.95:nitro_low=false;voice.say("nitro")
	if atlas:
		if frames_since_reset%30==0 and atlas.task<0:
			var here:=Atlas.flat(driver.position)
			var district_id:=Atlas.nearest(here)
			var town:String=Atlas.NAMES[district_id]
			if not profile.data.visited.has(town) and here.distance_to(Atlas.centre(district_id))<Atlas.radius(district_id):
				profile.data.visited[town]=true
				notify("Discovered %s   •   %d / %d"%[town,profile.data.visited.size(),Atlas.NAMES.size()])
				if not review:profile.save()
		atlas.update_job(self,dt)
		return
	if run.index<0 and motor.sinking>2.0:
		motor.place(motor.along,road.bypass(motor.along))
		notify("Tow • −%d HM"%profile.tow())
		if not review:profile.save()
	if run.index<0 and motor.travelled>float(turn_count+1)*500:
		turn_count+=1;memory(4,int(motor.drift_time),0,0)
	if run.index<0:
		for i in 2:
			if int(profile.data.secrets)&(1<<i):continue
			if absf(road.delta(motor.along,road.length*[.288,.645][i]))<9 and absf(motor.offset)>13:
				profile.data.secrets=int(profile.data.secrets)|(1<<i)
				profile.data.coins+=100;notify(tr("HIDDEN")+"   +100 HM")
				voice.say("hidden")
				if not review:profile.save()
	var missed:=run.missed
	var event:=run.tick(dt,motor,profile.data)
	if event=="GATE":
		rewind.clear()
		sfx.play("chime",-4.0)
		voice.say("checkpoint")
		if run.storm:notify("STORM_SLOW" if missed<run.missed else "GATE",1.3)
		else:notify("DRIFT_HELP" if run.index==0 and run.stage==1 else ("NITRO_HELP" if run.index==0 else "GATE"))
	if event=="ROLE":
		sfx.play("chime",-4.0)
		voice.say("echo_ready",true)
		start(3,true)
	if event=="WIN" or event=="FAIL":
		if run.solved:
			sfx.play("chime",-2.0,1.2)
			voice.say("win",true)
			if run.personal_best:voice.say("new_best")
			memory(6,int(motor.drift_time),0,1 if run.index in [0,1,2] else 0)
		elif run.storm:sfx.play("click",-4.)
		else:
			var fk:="fail_spill"
			if run.reason=="COLD":fk="fail_cold"
			elif run.reason=="FLOODED":fk="fail_flood"
			elif run.reason=="CAUGHT":fk="fail_caught"
			voice.say(fk,true)
		result_note=tr("PRIZE")+"   "+str(mini(int(profile.data.help),3))+" / 3    ·    "+tr("COINS")+"   "+str(int(profile.data.coins))
		if run.reason=="FLOODED" and motor.submerged:
			result_note="Rescue −%d HM   •   Balance %d HM"%[profile.tow(),profile.data.coins]
		elif run.storm:result_note=tr("STORM_TIME")%[run.elapsed,run.par]
		elif run.can_rematch():result_note=tr("STORM_TIP")
		finished=true
		if not review:profile.save()
		change("result")

func fx_update(dt:float)->void:
	# Tyre smoke, wet spray and sand dust from the rear wheels.
	var sp:=absf(motor.speed)
	var drifting:=motor.drift and sp>8.0
	var dusty:=motor.sand and sp>6.0
	var spraying:=motor.wet>0.25 and sp>13.0 and (drifting or motor.boosting or sp>22.0)
	var flooded:=motor.submerged and sp>1.5
	var exhaust:=not (drifting or dusty or spraying or flooded) and sp>2. and motor.throttle>.12
	var on:bool=(drifting or dusty or spraying or flooded or exhaust) and not motor.airborne and not (atlas and atlas.stunts.air)
	var half_axle:=driver.axle+.06
	if smoke_l and smoke_r:
		var rear:=driver.basis
		smoke_l.global_position=driver.position+rear*Vector3(-driver.track,.12,half_axle)
		smoke_r.global_position=driver.position+rear*Vector3(driver.track,.12,half_axle)
		if exhaust:
			smoke_l.global_position=driver.position+rear*Vector3(-.55,.32,driver.body_mesh.mesh.get_aabb().end.z)
		smoke_l.emitting=on
		smoke_r.emitting=on and not exhaust
		for emitter:CPUParticles3D in [smoke_l,smoke_r]:
			emitter.scale_amount_min=.13 if exhaust else .36
			emitter.scale_amount_max=.44 if exhaust else (1.28 if dusty else 1.84)
		var col:=Color(.9,.9,.93,.6)
		if flooded or (spraying and not drifting):col=Color(.82,.9,.96,.5)
		elif dusty:col=Color(.72,.65,.53,.31)
		elif exhaust:col=Color(.78,.82,.86,.23)
		if spraying or flooded:col.a+=.12
		smoke_mat_l.set_shader_parameter("tint",col)
		smoke_mat_r.set_shader_parameter("tint",col)
		var speedpush:=.82 if exhaust else 1.56+clampf(sp*.045,0,1.8)
		smoke_l.initial_velocity_max=speedpush;smoke_r.initial_velocity_max=speedpush
	wheel_water(dt,sp)

func setup_jets()->void:
	var bead:=SphereMesh.new()
	bead.radial_segments=5
	bead.rings=2
	bead.radius=.033
	bead.height=.098
	var tint:=StandardMaterial3D.new()
	tint.albedo_color=Color("c1edf4")
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.material=tint
	for i in 4:
		var jet:=CPUParticles3D.new()
		jet.emitting=false
		jet.mesh=bead
		jet.amount=22
		jet.local_coords=false
		jet.lifetime=.43
		jet.gravity=Vector3.DOWN*13.
		jet.spread=34.
		jet.scale_amount_min=.36
		jet.scale_amount_max=1.35
		jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(jet)
		jets.append(jet)

func wheel_water(dt:float,sp:float)->void:
	ripple_timer-=dt
	var sent:=false
	for i in jets.size():
		var jet:=jets[i]
		if sp<.65 or motor.airborne or (atlas and (atlas.stunts.air or atlas.coast.falling)):
			jet.emitting=false
			continue
		var side:=1. if i%2 else -1.
		var delta:=driver.basis*Vector3(side*driver.track,0.,driver.axle if i>=2 else -driver.axle)
		var foot:=driver.position+delta
		var level:float=-INF
		if atlas:
			var q:=Atlas.flat(foot)
			if atlas.river_depth(q)>1.94:level=atlas.river_bed(q,1.94)
			elif Atlas.Boundary.shoreline(q)<0. and not Atlas.Boundary.pier(q):level=Atlas.Boundary.SEA
		else:
			var d:=motor.along+road.tangent(motor.along).dot(delta)
			var x:=motor.offset+road.crossroad(motor.along).dot(delta)
			if road.flooding and absf(x)<road.tide_width(d):level=road.at(d).y+.024+.018*road.tide_width(d)
			elif x< -12.1 and x> -38.5 and road.valley(d)>.5:level=road.river_y(d)
			else:level=road.sea_y
		if foot.y>level+.065:
			jet.emitting=false
			continue
		foot.y=level+.025
		jet.position=foot
		jet.direction=(driver.basis.x*side+Vector3.UP*1.35-motor.velocity.normalized()*.36).normalized()
		jet.initial_velocity_max=clampf(sp*.32,1.25,6.)
		jet.initial_velocity_min=jet.initial_velocity_max*.44
		jet.emitting=sp>1.3
		if ripple_timer<=0. and ripples.size()==8:
			ripples[ripple_next]=Vector4(foot.x,foot.z,ripple_clock,clampf(sp*.15,.35,1.))
			ripple_next=(ripple_next+1)%8
			sent=true
	if sent:ripple_timer=.22
	var surfaces:Array=[road.river_mat,atlas.coast.surf] if atlas else [road.river_mat,road.water,road.flood_mat]
	for mat:ShaderMaterial in surfaces:
		if sent:mat.set_shader_parameter("tyre_hits",ripples)
		mat.set_shader_parameter("wake_time",ripple_clock)

func memory(c:int,s:int,j:int,h:int)->void:
	var note:=profile.remember(c,s,j,h)
	if note!="":
		notify(note)
		if note=="RAMP_OK":road.ramp=true;road.update_ramp();voice.say("ramp_ok")
		elif note=="SHOP_OK":voice.say("shop_ok")
		elif note=="BLOCK":voice.say("block")
	if not review:profile.save()

func go_trip(ridge:bool)->void:
	city=2 if ridge else 3
	enter_world(-1,true)
	var point:=Vector2(3300.,-3008.) if ridge else Vector2(-3300.,515.)
	driver.transform=Transform3D(Basis.IDENTITY,Atlas.point(point,atlas.wheel_ground(point)+.004))
	motor.heading=0.
	chasing=0.
	driver.reset_physics_interpolation()
	atlas.stream(point)
	atlas.marker.visible=false
	fleet.city_traffic(motor,atlas,0.)
	race_started=false
	follow(1.,true)
	atlas.sprint.arm(self,ridge)
	notify("Stay on the pass • No crashes" if ridge else "Stay on the runway • Beat your best",3.)

func go_park()->void:
	city=3
	enter_world(-1,true)
	atlas.marker.visible=false
	atlas.stunts.spawn(motor)
	atlas.stream(Atlas.flat(driver.position))
	stunt_paid=0
	stunt_stuck=0.
	chasing=motor.heading
	fleet.city_traffic(motor,atlas,0.)
	race_started=false
	follow(1.,true)
	notify("Stunt Park • Accelerate straight into the loop",4.)

func park_events(dt:float)->void:
	var park:Node3D=atlas.stunts
	if park.score>stunt_paid:
		var reward:=maxi(1,roundi((park.score-stunt_paid)*.045))
		stunt_paid=park.score
		profile.data.coins+=reward
		profile.data.stunt_best=maxi(profile.data.stunt_best,park.score)
		hud.popup("+%d HM"%reward)
		sfx.play("chime",-6.)
		if not review:profile.save()
	elif park.score<stunt_paid:stunt_paid=park.score
	if motor.throttle>.84 and absf(motor.speed)<.45 and not park.air and not motor.braking:
		stunt_stuck+=dt
		if stunt_stuck>4.:go_park()
	else:stunt_stuck=0.

# Clip the entire segment against each footprint, including thin posts.
static func camera_hit(origin:Vector2,delta:Vector2,box:Rect2)->float:
	var enter:=0.
	var leave:=1.
	for axis in 2:
		if absf(delta[axis])<.00001:
			if origin[axis]<box.position[axis] or origin[axis]>box.end[axis]:return 1.
			continue
		var a:float=(box.position[axis]-origin[axis])/delta[axis]
		var b:float=(box.end[axis]-origin[axis])/delta[axis]
		enter=maxf(enter,minf(a,b))
		leave=minf(leave,maxf(a,b))
		if enter>leave:return 1.
	return enter

static func boom_step(current:float,safe:float,dt:float)->float:
	return minf(safe,lerpf(current,1.,1.-exp(-dt*7.5)))

func follow(dt:float,snap:bool=false)->void:
	snap=snap or reset_view
	reset_view=false
	if snap:
		boom_fraction=1.
		previous_pose=Vector4(motor.heading,motor.pitch,motor.compression,world_time)
		previous_motion=Vector3(motor.speed,motor.shake,motor.along)
	var alpha:=1. if snap or review else Engine.get_physics_interpolation_fraction()
	var yaw:=lerp_angle(previous_pose.x,motor.heading,alpha)
	var pitch:=lerpf(previous_pose.y,motor.pitch,alpha)
	var compression:=lerpf(previous_pose.z,motor.compression,alpha)
	var phase:=lerpf(previous_pose.w,world_time,alpha)
	var speed:=lerpf(previous_motion.x,motor.speed,alpha)
	var shake:=lerpf(previous_motion.y,motor.shake,alpha)
	var along:=motor.along
	if not atlas and alpha<1.:
		along-=wrapf(motor.along-previous_motion.z,-road.length*.5,road.length*.5)*(1.-alpha)
	var cam:int=profile.data.camera
	driver.visible=cam!=1 and cam!=3
	chasing=lerp_angle(chasing,yaw,1.0 if snap else 1.0-exp(-dt*(8.5+absf(motor.steer)*4.)))
	var rear:=Basis(Vector3.UP,chasing).z
	# Match the pose being rendered between 60 Hz physics ticks.
	var pose:=driver.global_transform if snap or review else driver.get_global_transform_interpolated()
	var p:=pose.origin
	var sp:=absf(speed)
	var target_fov:=(54. if cam==0 else 60.)+clampf(sp/maxf(1.0,motor.speed_limit),0.0,1.0)*19.0*float(profile.data.fov_gain)+(6.0 if motor.boosting else 0.0)
	camera.fov=lerpf(camera.fov,minf(82.0,target_fov),1.0 if snap else 1.0-exp(-dt*5.0))
	if atlas and atlas.coast.falling:
		driver.visible=true
		camera.position=p+rear*7.2+Vector3.UP*3.3
		camera.position.y=maxf(camera.position.y,1.64)
		camera.look_at(p)
		return
	if atlas and atlas.stunts.oriented:
		var rig:=pose.basis.orthonormalized()
		var seat:=Vector3(0,1.13,-.64) if cam==1 else Vector3(0,2.1,5.44)
		if cam==3:seat=Vector3(0,.51,-2.2)
		camera.position=p+rig*seat
		camera.look_at(p+rig*Vector3(0,.82,-3.7),rig.y)
		if snap:camera.reset_physics_interpolation()
		return
	var extra:=.32 if profile.data.car in ["suv","trail","pickup","utility"] else 0.
	if cam==0:
		var dist:=5.83+extra+clampf(sp*.024,0.,1.13)
		var target:=p+rear*dist+Vector3.UP*(1.93+extra+pitch*-1.0+compression*.4)
		if not atlas:
			var back_d:=along+rear.dot(road.tangent(along))*dist
			var back_x:=motor.offset+rear.dot(road.crossroad(along))*dist
			target.y=maxf(target.y,road.at(back_d).y+road.ground_offset(back_d,back_x)+1.72)
		elif atlas.task!=4:
			target.y=maxf(target.y,atlas.wheel_ground(Atlas.flat(target))+1.72)
		if atlas and atlas.task==4:
			var side:=1. if atlas.stage==0 else -1.
			target=p+rear*(6.1*side)+Vector3.UP*3.15
		if atlas and atlas.obstacles.has(atlas.tile(Atlas.flat(p))) and not atlas.stunts.contains(Atlas.flat(p)):
			var pivot:=p+Vector3.UP*(1.26+extra)
			var walls:Array=atlas.nearby_blocks(Atlas.flat(p))
			var end:=Atlas.flat(target)
			if atlas.tile(end)!=atlas.tile(Atlas.flat(p)) and atlas.obstacles.has(atlas.tile(end)):
				walls=walls+atlas.nearby_blocks(end)
			var sweep:=Rect2(Atlas.flat(p),end-Atlas.flat(p)).abs().grow(.25)
			var safe:=1.
			var start:=Atlas.flat(pivot)
			var delta:=end-start
			for wall:Rect2 in walls:
				if not wall.intersects(sweep):continue
				safe=minf(safe,camera_hit(start,delta,wall.grow(.24)))
			boom_fraction=safe if snap else boom_step(boom_fraction,safe,dt)
			target=pivot.lerp(target,boom_fraction)
		else:boom_fraction=1.
		camera.position=target
		var look:Vector3=p-rear*3.2+Vector3.UP*(.97+pitch*3.6)
		if atlas and atlas.task==4:look=p+Vector3.UP*.58-rear*(3. if atlas.stage==0 else -3.)
		var sh:float=shake+(0.3 if motor.boosting else 0.0)*(sp/55.0)
		if profile.data.shake:
			look+=Vector3(.069*sin(phase*51.),.046*sin(phase*67.),0)*sh
		camera.look_at(look)
	elif cam==1:
		camera.position=p-rear*.62+Vector3.UP*(1.18+extra+compression)
		camera.look_at(camera.position-rear*10+Vector3.UP*(pitch*9-.78))
	elif cam==3:
		camera.position=p-rear*2.2+Vector3.UP*(.51+compression)
		camera.look_at(camera.position-rear*10+Vector3.UP*pitch*9.)
	else:
		camera.position=p+Vector3.UP*21+rear*6.5
		camera.look_at(p-rear*6)
	if snap:camera.reset_physics_interpolation()

func exposure_strength()->float:
	if mode!="drive" or quality==0 or profile.data.camera==2 or high_refresh or capture_pressure:return 0.
	return Car.shutter(motor.speed)

func update_post()->void:
	air.update(road,motor.along,rain,golden,night,world_time,motor.speed)
	if not post_mat:return
	var inv:=camera.global_transform.affine_inverse()
	var sun_dir:=sun.global_transform.basis.z.normalized()
	var sd:=inv.basis*sun_dir
	var rect:=get_viewport().get_visible_rect().size
	var aspect:=rect.x/maxf(1.0,rect.y)
	var t:=tan(deg_to_rad(camera.fov)*.5)
	if sd.z<-0.05:
		var dx:=sd.x/(-sd.z)/(t*aspect)
		var dy:=sd.y/(-sd.z)/t
		post_mat.set_shader_parameter("sun_uv",Vector2(.5+dx*.5,.5-dy*.5))
		var visible_amount:=clampf((sd.y+.08)*5.0,.0,1.0)
		post_mat.set_shader_parameter("sun_amount",visible_amount*(1.0-.72*rain)*(1.0-night))
	else:
		post_mat.set_shader_parameter("sun_amount",0.0)
	post_mat.set_shader_parameter("rays",.11-.053*dawn)
	post_mat.set_shader_parameter("speed_blur",exposure_strength())
	post_mat.set_shader_parameter("dof",.07 if mode=="garage" or mode=="photo" else 0.0)
	post_mat.set_shader_parameter("night",night)
	post_mat.set_shader_parameter("rain",rain)
	post_mat.set_shader_parameter("warmth",golden*.39+dawn*.12)
	post_mat.set_shader_parameter("flash",flash)
	post_mat.set_shader_parameter("vignette",.14)

func clear_water_capture()->void:
	for surface in [road.water,road.river_mat]:
		surface.set_shader_parameter("reflect_banks",false)
		surface.set_shader_parameter("bank_image",null)

func set_street_mirror(active:bool,projection:Projection)->void:
	for mat:ShaderMaterial in [atlas.asphalt,atlas.lanes.mat]:
		mat.set_shader_parameter("street_active",active)
		mat.set_shader_parameter("street_image",refl_viewport.get_texture() if active else null)
		if active:mat.set_shader_parameter("street_projection",projection)

func update_reflection()->void:
	if not refl_on or not is_instance_valid(driver):return
	if not review:
		if mode not in ["garage","drive","home","photo"]:return
		if OS.has_feature("android"):
			var now:=Time.get_ticks_usec()
			if now<next_capture:return
			var rate:=30 if quality==2 and not high_refresh else 20
			if motor.submerged or (atlas and absf(driver.position.x-2580.)<140. and absf(driver.position.z+4800.)<480.):rate=30
			if capture_pressure:rate=18
			if mode=="drive" and absf(motor.speed)<.5:rate=mini(rate,10)
			next_capture=now+int(1000000./rate)-1000
		elif absf(motor.speed)<.25 and Engine.get_process_frames()%2!=0:return
	# Reuse the paint camera for puddles during rain. Never bind the
	# viewport texture to a surface visible to its own camera.
	var wet:=atlas==null and (rain>.18 or dawn>.06) and mode in ["drive","photo"]
	var xf:=camera.global_transform
	var fwd:=-xf.basis.z
	var up:=xf.basis.y
	var origin:=(driver.position if review else driver.get_global_transform_interpolated().origin)+Vector3.UP*1.54
	var river_view:=atlas!=null and ((absf(xf.origin.x-2580.)<133. and absf(xf.origin.z+4800.)<445.) or atlas.roads.basin(Atlas.flat(xf.origin)).is_finite())
	var valley_view:=not atlas and road.valley(motor.along)>.5
	var ocean_view:=atlas==null and quality==2 and not wet and mode in ["drive","photo"] and road.frac(motor.along)<.38
	var water_view:=river_view or ocean_view
	var street:=atlas!=null and not water_view and rain>.18 and mode in ["drive","photo"]
	refl_cam.far=(94. if quality==2 else 64.) if atlas and not water_view else 185.
	if water_view:
		var plane:=atlas.river_bed(Atlas.flat(xf.origin),1.94) if river_view else road.sea_y
		if valley_view:plane=road.river_y(motor.along)
		origin=xf.origin
		origin.y=plane*2.-origin.y
		refl_cam.global_transform=Transform3D(Basis.looking_at(fwd.bounce(Vector3.UP),up.bounce(Vector3.UP)),origin)
		refl_cam.cull_mask=4
		refl_cam.fov=camera.fov
	elif wet or street:
		var normal:=Vector3.UP
		var base:=Vector3.ZERO
		if street:
			var z:=xf.origin.z
			base=Vector3(xf.origin.x,Atlas.height(z),z)
			normal=Vector3(0.,2.,Atlas.height(z-1.)-Atlas.height(z+1.)).normalized()
		else:
			normal=road.crossroad(motor.along).cross(road.tangent(motor.along)).normalized()
			base=road.pos(motor.along)
		origin=xf.origin-normal*2.*normal.dot(xf.origin-base)
		refl_cam.global_transform=Transform3D(Basis.looking_at(fwd.bounce(normal),up.bounce(normal)),origin)
		refl_cam.cull_mask=4
		refl_cam.fov=camera.fov
	else:
		# The paint capture needs silhouettes, not pavement, UI signs or loose detail.
		refl_cam.cull_mask=4 if atlas or high_refresh or capture_pressure else 1
		var aim:=-fwd
		if driver.body=="mustang":
			# At three-quarter angles the side panel reflects across the street.
			# Turn the existing capture towards that side without adding a render pass.
			var lateral:=driver.global_basis.x
			var side:=aim.dot(lateral)
			aim=(aim+lateral*side*3.1).normalized()
		refl_cam.global_transform=Transform3D(Basis.looking_at(aim,up),origin)
		refl_cam.fov=103. if driver.body=="mustang" else 94.
	var rp:Projection=refl_cam.get_camera_projection()*Projection(refl_cam.global_transform.affine_inverse())
	var tex:=refl_viewport.get_texture()
	road.route_road.set_shader_parameter("mirror_active",wet)
	road.route_road.set_shader_parameter("mirror_tex",tex if wet else null)
	if atlas:set_street_mirror(street,rp)
	if wet:road.route_road.set_shader_parameter("mirror_matrix",rp)
	clear_water_capture()
	if water_view:
		var surface:ShaderMaterial=road.river_mat if river_view or valley_view else road.water
		surface.set_shader_parameter("bank_projection",rp)
		surface.set_shader_parameter("bank_image",tex)
		surface.set_shader_parameter("reflect_banks",true)
	for m in driver.coatings:
		m.set_shader_parameter("use_planar",not wet and not street and not water_view)
		m.set_shader_parameter("reflection_tex",null if wet or street or water_view else tex)
		m.set_shader_parameter("reflection_matrix",rp)
	refl_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _process(dt:float)->void:
	if review:return
	if OS.has_feature("web") and not web_ready and mode=="drive" and motor.speed>1.:
		web_ready=true
		print("Echo Roads driving")
	if mode=="drive":
		fleet.visible=true
		follow(dt)
		update_display(dt)
		tune_android(dt)
		if benchmark:
			benchmark_budget=maxi(30,Engine.max_fps)
			var now:=Time.get_ticks_usec()
			if last_sample_usec>0:
				var elapsed:=float(now-last_sample_usec)*.000001
				timings.append(elapsed)
				if elapsed*benchmark_budget>1.05:missed_deadlines+=1
				if timings.size()%15==1:
					benchmark_draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
					benchmark_primitives.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			last_sample_usec=now
		if profile.data.audio:
			motor_audio.vehicle_class=motor.spec.body
			motor_audio.gear=motor.gear
			motor_audio.interior=profile.data.camera==1
			motor_audio.volume_db=-6.0
			motor_audio.update(motor.engine_rpm,motor.spec.pitch,motor.throttle,motor.drift,rain,motor.sand,fleet.pass_by,motor.nitro_flame,motor.squeal,clampf(absf(motor.speed)/55.0,0.0,1.0))
			var river_amt:float=0.0
			var valley_amt:float=road.valley(motor.along)
			if valley_amt>.05:
				river_amt=valley_amt*clampf(1.0-(absf(motor.offset+25.0)-6.0)/48.0,0.0,1.0)
			ambience.update(rain,absf(motor.speed),motor.squeal,night,(1.0 if road.frac(motor.along)<.35 or road.frac(motor.along)>.70 else 0.0),1.0 if not road.is_town(motor.along) else .55,true,river_amt)
		else:
			motor_audio.volume_db=-80
			ambience.update(rain,0,0,night,0,0,false)
	elif mode=="garage" or mode=="home":
		garage_angle+=dt*.34
		driver.visible=true;fleet.visible=false
		showroom_camera()
		motor_audio.volume_db=-80
		ambience.update(rain,0,0,night,0,0.8,profile.data.audio,road.valley(motor.along)*.6)
	if not atlas:
		road.turn_wheel(dt)
		road.swing_at_anchor(dt)
		for t in road.turbines:t.rotation.z+=dt*.9
	if birds:
		birds.roam(driver.position,atlas!=null,night)
		birds.update(dt)
	if not atlas:road.follow_sea(camera.position)
	sea_pulse+=dt
	update_post()
	update_reflection()
	if is_instance_valid(motor_audio):motor_audio.stream_paused=mode!="drive"

func showroom_camera()->void:
	var home:=mode=="home"
	var radius:=6.3 if home else 8.35
	var arm:=Vector3(sin(garage_angle),0.,cos(garage_angle))
	var focus:=driver.position+Vector3.UP*.75
	var eye:=driver.position+arm*radius+Vector3.UP*2.14
	if atlas and atlas.obstacles.has(Atlas.tile(Atlas.flat(focus))):
		var blocks:Array=atlas.nearby_blocks(Atlas.flat(focus))
		for step in range(1,18):
			var probe:=Atlas.flat(focus.lerp(eye,step/17.))
			var blocked:=false
			for box:Rect2 in blocks:
				if box.grow(.23).has_point(probe):
					blocked=true
					break
			if blocked:
				eye=focus+arm*maxf(.7,radius*(step-1.)/17.)+Vector3.UP*4.6
				break
	camera.position=eye
	camera.look_at(focus)
	if home:
		camera.look_at(focus-camera.basis.x*eye.distance_to(focus)*.32)
	camera.fov=48. if home else 52.

func finish_benchmark()->void:
	if timings.is_empty():timings.append(1.0)
	benchmark=false
	timings.sort()
	var total:=0.0
	for t in timings:total+=t
	var low:=0.0
	var n:=maxi(1,ceili(.01*timings.size()))
	for i in n:low+=timings[-1-i]
	benchmark_draws.sort()
	benchmark_primitives.sort()
	var count:=timings.size()
	var budget:=1000./benchmark_budget
	report=[OS.get_model_name()+"   ·   %.1f Hz   ·   %d to %d FPS target"%[DisplayServer.screen_get_refresh_rate(),initial_budget,benchmark_budget],
		"%.1f FPS   ·   1%% low %.1f FPS   ·   %.2f ms budget"%[count/maxf(.000001,total),n/maxf(.000001,low),budget],
		"Frame ms   p50 %.2f   p95 %.2f   p99 %.2f"%[timings[count/2]*1000.,timings[floori(count*.95)]*1000.,timings[floori(count*.99)]*1000.],
		"Worst %.2f ms   ·   %.1f%% over budget by >5%%"%[timings[-1]*1000.,100.*missed_deadlines/count]]
	if not benchmark_draws.is_empty():
		var mid:=benchmark_draws.size()/2
		report.append("Median   %d calls   ·   %d k primitives   ·   %.0f%% scale"%[benchmark_draws[mid],benchmark_primitives[mid]/1000,get_viewport().scaling_3d_scale*100.])
		report.append("Peak   %d calls   ·   %d k primitives   ·   %.1f MB static"%[benchmark_draws[-1],benchmark_primitives[-1]/1000,OS.get_static_memory_usage()/1048576.])
	change("report")

func lighting()->void:
	var w:=WorldEnvironment.new()
	world_env=w
	add_child(w)
	w.environment=env
	var sky:=Sky.new()
	atmosphere.shader=preload("res://world/atmosphere.gdshader")
	atmosphere.set_shader_parameter("alpine_relief",preload("res://assets/sky/alpine_relief.png"))
	pano_ref=load(HDR)
	atmosphere.set_shader_parameter("panorama",pano_ref)
	sky.sky_material=atmosphere
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky_ref=sky
	sky_key=HDR
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.02
	env.tonemap_white=6.0
	env.glow_enabled=true
	env.glow_intensity=.45
	env.glow_bloom=.08
	env.glow_hdr_threshold=1.05
	env.glow_strength=1.0
	env.ssao_enabled=true
	env.ssao_radius=1.2
	env.ssao_intensity=1.05
	env.ssao_power=1.4
	env.adjustment_enabled=true
	env.adjustment_brightness=1.0
	env.adjustment_contrast=1.05
	env.adjustment_saturation=1.08
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.56
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("a9c6dd")
	env.fog_density=.0006
	env.fog_sky_affect=.08
	env.fog_aerial_perspective=.22
	env.fog_sun_scatter=.09
	env.fog_height=12.0
	env.fog_height_density=.002
	moon.rotation_degrees=Vector3(-56,90,0)
	moon.light_color=Color("a9bdf0")
	moon.light_energy=0.0
	moon.shadow_enabled=false
	moon.visible=false
	add_child(moon)
	add_child(sun)
	sun.rotation_degrees=Vector3(-47,69,0)
	sun.light_color=Color("fffbf4")
	sun.light_energy=1.3
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=118.0
	sun.directional_shadow_split_1=.09
	sun.directional_shadow_split_2=.24
	sun.directional_shadow_split_3=.52
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_fade_start=.85
	sun.shadow_bias=.05
	sun.shadow_normal_bias=.86
	sun.shadow_blur=1.4
	sun.light_angular_distance=.7

func release_audio()->void:
	if is_instance_valid(motor_audio) and motor_audio.stream:motor_audio.release()
	if is_instance_valid(voice):voice.release()
	if is_instance_valid(sfx):sfx.release()
	if is_instance_valid(ambience):ambience.release()

func _exit_tree()->void:
	release_audio()

func district_checks()->void:
	var original:=get_viewport().scaling_3d_scale
	get_viewport().scaling_3d_scale=.52
	for id in 12:
		city=id
		enter_world(-1,true)
		change("photo")
		var root:=Atlas.Lanes.origin(atlas,id)
		var pose:=root+Atlas.Lanes.lane_point(id,32.,1.9)
		driver.position=Atlas.surface(pose,.004)
		atlas.stream(pose)
		camera.position=Atlas.surface(root+Atlas.Lanes.lane_point(id,37.,1.9),1.63)
		camera.look_at(Atlas.surface(root+Atlas.Lanes.lane_point(id,57.,1.9),2.85))
		camera.fov=59.
		for slot in 4:
			world_time=[105.,205.,610.,415.][slot]
			await take("street_%02d_%d"%[id,slot])
		if id==3:
			get_viewport().scaling_3d_scale=original
			world_time=620.
			await take("market_lights")
			get_viewport().scaling_3d_scale=.52
	get_viewport().scaling_3d_scale=original

func verify_lod(valid:bool,what:String)->void:
	if not valid:push_error("Tree LOD "+what)
	else:print("LOD PASS ",what)

# Use the actual rendering server. The headless dummy backend discards instance transforms.
func probe_lod()->void:
	var lod_group:=MultiMeshInstance3D.new()
	var trees:=MultiMesh.new()
	trees.transform_format=MultiMesh.TRANSFORM_3D
	trees.mesh=Atlas.Neighborhood.mesh("tree_tree_small_02")
	trees.instance_count=2
	trees.set_instance_transform(0,Transform3D.IDENTITY)
	trees.set_instance_transform(1,Transform3D(Basis.IDENTITY,Vector3(0.,0.,80.)))
	lod_group.multimesh=trees
	Atlas.Neighborhood.lod(lod_group)
	var selector=lod_group.get_node("TreeBudget")
	print("LOD probe ",selector.poses," count ",selector.budget," faces ",selector.low.mesh.get_faces().size()/3)
	selector.update_lod(Vector3.ZERO,150.)
	verify_lod(trees.visible_instance_count==1 and selector.low.visible_instance_count==1 and selector.low.mesh.get_faces().size()==24,"eight triangle tree")
	selector.update_lod(Vector3(0,0,22),150.)
	verify_lod(selector.low.visible_instance_count==1,"tree band prevents flicker")
	selector.update_lod(Vector3(0,0,36),150.)
	verify_lod(trees.visible_instance_count==2 and selector.low.visible_instance_count==0,"tree detail restored")
	lod_group.free()

func shots()->void:
	probe_lod()
	for folder in ["res://world/","res://vehicle/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gdshader"):
				var shader:=load(folder+file) as Shader
				if not shader or shader.get_shader_uniform_list().is_empty():
					push_error("Missing shader interface for "+file)
	print("MIPMAP ",road.route_road.get_shader_parameter("albedo_tex").get_image().has_mipmaps())
	profile.data.auto=true
	motor_audio.update(.45,1,.75,true,0)
	world_time=120
	start(0)
	for i in 161:step_game(1.0/60)
	await take("coast")
	start(-1)
	world_time=370.
	motor.place(road.length*.90,-1.6)
	weather()
	motor.velocity=-driver.basis.z*15.
	for frame in 12:
		motor.tick(1./60.,Vector3.ZERO,false,false)
		ripple_clock+=1./60.
		fx_update(1./60.)
		await RenderingServer.frame_post_draw
	follow(1,true)
	await take("high_tide")
	change("photo")
	camera.position=driver.position+driver.basis*Vector3(-3.45,.74,3.35)
	camera.look_at(driver.position+driver.basis*Vector3(-.82,.28,.48))
	camera.fov=56.
	await take("tyre_spray")
	change("drive")
	for jet in jets:jet.emitting=false
	world_time=120.
	motor.place(Road.EXIT_D-24.,2.)
	follow(1,true)
	await take("descent")
	start(0)
	var before:Transform3D=road.cabin_pose
	road.turn_wheel(.5)
	var after:Transform3D=road.cabin_pose
	if before.origin.distance_to(after.origin)<.2 or after.basis.y.y<.998:
		push_error("Suspended gondola motion")
	change("photo")
	camera.position=road.pos(9.,4.65,1.96)
	camera.look_at(road.pos(57.,-12.,4.))
	camera.fov=54
	await take("promenade")
	camera.position=driver.position+driver.basis*Vector3(-2.38,2.14,5.81)
	camera.look_at(driver.position-driver.basis.z*1.37+Vector3.UP*1.04)
	camera.fov=43.
	await take("daybreak")
	var rendered:Transform3D=road.cabins.get_instance_transform(0)
	print("GONDOLA ",before.origin," -> ",after.origin," rendered ",rendered.origin)
	if rendered.origin.distance_to(after.origin)>.01:push_error("Cabin transform after draw")
	change("drive")
	follow(.016,true)
	for i in 58:step_game(1.0/60)
	await take("highway")
	for i in 12:step_game(1./60)
	await take("pass_by")
	motor.velocity=-driver.basis.z*40.
	for i in 3:step_game(1./60.)
	await take("speed")
	if exposure_strength()<=0.:push_error("Speed exposure missing")
	start(1)
	for i in 185:step_game(1.0/60)
	await take("market")
	world_time=100
	start(3)
	for i in 127:step_game(1.0/60)
	await take("rain")
	world_time=205
	start(-1)
	motor.place(road.length*.004)
	fleet.reset(motor.along)
	for i in 70:step_game(1.0/60)
	await take("beach")
	# Countryside valley: river and cliffs on the left, valley and far ranges on the right.
	world_time=100
	start(-1)
	motor.place(road.length*.094)
	fleet.reset(motor.along)
	for i in 115:step_game(1.0/60)
	await take("valley")
	world_time=188
	motor.place(road.length*.184)
	fleet.reset(motor.along)
	for i in 101:step_game(1.0/60)
	await take("river")
	world_time=610
	start(-1)
	motor.place(road.length*.52)
	fleet.reset(motor.along)
	for i in 70:step_game(1.0/60)
	await take("night")
	world_time=53
	await take("shops")
	world_time=448.
	await take("monsoon")
	if not air.drops.visible or refl_cam.cull_mask!=4 or not road.route_road.get_shader_parameter("mirror_active"):
		push_error("Rain field or road reflection missing")
	world_time=53.
	change("photo")
	camera.position=road.pos(motor.along,-3.,1.88)
	camera.look_at(road.pos(motor.along+13.,-13.,3.43))
	camera.fov=58.
	await take("arcade")
	world_time=140
	start(-1)
	motor.place(road.length*.018)
	change("photo")
	fleet.visible=false
	dirt=.06
	driver.repaint(colors[0])
	driver.animate(0,0,false,0)
	camera.position=driver.position+driver.basis*Vector3(3.4,1.3,-4.75)
	camera.look_at(driver.position+Vector3.UP*.55)
	camera.fov=36
	await take("hero")
	camera.position=road.pos(29.,-6.,2.52)
	camera.look_at(road.pos(38.,-17.,1.86))
	camera.fov=48.
	await take("waterfront")
	camera.position=driver.position+driver.basis*Vector3(-3.25,1.38,4.65)
	camera.look_at(driver.position+Vector3.UP*.58)
	camera.fov=38
	await take("rear")
	profile.data.car="mustang"
	profile.data.paint=specs.mustang.color
	replace_car()
	motor.place(39.,.48)
	driver.animate(0,-.18,false,0)
	camera.position=driver.position+driver.basis*Vector3(3.92,1.22,-5.66)
	camera.look_at(driver.position+Vector3.UP*.63)
	camera.fov=32.
	await take("mustang")
	motor.place(17.,-1.62)
	driver.animate(0,.11,true,0)
	camera.position=driver.position+driver.basis*Vector3(-3.7,1.4,5.63)
	camera.look_at(driver.position+Vector3.UP*.64)
	camera.fov=33.
	await take("fastback")
	driver.repaint("9b271a")
	world_time=120
	motor.place(54.,1.5)
	driver.animate(0,0,false,0)
	camera.position=driver.position+driver.basis*Vector3(-2.18,2.02,5.94)
	camera.look_at(driver.position-driver.basis.z*1.27+Vector3.UP*.94)
	camera.fov=42.
	await take("mustang_coast")
	apply_render_budget(true,false)
	await take("rapid_coast")
	apply_render_budget(false,false)
	camera.position=road.pos(45.,-3.5,1.52)
	camera.look_at(road.pos(57.,5.7,2.33))
	camera.fov=49.
	await take("palm_row")
	world_time=183.
	motor.place(83.,-2.)
	driver.repaint("48252a")
	camera.position=driver.position+driver.basis*Vector3(-3.41,1.89,-5.32)
	camera.look_at(driver.position+Vector3.UP*.66)
	camera.fov=35.
	await take("mustang_dusk")
	driver.visible=false
	world_time=139.
	camera.position=road.pos(26.45,-8.03,1.51)
	camera.look_at(road.pos(25.,-12.37,.92))
	camera.fov=47.
	await take("terrace")
	camera.position=road.pos(27.86,-10.02,1.28)
	camera.look_at(road.pos(29.52,-12.03,1.01))
	camera.fov=42.
	await take("rescue")
	camera.position=road.pos(17.8,7.89,1.23)
	camera.look_at(road.pos(20.13,9.59,.55))
	camera.fov=42.
	await take("utilities")
	camera.position=road.pos(55.,-5.74,1.75)
	camera.look_at(road.pos(62.,-17.,2.64))
	camera.fov=38.
	await take("fuel")
	camera.position=road.pos(58.,-13.6,1.42)
	camera.look_at(road.pos(59.2,-17.3,1.22))
	camera.fov=39.
	await take("pump")
	world_time=140
	motor.place(road.length*.018)
	for id in ["hatch","rally","sedan","suv","exotic","luxury","pickup","trail","coupe","utility","sport"]:
		profile.data.car=id
		profile.data.paint=specs[id].color
		driver.visible=false
		replace_car()
		if id=="sport":break
		camera.position=driver.position+driver.basis*Vector3(4.05,1.73,-5.39 if id in ["hatch","sedan","suv","exotic","luxury","utility"] else 5.39)
		camera.look_at(driver.position+Vector3.UP*.71)
		camera.fov=39.
		await take(id)
	world_time=140
	start(-1)
	motor.place(road.length*.36)
	motor.velocity=-driver.basis.z*24
	change("drive")
	hud.pointers[0]="gas"
	hud.pointers[1]="left"
	hud.pointers[2]="drift"
	for i in 30:step_game(1.0/60)
	await take("drift")
	hud.pointers.clear()
	world_time=140
	start(-1)
	motor.place(road.length*.018)
	change("garage")
	fleet.visible=false
	driver.animate(0,0,false,0)
	camera.position=driver.position+driver.basis*Vector3(4.12,1.59,4.27)
	camera.look_at(driver.position+Vector3.UP*.62)
	camera.fov=52
	await take("garage")
	change("home")
	garage_angle=driver.rotation.y+.78
	showroom_camera()
	await take("home")
	change("pause")
	await take("pause")
	change("map")
	await take("map")
	change("settings")
	await take("settings")
	command("layout")
	await take("controls")
	# Record a real dry lap with the same steering controls as the player.
	profile.data.auto=false
	start(0)
	for i in 3000:
		if mode!="drive":break
		preview_steer(-1.6,18.)
	if not run.can_rematch():
		push_error("Failed to record the First Shift race")
	else:
		await take("rematch")
		command("storm")
		for i in 1200:
			preview_steer(run.storm_lane(),16.9)
			if run.distance>226.:break
		await take("storm")
	profile.data.auto=true
	profile.data.quality=0
	apply_quality()
	start(1)
	await take("low_market")
	start(0)
	for i in 161:step_game(1./60)
	await take("low_coast")
	# Keep a separated replay on screen when checking the worst-case budget.
	if run.rival.count_frames()>0:
		run.rival.playback(4.6,fleet.rival)
		fleet.rival.visible=true
		await take("low_echo")
	world_time=95
	start(-1)
	motor.place(road.length*.094)
	fleet.reset(motor.along)
	for i in 95:step_game(1./60)
	await take("low_valley")
	profile.data.quality=2
	apply_quality()
	# Each view uses normal streaming, lighting and pedestrians.
	for scene in [
		[0,"pinecrest",94.],
		[1,"bellavista",168.],
		[2,"ironbridge",173.],
		[3,"solana_curve",139.],
		[4,"aurelia",566.],
		[5,"red_mesa",133.],
		[6,"laguna",58.],
		[7,"port_azure",180.],
		[8,"kingswell",159.],
		[9,"devgarh",121.]
	]:
		city=scene[0]
		world_time=scene[2]
		enter_world(-1,true)
		change("photo")
		var root:=Atlas.Lanes.origin(atlas,city)
		var depth:float=[17.,42.,80.,34.,23.,39.,50.,66.,18.,46.,39.,24.][city]
		var elevation:float=[3.,15.,6.,3.,3.7,2.6,3.4,8.,14.,3.,3.,4.][city]
		var at:=root+Vector2(Atlas.Lanes.bend(city,depth),-depth)
		camera.position=Atlas.surface(at,elevation)
		var ahead:=depth+(49. if elevation>8. else 27.)
		camera.look_at(Atlas.surface(root+Vector2(Atlas.Lanes.bend(city,ahead),-ahead),elevation*.47+2.67))
		if city==7:
			camera.position=Atlas.surface(root+Vector2(-66.,-96.),3.4)
			camera.look_at(Atlas.surface(root+Vector2(-65.,-53.),5.2))
		elif city==8:
			camera.position=Atlas.surface(root+Vector2(-39.,-60.),4.2)
			camera.look_at(Atlas.surface(root+Vector2(25.,-60.),4.9))
		elif city==2:
			camera.position=Atlas.surface(root+Vector2(-18.,-121.),5.6)
			camera.look_at(Atlas.surface(root+Vector2(7.,-128.),4.7))
		driver.position=Atlas.surface(root+Atlas.Lanes.lane_point(city,depth-9.,2.),.004)
		atlas.stream(Atlas.flat(driver.position))
		camera.fov=64.
		await take(scene[1])
		if city==2:
			var site:=root+Vector2(49.,-142.5)
			atlas.stream(site)
			camera.position=Atlas.surface(root+Vector2(24.,-113.),3.15)
			camera.look_at(Atlas.surface(site,10.))
			camera.fov=57.
			await take("foundry_day")
			world_time=575.
			await take("foundry_night")
			world_time=115.
			camera.position=Atlas.surface(root+Vector2(63.,-115.),4.3)
			camera.look_at(Atlas.surface(root+Vector2(32.,-141.),9.))
			await take("mill_row")
			camera.position=Atlas.surface(root+Vector2(11.,-154.),1.85)
			camera.look_at(Atlas.surface(root+Vector2(25.,-159.),4.4))
			await take("mill_lodge")
			for id:String in ["exchange","lodge","Brick skyline"]:
				if not atlas.chunks[Atlas.tile(site)].has_node(id):push_error("Missing mill row "+id)
			var landmark:=atlas.chunks[Atlas.tile(site)].get_node("foundry") as MeshInstance3D
			var glazed:=false
			for k in landmark.mesh.get_surface_count():
				if landmark.get_surface_override_material(k)==atlas.g.mats["window"]:glazed=true
			if not glazed:push_error("Foundry glazing missing")
		if city in [0,4]:
			var yard:=root-Vector2(0.,300.)
			driver.position=Atlas.surface(yard+Vector2(-3.,31.),.004)
			atlas.stream(Atlas.flat(driver.position))
			camera.position=Atlas.surface(yard+Vector2(4.,6.),2.34)
			camera.look_at(Atlas.surface(yard+Vector2(27.,0.),3.55))
			camera.fov=48.
			world_time=112. if city==0 else 175.
			await take("cedar_house" if city==0 else "modern_home")
		if city==3:
			camera.position=Atlas.surface(root+Vector2(78.,-62.),2.7)
			camera.look_at(Atlas.surface(root+Vector2(89.,-38.),2.28))
			camera.fov=52.
			await take("grocer")
	world_time=140.
	city=4
	enter_world(1,true)
	await take("open_world")
	world_time=448.
	await take("wet_avenue")
	apply_render_budget(true,false)
	await take("rapid_avenue")
	apply_render_budget(false,false)
	if not atlas.asphalt.get_shader_parameter("street_active"):push_error("Missing wet avenue capture")
	world_time=140.
	change("atlas")
	await take("regions")
	change("photo")
	camera.position=Vector3(76,10,108)
	camera.look_at(Vector3(30,3,47))
	camera.fov=58.
	await take("yard")
	city=10
	world_time=168.
	enter_world(-1,true)
	await take("doon")
	change("photo")
	camera.position=Atlas.surface(Atlas.CLOCK+Vector2(-34.,34.),3.35)
	camera.look_at(Atlas.surface(Atlas.CLOCK,10.7))
	camera.fov=50.
	await take("ghanta")
	camera.position=Atlas.surface(Atlas.CLOCK+Vector2(-72.,72.),2.45)
	camera.look_at(Atlas.surface(Atlas.CLOCK+Vector2(-12.,3.),6.8))
	camera.fov=58.
	world_time=559.
	await take("bazaar_night")
	camera.position=Atlas.surface(Atlas.CLOCK+Vector2(1.8,98.),2.57)
	camera.look_at(Atlas.surface(Atlas.CLOCK+Vector2(-6.,42.),4.5))
	camera.fov=54.
	world_time=86.
	await take("rajpur")
	world_time=140.
	enter_world(4,true)
	await take("ramp_run")
	city=11
	enter_world(-1,true)
	change("photo")
	camera.position=Atlas.surface(Atlas.centre(11)+Vector2(135.,67.),6.)
	camera.look_at(Atlas.surface(Atlas.centre(11)+Vector2(177.,0.),3.))
	camera.fov=55.
	await take("bridge")
	if not road.river_mat.get_shader_parameter("reflect_banks"):push_error("Missing river capture")
	world_time=536.
	await take("river_lights")
	change("drive")
	for side:float in [-1.,1.]:
		world_time=140. if side<0. else 570.
		motor.heading=side*PI*.5
		driver.transform=Transform3D(Basis(Vector3.UP,motor.heading),Atlas.surface(Atlas.centre(11)+Vector2(180.+side*65.,side*2.),.004))
		atlas.stream(Atlas.flat(driver.position))
		await take("bridge_west" if side<0. else "bridge_east")
	world_time=120.
	for k in Atlas.Routes.LINKS.size():
		var line:=atlas.roads.paths[k]
		var index:=int(line.size()*.32)
		if k<8:index=line.find(atlas.roads.basins[k])-7
		var dir:=line[index].direction_to(line[index+1])
		motor.heading=atan2(-dir.x,-dir.y)
		driver.transform=Transform3D(Basis(Vector3.UP,motor.heading),Atlas.surface(line[index]+Vector2(-dir.y,dir.x)*2.2,.05))
		atlas.stream(Atlas.flat(driver.position))
		atlas.route[0]=line[-1]
		atlas.aim()
		follow(1,true)
		await take("link_%02d"%k)
	world_time=140.
	city=9
	enter_world(-1,true)
	await take("hill")
	city=3
	enter_world(-1,true)
	var base:=Atlas.centre(city)
	driver.position=Atlas.surface(base+Vector2(2.,340.),.004)
	atlas.stream(Atlas.flat(driver.position))
	change("photo")
	camera.position=Atlas.surface(base+Vector2(-7.,322.),2.44)
	camera.look_at(Atlas.surface(base+Vector2(19.,295.),3.6))
	camera.fov=62.
	world_time=85.
	await take("homes")
	atlas.crossing.start(atlas,base+Vector2(1.,329.),Vector2.RIGHT,true)
	camera.position=Atlas.surface(base+Vector2(3.4,332.8),.94)
	camera.look_at(Atlas.surface(base+Vector2(1.,329.),.58))
	camera.fov=44.
	if atlas.crossing.contacts.size()!=4:push_error("Missing paw anchors")
	if not atlas.crossing.animator or not atlas.crossing.animator.has_animation("Trot"):push_error("Missing shepherd rig")
	await take("crossing")
	camera.position=Atlas.surface(base+Vector2(3.,347.),1.68)
	camera.look_at(Atlas.surface(base+Vector2(6.,292.),2.51))
	camera.fov=62.
	await take("garden_drive")
	apply_quality(1)
	await take("garden_mobile")
	apply_quality(2)
	world_time=600.
	await take("garden_night")
	world_time=124.
	go_park()
	change("photo")
	camera.position=Vector3(-1546,114,809)
	camera.look_at(Vector3(-1500,0,893))
	camera.fov=55.
	await take("stunt_park")
	atlas.stunts.preview_loop(motor)
	camera.position=Vector3(-1534,6,827)
	camera.look_at(Vector3(-1524,7.6,855))
	camera.fov=40.
	await take("stunt_loop")
	atlas.stunts.reset()
	city=3
	enter_world(-1,true)
	change("photo")
	driver.position=Vector3(-2396.5,.004,662)
	atlas.stream(Atlas.flat(driver.position))
	fleet.city_traffic(motor,atlas,0.)
	camera.position=Vector3(-2392,3.4,665)
	camera.look_at(Vector3(-2364,2.3,646))
	camera.fov=52.
	await take("lemon_grove")
	camera.position=Vector3(-2329,2.6,658)
	camera.look_at(Vector3(-2311,2.8,682))
	camera.fov=48.
	await take("suburb")
	var shown:Dictionary={}
	for district in [3,0,8,6,5,2,4]:
		driver.position=Atlas.surface(Atlas.centre(district)+Vector2(120,120),.004)
		atlas.stream(Atlas.flat(driver.position))
		for chunk:Node3D in atlas.chunks.values():
			if not chunk.visible:continue
			for building in chunk.get_children():
				if not building.is_in_group("regional"):continue
				var tag:=String(building.name)
				if shown.has(tag) or shown.size()>=7:continue
				shown[tag]=true
				var frontage:Vector3=building.basis.z
				camera.position=building.position+frontage*20.-building.basis.x*7.+Vector3.UP*3.3
				camera.look_at(building.position+Vector3.UP*4.2)
				camera.fov=43.
				await take("district_"+tag)
		if shown.size()>=7:break
	# Drive the nose into the plaza wall, then pull back for the inspection view.
	var wall:=Atlas.surface(Atlas.centre(3)+Vector2(92,38))
	driver.transform=Transform3D(Basis(Vector3.UP,-PI*.5),wall-Vector3.RIGHT*2.22)
	motor.heading=-PI*.5
	motor.velocity=Vector3.RIGHT*20.
	motor.grace=0.
	motor.crash_cd=0.
	driver.position=atlas.drive(motor,driver.position)-Vector3.RIGHT*.84
	motor.velocity=Vector3.ZERO
	profile.impact(motor.impact_speed,motor.impact_panel)
	camera.position=wall+Vector3(-1.5,1.48,2.52)
	camera.look_at(wall+Vector3(-.46,.74,0))
	camera.fov=42.
	await take("impact")
	go_trip(false)
	notice_time=0.
	await take("runway")
	for frame in 360:
		step_game(1./60.)
	await take("runway_speed")
	go_trip(true)
	change("photo")
	var bend_site:=Atlas.Trips.route(-3288.)
	var ahead_site:=Atlas.Trips.route(-3306.)
	driver.position=Atlas.point(bend_site,atlas.wheel_ground(bend_site)+.004)
	driver.look_at(Atlas.point(ahead_site,atlas.wheel_ground(ahead_site)+.004))
	atlas.stream(bend_site)
	var viewpoint:=bend_site+(bend_site-ahead_site).normalized()*7.3
	camera.position=Atlas.point(viewpoint,atlas.wheel_ground(bend_site)+2.61)
	camera.look_at(Atlas.point(ahead_site,atlas.wheel_ground(ahead_site)+1.9))
	camera.fov=61.
	await take("ridge")
	await district_checks()
	city=3
	world_time=124.
	enter_world(-1,true)
	change("photo")
	driver.transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(4184.,.244,600.))
	motor.heading=-PI*.5
	atlas.stream(Atlas.flat(driver.position))
	camera.position=Vector3(4170.,5.1,593.)
	camera.look_at(Vector3(4187.,1.,601.))
	camera.fov=54.
	await take("outer_sea")
	camera.position=Vector3(4189.,5.6,612.)
	camera.look_at(Vector3(4172.,.41,656.))
	camera.fov=62.
	await take("tideline")
	camera.fov=54.
	motor.velocity=Vector3.RIGHT*15.
	driver.position=atlas.drive(motor,Vector3(4200.1,.004,600.))
	for i in 64:atlas.coast.tick(self,1./60.)
	camera.position=driver.position+Vector3(-6.8,3.56,5.)
	camera.look_at(driver.position+Vector3.UP*.38)
	await take("sinking")
	atlas.coast.clear_fall(motor)
	notice_time=0.
	motor.speed=0.
	motor.velocity=Vector3.ZERO
	change("drive")
	apply_quality(0)
	driver.transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(4189.,.244,600.))
	atlas.stream(Atlas.flat(driver.position))
	await take("low_shore")
	apply_quality(2)
	world_time=85.
	enter_world(7,true)
	await take("vip")
	world_time=140.
	city=10
	enter_world(5,true)
	await take("race")
	change("garage")
	profile.data.coins=390
	command("fit_1")
	camera.position=driver.position+Vector3(6.3,2.15,5.48)
	camera.fov=52.
	camera.look_at(driver.position+Vector3.UP*.7)
	await take("tuning")
	profile.data.quality=0
	apply_quality()
	city=4
	enter_world(-1,true)
	await take("low_world")
	driver.position=Atlas.surface(Atlas.centre(4)+Atlas.Lanes.lane_point(4,36.,2.),.004)
	atlas.stream(Atlas.flat(driver.position))
	motor.heading=-.5
	await take("low_curve")
	city=10
	enter_world(-1,true)
	await take("low_doon")
	go_trip(true)
	driver.position=Atlas.point(bend_site,atlas.wheel_ground(bend_site)+.004)
	atlas.stream(bend_site)
	motor.heading=atan2(bend_site.x-ahead_site.x,bend_site.y-ahead_site.y)
	driver.rotation.y=motor.heading
	await take("low_ridge")
	release_audio()
	# Block briefly so the audio thread finishes dropping every stopped playback before teardown.
	OS.delay_msec(700)
	await get_tree().process_frame
	OS.delay_msec(400)
	get_tree().quit()

func preview_steer(lane:float,target_speed:float)->void:
	var d:=motor.along+clampf(motor.speed*.64,6.,15.)
	var path:=road.pos(d,lane)-driver.position
	var angle:=(-driver.basis.z).signed_angle_to(path,Vector3.UP)
	hud.pointers[1]="gas" if motor.speed<minf(12.+run.elapsed,target_speed) else ""
	hud.pointers[2]=("left" if angle>0. else "right") if absf(angle)>.045 else ""
	step_game(1./60.)

func take(id:String)->void:
	get_tree().call_group("tree_batches","refresh")
	if atlas:fleet.city_traffic(motor,atlas,0.)
	road.swing_at_anchor(.033)
	if mode=="drive":follow(1,true)
	if birds:
		birds.roam(camera.position,atlas!=null,night)
		birds.update(.04)
	weather()
	if atlas:atlas.life.tick(atlas,camera.position,night,quality,0.)
	update_post()
	update_reflection()
	hud.queue_redraw()
	for j in (6 if quality==0 else 2):await RenderingServer.frame_post_draw
	print("METRIC ",id," draw calls ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if quality==0 and (Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)>=150 or Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)>=150000):
		push_error("Low geometry budget exceeded in "+id)
	if quality==0 and (not hud.targets.has("gas") or not fleet.visible or hud.panel.targets.is_empty()):
		push_error("Low controls or traffic missing")
	var im:=get_viewport().get_texture().get_image()
	if id.begins_with("street_"):im.resize(480,270,Image.INTERPOLATE_BILINEAR)
	im.save_png(ProjectSettings.globalize_path("res://../out/"+id+".png"))
