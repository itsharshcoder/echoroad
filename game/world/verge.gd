extends RefCounted
# One cached, normalized glTF per specimen. Stream small clusters independently.
var models:Dictionary={}
var batch:Dictionary={}
var reach:=42.
var loose:Array[Dictionary]=[]
const MASS:={"cone":2.4,"bin":12.,"basket":4.,"crate":18.,"ceramic":8.,"potted":22.,"bench":66.,"bistro":38.,"trough":85.}
var cooldown:=0.
const UP:=Vector3.UP

func prepare()->void:
	if not models.is_empty():return
	var source:=preload("res://world/scenery.gd").new()
	for id in ["bin","bench","crate","basket","potted","hydrant","service","trough","shrub","rock","bistro","ceramic"]:
		source.model_add(id,Vector3.ZERO,0.,1.)
	source.flush_models(models)
	models["cone"]=[[preload("res://world/neighborhood.gd").mesh("traffic_cone"),Transform3D.IDENTITY]]

func add(id:String,p:Vector3,yaw:float,h:float)->void:
	if not models.has(id):return
	if not batch.has(id):batch[id]=[]
	batch[id].append(Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*h),p))

func flush(node:Node3D)->void:
	for id in batch:
		var pieces:Array=[]
		for part in models[id]:
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.mesh=part[0]
			multi.instance_count=batch[id].size()
			for j in multi.instance_count:
				var pose:Transform3D=batch[id][j]
				multi.set_instance_transform(j,pose*part[1])
			var piece:=MultiMeshInstance3D.new()
			piece.name="Verge "+str(id)
			piece.multimesh=multi
			pieces.append([multi,part[1]])
			piece.layers|=4
			piece.visibility_range_end=reach if id in ["bench","trough","shrub","rock","bistro","bin","potted"] else 22.
			piece.visibility_range_end_margin=2.
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id in ["basket","crate","ceramic"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.add_child(piece)
		if MASS.has(id):
			for j in batch[id].size():
				var pose:Transform3D=batch[id][j]
				loose.append({"kind":id,"crushed":false,"owner":node,"parts":pieces,"index":j,"pose":pose,"v":Vector3.ZERO,"spin":0.,"mass":MASS[id],"radius":clampf(pose.basis.x.length()*.65,.32,1.06)})
	batch.clear()

func tick(world:Node3D,game:Node,dt:float)->void:
	cooldown-=dt
	var m:RefCounted=game.motor
	var car:Vector3=m.car.position
	var axis:Vector3=m.car.basis.z
	for j in range(loose.size()-1,-1,-1):
		var item:=loose[j]
		if not is_instance_valid(item.owner) or item.owner.is_queued_for_deletion():
			loose.remove_at(j)
			continue
		var pose:Transform3D=item.pose
		var v:Vector3=item.v
		var delta:=pose.origin-car
		if delta.length_squared()>49. and v.is_zero_approx():continue
		var offset:=clampf(delta.dot(axis),-1.4,1.4)
		delta-=axis*offset
		delta.y=0.
		var reach_m:float=item.radius+.96
		if delta.length()<reach_m and absf(car.y-pose.origin.y)<1.45:
			var n:=delta.normalized() if delta.length()>.001 else -axis
			var closing:float=maxf(0.,(m.velocity-v).dot(n))
			pose.origin+=n*(reach_m-delta.length()+.02)
			if closing>.3:
				var impulse:float=1.28*closing/(1./item.mass+1./float(m.spec.mass))
				v=(v+n*(impulse/item.mass)).limit_length(16.)
				v.y=minf(closing*.24,4.6)
				item.spin=clampf(m.velocity.cross(n).y+offset*2.,-9.,9.)
				m.velocity-=n*(impulse/float(m.spec.mass))
				m.yaw_rate+=clampf(offset*n.dot(m.car.basis.x)*impulse/2800.,-.4,.4)
				if closing>8. and item.kind=="crate" and not item.crushed:
					pose.basis=pose.basis.scaled_local(Vector3(1.12,.42,1.05))
					item.crushed=true
				if closing>2. and item.kind!="cone" and cooldown<=0.:
					game.sfx.play("wood",-4.,clampf(1.18-item.mass*.005,.77,1.2))
					m.shake=maxf(m.shake,minf(.46,closing*.023))
					m.hits+=1
					cooldown=.45
		elif v.is_zero_approx():continue
		v.y-=9.81*dt
		pose.origin+=v*dt
		var q:=Vector2(pose.origin.x,pose.origin.z)
		for wall:Rect2 in world.obstacles.get(world.tile(q),[]):
			var gap:=q-q.clamp(wall.position,wall.end)
			if gap.is_zero_approx() or gap.length()>=item.radius:continue
			var n:=Vector3(gap.x,0,gap.y).normalized()
			if v.dot(n)<0.:
				v-=n*v.dot(n)*1.31
				pose.origin+=n*(item.radius-gap.length())
		var floor_y:float=world.height(pose.origin.z)
		if pose.origin.y<=floor_y:
			pose.origin.y=floor_y
			v.y=-v.y*.25 if v.y< -1. else 0.
			v=v.move_toward(Vector3.ZERO,dt*6.8)
			item.spin=move_toward(item.spin,0.,dt*5.)
		pose.basis=pose.basis.rotated(UP,item.spin*dt)
		if pose.origin.y>floor_y+.22:
			pose.basis=pose.basis.rotated(Vector3.RIGHT,dt*5.)
		else:
			var yaw:=pose.basis.get_euler().y
			pose.basis=Basis(UP,yaw).scaled(pose.basis.get_scale().abs())
		item.pose=pose
		item.v=v
		for part in item.parts:part[0].set_instance_transform(item.index,pose*part[1])


func dress(world:Node3D,node:Node3D,c:Vector2i,p:Vector3,city:bool,river:bool,lot:bool,residential:bool=false)->void:
	prepare()
	var rng:=RandomNumberGenerator.new()
	rng.seed=2117*c.x+c.y*113
	var diagonal:=absf(p.x+p.z+4920.)<1. and absf(p.x+120.)<240.
	reach=30. if city else 51.
	if river:
		for s in [-1.,1.]:
			for j in 7:
				var q:=p+Vector3(45.8*s,0,(j-3)*13.2)
				q.y=world.height(q.z)
				add("bench" if j%2 else "trough",q,s*PI*.5,.97)
				add("shrub",q+Vector3.BACK*2.5,rng.randf()*TAU,1.64)
			flush(node)
	elif city:
		var town:int=world.nearest(Vector2(p.x,p.z))
		var paved:=not lot and not (town==10 and absf(p.x)<480. and absf(p.z+4800.)<480.)
		var shops:=not residential and paved and absf(p.x-world.centre(town).x)<120.
		if shops:
			reach=49.
			for s in [-1.,1.]:
				var yaw:float=s*PI*.5
				for k in 5:
					var at:=p+Vector3(s*47.8,0.,(k-2)*16.35+1.)
					at.y=world.height(at.z)+.123
					if k%2==0:
						add("shrub",at,rng.randf()*TAU,1.47 if town!=5 else .84)
						add("trough",at,yaw,1.02)
					elif town in [1,3,6,7,8,9,11]:add("bistro",at,yaw,1.08)
					else:add("bench",at,yaw,.91)
				flush(node)
		for i in 4:
			var b:=Basis(UP,i*PI*.5)
			for j in 4:
				var pos:=p+b.z*48.65+b.x*((j-1.5)*19.8+rng.randf_range(-2.,2.))
				if residential and i%2==1:continue
				if diagonal and absf(pos.x+pos.z+4920.)<32.:continue
				pos.y=world.height(pos.z)+(.118 if i%2==1 and paved else 0.)
				var id:String=["trough","potted","service","bench","hydrant","shrub","bin","ceramic"][rng.randi_range(0,7)]
				if id in ["service","hydrant"]:
					world.block(c,world.flat(pos),Vector2.ONE*(.34 if id=="service" else .18))
				add(id,pos,b.get_euler().y,.68 if id in ["crate","ceramic"] else 1.06)
			flush(node)
		if diagonal:
			for side in [-1.,1.]:
				var b:=Basis(UP,PI*.25 if side>0 else PI*1.25)
				for j in 7:
					var q:=p-b.z*8.94+b.x*(j-3)*5.36
					q.y=world.height(q.z)+.114
					var id:String=["trough","bench","bistro","potted","bistro","ceramic","shrub"][j if side>0 else 6-j]
					add(id,q,b.get_euler().y,.6 if id in ["crate","ceramic","basket"] else 1.2)
				flush(node)
		elif lot:
			add("bistro",p+Vector3(38,0,7),.1,1.05)
			add("potted",p+Vector3(38,0,10),.2,1.62)
			flush(node)
	else:
		for j in 10:
			var pos:=p+Vector3(rng.randf_range(-42,42),0,rng.randf_range(-42,42))
			pos.y=world.height(pos.z)-.1
			add("rock" if j%3==0 else "shrub",pos,rng.randf()*TAU,rng.randf_range(.7,2.45))
		flush(node)
