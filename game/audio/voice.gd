extends Node
# Radio host and dispatcher voice lines (offline TTS recordings in
# res://audio/voice). Lines queue, never overlap, and drive HUD subtitles.
signal spoke(who:String,line:String)
const WHO:={"intro_shift":"RADIO ECHO FM","intro_chai":"RADIO ECHO FM","intro_tide":"RADIO ECHO FM","intro_double":"RADIO ECHO FM","intro_daily":"RADIO ECHO FM","win":"RADIO ECHO FM","new_best":"RADIO ECHO FM","fail_spill":"RADIO ECHO FM","fail_cold":"RADIO ECHO FM","fail_flood":"RADIO ECHO FM","hidden":"RADIO ECHO FM","radio_hello":"RADIO ECHO FM","tide_warn":"DISPATCH","rain_warn":"DISPATCH","echo_ready":"DISPATCH","checkpoint":"DISPATCH","drift_good":"DISPATCH","crash":"DISPATCH","ramp_ok":"DISPATCH","shop_ok":"DISPATCH","block":"DISPATCH","fail_caught":"DISPATCH","nitro":"DISPATCH","go":"DISPATCH"}
const LINES:={
	"intro_shift":"First shift, driver. Three parcels, three drops. Follow the gold sign. Brake before the bend, and let the tail slide.",
	"intro_chai":"Hot chai run. Keep the tray steady through the bazaar. Smooth hands, quick feet. Do not spill a drop.",
	"intro_tide":"Tide race. The van is stuck past the pier. Reach it, then lead it home before the sea takes the road.",
	"intro_double":"Double trouble. First, pull the patrol away. Then make the delivery, and stay close to your Echo. It will draw their eyes.",
	"intro_daily":"Daily route. Same roads for everyone today. Beat your own best line.",
	"tide_warn":"Tide warning. The beach road closes in sixty seconds. Take the left fork.",
	"rain_warn":"Rain moving in. Roads will be slick in sixty seconds. Easy on the throttle.",
	"echo_ready":"Your Echo is live. Stay close to it.",
	"checkpoint":"Checkpoint. Keep pushing.",
	"drift_good":"Clean drift. That is the style.",
	"crash":"Whoa. Easy. Watch those corners.",
	"ramp_ok":"Locals saw you flying. They built a bigger ramp.",
	"shop_ok":"The shopkeepers opened the back lane for you. Use it.",
	"block":"The patrol is watching you. They closed a lane.",
	"win":"Delivered. The city remembers that one.",
	"fail_spill":"The chai is on the floor. Head back to the cafe.",
	"fail_cold":"Too slow. The chai went cold.",
	"fail_caught":"They caught you. Try the Echo again.",
	"fail_flood":"The tide got there first.",
	"new_best":"New best line. Your Echo will remember it.",
	"hidden":"A radio tape. Nice find.",
	"nitro":"Nitro ready. Hold it on the straight.",
	"radio_hello":"You are listening to Echo FM. The city remembers every drive.",
	"go":"Green light. Go!"
}
var player:=AudioStreamPlayer.new()
var queue:Array[String]=[]
var cache:Dictionary={}
var enabled:=true
var key_cooldown:Dictionary={}

func _ready()->void:
	player.bus="Master"
	player.volume_db=-1.0
	add_child(player)

func _process(dt:float)->void:
	for k in key_cooldown.keys():
		key_cooldown[k]=float(key_cooldown[k])-dt
		if float(key_cooldown[k])<=0:key_cooldown.erase(k)
	if not player.playing and queue.size()>0:
		var key:String=queue.pop_front()
		_play(key)

func say(key:String,force:bool=false)->void:
	if not enabled or not LINES.has(key):return
	if key_cooldown.has(key) and not force:return
	key_cooldown[key]=6.0
	if queue.has(key):return
	var line:String=LINES[key]
	spoke.emit(String(WHO.get(key,"DISPATCH")),line)
	if queue.size()<3:queue.append(key)

func _play(key:String)->void:
	if not cache.has(key):
		var path:String="res://audio/voice/"+key+".ogg"
		if not ResourceLoader.exists(path):return
		cache[key]=load(path)
	player.stream=cache[key]
	player.play()

func stop_all()->void:
	queue.clear()
	player.stop()

func release()->void:
	stop_all()
	player.stream=null
