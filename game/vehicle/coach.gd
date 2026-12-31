extends RefCounted
# Optional local preview pack. Axle half-span, track half-width, tyre radius and LED anchors.
const FIT:={
	"sport":[1.322,.823,.323,Vector3(.69,.55,-2.072),Vector3(.69,.684,1.953)],
	"coupe":[1.485,.814,.36,Vector3(.72,.72,-2.195),Vector3(.68,.87,2.427)],
	"trail":[1.44,.774,.4,Vector3(.73,.93,-2.076),Vector3(.74,1.08,2.286)],
	"luxury":[1.555,.834,.384,Vector3(.76,.96,-2.245),Vector3(.78,1.08,2.54)],
	"suv":[1.483,.85,.394,Vector3(.76,.89,-2.157),Vector3(.77,1.036,2.29)],
	"sedan":[1.26,.665,.296,Vector3(.62,.65,-1.713),Vector3(.62,.638,2.007)],
	"exotic":[1.347,.774,.364,Vector3(.68,.66,-1.852),Vector3(.72,.79,2.123)],
	"rally":[1.233,.806,.354,Vector3(.74,.53,-2.023),Vector3(.65,.78,2.153)]
}
static var cache:Dictionary={}

static func mesh(body:String,lod:int,mats:Dictionary)->Mesh:
	if not FIT.has(body) or not OS.has_feature("web"):return null
	var key:=body+str(lod)
	if not cache.has(key):
		var pack:=JavaScriptBridge.get_interface("roadModels")
		if not pack or not pack[key] is String:return null
		var bytes:=Marshalls.base64_to_raw(pack[key]).decompress_dynamic(4194304,FileAccess.COMPRESSION_DEFLATE)
		var source:=decode(bytes)
		if not source:return null
		cache[key]=source
		print("Local coachwork loaded ",key)
	var result:Mesh=cache[key].duplicate()
	var names:=["paint","glass","carbon","steel","lamp","red"]
	for i in names.size():result.surface_set_material(i,mats[names[i]])
	return result

static func decode(bytes:PackedByteArray)->ArrayMesh:
	var result:=ArrayMesh.new()
	var cursor:=0
	for part in 6:
		if cursor+8>bytes.size():return null
		var count:=bytes.decode_u32(cursor)
		var indices:=bytes.decode_u32(cursor+4)
		cursor+=8
		if count<3 or indices<3 or indices%3 or cursor+count*24+indices*4>bytes.size():return null
		var arrays:Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			var components:=bytes.slice(cursor,cursor+count*12).to_float32_array()
			var vectors:=PackedVector3Array()
			vectors.resize(count)
			for j in count:vectors[j]=Vector3(components[j*3],components[j*3+1],components[j*3+2])
			arrays[slot]=vectors
			cursor+=count*12
		var faces:=bytes.slice(cursor,cursor+indices*4).to_int32_array()
		for index in faces:
			if index<0 or index>=count:return null
		arrays[Mesh.ARRAY_INDEX]=faces
		cursor+=indices*4
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result
