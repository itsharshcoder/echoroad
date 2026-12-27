extends AudioStreamPlayer
var playback:AudioStreamGeneratorPlayback
var phase:float
var pass_phase:float
var hiss:float
var hit:float
var rand:=RandomNumberGenerator.new()

func _ready()->void:
	var generator:=AudioStreamGenerator.new()
	generator.mix_rate=22050
	generator.buffer_length=.12
	stream=generator
	play()
	playback=get_stream_playback()

func update(rpm:float,pitch:float,throttle:float,slip:bool,rain:float,gravel:bool=false,nearby:Vector2=Vector2.ZERO)->void:
	if not playback:return
	var frames:=playback.get_frames_available()
	var mix:=PackedVector2Array()
	mix.resize(frames)
	var vol:=.1+.075*throttle
	for i in frames:
		phase=fmod(phase+(32+104*rpm)*pitch*TAU/22050,TAU)
		var noise:=rand.randf_range(-1,1)
		hiss+=.16*(noise-hiss)
		var s:=vol*(sin(phase)+.35*sin(phase*2)+.23*rpm*sin(phase*4)+.22*sin(phase*3))
		s+=hiss*(.14*rpm+.15*rain+hit)+noise*.026*rain
		if gravel:s+=.075*noise*rpm
		pass_phase=fmod(pass_phase+TAU*(135+nearby.y)/22050,TAU)
		s+=nearby.x*(sin(pass_phase)*.07+noise*.055)
		if slip:s+=sin(phase*9+hiss*2)*.054
		mix[i]=Vector2(s,s)
		hit=maxf(0,hit-.00013)
	if frames>0:playback.push_buffer(mix)

func release()->void:
	stream_paused=false
	stop()
	playback=null
	stream=null

func _exit_tree()->void:
	if stream:release()
