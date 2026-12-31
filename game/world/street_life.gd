extends Node3D
# Keep animation and lighting budgets independent of streamed district size.
const PEOPLE:=["woman-in-denim-jacket","man-in-hoodie","older-man-in-cardigan"]
var walkers:Array[Node3D]=[]
var horn_time:=0.
var players:Array[AnimationPlayer]=[]
var offsets:Array[Vector3]=[]
var panic:Array[float]=[]
var impacts:Dictionary={}
var pedestrian_count:=0

func react(game:Node,dt:float)->void:
	horn_time=maxf(0.,horn_time-dt)
	if not visible:return
	var car:Node3D=game.driver
	var motor:RefCounted=game.motor
	var speed:float=motor.velocity.length()
	var heading:Vector3=-car.basis.z
	for i in walkers.size():
		var person:=walkers[i]
		if impacts.has(i):
			var state:Dictionary=impacts[i]
			state.age+=dt
			state.velocity*=exp(-dt*4.)
			state.origin+=state.velocity*dt
			person.position=state.origin+Vector3.UP*(.16*sin(clampf(state.age*6.,0.,PI))+.19*smoothstep(0.,.46,state.age))
			person.rotation=Vector3(-PI*.49*smoothstep(0.,.46,state.age),state.angle,0.)
			person.visible=state.age<6.
			if state.age>12. and car.position.distance_squared_to(person.position)>625.:
				impacts.erase(i)
				person.rotation.x=0.
				if players[i]:players[i].play("Walk")
			continue
		if not person.visible:continue
		var diff:=person.position+offsets[i]-car.position
		if absf(diff.y)>1.65:continue
		diff.y=0.
		var ahead:=diff.dot(heading)*signf(motor.speed)
		var lateral:=diff.dot(car.basis.x)
		if absf(lateral)<1.12 and absf(ahead)<2.32 and speed>2.5:
			if players[i]:players[i].pause()
			impacts[i]={"age":0.,"velocity":motor.velocity.normalized()*minf(speed*.55,12.),"origin":person.position+offsets[i],"angle":motor.heading}
			offsets[i]=Vector3.ZERO
			motor.velocity*=.74
			motor.hits+=1
			motor.shake=.63
			if game.atlas.task>=0:game.atlas.finish_job(game,false,"Pedestrian hit • Job cancelled")
			else:game.notify("Pedestrian hit • Drive carefully",2.)
			continue
		var warning:=speed>3. and ahead>0. and ahead<minf(20.,speed*.86+3.) and absf(lateral)<3.
		if warning or (horn_time>0. and diff.length_squared()<132.):
			panic[i]=1.5
		panic[i]=maxf(0.,panic[i]-dt)
		var evading:=panic[i]>0.
		var target:=Vector3.ZERO
		if evading:
			target=car.basis.x*(1.5 if lateral>=0. else -1.5)
			if not warning:target=offsets[i].normalized()*1.5 if offsets[i].length_squared()>.01 else diff.normalized()
			if target.length_squared()>.01:person.rotation.y=atan2(target.x,target.z)
		offsets[i]=offsets[i].move_toward(target,dt*(3.45 if evading else .91))
		person.position+=offsets[i]
		var clip:="Run" if evading or game.rain>.56 else "Walk"
		var anim:=players[i]
		if anim and anim.current_animation!=clip and anim.has_animation(clip):
			anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
			anim.play(clip,.15)

var blocks:Array[Vector2]=[]
var lamps:Array[OmniLight3D]=[]
var anchors:Dictionary={}
var elapsed:=0.
var refresh:=0.
var last:=Vector3.INF

func register(c:Vector2i,p:Vector3)->void:
	if not anchors.has(c):anchors[c]=[]
	anchors[c].append(p)

func light_street(p:Vector3,night:float,quality:int,dt:float)->void:
	refresh-=dt
	if refresh<=0. or p.distance_squared_to(last)>36. or dt==0.:
		last=p
		refresh=.24
		var near:Array[Vector3]=[]
		for cell in anchors.values():
			for at:Vector3 in cell:
				if p.distance_squared_to(at)<2304.:near.append(at)
		near.sort_custom(func(a:Vector3,b:Vector3)->bool:return p.distance_squared_to(a)<p.distance_squared_to(b))
		for i in (4 if quality==2 else 2):
			if i==lamps.size():
				var light:=OmniLight3D.new()
				light.light_color=Color("ffbf78")
				light.omni_range=12.
				light.omni_attenuation=1.55
				light.light_specular=.38
				add_child(light)
				lamps.append(light)
			if i<near.size():lamps[i].position=near[i]
		for i in lamps.size():lamps[i].visible=i<near.size() and i<(4 if quality==2 else 2)
	for light in lamps:light.light_energy=night*(4.75 if light.position.y>4. else 1.97)

