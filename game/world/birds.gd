extends Node3D
# Small flocks of birds wheeling at different distances and altitudes.
# One MultiMesh per flock; wing beats, banking and patrol paths are animated
# on the CPU (about 24 instances, six triangles each).
var centers:Array[Vector3]=[Vector3(60,44,-170),Vector3(150,68,-250),Vector3(-16,36,-92),Vector3(120,50,50)]
var radii:Array[float]=[46.0,80.0,32.0,60.0]
var speeds:Array[float]=[.16,.11,.22,.13]
var counts:Array[int]=[7,6,5,6]
var mm:Array[MultiMeshInstance3D]=[]
var clock:=0.0

func _ready()->void:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.albedo_color=Color(.15,.16,.19)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	var mesh:=bird_mesh()
	for f in centers.size():
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.instance_count=counts[f]
		var n:=MultiMeshInstance3D.new()
		n.multimesh=m
		n.material_override=mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end=600.0
		n.custom_aabb=AABB(Vector3(-1400,-80,-1400),Vector3(2800,500,2800))
		add_child(n)
		mm.append(n)
	update(0.0)

func bird_mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark:=Color(.13,.14,.17)
	var wing:=Color(.2,.21,.25)
	var tip:=Vector3(0,0,-.46)
	var sl:=Vector3(-.06,0,-.08)
	var sr:=Vector3(.06,0,-.08)
	var tl:=Vector3(-.04,0,.36)
	var tr:=Vector3(.04,0,.36)
	var wl:=Vector3(-.66,.16,.12)
	var wr:=Vector3(.66,.16,.12)
	var bl:=Vector3(-.36,.02,.3)
	var br:=Vector3(.36,.02,.3)
	for tri in [[tip,sl,sr,dark],[sl,tl,bl,dark],[sr,br,tr,dark],[sl,bl,tl,dark],[sr,tr,br,dark],[sl,wl,bl,wing],[sr,bl,wl,wing],[sl,sr,wl,wing],[sr,wr,br,wing],[sr,br,wr,wing],[sl,wr,sr,wing]]:
		var a:Vector3=tri[0]
		var b:Vector3=tri[1]
		var c:Vector3=tri[2]
		var col:Color=tri[3]
		var n:Vector3=(b-a).cross(c-a).normalized()
		st.set_normal(n)
		st.set_color(col);st.add_vertex(a)
		st.set_color(col);st.add_vertex(c)
		st.set_color(col);st.add_vertex(b)
	var mesh:=ArrayMesh.new()
	st.commit(mesh)
	return mesh

func update(dt:float)->void:
	clock+=dt
	for f in mm.size():
		var m:MultiMesh=mm[f].multimesh
		var c:Vector3=centers[f]
		for i in m.instance_count:
			var t:float=clock*speeds[f]+i*TAU/float(counts[f])+f*1.3
			var r:float=radii[f]*(.72+.28*sin(i*2.1+f))
			var p:=Vector3(c.x+cos(t)*r,c.y+sin(t*2.3+i*1.7)*3.4,c.z+sin(t)*r)
			var dir:=Vector3(-sin(t),0,cos(t))
			var roll:=clampf(cos(t*2.3+i*1.7)*.32,-.4,.4)
			var flap:=absf(sin(clock*(6.5+i*.45)+i*1.9))
			var b:=Basis(Vector3.UP,atan2(-dir.x,-dir.z))*Basis(Vector3.BACK,roll)
			b=b.scaled(Vector3(1.0,.36+.64*flap,1.0))
			m.set_instance_transform(i,Transform3D(b,p))
