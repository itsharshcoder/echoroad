extends RefCounted
# Mesh batches by material. Coordinates are metres. Vehicle nose points down -Z.
# Textures come from the photoscanned CC0 sets in res://assets/tex/.
const TEX:="res://assets/tex/"
const PBR_SHADER:="res://world/pbr.gdshader"
var batches: Dictionary = {}
var mats: Dictionary = {}
var simplified:=false
var preserve_finish:=false
var pack_solids:=false
var tint_key:=""
var weather_mats: Array[ShaderMaterial] = []
var glow_mats: Array[ShaderMaterial] = []

func _has(n:String)->bool:
	return ResourceLoader.exists(TEX+n+"_1k.jpg")

func _tex(n:String)->Texture2D:
	return load(TEX+n+"_1k.jpg") as Texture2D

func terrain(parent:Node3D,label:String)->void:
	for surface:SurfaceTool in batches.values():surface.generate_normals()
	var node:=finish(parent,label)
	if not mats.has("__terrain"):
		var material:=ShaderMaterial.new()
		material.shader=load("res://world/slopes.gdshader")
		material.set_shader_parameter("rock_diff",_tex("coast_land_rocks_01_diff"))
		material.set_shader_parameter("rock_nor",_tex("coast_land_rocks_01_nor_gl"))
		material.set_shader_parameter("rock_rough",_tex("coast_land_rocks_01_rough"))
		material.set_shader_parameter("grass_diff",_tex("leafy_grass_diff"))
		material.set_shader_parameter("grass_nor",_tex("leafy_grass_nor_gl"))
		material.set_shader_parameter("grass_rough",_tex("leafy_grass_rough"))
		material.set_shader_parameter("sand_diff",_tex("coast_sand_01_diff"))
		mats["__terrain"]=material
		weather_mats.append(material)
	node.material_override=mats["__terrain"]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mat(key: String, color: String, rough: float = .8, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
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

func pbr(key:String, tex:String, tint:Color=Color.WHITE, opts:Dictionary={})->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=load(PBR_SHADER)
	var diff:=tex+"_diff"
	if not _has(diff):diff=tex+"_ao"
	m.set_shader_parameter("albedo_tex",_tex(diff))
	if _has(tex+"_nor_gl"):
		m.set_shader_parameter("normal_tex",_tex(tex+"_nor_gl"))
		m.set_shader_parameter("use_normal",true)
	if _has(tex+"_rough"):m.set_shader_parameter("rough_tex",_tex(tex+"_rough"))
	if _has(tex+"_ao"):m.set_shader_parameter("ao_tex",_tex(tex+"_ao"))
	if _has(tex+"_disp"):
		m.set_shader_parameter("height_tex",_tex(tex+"_disp"))
		m.set_shader_parameter("use_pom",bool(opts.get("pom",false)))
	m.set_shader_parameter("tint",tint)
	for k in opts:
		if k=="pom":continue
		m.set_shader_parameter(k,opts[k])
	mats[key]=m
	weather_mats.append(m)
	m.set_meta("day_energy",float(opts.get("emission_energy",0.0)))
	m.set_meta("night_glow",bool(opts.get("night_glow",false)))
	if float(opts.get("emission_energy",0.0))>0.0 or bool(opts.get("night_glow",false)):
		glow_mats.append(m)
	return m

func pbr_uv(key:String, tex:String, tint:Color=Color.WHITE, opts:Dictionary={})->ShaderMaterial:
	var merged:Dictionary={"use_uv":true}
	for k in opts:merged[k]=opts[k]
	return pbr(key,tex,tint,merged)

func batch(k: String) -> SurfaceTool:
	tint_key=""
	if (simplified and not (preserve_finish and k in ["paint","glass","lamp","red"])) or (pack_solids and mats.get(k) is StandardMaterial3D and not mats[k].emission_enabled and not mats[k].albedo_texture and mats[k].metallic<.45):
		tint_key=k
		k="batch"
	if not mats.has(k):
		mat(k,"ffffff")
		if not mats.has("batch"):mat("batch","ffffff")
	if not batches.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mats[k])
		batches[k] = st
	return batches[k]

