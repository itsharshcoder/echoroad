extends RefCounted
# The two facing blocks of Solana's garden street. Front doors face the road.
const UP:=Vector3.UP
const LIB:="res://assets/lane/"
const HOUSES:=["luxury-house","indian-house","modern-two-story-house","house-with-garage","suburban-family-house","realistic-house"]
const HEIGHT:=[8.5,10.2,9.5,9.,10.,10.]
var assets:Dictionary={}
var shrubs:Array[Transform3D]=[]

func plant_row(parent:Node3D)->void:
	if shrubs.is_empty():return
	for part in assets["shrub_04_1k"][0]:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=part[0]
		batch.instance_count=shrubs.size()
		for i in shrubs.size():batch.set_instance_transform(i,shrubs[i]*part[1])
		var row:=MultiMeshInstance3D.new()
		row.multimesh=batch
		row.layers|=4
		row.visibility_range_end=59.
		row.visibility_range_end_margin=5.
		parent.add_child(row)
	shrubs.clear()

func finish_house(mesh:Mesh)->void:
	# Once per imported surface. Copies of a house share the material and AO.
	for k in mesh.get_surface_count():
		var src:=mesh.surface_get_material(k) as BaseMaterial3D
		if not src or not src.albedo_texture:continue
		var facade:=ShaderMaterial.new()
		facade.shader=preload("res://world/facade.gdshader")
		facade.set_shader_parameter("paint",src.albedo_texture)
		facade.set_shader_parameter("relief",src.normal_texture)
		if src is StandardMaterial3D:facade.set_shader_parameter("packed_surface",src.roughness_texture)
		elif src is ORMMaterial3D:facade.set_shader_parameter("packed_surface",src.orm_texture)
		facade.set_shader_parameter("plaster",preload("res://assets/tex/clay_plaster_nor_gl_1k.jpg"))
		facade.set_shader_parameter("weathering",preload("res://assets/tex/clay_plaster_disp_1k.jpg"))
		mesh.surface_set_material(k,facade)

func place(parent:Node3D,id:String,base:Vector3,yaw:float,height:float,reach:float)->Vector3:
	if not assets.has(id):
		var path:=LIB+id.trim_suffix("_1k")+(".gltf" if id.ends_with("_1k") else ".glb")
		var packed:=load(path) as PackedScene
		var source:=packed.instantiate()
		var parts:Array=[]
		preload("res://world/scenery.gd").new().collect_parts(source,Transform3D.IDENTITY,parts)
		var bounds:=AABB()
		for part in parts:
			if id in HOUSES:finish_house(part[0])
			var pose:Transform3D=part[1]
			var box:AABB=pose*part[0].get_aabb()
			bounds=box if not bounds.has_volume() else bounds.merge(box)
		if id=="shrub_04_1k":
			for part in parts:
				var mesh:Mesh=part[0]
				for k in mesh.get_surface_count():
					var src:=mesh.surface_get_material(k) as StandardMaterial3D
					if not src:continue
					var leaves:=ShaderMaterial.new()
					leaves.shader=preload("res://world/canopy.gdshader")
					leaves.set_shader_parameter("diffuse",src.albedo_texture)
					leaves.set_shader_parameter("height",bounds.end.y)
					mesh.surface_set_material(k,leaves)
		assets[id]=[parts,bounds]
		source.free()
	var bounds:AABB=assets[id][1]
	var scale:=height/maxf(.001,bounds.size.y)
	var orient:=Basis(UP,yaw).scaled(Vector3.ONE*scale)
	var center:=bounds.get_center()
	center.y=bounds.position.y
	var pose:=Transform3D(orient,base-orient*center)
	if id=="shrub_04_1k":
		shrubs.append(pose)
		return bounds.size*scale
	for part in assets[id][0]:
		var piece:=MeshInstance3D.new()
		piece.mesh=part[0]
		piece.transform=pose*part[1]
		piece.layers|=4
		piece.visibility_range_end=reach
		piece.visibility_range_end_margin=5.
		parent.add_child(piece)
	return bounds.size*scale

