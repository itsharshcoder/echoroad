extends RefCounted
# Fractures live on the streamed block. No transparent decal pass or physics nodes.
var scars:Array[MeshInstance3D]=[]
var material:=StandardMaterial3D.new()

func _init()->void:
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.97

func trace(part:MeshInstance3D,hit:Vector3,n:Vector3)->Vector3:
	var local:=part.transform.affine_inverse()
	var start:=local*(hit+n*1.1)
	var end:=local*(hit-n*2.1)
	var faces:=part.mesh.get_faces()
	var best:=INF
	var result:=hit
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		if hit.y<part.position.y+minf(a.y,minf(b.y,c.y)) or hit.y>part.position.y+maxf(a.y,maxf(b.y,c.y)):continue
		var point=Geometry3D.segment_intersects_triangle(start,end,a,b,c)
		if point==null:continue
		var d:=start.distance_squared_to(point)
		if d<best:
			best=d
			result=part.transform*point
	return result

func add(node:Node3D,hit:Vector3,normal:Vector3,speed:float)->void:
	var n:=normal
	if absf(n.x)>absf(n.z):n=Vector3.RIGHT*signf(n.x)
	else:n=Vector3.BACK*signf(n.z)
	for item in node.get_children():
		if item is MeshInstance3D and item.is_in_group("regional") and item.position.distance_squared_to(hit)<180.:
			hit=trace(item,hit,n)
			break
	for i in range(scars.size()-1,-1,-1):
		if not is_instance_valid(scars[i]):scars.remove_at(i)
		elif scars[i].position.distance_squared_to(hit)<.11:return
	if scars.size()>=16:scars.pop_front().queue_free()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(hit)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var radius:=clampf(.25+speed*.029,.32,.84)
	var tangent:=Vector3.UP.cross(n)
	for j in 9:
		var angle:=j*TAU/9.+rng.randf_range(-.22,.22)
		var step:=radius*rng.randf_range(.048,.093)
		var p:=Vector3.ZERO
		for k in 11:
			var theta:=angle+rng.randf_range(-.62,.62)
			var q:=p+(tangent*cos(theta)+Vector3.UP*sin(theta))*step
			var width:=radius*(.025-k*.0021)
			stroke(surface,n,p,q,width)
			if k in [2,6] and rng.randf()>.3:
				var root:=q
				for branch in 4:
					var turn:=theta+rng.randf_range(.45,1.4)
					var tip:=root+(tangent*cos(turn)+Vector3.UP*sin(turn))*step*.68
					stroke(surface,n,root,tip,width*(.46-.1*branch))
					root=tip
			p=q
	var scar:=MeshInstance3D.new()
	scar.mesh=surface.commit()
	scar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scar.visibility_range_end=42.
	scar.position=hit+n*.016
	node.add_child(scar)
	scars.append(scar)

func stroke(surface:SurfaceTool,n:Vector3,a:Vector3,b:Vector3,w:float)->void:
	var side:=n.cross(b-a).normalized()*w
	surface.set_normal(n)
	for offset:float in [0.,1.]:
		var x:=a+side*offset
		var y:=b+side*offset
		var width:=side*(.42 if offset else 1.)
		surface.set_color(Color("a99a81") if offset else Color("312b26"))
		for v:Vector3 in [x-width,x+width,y-width*.75,y-width*.75,x+width,y+width*.75]:
			surface.add_vertex(v)
