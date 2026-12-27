extends Node
# Pooled one-shot sound effects: horn, crash, splash, checkpoint chime, UI
# click and nitro whoosh.
var players:Array[AudioStreamPlayer]=[]
var cache:Dictionary={}
var next:int=0

func _ready()->void:
	for i in 6:
		var p:=AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func stream(key:String)->AudioStream:
	if not cache.has(key):
		var path:String="res://audio/sfx/"+key+".ogg"
		if ResourceLoader.exists(path):cache[key]=load(path)
	return cache.get(key)

func play(key:String,vol_db:float=0.0,pitch:float=1.0)->void:
	var s:=stream(key)
	if s==null:return
	var p:AudioStreamPlayer=players[next]
	next=(next+1)%players.size()
	p.stream=s
	p.volume_db=vol_db
	p.pitch_scale=pitch
	p.play()

func release()->void:
	for p in players:
		p.stop()
		p.stream=null
	cache.clear()