func build(world:Node3D,node:Node3D,c:Vector2i,p:Vector3,rel:Vector2,n:int)->void:
	var right:=rel.x>0.
	var side:=1. if right else -1.
	var face:=Basis(UP,-side*PI*.5)
	var origin:=p-Vector3.RIGHT*side*60.
	var geo:RefCounted=world.g
	var rng:=RandomNumberGenerator.new()
	rng.seed=117+c.x*43+c.y*17
	if n==3:world.block(c,world.flat(origin)+Vector2(side*6.98,16. if right else -20.),Vector2(.94,2.26))
	var ids:Array=[4,0,2,1] if right else [3,5,1,4]
	for j in 4:
		var id:int=ids[j] if n==3 else (world.District.HOME[n][int(right)] if j%2 else (ids[j]+n)%6)
		var front:=origin+Vector3(0,0,j*24.-36.)
		var site:=front+Vector3.RIGHT*side*25.5
		var size:=place(node,HOUSES[id],site-UP*.095,face.get_euler().y,HEIGHT[id],225.)
		world.block(c,world.flat(site),Vector2(size.z*.46,size.x*.46))
		var footing:=site-Vector3.RIGHT*side*(size.z*.5+.33)
		geo.box("dry_river_pebbles",footing+UP*.036,Vector3(1.32,.082,size.x+.63))
		var garden:=front+Vector3.RIGHT*side*12.
		geo.box("cobble",garden+UP*.056+Vector3.RIGHT*side*1.64,Vector3(10.5,.132,4.9),Color("aea69a"))
		for sign_z in [-1.,1.]:
			var end:Vector3=garden+Vector3.BACK*sign_z*7.2
			geo.box("brown_mud_leaves_01",end+Vector3(side*1.58,.034,0),Vector3(2.78,.09,9.31))
			var mat:="brick" if id%2 else "plaster"
			var tint:=Color("c2b7a6") if id%2 else Color("d7d4c8")
			var wall_h:=rng.randf_range(.52,1.09)
			geo.box(mat,end+UP*wall_h*.5,Vector3(.37,wall_h,9.31),tint)
			geo.box("kerb",end+UP*wall_h,Vector3(.46,.12,9.36),Color("81776a"))
			world.block(c,world.flat(end),Vector2(.18,4.65))
			if id%2 or id==4:
				var rail:=end+UP*(wall_h+.34)
				for row in 3:
					geo.box("japanese_cedar_planks",rail+UP*(row-1)*.18,Vector3(.098,.139,9.14))
				for col in 5:geo.box("metal",rail+Vector3(0,0,(col-2)*2.25),Vector3(.143,.61,.118),Color("3d4140"))
			var pier:Vector3=end-Vector3.BACK*sign_z*4.46
			geo.box(mat,pier+UP*.81,Vector3(.56,1.62,.57),tint)
			geo.box("metal",pier+UP*1.64,Vector3(.65,.083,.66),Color("40413c"))
			geo.box("bulb",pier+UP*1.77,Vector3(.17,.23,.17))
			for k in 3:
				var anchor:Vector3=end+Vector3(side*1.39,-.04,(k-1)*2.7)
				place(node,"shrub_04_1k",anchor,rng.randf_range(-.4,.4),rng.randf_range(.9,1.56),59.)
		plant_row(node)
		var post:=front+Vector3(side*10.4,0,9.1)
		var h:=rng.randf_range(6.1,8.7)
		place(node,"island_tree_02_1k",post-UP*.17,rng.randf()*TAU,h*.76,103.)
		# Trunk scan and wind-driven clusters. Vary the crown axis per tree.
		var offset:=rng.randf()*TAU
		var tint:=Color("abb77d").lerp(Color("e1c486"),rng.randf())
		for k in 22:
			var angle:=offset+k*2.39996
			var rad:=sqrt((k+.5)/22.)*.419
			var center:=post+Vector3(cos(angle)*rad,.94-rad*.64+rng.randf_range(-.09,.045),sin(angle)*rad)*h
			for leaf in 11:
				var dir:=Vector3.RIGHT.rotated(UP,leaf*2.39996+angle)
				var mid:=center+(dir*rng.randf_range(.01,.102)+UP*rng.randf_range(-.052,.052))*h
				var u:=dir.cross(UP)*h*rng.randf_range(.081,.143)
				var v:=(UP*rng.randf_range(.056,.126)+dir*rng.randf_range(-.09,.09))*h
				geo.quad("leaf_a" if k%3 else "leaf_b",mid-u-v,mid+u-v,mid+u+v,mid-u+v,tint)
		world.block(c,world.flat(post),Vector2.ONE*.35)
		if j%2==(0 if right else 1):
			var foot:=front+Vector3(side*9.18,.12,-5.8)
			var cap:=foot+UP*5.37
			world.life.register(c,cap+face.z*1.24-UP*.18)
			var steel:=Color("39413f")
			geo.rod("stripe",foot,cap,.097,.054,steel,12)
			geo.rod("stripe",foot,foot+UP*.76,.16,.124,steel,12)
			geo.rod("stripe",cap-UP*.32,cap+face.z*1.18,.056,.051,steel,8)
			geo.box("stripe",cap+face.z*1.24,Vector3(.85,.133,.34),steel)
			geo.box("bulb",cap+face.z*1.24-UP*.072,Vector3(.79,.057,.32))
			world.block(c,world.flat(foot),Vector2.ONE*.14)
		world.life.register(c,garden+Vector3(side*(-.51),1.84,2.74))
		world.verge.add("potted",garden+Vector3(side*.72,.135,1.94),0.,1.04)
		world.verge.flush(node)
	for k in 48:
		if absf(fposmod(k*2.+1.,24.)-12.)<2.5:continue
		var curb:=origin+Vector3(side*8.55,.056,k*2.-47.)
		if k%12==3:
			var grate:=curb-Vector3.RIGHT*side*.44-UP*.04
			geo.box("stripe",grate,Vector3(.48,.021,.86),Color("292c2d"))
			for slot in 9:geo.box("stripe",grate+Vector3(0,.02,(slot-4)*.088),Vector3(.46,.015,.035),Color("676763"))
		geo.box("kerb",curb,Vector3(.34,.17,1.984),Color("ada698"))
	# Split paving around soil wells to keep the roots clear.
	var walk:=origin+Vector3(side*10.26,.061,0)
	for j in 4:
		var pit:=walk+Vector3(0,0,j*24.-26.9)
		for strip in [-1.,1.]:
			geo.box("cobble",pit+Vector3(side*strip*1.14,0,0),Vector3(.83,.113,1.68),Color("beb49f"))
		geo.box("brown_mud_leaves_01",pit-UP*.014,Vector3(1.45,.108,1.68))
		geo.box("cobble",pit-Vector3.BACK*10.97,Vector3(3.11,.113,20.26),Color("cdbeaa"))
		geo.box("cobble",pit+Vector3.BACK*1.87,Vector3(3.11,.113,2.06),Color("cdbeaa"))
	for j in 4:
		var back:=origin+Vector3(side*40.,-.1,j*24.-36.)
		place(node,HOUSES[(ids[j]+2)%6],back,-face.get_euler().y,8.2,135.)
		world.block(c,world.flat(back),Vector2(4.6,5.))
