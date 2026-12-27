extends RefCounted
var random:=RandomNumberGenerator.new()

func populate(road:Node3D,g:RefCounted)->void:
	random.seed=6248
	var palm:=tree(road,g,true)
	var pine:=tree(road,g,false)
	var grass:=tuft(road,g)
	var palms:Array[Transform3D]=[]
	var pines:Array[Transform3D]=[]
	var tufts:Array[Transform3D]=[]
	for i in 940:
		var d:=random.randf()*float(road.length)
		var x:=random.randf_range(11,57)
		var town:bool=d/road.length>.327 and d/road.length<.706
		if town or d/road.length>.75 or d<126:
			if random.randf()<.42:x=-x
		if absf(x-road.bypass(d))<6 or (d<126 and x<0):continue
		var p:Vector3=road.land(d,x)
		if p.y<-.9:continue
		if town and absf(x)>14 and absf(x)<45:continue
		var size:=random.randf_range(.68,1.49)
		var xf:=Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*size),p-Vector3.UP*.37)
		if d>160 and d<road.length*.34 and absf(x)>18:pines.append(xf)
		elif i%2==0:palms.append(xf)
	for i in 7:
		var d:float=[10,23,42,55,73,82,97][i]
		var p:Vector3=road.land(d,12.5)
		palms.append(Transform3D(Basis(Vector3.UP,i*.91),p-Vector3.UP*.27))
	for i in 2500:
		var d:float=random.randf()*road.length
		var x:float=random.randf_range(8.7,14)*(1 if i%3 else -1)
		var p:Vector3=road.land(d,x)
		if absf(x-road.bypass(d))<5:continue
		tufts.append(Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*random.randf_range(.4,1.2)),p))
	instances(road,palms,palm,255)
	instances(road,pines,pine,310)
	instances(road,tufts,grass,86)
	# Layered mountain ridge beyond the playable road.
	for layer in 2:
		for i in 230:
			for j in 22:
				var a:=ridge(road,i,j,layer)
				var b:=ridge(road,i+1,j,layer)
				var c:=ridge(road,i+1,j+1,layer)
				var d:=ridge(road,i,j+1,layer)
				g.quad("rock",a,b,c,d)
	g.terrain(road,"Western Ghats")
	var shades:=["cb6344","f4cf8b","58acb1","f1ad60","c28262","d7d3b7","559595"]
	for block in 7:
		for j in 10:
			var d:float=road.length*(.328+(block*10+j)*.00536)
			for side in [-1,1]:
				var x:float=side*random.randf_range(15.5,19.5)
				if absf(road.bypass(d)-x)<13:continue
				var b:Basis=road.orient(d)
				var p:Vector3=road.pos(d,x)
				var count:=random.randi_range(1,4)
				var width:=random.randf_range(8.0,11.6)
				var col:=Color(shades[random.randi()%shades.size()])
				g.box("building",p+Vector3.UP*(count*1.64-1),Vector3(10,count*3.32+2,width),col,b)
				g.box("stone",p+Vector3.UP*count*3.33,Vector3(10.63,.32,width+.6),Color.WHITE,b)
				g.box("glass",p-side*b.x*5.1+Vector3.UP*1.41,Vector3(.27,2.82,width*.87),Color.WHITE,b)
				for floor_id in range(1,count):
					for n in [-1,0,1]:
						var centre:Vector3=p-side*b.x*5.04+b.z*n*2.62+Vector3.UP*(floor_id*3.32+1.65)
						g.box("glass",centre,Vector3(.16,1.72,1.25),Color.WHITE,b)
						g.box("white",centre+Vector3.UP*.96,Vector3(1,.13,1.54),Color.WHITE,b)
					g.box("stone",p-side*b.x*5.24+Vector3.UP*floor_id*3.32,Vector3(1.33,.16,width),Color.WHITE,b)
				for n in 10:
					g.box("rust" if n%2 else "white",p-side*b.x*5.86+b.z*(n-4.5)*width/10+Vector3.UP*2.97,Vector3(2.1,.17,width/10),Color.WHITE,b*Basis(Vector3.BACK,.254*side))
				for pane in 6:
					var at:Vector3=p-side*b.x*5.26+b.z*(pane-2.5)*width*.162
					g.box("wood",at+Vector3.UP*1.4,Vector3(.1,2.8,.086),Color.WHITE,b)
					if pane%3!=0:
						g.box("stone",at-side*b.x*.22+Vector3.UP*.51,Vector3(.6,1.02,1.48),Color.WHITE,b)
						for bin in 3:
							g.box("building",at-side*b.x*.26+b.z*(bin-1)*.46+Vector3.UP*1.17,Vector3(.53,.27,.43),Color(shades[(j+bin)%7]),b)
				if j%3==0:g.rod("tar",p+Vector3.UP*count*3.31,p+Vector3.UP*(count*3.31+2.2),1.22)
		var built:MeshInstance3D=g.finish(road,"Bazaar")
		built.visibility_range_end=240
	# Landmark at the end of the jetty.
	var base:=Vector3(-44,0,-179)
	g.rod("stone",base-Vector3.UP*9,base+Vector3.UP*1.4,26,15,Color("856448"),12)
	for i in 7:
		g.rod("rust" if i%2 else "white",base+Vector3.UP*(1+i*4),base+Vector3.UP*(5+i*4),5.4-i*.37,5.04-i*.37,Color.WHITE,22)
	g.rod("tar",base+Vector3.UP*29,base+Vector3.UP*30,4.5)
	g.rod("bulb",base+Vector3.UP*30,base+Vector3.UP*32.3,2.25)
	g.rod("rust",base+Vector3.UP*32.3,base+Vector3.UP*35.2,3.42,.12)
	for i in 18:
		var p:Vector3=road.pos(road.length*.892,-10-3*i)
		g.box("wood",p,Vector3(5,.3,3.04),Color.WHITE,road.orient(road.length*.892))
		g.rod("wood",p-Vector3.UP*4,p+Vector3.UP*.8,.22)
	for i in 5:
		var p:=Vector3(116+i*55,0,-284-i*21)
		g.rod("white",p,p+Vector3.UP*56,1.65,.8)
		for j in 3:
			var rot:=Basis(Vector3.BACK,j*TAU/3+i*.94)
			g.rod("white",p+Vector3.UP*56,p+Vector3.UP*56+rot.y*22,1.36,.16)
	g.finish(road,"Seafront")
	for i in 72:
		var d:float=road.length*i/72.0+13
		if absf(road.bypass(d))>0:continue
		var b:Basis=road.orient(d)
		var p:Vector3=road.pos(d,8.9,-.6)
		g.rod("metal",p,p+Vector3.UP*8.6,.115,.086)
		g.rod("metal",p+Vector3.UP*8.6,p+Vector3.UP*9.42-b.x*2.25,.092,.054)
		g.box("tar",p+Vector3.UP*9.42-b.x*2.38,Vector3(.97,.176,.43),Color.WHITE,b)
		g.box("bulb",p+Vector3.UP*9.31-b.x*2.38,Vector3(.82,.076,.32),Color.WHITE,b)
	g.finish(road,"Streetlights")

