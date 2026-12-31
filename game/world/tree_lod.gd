extends Node
# Keep one batch per detail level, only repack after a tree changes band.
var high:MultiMesh
var low:MultiMesh
var poses:Array[Transform3D]=[]
var tones:Array[Color]=[]
var detailed:Array[bool]=[]
var last:=Vector3.INF
var distant:=MultiMeshInstance3D.new()
var next_frame:=0
static var rapid:=false

func set_rapid(active:bool)->void:
	rapid=active
	last=Vector3.INF
var budget:=0

func setup(owner_mesh:MultiMeshInstance3D,impostor:Mesh)->void:
	# Trees never move between slots. Blending repacked indices would sweep trunks across the road.
	owner_mesh.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	distant.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	high=owner_mesh.multimesh
	var count:=high.visible_instance_count if high.visible_instance_count>=0 else high.instance_count
	budget=count
	for i in count:
		poses.append(high.get_instance_transform(i))
		detailed.append(true)
		if high.use_colors:tones.append(high.get_instance_color(i))
	low=MultiMesh.new()
	low.transform_format=MultiMesh.TRANSFORM_3D
	low.mesh=impostor
	low.instance_count=count
	low.visible_instance_count=0
	distant.multimesh=low
	distant.visible=false
	distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant.layers=owner_mesh.layers
	distant.visibility_range_end=owner_mesh.visibility_range_end
	owner_mesh.add_child(distant)
	name="TreeBudget"
	owner_mesh.add_child(self)
	add_to_group("tree_batches")
	# Spread movement checks for blocks streamed together across several frames.
	next_frame=Engine.get_process_frames()+posmod(get_instance_id(),6)

func set_limit(count:int,reach:float)->void:
	budget=count if count>=0 else poses.size()
	distant.visibility_range_end=reach
	high.visible_instance_count=budget
	low.visible_instance_count=0
	for i in budget:
		high.set_instance_transform(i,poses[i])
		if high.use_colors:high.set_instance_color(i,tones[i])
	distant.visible=false
	detailed.fill(true)
	last=Vector3.INF

func _process(_dt:float)->void:
	var frame:=Engine.get_process_frames()
	if frame<next_frame:return
	next_frame=frame+(9 if rapid else 6)
	refresh()

func refresh()->void:
	var cam:=get_viewport().get_camera_3d()
	var parent:=get_parent() as MultiMeshInstance3D
	if not cam or not parent.is_visible_in_tree():return
	var eye:=parent.to_local(cam.global_position)
	if last.distance_squared_to(eye)<4.:return
	update_lod(eye,parent.visibility_range_end)

func update_lod(eye:Vector3,reach:float)->void:
	last=eye
	var changed:=false
	for i in budget:
		var d:=eye.distance_squared_to(poses[i].origin)
		var near_limit:=(78. if detailed[i] else 57.)*(.78 if rapid else 1.)
		if reach>0.:near_limit=minf(near_limit,reach)
		var close:=d<near_limit*near_limit
		if close!=detailed[i]:
			detailed[i]=close
			changed=true
	if not changed:return
	var a:=0
	var b:=0
	for i in budget:
		if detailed[i]:
			high.set_instance_transform(a,poses[i])
			if high.use_colors:high.set_instance_color(a,tones[i])
			a+=1
		else:
			low.set_instance_transform(b,poses[i])
			b+=1
	high.visible_instance_count=a
	low.visible_instance_count=b
	distant.visible=b>0
