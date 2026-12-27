extends AudioStreamPlayer
var playback:AudioStreamGeneratorPlayback
var phase:float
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

func update(rpm:float,pitch:float,throttle:float,slip:bool,rain:float)->void:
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
		if slip:s+=sin(phase*9+hiss*2)*.054
		mix[i]=Vector2(s,s)
		hit=maxf(0,hit-.00013)
	playback.push_buffer(mix)