func ridge(road:Node3D,i:int,j:int,layer:int)->Vector3:
	var x:=i*8.0-820
	var z:float=-414-j*9-layer*194
	var h:float=(73+93*layer+28*sin(x*.018)+11*sin(x*.034)+51*road.terrain.get_noise_2d(x*.34,z*.34))*(j/21.0)-14
	return Vector3(x,h,z)

func instances(road:Node3D,transforms:Array[Transform3D],mesh:Mesh,reach:float)->void:
	var bins:Dictionary={}
	for xf in transforms:
		var cell:=Vector2i(floori(xf.origin.x/100.0),floori(xf.origin.z/100.0))
		if not bins.has(cell):bins[cell]=[]
		bins[cell].append(xf)
	for cell in bins:
		var obj:=MultiMeshInstance3D.new()
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.instance_count=bins[cell].size()
		for i in m.instance_count:m.set_instance_transform(i,bins[cell][i])
		obj.multimesh=m
		obj.visibility_range_end=reach
		road.add_child(obj)

func tree(road:Node3D,g:RefCounted,palm:bool)->Mesh:
	var h:=9.6 if palm else 14.0
	var crown:=Vector3(1,h,0)
	g.rod("wood",Vector3.ZERO,crown,.28,.133)
	if palm:
		for i in 16:
			var side:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
			var normal:=side.cross(Vector3.UP)
			var tilt:=random.randf_range(.1,1.0)
			var tip:=crown
			var width:=Vector3.ZERO
			for j in 7:
				var t:float=float(j+1)/7
				var b:Vector3=crown+side*t*3.81+Vector3.UP*(t*4.9*tilt-t*t*3.81)
				var w:Vector3=normal*sin(t*PI)*.51
				for sign_x in [-1,1]:
					g.quad("leaf",tip,b,b+w*sign_x-Vector3.UP*.16,tip+width*sign_x+side*.17-Vector3.UP*.14,Color("435124") if sign_x==1 else Color("213d17"))
				width=w
				tip=b
	else:
		for j in 7:
			var p:=Vector3.UP*(2+j*1.53)+Vector3.RIGHT*.5
			for k in 9:
				var a:=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/9+j*2.4)
				var b:=a.rotated(Vector3.UP,.77)
				var r:float=(3.65-j*.43)*random.randf_range(.72,1.12)
				var tint:=Color("143621").lightened(.018*j+random.randf_range(0,.037))
				g.quad("leaf",p+a*r,p+b*r*.74,p+Vector3.UP*3.81,p+a*r*.51+Vector3.UP*2.1,tint)
				g.quad("leaf",p+a*r,p+a*r*.5+Vector3.UP*2.1,p+Vector3.UP*2.89,p-a*.11,tint)
	var node:MeshInstance3D=g.finish(road,"Tree")
	node.visible=false
	return node.mesh

func tuft(road:Node3D,g:RefCounted)->Mesh:
	for i in 6:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		g.quad("leaf",a*.33,a*.24,a*.51+Vector3.UP*.89,a*.5+Vector3.UP*.88,Color("788238"))
	var node:MeshInstance3D=g.finish(road,"Grass")
	node.visible=false
	return node.mesh
