extends RefCounted
# Mesh batches by material. Coordinates are metres. Vehicle nose points down -Z.
var batches: Dictionary = {}
var mats: Dictionary = {}
var simplified:=false
var tint_key:=""

func terrain(parent:Node3D,label:String)->void:
	var st:SurfaceTool=batches.rock
	st.generate_normals()
	mats.rock.normal_enabled=false
	var node:=finish(parent,label)
	var material:=ShaderMaterial.new()
	material.shader=load("res://world/slopes.gdshader")
	material.set_shader_parameter("stone",mats.rock.albedo_texture)
	material.set_shader_parameter("field",mats.grass.albedo_texture)
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mat(key: String, color: String, rough: float = .8, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func texture(key: String, file: String, color: String, strength: float) -> void:
	var m := mat(key,color)
	m.albedo_texture = load("res://assets/"+file+"_diff_1k.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/"+file+"_nor_gl_1k.jpg")
	m.normal_scale = strength
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func batch(k: String) -> SurfaceTool:
	if simplified:
		tint_key=k
		k="batch"
	if not batches.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mats[k])
		batches[k] = st
	return batches[k]

func point(st: SurfaceTool,v: Vector3,n: Vector3,uv: Vector2,tint: Color) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_color(tint*mats[tint_key].albedo_color if simplified else tint)
	st.add_vertex(v)

func quad(k:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color=Color.WHITE,u:float=1,v:float=1) -> void:
	var st := batch(k)
	var n := (b-a).cross(d-a).normalized()
	point(st,a,n,Vector2.ZERO,tint)
	point(st,c,n,Vector2(u,v),tint)
	point(st,b,n,Vector2(u,0),tint)
	point(st,a,n,Vector2.ZERO,tint)
	point(st,d,n,Vector2(0,v),tint)
	point(st,c,n,Vector2(u,v),tint)

func box(k:String,p:Vector3,s:Vector3,tint:Color=Color.WHITE,basis:Basis=Basis.IDENTITY) -> void:
	var x := basis.x*s.x*.5
	var y := basis.y*s.y*.5
	var z := basis.z*s.z*.5
	for side in [-1.0,1.0]:
		var i:Vector3=x*side
		var j:Vector3=y*side
		var h:Vector3=z*side
		quad(k,p-i-y+h,p+i-y+h,p+i+y+h,p-i+y+h,tint)
		quad(k,p+i-y+h,p+i-y-h,p+i+y-h,p+i+y+h,tint)
		quad(k,p-x+j+h,p+x+j+h,p+x+j-h,p-x+j-h,tint)

func rod(k:String,a:Vector3,b:Vector3,r:float,end:float=-1,tint:Color=Color.WHITE,count:int=7) -> void:
	if end<0:end=r
	var axis:Vector3=(b-a).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	for i in count:
		var u:=x.rotated(axis,TAU*i/count)
		var w:=x.rotated(axis,TAU*(i+1)/count)
		quad(k,a+u*r,a+w*r,b+w*end,b+u*end,tint)
		var st:=batch(k)
		point(st,b,axis,Vector2.ZERO,tint)
		point(st,b+w*end,axis,Vector2.UP,tint)
		point(st,b+u*end,axis,Vector2.RIGHT,tint)

func finish(parent: Node3D, label:String, collidable:bool=false) -> MeshInstance3D:
	var mesh:=ArrayMesh.new()
	for k in batches:
		var st:SurfaceTool=batches[k]
		if mats[k].normal_enabled:st.generate_tangents()
		st.commit(mesh)
	batches.clear()
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	parent.add_child(node)
	if collidable:
		node.create_trimesh_collision()
		var shape:ConcavePolygonShape3D=node.get_child(0).get_child(0).shape
		shape.backface_collision=true
	return node
