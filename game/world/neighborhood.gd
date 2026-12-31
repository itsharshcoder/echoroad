extends RefCounted
const UP:=Vector3.UP
# One imported, metre-scale mesh per design. All streamed blocks share it.
static var library:Dictionary={}
static var regional_mats:Dictionary={}

static func mesh(id:String)->Mesh:
	if library.has(id):return library[id]
	var packed:=load("res://assets/neighborhood/"+id+".glb") as PackedScene
	var model:=packed.instantiate()
	var part:=model.find_child("*",true,false) as MeshInstance3D
	if model is MeshInstance3D:part=model
	if not part:part=model.find_children("*","MeshInstance3D",true,false)[0]
	var asset:=part.mesh
	for k in asset.get_surface_count():
		var source:=asset.surface_get_material(k) as BaseMaterial3D
		if not source:continue
		# These 16 GLBs share identical texture bytes and PBR settings per material name.
		if preload("res://world/bharat.gd").BOXES.has(id) and not source.resource_name.is_empty():
			var key:=source.resource_name
			if regional_mats.has(key):
				asset.surface_set_material(k,regional_mats[key])
				continue
			regional_mats[key]=source
			if not source.emission_enabled:source.albedo_color*=Color(.78,.8,.82)
		if id.begins_with("tree_") and (k==1 or id.ends_with("_far")):
			var leaves:=ShaderMaterial.new()
			leaves.shader=preload("res://world/canopy.gdshader")
			leaves.set_shader_parameter("diffuse",source.albedo_texture)
			leaves.set_shader_parameter("height",asset.get_aabb().size.y)
			asset.surface_set_material(k,leaves)
		else:
			source.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
				source.roughness=.21
				source.metallic=.22
			elif not source.emission_enabled:
				source.albedo_color*=Color(.94,.92,.88)
				source.roughness=clampf(source.roughness,.23,.95)
	if id.begins_with("tree_"):asset.set_meta("species",id)
	library[id]=asset
	model.free()
	return asset

static func lod(group:MultiMeshInstance3D)->void:
	var original:=group.multimesh.mesh
	if not original.has_meta("species"):return
	var far:=mesh(str(original.get_meta("species"))+"_far")
	preload("res://world/tree_lod.gd").new().setup(group,far)

static func place(node:Node3D,id:String,at:Vector3,yaw:float,reach:float,scale:float=1.)->void:
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh(id)
	instance.name=id
	instance.layers|=4
	instance.visibility_range_end=reach
	instance.visibility_range_end_margin=4.
	instance.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),at)
	node.add_child(instance)
	if id.begins_with("tree_") and reach>65.:
		var far:=MeshInstance3D.new()
		far.mesh=mesh(id+"_far")
		far.layers=instance.layers
		far.transform=instance.transform
		far.visibility_range_begin=57.
		far.visibility_range_begin_margin=4.
		far.visibility_range_end=reach
		far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.visibility_range_end=57.
		node.add_child(far)

static func home(world:Node3D,c:Vector2i,site:Vector3,face:Basis,modern:bool)->void:
	var node:Node3D=world.chunks[c]
	var id:="house_modern" if modern else "house_craftsman"
	var yaw:=face.get_euler().y
	place(node,id,site,yaw,148.)
	world.block(c,world.flat(site),Vector2(5.6,7.13))
	var mail:=site+face.z*12.36-face.x*5.78
	place(node,"mailbox",mail,yaw,43.)
	world.block(c,world.flat(mail),Vector2.ONE*.2)
	for sign_x in [-1.,1.]:
		var boundary:Vector3=site+face.x*sign_x*10.35+face.z*1.65
		world.g.box("brick",boundary+UP*.26,Vector3(.32,.54,20.25),Color("aa8971"),face)
		for row in 4:
			world.g.box("japanese_cedar_planks",boundary+UP*(.68+row*.179),Vector3(.094,.148,20.19),Color.WHITE,face)
		for j in 6:
			world.g.box("metal",boundary+face.z*(j-2.5)*4.+UP*.69,Vector3(.18,1.42,.16),Color("353638"),face)
		world.block(c,world.flat(boundary),Vector2(10.1,.16))
		var trunk:Vector3=site+face.x*sign_x*8.65+face.z*(7.87 if sign_x>0. else -2.)
		place(node,"tree_oak" if modern else "tree_pine",trunk,yaw+sign_x,102.,.88)
		world.block(c,world.flat(trunk),Vector2.ONE*.24)
		var bed:Vector3=site+face.x*sign_x*8.63+face.z*4.8
		world.g.box("brown_mud_leaves_01",bed,Vector3(1.77,.14,13.8),Color.WHITE,face)
		world.g.box("kerb",bed+face.x*sign_x*.94,Vector3(.16,.22,13.84),Color("a89884"),face)
		for j in 3:world.verge.add("shrub",bed+face.z*(j-1)*4.,yaw+j,1.81-.22*j)
	world.verge.flush(node)