func tick(world:Node3D,p:Vector3,night:float,quality:int,dt:float)->void:
	visible=quality>0
	if not visible:return
	elapsed+=dt
	if night>.02:light_street(p,night,quality,dt)
	else:
		for light in lamps:light.visible=false
		refresh=0.
	var q:=Vector2(p.x,p.z)
	var town:int=world.nearest(q)
	var base:Vector2=world.centre(town)
	var axis:=Vector2.DOWN
	var span:=42.
	var width:=9.68
	var lift:=.121
	# Assign walkers only to active blocks. Keep their route off junctions.
	var rel:=q-base
	var hub:Vector2=world.Lanes.origin(world,town)
	var curved:=absf(q.x-hub.x)<60. and q.y<hub.y and q.y>hub.y-240.
	var active_city:=maxf(absf(rel.x),absf(rel.y))<float(world.radius(town))-22.
	if curved:
		base=hub+Vector2(0.,-60. if q.y>hub.y-120. else -180.)
		lift=.139
	elif town==10 and absf(q.x+q.y+4920.)<34. and absf(q.x+120.)<212.:
		axis=Vector2(-1,1).normalized()
		var block_id:=clampi(floori((q-world.CLOCK).dot(axis)/169.706),-2,1)
		base=world.CLOCK+axis*(block_id+.5)*169.706
		width=7.31
		span=26.
	elif town==11 and absf(rel.x-180.)<68.:
		base+=Vector2(180.,floorf(rel.y/120.)*120.+60.)
		width=46.97
		lift=.01
	else:
		base=Vector2(snappedf(q.x,120.),floorf(q.y/120.)*120.+60.)
		if town==10 and absf(base.x)<480. and absf(base.y+4800.)<480.:lift=.01
		if town==3 and base.y==300.:width=9.84
	var market:=curved or town==10
	var count:=((14 if market else 9) if quality==2 else (7 if market else 5)) if night<.72 else (7 if market else 4)
	if not active_city:count=0
	pedestrian_count=count
	for i in maxi(count,walkers.size()):
		var pace:=1.04+.054*posmod(i*5+3,8)
		var t:=fposmod(elapsed*pace+span*(.37+i*.69),span*4.)
		var side:=1. if i%2==0 else -1.
		var dir:=axis if t<span*2. else -axis
		var route:=base
		if not curved and i<blocks.size() and dt>0. and axis==Vector2.DOWN and town<9:
			var previous:=blocks[i]
			if previous.x==base.x and absf(q.y-previous.y)<80.+float(i)*3.:route=previous
		var at:=route+axis*(span-absf(t-span*2.))+axis.orthogonal()*width*side
		if curved:
			if side==world.Lanes.branch(town,hub.y-base.y):
				var cycle:=fposmod(t,68.)
				at.y=base.y+(25. if i%4<2 else -25.)+17.-absf(cycle-34.)
				dir=Vector2.DOWN if cycle<34. else Vector2.UP
			var d:=hub.y-at.y
			at.x=hub.x+world.Lanes.bend(town,d)+side*(world.Lanes.width(town,d)+1.73)
			var slope:float=world.Lanes.bend(town,d-.5)-world.Lanes.bend(town,d+.5)
			dir=Vector2(slope,1.).normalized()*dir.y
		var court:Vector2=at-world.centre(town)
		var in_lot:=court.x>0. and court.x<120. and court.y>0. and court.y<120.
		var active:=i<count and not in_lot and q.distance_squared_to(at)<(3600. if quality==2 else 1600.)
		if i==walkers.size():
			if q.distance_to(base)>115.:break
			var packed:=load("res://assets/lane/"+PEOPLE[i%3]+".glb") as PackedScene
			var person:=packed.instantiate() as Node3D
			add_child(person)
			person.scale*=.94+.021*posmod(i*5+2,7)
			var anim:=person.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
			if anim and anim.has_animation("Walk"):
				anim.get_animation("Walk").loop_mode=Animation.LOOP_LINEAR
				anim.play("Walk")
				anim.speed_scale=pace/1.28
				anim.seek(.16*i,true)
			players.append(anim)
			offsets.append(Vector3.ZERO)
			panic.append(0.)
			walkers.append(person)
			blocks.append(base)
		blocks[i]=route
		var walker:=walkers[i]
		if impacts.has(i):continue
		var jump:=not walker.visible or dt<=0. or Vector2(walker.position.x,walker.position.z).distance_squared_to(at)>16.
		walker.visible=active
		walker.process_mode=Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if active:
			walker.position=world.surface(at,lift)
			var facing:=atan2(dir.x,dir.y)
			walker.rotation.y=facing if jump else rotate_toward(walker.rotation.y,facing,dt*8.)
			if jump:
				offsets[i]=Vector3.ZERO
				panic[i]=0.
				walker.reset_physics_interpolation()
			var player:=players[i]
			if player:
				var step_speed:=pace/maxf(.68,absf(dir.y)) if curved else pace
				var moving:=maxf(.34,cos(angle_difference(walker.rotation.y,facing)))
				player.speed_scale=(step_speed*moving/1.28) if player.current_animation=="Walk" else (1. if panic[i]>0. else .68)
