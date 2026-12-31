extends RefCounted
# Poly Haven modules share source materials and are instanced per streaming cell.
const KITS:=["modular_urban_apartments_facade","modular_factory_facade","shrub_03"]
var library:Dictionary={}
var batches:Dictionary={}

func prepare()->void:
	if not library.is_empty():return
	for kit:String in KITS:
		var packed:=load("res://assets/ranges/"+kit+".glb") as PackedScene
		var source:=packed.instantiate()
		for item:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			var mesh:=item.mesh
			for i in mesh.get_surface_count():
				var mat:=mesh.surface_get_material(i) as StandardMaterial3D
				if mat and "glass" in mat.resource_name:
					mat.albedo_color=Color("394950")
					mat.metallic=.56
					mat.roughness=.22
			library[String(item.name)]=mesh
		source.free()

func put(id:String,at:Vector3,frame:Basis,size:Vector3=Vector3.ONE)->void:
	if not batches.has(id):batches[id]=[]
	batches[id].append(Transform3D(frame.scaled_local(size),at))

func beds(at:Vector3,seed_id:int,span:float,frame:Basis)->void:
	var id:String=["fern","sprig","shrub","brush"][posmod(seed_id,4)]
	for j in 5:
		var p:=at+frame.x*((j-2)*span*.19)+frame.z*(.23*sin(seed_id+j*2.1))
		var size:=1.45+.24*posmod(seed_id+j*3,5)
		put(id,p,Basis(Vector3.UP,seed_id+j*1.9),Vector3(size*1.44,size,size*1.44))

func flush(node:Node3D)->void:
	for id:String in batches:
		var transforms:Array=batches[id]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=library[id]
		mm.instance_count=transforms.size()
		for i in transforms.size():mm.set_instance_transform(i,transforms[i])
		var group:=MultiMeshInstance3D.new()
		group.name="Local "+id
		group.multimesh=mm
		group.visibility_range_end=55. if id in ["fern","sprig","shrub","brush"] else 82.
		group.visibility_range_end_margin=6.
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(group)
	batches.clear()
