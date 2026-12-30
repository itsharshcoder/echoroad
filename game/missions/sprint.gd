extends RefCounted
# Optional standing-start trials, launched from the two reserve map buttons.
# Free exploration never starts a timer. Leaving the course cancels it.
const Routes=preload("res://world/trips.gd")
const STRIP:=[500.,250.,0.,-250.,-500.]
const PASS:=[-3020.,-3120.,-3240.,-3360.,-3480.,-3600.,-3720.,-3840.,-3960.,-4080.,-4180.]
var active:=false
var ridge:=false
var elapsed:=0.
var gate:=0
var record:=0.
var previous:=Vector2.ZERO
var key:=""
var last_hit:=0
var split:=""
var split_time:=0.

func arm(game:Node,hill:bool)->void:
	ridge=hill
	active=true
	gate=0
	elapsed=0.
	last_hit=game.motor.hits
	previous=game.atlas.flat(game.driver.position)
	key=("cloud_pass_" if ridge else "raven_km_")+str(game.profile.data.car)
	record=float(game.profile.data.sprint_records.get(key,0.))
	split_time=0.

func status()->String:
	if gate==0:
		return ("Cloud Pass" if ridge else "1 km sprint")+"   •   "+("Best %.2f s"%record if record>0. else "Cross the start line")
	var gates:=PASS if ridge else STRIP
	return "%.2f s   /   %s"%[elapsed,split if split_time>0. else ("Gate %d/%d"%[gate,gates.size()-1] if ridge else "%d m left"%maxi(0,roundi(previous.y+500.)))]

func tick(game:Node,dt:float)->void:
	if not active:return
	var p:Vector2=game.atlas.flat(game.driver.position)
	var gates:=PASS if ridge else STRIP
	var lane:=Routes.lateral(p) if ridge else p.x+3300.
	if absf(lane)>(8. if ridge else 20.) or p.y>float(gates[0])+36. or game.motor.hits!=last_hit:
		active=false
		game.notify("Run ended • Reset here to retry",3.)
		return
	split_time-=dt
	var z:float=gates[gate]
	if p.y<=z and previous.y>z:
		var part:=clampf((previous.y-z)/(previous.y-p.y),0.,1.)
		if gate==0:elapsed=dt*(1.-part)
		else:elapsed+=dt*part
		gate+=1
		if gate==gates.size():
			active=false
			var best:=record<=0. or elapsed<record
			var payout:=(175 if ridge else 45)+(35 if best else 0)
			if best:
				record=elapsed
				game.profile.data.sprint_records[key]=elapsed
			game.profile.data.coins+=payout
			if not game.review:game.profile.save()
			game.sfx.play("chime",-6.)
			game.notify("%s %.2f s   •   +%d coins"%["New best" if best else "Finish",elapsed,payout],5.)
		elif gate>1:
			split="Split %.2f"%elapsed
			split_time=1.25
			elapsed+=dt*(1.-part)
	elif gate>0:elapsed+=dt
	previous=p
