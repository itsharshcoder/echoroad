extends RefCounted
# One cached, normalized glTF per specimen. Stream small clusters independently.
var models:Dictionary={}
var batch:Dictionary={}
var reach:=42.
const UP:=Vector3.UP

func prepare()->void:
	if not models.is_empty():return
	var source:=preload("res://world/scenery.gd").new()
	for id in ["bench","crate","basket","potted","hydrant","service","trough","shrub","rock","bistro","ceramic"]:
		source.model_add(id,Vector3.ZERO,0.,1.)
	source.flush_models(models)

func add(id:String,p:Vector3,yaw:float,h:float)->void:
	if not models.has(id):return
	if not batch.has(id):batch[id]=[]
	batch[id].append(Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*h),p))

func flush(node:Node3D)->void:
	for id in batch:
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
			piece.layers|=4
			piece.visibility_range_end=reach if id in ["bench","trough","shrub","rock"] else 22.
			piece.visibility_range_end_margin=2.
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id in ["basket","crate","ceramic"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.add_child(piece)
	batch.clear()

func dress(world:Node3D,node:Node3D,c:Vector2i,p:Vector3,city:bool,river:bool,lot:bool)->void:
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
		for i in 4:
			var b:=Basis(UP,i*PI*.5)
			for j in 4:
				var pos:=p+b.z*48.65+b.x*((j-1.5)*19.8+rng.randf_range(-2.,2.))
				if diagonal and absf(pos.x+pos.z+4920.)<32.:continue
				pos.y=world.height(pos.z)
				var id:String=["trough","potted","service","bench","hydrant","shrub","crate","ceramic"][rng.randi_range(0,7)]
				add(id,pos,b.get_euler().y,.68 if id in ["crate","ceramic"] else 1.06)
				if id=="crate":add("basket",pos+b.x*.92,.7,.55)
			flush(node)
		if diagonal:
			for side in [-1.,1.]:
				var b:=Basis(UP,PI*.25 if side>0 else PI*1.25)
				for j in 7:
					var q:=p-b.z*8.94+b.x*(j-3)*5.36
					q.y=world.height(q.z)
					var id:String=["trough","crate","basket","potted","bistro","ceramic","shrub"][j if side>0 else 6-j]
					add(id,q,b.get_euler().y,.6 if id in ["crate","ceramic","basket"] else 1.2)
					if j==2 or j==5:add("crate",q+b.x*1.1,.3,.51)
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
