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
	var result:=Vector3.INF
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
			if not hit.is_finite():return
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
	var radius:=clampf(.12+speed*.024,.22,.77)
	var tangent:=Vector3.UP.cross(n)
	# Uneven exposed aggregate, a sunken core and bevels lit by the scene.
	var outline:=PackedVector3Array()
	for j in 29:
		var angle:=TAU*j/29.
		var distance:=radius*rng.randf_range(.24,.49)
		outline.append((tangent*cos(angle)+Vector3.UP*sin(angle)*.52)*distance)
	for j in outline.size():
		var a:=outline[j]
		var b:=outline[(j+1)%outline.size()]
		var shade:=rng.randf_range(.61,.93)
		facet(surface,n,Vector3.ZERO,a*.68,b*.68,Color("433d37")*shade)
		var bevel:=(n-(a+b).normalized()*.78).normalized()
		facet(surface,bevel,a*.68,a,b,Color("756f65")*shade)
		facet(surface,bevel,a*.68,b,b*.68,Color("666057")*shade)
		if rng.randf()<.47:
			facet(surface,n,a,a*1.24,b,Color("837c71")*shade)
		if j%5!=0:continue
		var p:=a*.83+n*.002
		var angle:=atan2(a.y,a.dot(tangent))
		var length:=rng.randi_range(7,19)
		var step:=radius*rng.randf_range(.032,.063)
		for k in length:
			var theta:=angle+rng.randf_range(-.69,.69)
			var q:=p+(tangent*cos(theta)+Vector3.UP*sin(theta))*step
			var width:=radius*.011*(1.-float(k)/length)
			stroke(surface,n,p,q,width)
			if k in [2,7] and rng.randf()<.6:
				var root:=q
				for branch in 5:
					var turn:=theta+rng.randf_range(.53,1.36)
					var tip:=root+(tangent*cos(turn)+Vector3.UP*sin(turn))*step*.83
					stroke(surface,n,root,tip,width*(.63-.11*branch))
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
	surface.set_color(Color("282621"))
	for v:Vector3 in [a-side,a+side,b-side*.7,b-side*.7,a+side,b+side*.7]:
		surface.add_vertex(v)

func facet(surface:SurfaceTool,n:Vector3,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	surface.set_normal(n)
	surface.set_color(Color(tint,1.))
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
