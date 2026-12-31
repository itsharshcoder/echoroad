extends RefCounted
const HOMES:=["house_himachal","house_punjab","house_bengal","bungalow_goa","haveli_jaipur","house_rajasthan","bungalow_kerala","house_tamil","haveli_red","house_himachal","house_punjab","house_bengal"]
const SHOPS:=["bakery","kirana_store","auto_garage","pharmacy","sweet_shop","restaurant","saree_shop"]

static func place(world:Node3D,c:Vector2i,id:String,at:Vector3,face:Basis)->Vector2:
	var node:Node3D=world.chunks[c]
	world.Neighborhood.place(node,id,at,face.get_euler().y,150.)
	var part:=node.get_child(-1) as MeshInstance3D
	part.add_to_group("regional")
	for row:Array in BOXES[id]:
		world.block(c,world.flat(at+face*Vector3(row[0],0.,row[1])),Vector2(row[2],row[3]))
	var size:=part.mesh.get_aabb().size
	return Vector2(size.x,size.z)*.5

static func frontage(world:Node3D,c:Vector2i,p:Vector3,id:String,style:int)->void:
	var g:RefCounted=world.g
	var node:Node3D=world.chunks[c]
	var is_shop:=id in SHOPS
	var rear:=p+Vector3(0.,0.,-9.2)
	g.box("brick",rear+Vector3.UP*.69,Vector3(21.,1.38,.32),Color("988172"))
	g.box("kerb",rear+Vector3.UP*1.42,Vector3(21.15,.12,.41),Color("b2a89a"))
	world.block(c,world.flat(rear),Vector2(10.5,.16))
	for side:float in [-1.,1.]:
		var bed:=p+Vector3(side*10.2,0.,-.55)
		g.box("kerb",bed+Vector3.UP*.14,Vector3(1.5,.28,16.65),Color("968575"))
		g.box("brown_mud_leaves_01",bed+Vector3.UP*.28,Vector3(1.25,.05,16.46))
		world.block(c,world.flat(bed),Vector2(.75,8.33))
		var species:="tree_tree_small_02" if side<0. else "tree_island_tree_01"
		for j in 2:
			var root:=bed+Vector3(0,.22,-6.3+8.35*j+side*.93)
			world.Neighborhood.place(node,species,root,side*style+.81*j,91.,1.36+.18*posmod(c.x+j,3))
		world.detail.beds(bed+Vector3(0,.26,-2.1),style+int(side),6.,Basis(Vector3.UP,PI*.5))
		for j in 3:world.verge.add("shrub",bed+Vector3(0.,.24,4.1+j*1.53),j+side,.84+.14*j)
		var seat:=p+Vector3(7.7*side,.096,7.9)
		if side<0. or id!="auto_garage":
			world.verge.add("bench" if not is_shop or side<0. else "bistro",seat,-side*.45,.92)
		world.verge.add("potted",seat-Vector3.RIGHT*side*1.68,.32*style,1.13)
	if is_shop:
		world.life.register(c,p+Vector3(0.,3.4,5.3))
		for j in 4:
			var line:=p+Vector3((j-1.5)*3.14,.022,13.65)
			g.box("stripe",line,Vector3(.072,.014,5.56),Color("b8b0a0"))
		world.verge.add("bin",p+Vector3(8.74,.1,9.52),.2,.84)
	else:
		for sign_x:float in [-1.,1.]:
			var wall:=p+Vector3(sign_x*6.45,.36,10.1)
			g.box("brick",wall,Vector3(7.1,.72,.26),Color("867267"))
			g.box("kerb",wall+Vector3.UP*.39,Vector3(7.18,.096,.34),Color("b9b19f"))
			world.block(c,world.flat(wall),Vector2(3.55,.13))
			world.detail.beds(wall+Vector3(0,-.34,.56),style,6.5,Basis.IDENTITY)
	world.verge.flush(node)