func point(st: SurfaceTool,v: Vector3,n: Vector3,uv: Vector2,tint: Color) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_color(tint*mats[tint_key].albedo_color if tint_key!="" else tint)
	st.add_vertex(v)

func quad(k:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color=Color.WHITE,u:float=1,v:float=1) -> void:
	quad_uv(k,a,b,c,d,Vector2(0,0),Vector2(u,0),Vector2(u,v),Vector2(0,v),tint)

func quad_uv(k:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,ua:Vector2,ub:Vector2,uc:Vector2,ud:Vector2,tint:Color=Color.WHITE) -> void:
	var st := batch(k)
	var n := (b-a).cross(d-a).normalized()
	point(st,a,n,ua,tint)
	point(st,c,n,uc,tint)
	point(st,b,n,ub,tint)
	point(st,a,n,ua,tint)
	point(st,d,n,ud,tint)
	point(st,c,n,uc,tint)

func tri(k:String,a:Vector3,b:Vector3,c:Vector3,tint:Color=Color.WHITE) -> void:
	var st := batch(k)
	var n := (b-a).cross(c-a).normalized()
	point(st,a,n,Vector2(0,0),tint)
	point(st,c,n,Vector2(1,1),tint)
	point(st,b,n,Vector2(1,0),tint)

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
	if axis.length()<0.001:return
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var st:=batch(k)
	for i in count:
		var u:=x.rotated(axis,TAU*i/count)
		var w:=x.rotated(axis,TAU*(i+1)/count)
		quad(k,a+u*r,a+w*r,b+w*end,b+u*end,tint)
		var n:=((a+w*r)-(a+u*r)).cross((b+u*end)-(a+u*r)).normalized()
		if absf(n.dot(axis))<.999:
			point(st,b,axis.normalized(),Vector2.ZERO,tint)
			point(st,b+w*end,axis.normalized(),Vector2.UP,tint)
			point(st,b+u*end,axis.normalized(),Vector2.RIGHT,tint)

func ball(k:String,c:Vector3,r:float,tint:Color=Color.WHITE,seg:int=10,rings:int=6,scale:Vector3=Vector3.ONE) -> void:
	for i in rings:
		var a0:=PI*float(i)/rings
		var a1:=PI*float(i+1)/rings
		for j in seg:
			var b0:=TAU*float(j)/seg
			var b1:=TAU*float(j+1)/seg
			var p00:=c+Vector3(sin(a0)*cos(b0),cos(a0),sin(a0)*sin(b0))*r*scale
			var p01:=c+Vector3(sin(a0)*cos(b1),cos(a0),sin(a0)*sin(b1))*r*scale
			var p10:=c+Vector3(sin(a1)*cos(b0),cos(a1),sin(a1)*sin(b0))*r*scale
			var p11:=c+Vector3(sin(a1)*cos(b1),cos(a1),sin(a1)*sin(b1))*r*scale
			quad(k,p00,p10,p11,p01,tint)

# Isolate reflective pavement without removing the rest of the district from layer 4.
func finish_pavement(parent:Node3D,key:String)->void:
	var surface:SurfaceTool=batches[key]
	batches.erase(key)
	var pavement:=MeshInstance3D.new()
	pavement.name="Pavement"
	pavement.mesh=surface.commit()
	pavement.layers=1
	pavement.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(pavement)

func finish(parent: Node3D, label:String, collidable:bool=false) -> MeshInstance3D:
	var mesh:=ArrayMesh.new()
	for k in batches:
		var st:SurfaceTool=batches[k]
		if mats[k] is BaseMaterial3D and mats[k].normal_enabled:
			st.generate_tangents()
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
