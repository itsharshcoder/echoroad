extends RefCounted
const Tape=preload("res://echo/tape.gd")
var jobs:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json"))
var job:Dictionary={}
var index:int=-1
var distance:float
var elapsed:float
var checkpoint:float
var clock_at_gate:float
var stage:int
var role:int
var danger:float
var spilled:float
var cooldown:float
var solved:bool
var personal_best:bool
var reason:String
var stars:int
var rescued:bool
var alternate:bool
var frozen:bool
var cash:int
var splits:Array=[]
var tape:=Tape.new()
var rival:=Tape.new()
var leg:=Tape.new()
var sample_tick:int
var day:String
var par:float
var name:String
var last_hits:int
var delta:float
var chase:float
var limit:float
var training:bool
var rewind_used:bool
var patrol:float
var storm:=false
var target_splits:Array=[]
var reference:=Tape.new()
var missed:=0

func storm_lane()->float:
	if not storm:return 0.
	return [-3.55,3.55,-3.55][mini(stage,2)]

func can_rematch()->bool:
	return index==0 and solved and not storm and tape.count_frames()>=2 and elapsed<600.

func start_storm(save:Dictionary)->void:
	if not storm:
		reference=tape
		target_splits=splits.duplicate()
	begin(0,save)
	storm=true
	rival=reference
	par=target_splits.back()
	name="storm"
	training=false



func daily(date:String)->Dictionary:
	var random:=RandomNumberGenerator.new()
	random.seed=date.hash()
	var result:Dictionary=jobs[4].duplicate(true)
	result.start=random.randf()
	result.weather=random.randi_range(0,2)
	result.gates=[random.randi_range(127,180),random.randi_range(276,356),random.randi_range(580,690)]
	return result

func begin(which:int,save:Dictionary,second:bool=false)->void:
	storm=false
	missed=0
	index=which
	personal_best=false
	day=Time.get_date_string_from_system()
	job=jobs[which].duplicate(true) if which>=0 and which<4 else daily(day)
	if index<0:job={"id":"cruise","start":0,"weather":0,"gates":[0],"coins":0,"par":0}
	name=job.id+"_pass2"
	if index==4:name+=day
	role=1 if second else 0
	patrol=1.09 if save.care<30 else 1.0
	distance=0;elapsed=0;checkpoint=0;clock_at_gate=0;stage=0;danger=0;spilled=0
	cooldown=0;solved=false;reason="";stars=0;cash=0;rescued=false;alternate=false
	sample_tick=0;last_hits=0;delta=0;frozen=false;rewind_used=false;chase=-34
	splits=[]
	tape=Tape.new()
	if not second:leg=Tape.new()
	rival=Tape.new()
	if index>=0 and save.best.has(name):rival.read(save.best[name])
	par=job.par*(1.0 if index==4 else [1.32,1.0,.9][int(save.difficulty)])
	limit=par*1.58
	training=index==0

func goal()->float:
	return job.gates[mini(stage,job.gates.size()-1)]

func time_left()->float:
	return maxf(0,limit-elapsed)

func tick(dt:float,physics:RefCounted,store:Dictionary)->String:
	elapsed+=dt
	distance+=physics.distance_delta
	cooldown-=dt
	if index<0:return ""
	if sample_tick%3==0:tape.record(physics.car,physics.steer,physics.car.spin)
	sample_tick+=1
	var impact:int=physics.hits-last_hits
	last_hits=physics.hits
	match index:
		1:
			spilled+=maxf(0,absf(physics.yaw_rate*physics.speed)-7.2)*dt*.009+impact*.17
			if spilled>=1.0:return fail("SPILLED")
			if elapsed>limit:return fail("COLD")
		2:
			if absf(physics.offset)>9:alternate=true
			if physics.submerged or elapsed>=limit:return fail("FLOODED")
		3:
			var ghost_lead:bool=role==1 and elapsed<leg.count_frames()/20.0 and physics.car.position.distance_to(physics.ghost_target)<48.0
			chase+=dt*patrol*(7.0+minf(elapsed*1.1,15.0))*(.64 if ghost_lead else 1)
			if role==1 and distance-chase<3:return fail("CAUGHT")
	if distance<goal():return ""
	if index==2 and stage==0:rescued=true
	splits.append(elapsed)
	if storm:
		if absf(physics.offset-storm_lane())>3.48:
			missed+=1
			physics.velocity*=.61
		delta=elapsed-target_splits[stage]
	elif store.times.has(name) and store.times[name].size()>stage:delta=elapsed-store.times[name][stage]
	checkpoint=goal();clock_at_gate=elapsed
	stage+=1
	if stage<job.gates.size():return "GATE"
	if storm:
		if elapsed>=par:return fail("ECHO_WON")
		solved=true
		stars=1+int(missed==0)+int(physics.hits==0)
		cash=85+stars*15
		store.coins+=cash
		return "WIN"
	if index==3 and role==0:
		leg=tape
		return "ROLE"
	solved=true
	var bonus:bool=physics.hits==0
	if index==0:bonus=physics.drift_time>.12
	if index==1:bonus=spilled<.2
	if index==2:bonus=alternate
	stars=1+int((physics.hits==0) if index==2 else (elapsed<=par))+int(bonus)
	cash=int(job.coins)+(0 if index==0 else (stars-1)*15)
	if store.stars.has(job.id):cash=roundi(cash*.45)
	store.coins+=cash
	store.stars[job.id]=maxi(store.stars.get(job.id,0),stars)
	if not store.times.has(name) or store.times[name].back()>elapsed:
		for key in store.times.keys():
			if key.begins_with("daily") and key!="daily_pass2"+day:
				store.times.erase(key);store.best.erase(key)
		personal_best=true
		store.best[name]=tape.packed()
		store.times[name]=splits.duplicate()
	return "WIN"

func fail(code:String)->String:
	reason=code
	return "FAIL"
