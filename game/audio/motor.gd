extends AudioStreamPlayer
# Procedural engine and tyre audio: RPM-layered engine crossfade (rumble and
# scream oscillators), throttle load, exhaust pops, tyre squeal, wind, rain
# hiss, surface gravel and Doppler traffic pass-by. 22 kHz mono generator.
var playback:AudioStreamGeneratorPlayback
var phase:float
var phase_lo:float
var phase_hi:float
var pass_phase:float
var hiss:float
var squeal_phase:float
var hit:float
var pop_timer:float=0.0
var pop_env:float=0.0
var wind_noise:float=0.0
var rand:=RandomNumberGenerator.new()
var mix_rate:=22050
var vehicle_class:="sport"
var gear:=1
var interior:=false
var prior_class:=""
var prior_gear:=1
var shift_env:=0.
var shift_level:=0.
var cabin_mix:=0.
var cabin_low:=0.
# Firing rate, subharmonic weight, induction and overrun gain.
const COMPACT:=Vector4(1.,.42,.74,.68)
const SIX:=Vector4(1.25,.48,.72,.76)
const V8:=Vector4(1.42,.7,.53,1.)
const GT:=Vector4(1.63,.33,.96,.94)
const DIESEL:=Vector4(.89,.72,.39,.16)
const VOICES:={"sport":SIX,"coupe":COMPACT,"rally":COMPACT,"mustang":V8,"suv":V8,"luxury":V8,"exotic":GT,"sedan":SIX,"pickup":DIESEL,"utility":DIESEL,"trail":DIESEL}

func _ready()->void:
	if OS.has_feature("web"):playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	var generator:=AudioStreamGenerator.new()
	generator.mix_rate=mix_rate
	generator.buffer_length=.14
	stream=generator
	play()
	playback=get_stream_playback()

func update(rpm:float,pitch:float,throttle:float,slip:bool,rain:float,gravel:bool=false,nearby:Vector2=Vector2.ZERO,boost:float=0.0,squeal_amt:float=0.0,wind:float=0.0)->void:
	if not playback:return
	var frames:=playback.get_frames_available()
	if frames<=0:return
	var mix:=PackedVector2Array()
	mix.resize(frames)
	var voice:Vector4=VOICES.get(vehicle_class,COMPACT)
	if vehicle_class!=prior_class:
		shift_env=0.
		pop_env=0.
		prior_class=vehicle_class
	elif gear!=prior_gear and mini(gear,prior_gear)>0 and rpm>.17:
		shift_env=1.
		shift_level=(.42+.58*throttle)*(1. if gear>prior_gear else .54)
	prior_gear=gear
	var base_hz:float=(24.0+96.0*rpm*pitch)*voice.x
	var vol:=.085+.08*throttle+.03*rpm
	var hi_mix:=clampf((rpm-.35)/.5,0.0,1.0)
	var dt:=1.0/mix_rate
	var step_angle:=base_hz*TAU*dt
	var pass_step:=TAU*(135.+nearby.y)*dt
	var cabin_target:=1. if interior else 0.
	for i in frames:
		phase+=step_angle
		phase_lo+=step_angle*.5
		phase_hi+=step_angle*2.02
		if phase>=TAU:phase-=TAU
		if phase_lo>=TAU:phase_lo-=TAU
		if phase_hi>=TAU:phase_hi-=TAU
		var noise:=rand.randf_range(-1,1)
		hiss+=.15*(noise-hiss)
		wind_noise+=.05*(noise-wind_noise)
		var lo:=sin(phase_lo)*voice.y+sin(phase)*.35+.2*rpm*sin(phase*2.0)
		var hi:=sin(phase_hi)*.34+sin(phase_hi*2.)*.14*rpm+sin(phase*3.0)*.2
		var s:=(lo*(1.0-hi_mix*.55)+hi*hi_mix*voice.z)*vol
		if shift_env>0.:
			# 5 ms attack and short torque interruption with a muted drivetrain knock.
			var pulse:=minf((1.-shift_env)*18.,shift_env)*shift_level
			s+=(wind_noise*.29+hiss*.065-s*.56)*pulse
			shift_env=maxf(0.,shift_env-dt*11.)
		# Exhaust burble on liftoff and rev limiter crackle at high rpm.
		if throttle<.15 and rpm>.45:
			pop_timer-=dt
			if pop_timer<=0.0:
				pop_timer=rand.randf_range(.04,.16)
				pop_env=rand.randf_range(.25,.6)
		pop_env=maxf(0.0,pop_env-dt*14.0)
		s+=hiss*pop_env*.35*voice.w
		s+=hiss*(.11*rpm+.14*rain)*(.6+.4*throttle)+noise*.024*rain
		if gravel:s+=.07*noise*rpm
		if boost>0.01:
			s+=wind_noise*boost*.42+sin(phase_hi*4.0)*.03*boost
		s+=wind_noise*wind*.3+noise*.05*wind
		# Tyre squeal synthesized from the squeal amount.
		if squeal_amt>0.02 or slip:
			squeal_phase=fmod(squeal_phase+(920.0+160.0*sin(phase*2.0))*TAU*dt,TAU)
			var amt:=maxf(squeal_amt,.35 if slip else 0.0)
			s+=(sin(squeal_phase)+.4*sin(squeal_phase*2.0))*amt*.075+noise*amt*.04
		# Doppler traffic pass.
		if nearby.x>0.:
			pass_phase+=pass_step
			if pass_phase>=TAU:pass_phase-=TAU
			s+=nearby.x*(sin(pass_phase)*.07+noise*.055)
		s+=hit*hiss*.8+hit*noise*.6
		# Crossfade camera changes to suppress sharp tyre and wind noise in the cabin.
		if interior or cabin_mix>.0001:
			cabin_mix+=(cabin_target-cabin_mix)*.003
			cabin_low+=(s-cabin_low)*.19
			s+=(cabin_low*.77-s)*cabin_mix*.91
		mix[i]=Vector2(s,s)
		hit=maxf(0,hit-dt*9.0)
	playback.push_buffer(mix)

func release()->void:
	stream_paused=false
	stop()
	playback=null
	stream=null

func _exit_tree()->void:
	if stream:release()
