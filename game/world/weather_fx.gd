extends Node3D
# A single instanced rain field and four reusable light volumes.
var drops:=MultiMeshInstance3D.new()
var shower:=ShaderMaterial.new()
var beams:Array[MeshInstance3D]=[]
var tier:=0

func _ready()->void:
	var seeds:=RandomNumberGenerator.new()
	seeds.seed=1219
	shower.shader=preload("res://world/shower.gdshader")
	var streak:=QuadMesh.new()
	streak.size=Vector2.ONE
	streak.material=shower
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=streak
	mm.instance_count=2200
	for i in mm.instance_count:
		var p:=Vector3(seeds.randf()*32.,seeds.randf()*12.,seeds.randf()*32.)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	drops.multimesh=mm
	drops.custom_aabb=AABB(-Vector3.ONE*5000.,Vector3.ONE*10000.)
	for i in 4:
		var box:=MeshInstance3D.new()
		var fog:=ShaderMaterial.new()
		fog.shader=preload("res://world/light_volume.gdshader")
		box.mesh=BoxMesh.new()
		box.material_override=fog
		prepare(box)
		beams.append(box)
	prepare(drops)

func prepare(item:GeometryInstance3D)->void:
	item.layers=2
	item.visible=false
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func quality(q:int)->void:
	tier=q
	drops.multimesh.visible_instance_count=2200 if q==2 else 1100
	if q==0:drops.visible=false
	for beam in beams:beam.visible=false

func beam_at(index:int,source:Vector3,height:float,hue:Color,amount:float)->void:
	var beam:=beams[index]
	beam.position=source-Vector3.UP*height*.5
	beam.scale=Vector3.ONE*height
	var mat:=beam.material_override as ShaderMaterial
	mat.set_shader_parameter("height",height)
	mat.set_shader_parameter("hue",hue)
	mat.set_shader_parameter("amount",amount)
	beam.visible=true

func update(road:Node3D,along:float,rain:float,dusk:float,night:float,clock:float,speed:float)->void:
	if tier==0:return
	drops.visible=rain>.025
	if drops.visible:
		shower.set_shader_parameter("clock",clock)
		shower.set_shader_parameter("speed",speed)
		shower.set_shader_parameter("rain",rain)
	for beam in beams:beam.visible=false
	var strength:=night*.135+rain*.068+dusk*.036
	if strength<.001:return
	var n:=0
	for lamp in road.lamps:
		var gap:float=road.delta(lamp.d,along)
		if gap < -7. or gap > 78.:continue
		var fade:=smoothstep(-7.,1.,gap)*(1.-smoothstep(44.,78.,gap))
		beam_at(n,lamp.p,8.5,lamp.color,strength*fade)
		n+=1
		if n==2:break
	if tier<2:return
	for light in road.lanterns:
		if not light.visible:continue
		beam_at(n,light.position,2.27,light.light_color,strength*.21*minf(2.5,light.light_energy))
		n+=1
		if n==beams.size():break
