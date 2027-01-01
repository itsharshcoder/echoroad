extends RefCounted
# One shared texture set and three full-scale meshes. Only the selected
# commercial blocks use this kit. Resource loading can run ahead of the car.
const PATH:="res://assets/neighborhood/foundry.glb"
const Geo=preload("res://core/geometry.gd")
const UP:=Vector3.UP
static var models:Dictionary={}
static var pending:=false
var shadows:=Geo.new()
var distant:=Geo.new()
var returns:=Geo.new()
var near:Array[MeshInstance3D]=[]

static func anticipate(q:Vector2)->void:
	if pending or not models.is_empty():return
	for center:Vector2 in [Vector2(2160,-2400),Vector2(-120,2760),Vector2(2640,2280)]:
		if q.distance_squared_to(center)<810.*810.:
			pending=ResourceLoader.load_threaded_request(PATH,"PackedScene")==OK
			return

static func prepare()->void:
	if not models.is_empty():return
	var packed:PackedScene=ResourceLoader.load_threaded_get(PATH) if pending else load(PATH)
	pending=false
	var root:=packed.instantiate()
	for part:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as BaseMaterial3D
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		models[String(part.name)]=part.mesh
	root.free()

func place(world:Node3D,node:Node3D,c:Vector2i,site:Vector3,id:String,yaw:float)->void:
	prepare()
	var g:RefCounted=world.g
	var frame:=Basis(UP,yaw)
	var half:=Vector2(10.,8.) if id=="Foundry" else Vector2(7. if id=="Exchange" else 6.,6.)
	var height:=28. if id=="Foundry" else (25. if id=="Exchange" else 17.)
	var extent:Vector2=world.flat(frame.x).abs()*half.x+world.flat(frame.z).abs()*half.y
	world.block(c,world.flat(site),extent)
	var trim:=Color("b1a18b")
	g.box("kerb",site+UP*.035,Vector3(half.x*2.+.72,.19,half.y*2.+.72),trim,frame)
	# Mesh pivots were recentered on the walls, not the entry openings.
	var offset:float={"Foundry":-1.,"Exchange":0.,"Lodge":1.}[id]
	var door:=site+frame.z*(half.y+.58)+frame.x*offset
	if id=="Lodge":
		world.block(c,world.flat(door+frame.z*.51),Vector2.ONE*1.12)
	else:
		g.box("kerb",door+UP*.032,Vector3(3.7,.085,.64),trim,frame)
	var sill:=1.14 if id=="Lodge" else .13
	var jamb:=door-frame.z*.69+UP*sill
	var wide:=.58 if id=="Exchange" else .88
	var oak:=Color("49382f")
	returns.mats=g.mats
	returns.box("stripe",jamb+UP*1.31,Vector3(wide*2.,2.62,.1),oak,frame)
	for side:float in [-1.,1.]:
		var leaf:=jamb+frame.x*side*wide*.5
		returns.box("window",leaf+UP*1.45+frame.z*.06,Vector3(wide-.12,1.75,.045),Color("dca974ac"),frame)
		returns.box("stripe",leaf+UP*1.05+frame.z*.109-frame.x*side*(wide*.5-.091),Vector3(.043,.49,.088),Color("deb371"),frame)
	if id!="Lodge":
		var canopy:=door+UP*3.1
		returns.box("stripe",canopy,Vector3(4.31,.19,1.6),Color("314346"),frame)
		returns.box("bulb",canopy-UP*.11,Vector3(2.7,.047,.17),trim,frame)
	world.life.register(c,door+UP*(sill+2.61))
	var building:=MeshInstance3D.new()
	building.mesh=models[id]
	building.name=id.to_lower()
	building.layers|=4
	# Shadow cascades only need the envelope. Keep high-detail brick,
	# mullions and interior cards out of all shadow maps.
	building.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadows.mats=g.mats
	shadows.box("stripe",site+UP*height*.5,Vector3(half.x*2.,height,half.y*2.),trim,frame)
	building.transform=Transform3D(frame,site+UP*.13)
	for i in building.mesh.get_surface_count():
		if building.mesh.surface_get_material(i).resource_name=="Rooms":
			building.set_surface_override_material(i,g.mats["window"])
	node.add_child(building)
	near.append(building)
	# Inset occluders never reach the cornices, entrance steps or roofline.
	var occluder:=OccluderInstance3D.new()
	var box:=BoxOccluder3D.new()
	box.size=Vector3(half.x*2.-2.,height-4.,half.y*2.-2.)
	occluder.occluder=box
	occluder.transform=Transform3D(frame,site+UP*(height*.5-.5))
	node.add_child(occluder)
	# The side walls on the two party-wall modules were solid. Add masonry
	# reveals, recessed glazing and lintels on their exposed returns.
	if id!="Foundry":
		for side:float in [-1.,1.]:
			var face:=Basis(UP,yaw+side*PI*.5)
			var wall:=site+face.z*(half.x+.08)
			for level in (6 if id=="Exchange" else 4):
				var row:=wall+UP*(5.27+level*3.)
				for column in 3:
					var pane:=row+face.x*(column-1)*3.26
					returns.box("stripe",pane,Vector3(1.97,2.31,.26),Color("433934"),face)
					returns.box("window",pane+face.z*.14,Vector3(1.62,2.,.055),Color("dbab7488") if (level+column)%3==0 else Color("8da7ba28"),face)
					returns.box("stripe",pane-UP*1.12+face.z*.08,Vector3(2.17,.14,.58),trim,face)
	distant.mats=g.mats
	var top:=UP*height
	for k in 4:
		var turn:=frame*Basis(UP,k*PI*.5)
		var width:=half.x if k%2==0 else half.y
		var mid:=site+turn.z*(half.y if k%2==0 else half.x)
		var a:=mid-turn.x*width
		var b:=mid+turn.x*width
		var bays:=roundf(width*.76)
		var floors:=roundf(height/3.)
		distant.quad_uv("loggia",a,b,b+top,a+top,Vector2.ZERO,Vector2(bays,0),Vector2(bays,floors),Vector2(0,floors),Color(.51,.29,.22,3./16.))
	distant.box("stripe",site+top,Vector3(half.x*2.+.6,.51,half.y*2.+.6),trim,frame)

func flush(node:Node3D)->void:
	if near.is_empty():return
	if not returns.batches.is_empty():
		var bays:=returns.finish(node,"Side windows")
		bays.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		near.append(bays)
	var shade:=shadows.finish(node,"Masonry shadows")
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var skyline:=distant.finish(node,"Brick skyline")
	skyline.layers|=4
	skyline.visibility_range_begin=94.
	skyline.visibility_range_begin_margin=6.
	skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for building in near:building.visibility_parent=building.get_path_to(skyline)
	near.clear()