# Ground-level profiles from the supplied compound colliders.
const BOXES:={
  "auto_garage":[[0.7,7.7,0.69,0.69],[4.2,6.3,4.19,0.69],[2.1,4.9,7.69,0.69],[0.7,3.5,7.69,0.69],[0.7,2.1,6.29,0.69],[0.0,-0.7,5.59,2.09],[0.0,-4.2,5.59,1.39]],
  "bakery":[[-3.5,4.9,0.69,0.69],[2.8,4.9,1.39,0.69],[0.0,3.5,5.59,0.69],[0.0,1.4,4.19,1.39],[0.0,-0.7,4.19,0.69],[0.0,-2.8,5.59,1.39]],
  "bungalow_goa":[[4.2,9.1,2.79,0.69],[-3.5,8.4,3.49,1.39],[4.2,7.7,2.79,0.69],[0.0,6.3,6.99,0.69],[0.0,4.9,6.99,0.69],[0.7,3.5,7.69,0.69],[0.7,2.1,7.69,0.69],[0.7,0.7,7.69,0.69],[0.7,-0.7,7.69,0.69],[0.0,-2.1,6.99,0.69],[0.7,-3.5,7.69,0.69],[0.7,-4.9,7.69,0.69],[0.7,-6.3,7.69,0.69]],
  "bungalow_kerala":[[0.0,9.1,6.99,0.69],[-2.1,7.7,4.89,0.69],[0.0,6.3,6.99,0.69],[0.0,4.2,6.99,1.39],[0.0,2.1,6.99,0.69],[0.0,0.7,6.99,0.69],[0.0,-0.7,6.99,0.69],[0.0,-2.1,6.99,0.69],[0.0,-3.5,6.99,0.69],[0.0,-4.9,6.99,0.69],[0.0,-6.3,6.99,0.69]],
  "haveli_jaipur":[[-4.2,6.3,1.39,0.69],[0.0,4.9,6.99,0.69],[0.0,2.8,6.99,1.39],[0.0,0.7,8.39,0.69],[0.0,-0.7,8.39,0.69],[0.0,-2.1,8.39,0.69],[0.0,-3.5,6.99,0.69],[0.0,-4.9,6.99,0.69],[0.0,-6.3,6.99,0.69]],
  "haveli_red":[[0.0,6.3,8.39,0.69],[0.0,4.9,8.39,0.69],[0.0,3.5,8.39,0.69],[0.0,2.1,8.39,0.69],[-0.7,0.7,9.09,0.69],[0.0,-0.7,8.39,0.69],[0.0,-2.8,8.39,1.39],[0.0,-4.9,8.39,0.69],[0.0,-6.3,8.39,0.69]],
  "house_bengal":[[0.7,7.7,6.29,2.09],[0.0,4.9,6.99,0.69],[0.0,3.5,6.99,0.69],[0.0,2.1,6.99,0.69],[0.0,0.7,6.99,0.69],[0.0,-2.1,6.99,2.09],[0.0,-4.9,6.99,0.69]],
  "house_himachal":[[-4.9,6.3,3.49,0.69],[3.5,6.3,2.09,0.69],[-0.7,4.9,6.29,0.69],[-1.4,3.5,6.99,0.69],[0.0,2.1,5.59,0.69],[0.0,0.7,5.59,0.69],[0.0,-2.1,5.59,2.09],[0.0,-4.9,5.59,0.69]],
  "house_punjab":[[4.2,7.0,1.39,1.39],[-4.9,6.3,3.49,0.69],[-1.4,4.9,6.99,0.69],[0.0,1.4,5.59,2.79],[0.0,-2.8,5.59,1.39],[0.0,-5.6,5.59,1.39]],
  "house_rajasthan":[[-3.5,7.7,0.69,0.69],[-4.2,6.3,1.39,0.69],[4.2,6.3,1.39,0.69],[-1.4,4.9,5.59,0.69],[-0.7,2.8,6.29,1.39],[0.0,0.0,5.59,1.39],[0.7,-2.1,4.89,0.69],[0.0,-3.5,4.19,0.69],[0.0,-4.9,4.19,0.69]],
  "house_tamil":[[0.7,6.3,6.29,0.69],[1.4,4.9,6.99,0.69],[0.7,3.5,6.29,0.69],[0.0,2.1,5.59,0.69],[0.0,0.7,5.59,0.69],[0.0,-0.7,5.59,0.69],[0.0,-2.1,5.59,0.69],[0.0,-3.5,5.59,0.69],[0.0,-4.9,5.59,0.69],[0.0,-6.3,5.59,0.69]],
  "kirana_store":[[5.6,7.7,1.39,0.69],[4.9,6.3,2.09,0.69],[-1.4,4.9,6.99,0.69],[-0.7,3.5,6.29,0.69],[0.0,0.7,5.59,2.09],[0.0,-2.8,5.59,1.39],[0.0,-4.9,5.59,0.69]],
  "pharmacy":[[0.0,3.5,5.59,0.69],[0.0,1.4,4.19,1.39],[0.0,-2.1,4.19,2.09]],
  "restaurant":[[1.4,6.3,6.99,0.69],[2.1,4.9,7.69,0.69],[0.7,3.5,7.69,0.69],[1.4,2.1,6.99,0.69],[0.0,0.7,5.59,0.69],[0.0,-0.7,5.59,0.69],[0.0,-2.1,6.99,0.69],[0.0,-3.5,6.99,0.69],[0.0,-4.9,5.59,0.69]],
  "saree_shop":[[4.9,6.3,2.09,0.69],[0.7,4.9,6.29,0.69],[0.0,1.4,5.59,2.79],[0.0,-2.8,5.59,1.39],[0.0,-4.9,5.59,0.69]],
  "sweet_shop":[[5.6,7.7,1.39,0.69],[4.9,6.3,2.09,0.69],[0.7,4.9,4.89,0.69],[0.0,1.4,5.59,2.79],[0.0,-2.8,5.59,1.39],[0.0,-4.9,5.59,0.69]],
}
