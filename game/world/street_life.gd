extends Node3D
# Keep animation and lighting budgets independent of streamed district size.
const PEOPLE:=["woman-in-denim-jacket","man-in-hoodie","older-man-in-cardigan"]
var walkers:Array[Node3D]=[]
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
	if town==3:base.y+=300.
	elif town==10:
		axis=Vector2(-1,1).normalized()
		base=world.CLOCK+axis*84.85
		width=7.31
		lift=.121
		span=26.
	elif town==11:
		base+=Vector2(180.,60.)
		width=46.97
		lift=.01
	else:
		base.y-=60.
		width=10.2
		lift=.01
	var count:=6 if quality==2 else 3
	for i in maxi(count,walkers.size()):
		var t:=fposmod(elapsed*(1.23-.09*(i%3))+span*(.37+i*.69),span*4.)
		var side:=1. if i%2==0 else -1.
		var dir:=axis if t<span*2. else -axis
		var at:=base+axis*(span-absf(t-span*2.))+axis.orthogonal()*width*side
		var active:=i<count and q.distance_squared_to(at)<(3600. if quality==2 else 1600.)
		if i==walkers.size():
			if q.distance_to(base)>115.:break
			var packed:=load("res://assets/lane/"+PEOPLE[i%3]+".glb") as PackedScene
			var person:=packed.instantiate() as Node3D
			add_child(person)
			var anim:=person.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
			if anim and anim.has_animation("Walk"):
				anim.get_animation("Walk").loop_mode=Animation.LOOP_LINEAR
				anim.play("Walk")
				anim.speed_scale=.96-.07*(i%3)
				anim.seek(.16*i,true)
			walkers.append(person)
		var walker:=walkers[i]
		walker.visible=active
		walker.process_mode=Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if active:
			walker.position=world.surface(at,lift)
			walker.rotation.y=atan2(dir.x,dir.y)
