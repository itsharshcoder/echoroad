extends Node
# Looping ambience beds: ocean surf, rain, wind, daytime birds, the river
# stream and the tyre squeal loop. Volumes follow weather, speed, slip and
# distance to the river every frame.
var waves:=AudioStreamPlayer.new()
var rain:=AudioStreamPlayer.new()
var wind:=AudioStreamPlayer.new()
var birds:=AudioStreamPlayer.new()
var squeal:=AudioStreamPlayer.new()
var stream:=AudioStreamPlayer.new()
var target:Dictionary={}
var live:=true
const BEDS:=[["waves","waves"],["rain","rain"],["wind","wind"],["birds","birds"],["screech","squeal"],["river","stream"]]

func _ready()->void:
	for pair in BEDS:
		var nm:String=pair[0]
		var p:AudioStreamPlayer=_player(nm)
		add_child(p)
		var path:String="res://audio/sfx/"+String(pair[1])+".ogg"
		if ResourceLoader.exists(path):
			var s:AudioStream=load(path)
			if s is AudioStreamOggVorbis:s.loop=true
			p.stream=s
			p.volume_db=-80.0
			p.play()
		target[nm]=-80.0

func _player(nm:String)->AudioStreamPlayer:
	match nm:
		"rain":return rain
		"wind":return wind
		"birds":return birds
		"screech":return squeal
		"river":return stream
	return waves

func update(rain_amt:float,speed:float,squeal_amt:float,day:float,birds_amt:float,coast:float,active:bool,river_amt:float=0.0)->void:
	live=active
	var base:float=-6.0
	target["waves"]=lerpf(-22.0,base,clampf(coast,0.0,1.0)) if active else -80.0
	target["rain"]=lerpf(-40.0,-3.0,clampf(rain_amt,0.0,1.0)) if active else -80.0
	target["wind"]=lerpf(-30.0,-8.0,clampf(speed/58.0,0.0,1.0)*.7+clampf(speed/58.0,0.0,1.0)*.2) if active else -80.0
	target["birds"]=lerpf(-16.0,-28.0,clampf(rain_amt,0.0,1.0))*(1.0-clampf(day,0.0,1.0)) if active else -80.0
	target["screech"]=lerpf(-34.0,-7.0,clampf(squeal_amt,0.0,1.0)) if active else -80.0
	target["river"]=lerpf(-44.0,-7.0,clampf(river_amt,0.0,1.0)) if active else -80.0
	if birds_amt<=0.0:target["birds"]=-80.0

func _process(dt:float)->void:
	for pair in BEDS:
		var p:AudioStreamPlayer=_player(String(pair[0]))
		var tgt:float=float(target.get(pair[0],-80.0))
		p.volume_db=move_toward(p.volume_db,tgt,dt*40.0)

func release()->void:
	for p in [waves,rain,wind,birds,squeal,stream]:
		p.stop()
		p.stream=null
