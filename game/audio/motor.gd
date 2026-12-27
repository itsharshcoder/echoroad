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

func _ready()->void:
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
	var base_hz:float=24.0+96.0*rpm*pitch
	var vol:=.085+.08*throttle+.03*rpm
	var hi_mix:=clampf((rpm-.35)/.5,0.0,1.0)
	var dt:=1.0/mix_rate
	for i in frames:
		phase=fmod(phase+base_hz*TAU*dt,TAU)
		phase_lo=fmod(phase_lo+base_hz*.5*TAU*dt,TAU)
		phase_hi=fmod(phase_hi+base_hz*2.02*TAU*dt,TAU)
		var noise:=rand.randf_range(-1,1)
		hiss+=.15*(noise-hiss)
		wind_noise+=.05*(noise-wind_noise)
		var lo:=sin(phase_lo)*.55+sin(phase)*.35+.2*rpm*sin(phase*2.0)
		var hi:=sin(phase_hi)*.34+sin(phase_hi*1.5)*.14*rpm+sin(phase*3.0)*.2
		var s:=(lo*(1.0-hi_mix*.55)+hi*hi_mix*.6)*vol
		# Exhaust burble on liftoff and rev limiter crackle at high rpm.
		if throttle<.15 and rpm>.45:
			pop_timer-=dt
			if pop_timer<=0.0:
				pop_timer=rand.randf_range(.04,.16)
				pop_env=rand.randf_range(.25,.6)
		pop_env=maxf(0.0,pop_env-dt*14.0)
		s+=hiss*pop_env*.35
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
		pass_phase=fmod(pass_phase+TAU*(135+nearby.y)/mix_rate,TAU)
		s+=nearby.x*(sin(pass_phase)*.07+noise*.055)
		s+=hit*hiss*.8+hit*noise*.6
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
