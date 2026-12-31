extends Node3D
# Small flocks of birds wheeling at different distances and altitudes.
# One MultiMesh per flock; wing beats, banking and patrol paths are animated
# on separate paths. Wings flex in local space and alternate between soaring and flapping.
var centers:Array[Vector3]=[Vector3(14,43,-368),Vector3(98,68,-580),Vector3(-9,19,-81),Vector3(120,50,50)]
var radii:Array[float]=[46.0,80.0,32.0,60.0]
var speeds:Array[float]=[.16,.11,.22,.13]
var counts:Array[int]=[7,6,5,6]
var mm:Array[MultiMeshInstance3D]=[]
var clock:=0.0
var mat:=ShaderMaterial.new()

func _ready()->void:
	mat.shader=preload("res://world/gull.gdshader")
	var mesh:=bird_mesh()
	for f in centers.size():
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.use_custom_data=true
		m.instance_count=counts[f]
		for j in m.instance_count:
			m.set_instance_transform(j,Transform3D(Basis.IDENTITY,centers[f]))
			m.set_instance_custom_data(j,Color(speeds[f],radii[f]/100.,float(f)/4.,1.))
		var n:=MultiMeshInstance3D.new()
		n.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.multimesh=m
		n.material_override=mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end=600.0
		n.custom_aabb=AABB(centers[f]-Vector3.ONE*(radii[f]+12.),Vector3.ONE*(radii[f]+12.)*2.)
		add_child(n)
		mm.append(n)
	update(0.0)

func bird_mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ivory:=Color("f2f1e5")
	var wing:=Color("bbc6ce")
	for side in [-1.,1.]:
		var shoulder:=Vector3(.093*side,0,-.116)
		var tail:=Vector3(.092*side,.048,.407)
		var wrist:=Vector3(.435*side,.137,-.117)
		var elbow:=Vector3(.333*side,.11,.147)
		var tip:=Vector3(.813*side,.061,.19)
		var joint:=Vector3(.57*side,.126,.007)
		var back:=Vector3(.068*side,0,.18)
		var neck:=Vector3(0,.076,-.246)
		var keel:=Vector3(0,-.092,.058)
		for face in [[shoulder,neck,keel,ivory],[shoulder,keel,back,ivory],[back,keel,tail,ivory],
			[shoulder,wrist,elbow,wing],[elbow,back,shoulder,wing],[elbow,wrist,joint,wing],
			[elbow,joint,tip,Color("384455")],[neck,shoulder,Vector3(0,.015,-.382),Color("f2c95b")],
			[neck,shoulder,back,ivory],[neck,back,tail,ivory]]:
			st.set_normal(Vector3.UP)
			for k in 3:
				st.set_color(face[3])
				st.add_vertex(face[k])
	var mesh:=ArrayMesh.new()
	st.commit(mesh)
	return mesh

var tracked:=Vector3.INF
var open_world:=false

func roam(here:Vector3,active:bool,night:float)->void:
	visible=night<.62
	if not visible or (active==open_world and here.distance_squared_to(tracked)<36.):return
	tracked=here
	open_world=active
	for f in mm.size():
		var flock:=mm[f]
		# Keep the lighthouse's roosts. Recycle the outer flocks across the
		# long coast and the island without tying their altitude to suspension.
		if not active and f<2:
			flock.position=Vector3.ZERO
			continue
		var span:=304.+f*19.
		var x:=snappedf(here.x-f*77.,span)+f*77.
		var z:=snappedf(here.z-f*113.,span)+f*113.
		var ground:=0.
		if active:
			var site:=Vector2(x,z)
			ground=preload("res://world/atlas.gd").height(z)
			if preload("res://world/trips.gd").kind(site)==1:ground+=preload("res://world/trips.gd").raised(site)+27.
		var level:=ground+23.+f*7.+5.*sin(x*.021+z*.044)
		flock.position=Vector3(x,level,z)-centers[f]

func update(dt:float)->void:
	if not visible:return
	clock+=dt
	mat.set_shader_parameter("seconds",clock)
