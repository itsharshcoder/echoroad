extends RefCounted
# Cache ground contact once per streamed parcel. Only refresh the shared mask at cell crossings.
var cells:Dictionary={}
var image:=Image.create(600,600,false,Image.FORMAT_L8)
var texture:ImageTexture

func bake(cell:Vector2i,boxes:Array)->void:
	var mask:=Image.create(120,120,false,Image.FORMAT_L8)
	var clip:=Rect2i(0,0,120,120)
	for footprint:Rect2 in boxes:
		var corner:=footprint.position-Vector2(cell)*120.
		var end:=corner+footprint.size
		var rect:=Rect2i(Vector2i(corner.floor()),Vector2i(end.ceil()-corner.floor()))
		# A broad penumbra for foundations and a tighter one under poles and tree trunks.
		if not rect.intersects(clip):continue
		var wide:=minf(footprint.size.x,footprint.size.y)>2.
		if wide:mask.fill_rect(rect.grow(2).intersection(clip),Color(.16,.16,.16))
		mask.fill_rect(rect.grow(1).intersection(clip),Color(.34,.34,.34))
		mask.fill_rect(rect.intersection(clip),Color(.86,.86,.86) if wide else Color(.54,.54,.54))
	cells[cell]=mask

func sync(world:Node3D,center:Vector2i)->void:
	var first:=center-Vector2i(2,2)
	for key:Vector2i in cells.keys():
		if not world.chunks.has(key):cells.erase(key)
	for x in 5:
		for z in 5:
			var at:=Vector2i(x,z)
			var cell:=first+at
			if not cells.has(cell):bake(cell,world.obstacles[cell])
			image.blit_rect(cells[cell],Rect2i(0,0,120,120),at*120)
	if not texture:texture=ImageTexture.create_from_image(image)
	else:texture.update(image)
	for mat:ShaderMaterial in [world.asphalt,world.lanes.mat,world.trips.material]:
		mat.set_shader_parameter("contact_map",texture)
		mat.set_shader_parameter("contact_origin",Vector2(first)*120.)
