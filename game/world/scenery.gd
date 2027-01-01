extends RefCounted
# Procedural coastal city: instanced vegetation (palm, fractal broadleaf,
# bushes, grass, flowers), organic bazaar buildings, market stalls, bunting,
# street lamps, beach props, rocks and landmarks (lighthouse, Ferris wheel,
# clock tower, wind turbines, pier).
var road:Node3D
var g:RefCounted
var details:=preload("res://world/facades.gd").new()
var random:=RandomNumberGenerator.new()
var model_props:Dictionary={}
var stall_count:=0
# Real scanned CC0 models (Poly Haven) instanced with one MultiMesh per part.
const MODEL_FILES:={"lamp":"street_lamp_02_2k.gltf","bench":"painted_wooden_bench_2k.gltf","diya":"brass_diya_lantern_2k.gltf","pot":"brass_pot_02_2k.gltf","ceramic":"ceramic_pot_2k.gltf","planter":"planter_pot_clay_2k.gltf","crate":"wooden_crate_02_2k.gltf","bucket":"wooden_bucket_01_2k.gltf","basket":"wicker_basket_02_2k.gltf","table":"wooden_picnic_table_2k.gltf","rock":"rock_09_2k.gltf","buoy":"ocean_buoy_2k.gltf","potted":"potted_plant_04_2k.gltf",
	"hydrant":"fire_hydrant_2k.gltf","old_hydrant":"fire_hydrant_2k.gltf","rescue":"lifebuoy_2k.gltf",
	"bin":"metal_trash_can_2k.gltf","service":"utility_box_01_2k.gltf","trough":"planter_box_02_2k.gltf","bistro":"outdoor_table_chair_set_01_2k.gltf",
	"shrub":"shrub_02_2k.gltf","myrtle":"shrub_02_2k.gltf"}
# These packs contain several independent specimens sharing the same textures.
const SPECIMENS:={"hydrant":"fire_hydrant","old_hydrant":"fire_hydrant_aged","shrub":"shrub_02_a","myrtle":"shrub_02_b"}
const MODEL_REACH:={"lamp":130.0,"bench":80.0,"diya":58.0,"pot":46.0,"ceramic":50.0,"planter":46.0,"crate":58.0,"bucket":48.0,"basket":50.0,"table":100.0,"rock":128.0,"buoy":200.0,"potted":46.0,
	"hydrant":38.,"old_hydrant":38.,"shrub":40.,"myrtle":40.,"bistro":58.,"trough":56.,"rescue":65.,"service":47.}

const SHOPS:=["CHAI CORNER","SARI BAZAAR","SPICE MARKET","TAILOR","FRUIT STALL","TEA HOUSE","MOBILES","SWEETS","FLOWERS","BOOKS","MASALA","CAFE","BANGLE HOUSE","POTTERS","KIRANA","JUICE BAR"]
const PAINT:=[Color(1.42,.64,.42),Color(1.45,1.12,.48),Color(.48,1.02,1.05),Color(.62,1.18,.72),Color(1.4,1.3,1.12),Color(1.38,.72,.82),Color(.72,.78,1.32),Color(1.45,.88,.36),Color(.94,.68,1.12),Color(1.3,1.24,1.05)]
const CLOTH:=[Color(.92,.2,.18),Color(1.0,.72,.16),Color(.16,.62,.72),Color(.94,.92,.84),Color(.86,.3,.52),Color(.3,.7,.36),Color(.96,.52,.2)]

func populate(road_node:Node3D,builder:RefCounted)->void:
	random.seed=6248
	road=road_node
	g=builder
	details.mesh.mats=g.mats
	materials()
	foliage_meshes()
	bazaar()
	street_furniture()
	beach_and_rocks()
	props_bank()
	valley_basin()
	valley_props()
	landmarks()
	promenade()
	promenade_props()
	preload("res://world/forecourt.gd").new().build(self)
	preload("res://world/boulevard.gd").new().build(road,g)
	marina()
	mountains()
	east_ranges()
	flush_models()

func materials()->void:
	road.foliage_mat("palm_leaf",Color(0.34,0.56,0.19),2.0,{"canopy":canopy("frond"),"translucency":0.62,"sway":0.5,"wind_time":0.95,"flutter":0.22,"roughness":0.52,"alpha_cut":0.4})
	road.foliage_mat("cedar",Color(.29,.44,.29),4.,{"canopy":canopy("cedar"),"sway":.19,"alpha_cut":.28})
	var sprig:=canopy("sprig")
	road.foliage_mat("leaf_a",Color(0.25,0.48,0.16),1.0,{"canopy":sprig,"translucency":0.76,"sway":0.12,"wind_time":1.1,"flutter":0.16,"alpha_cut":0.31})
	road.foliage_mat("leaf_b",Color(0.4,0.6,0.2),1.0,{"canopy":sprig,"translucency":0.82,"sway":0.12,"wind_time":1.05,"flutter":0.18,"alpha_cut":0.31})
	road.foliage_mat("grass_blade",Color(0.47,0.63,0.22),3.0,{"translucency":0.65,"sway":0.2,"wind_time":1.3,"flutter":0.3,"roughness":0.75,"alpha_cut":0.4})
	road.foliage_mat("flower",Color(1.0,0.94,0.88),0.0,{"translucency":0.5,"sway":0.12,"wind_time":1.2,"flutter":0.08,"alpha_cut":0.38})
	g.pbr("boulder","coast_land_rocks_01",Color(.84,.8,.74),{"tile":.32,"normal_strength":1.0,"weathering":.08,"dirt_base":0.0})
	g.mat("f_orange","ff8a1e",.6)
	g.mat("f_red","e2322a",.55)
	g.mat("f_green","6cbf3a",.6)
	g.mat("f_yellow","ffd23e",.6)
	g.mat("f_purple","8a4bc2",.6)

func bp(d:float,b:Basis,lat:float,h:float,along:float=0.0)->Vector3:
	return road.pos(d,lat)+Vector3.UP*h+b.z*along

# ---------------------------------------------------------------- vegetation

func canopy(key:String)->Texture2D:
	var tex:=load("res://assets/"+key+".svg") as Texture2D
	var img:=tex.get_image()
	if not img or img.is_empty():return tex
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func foliage_meshes()->void:
	var palm_mesh:=make_palm()
	var tree_mesh:=make_tree(3)
	var bush_mesh:=make_bush()
	var grass_mesh:=make_grass()
	var flower_mesh:=make_flower()
	var palms:Array[Transform3D]=[]
	var trees:Array[Transform3D]=[]
	var bushy:Array[Transform3D]=[]
	var tufts:Array[Transform3D]=[]
	var blooms:Array[Transform3D]=[]
	var n:float=road.length
	for i in 520:
		var d:=random.randf()*n
		var town:bool=road.is_town(d)
		var side:=1.0 if random.randf()<.55 else -1.0
		var x:float=side*random.randf_range(11.5,42.0) if town else side*random.randf_range(10.5,58.0)
		var va:float=road.valley(d)
		if va>.3 and x<0.0:
			# Valley: keep the river, its banks and the cliffs clear of palms and trees.
			if x>-40.0 or va>.6:continue
		var f:float=road.frac(d)
		if f<.33 or f>.70:
			# Coast: palms lean over the beach and along the cliff side.
			if side<0 and random.randf()<.45:continue
		if town:x=side*random.randf_range(11.85,12.9)
		if absf(x-road.bypass(d))<6.5 or (d<131. and x>-20. and x<29.):continue
		if x>0. and absf(d-road.EXIT_D)<8.:continue
		var p:Vector3=road.land(d,x)
		if p.y<-.85:continue
		var size:=random.randf_range(.72,1.5)
		var rot:=Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*size)
		var xf:=Transform3D(rot,p-Vector3.UP*.3)
		var kind:=random.randf()
		if town:
			if kind<.35:bushy.append(Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*random.randf_range(.45,.75)),p))
			elif kind<.7:blooms.append(Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*random.randf_range(.6,1.3)),p))
		elif va>.1:
			if x>24. and kind<.56:trees.append(xf)
			else:bushy.append(xf)
		elif p.y<2.4 or (f<.12 or f>.92):
			if kind<.62:palms.append(xf)
			elif kind<.8:bushy.append(xf)
			else:trees.append(xf)
		else:
			if kind<.45:trees.append(xf)
			elif kind<.7:bushy.append(xf)
			else:palms.append(xf)
	# Hero palms lining the beach promenade near the start.
	for i in 12:
		var d:float=7.0+i*12.8+sin(i*1.67)*3.3
		if road.valley(d)>.02:continue
		for s in [-1.0,1.0]:
			if absf(road.bypass(d))>1.0:continue
			var x:float=(9.0 if s>0 else 13.5)*s
			if x<-20.0:continue
			var p:Vector3=road.land(d,x)
			if s<0. and absf(d-62.)<8.:continue
			if s<0. and absf(d-44.)<4.:p=road.land(49.2,x)
			if s>0:p=road.land(d,11.78+.32*sin(i))
			var size:=1.08+.31*sin(i*2.5+s)
			var radial:=.94+.14*cos(i*1.67+s)
			var pose:=Basis(Vector3.UP,i*2.41+s).scaled(Vector3(radial,size,radial))
			palms.append(Transform3D(pose,p-Vector3.UP*.25))
	# Grass and flowers crowd the verges.
	for i in 2600:
		var d:=random.randf()*n
		var side:=1.0 if random.randf()<.5 else -1.0
		var x:float=side*random.randf_range(8.6,26.0)
		if road.is_town(d) and absf(x)<12.2:continue
		if absf(x-road.bypass(d))<4.6:continue
		if road.valley(d)>.3 and x<0.0:continue
		if x>0. and absf(d-road.EXIT_D)<8.:continue
		var p:Vector3=road.land(d,x)
		if p.y<-0.55:continue
		var sc:=random.randf_range(.45,1.25)
		var xf:=Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*sc),p-Vector3.UP*.063)
		var flower:=i%6==0 and random.randf()<.55
		if d<135. and (x<0. or x<11.):continue
		if flower:blooms.append(xf)
		else:tufts.append(xf)
	for i in 530:
		var d:float=road.length*random.randf_range(.069,.382)
		var x:float=-random.randf_range(9.1,12.4) if i%2==0 else random.randf_range(13.,40.)
		if absf(x-road.bypass(d))<6.:continue
		if x>0. and absf(d-road.EXIT_D)<8.:continue
		var p:Vector3=road.land(d,x)
		var sc:=random.randf_range(.28,.86)
		var xf:=Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3(sc*1.7,sc*.82,sc*1.5)),p-Vector3.UP*.17)
		bushy.append(xf)
	# Wild grass and flowers along the valley riverbanks and the slope beside the road.
	for i in 520:
		var d:float=road.length*random.randf_range(.062,.395)
		var x:float=random.randf_range(-13.2,-9.0) if random.randf()<.55 else random.randf_range(8.9,13.0)
		if absf(x-road.bypass(d))<4.8:continue
		if x>0. and absf(d-road.EXIT_D)<8.:continue
		var p:Vector3=road.land(d,x)
		var sc:=random.randf_range(.5,1.35)
		var xf:=Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*sc),p)
		if i%5==0:blooms.append(xf)
		else:tufts.append(xf)
	var verge:=RandomNumberGenerator.new()
	verge.seed=7204
	for i in 118:
		var d:=verge.randf_range(3.,148.)
		var x:=verge.randf_range(11.2,14.3) if i%3 else -verge.randf_range(12.8,14.5)
		var p:Vector3=road.land(d,x)
		var size:=verge.randf_range(.41,1.07)
		var axes:=Basis(Vector3.UP,verge.randf()*TAU).scaled(Vector3(size*1.15,size*1.18,size))
		# Keep a clear footprint around the picnic benches and shop counters.
		if x<0. and absf(d-62.)<10.5:continue
		if x<0. and (absf(d-road.length*.012)<3.25 or absf(d-road.length*.026)<3.25):continue
		if x<0. and (absf(d-25.)<3. or absf(d-44.)<3. or absf(d-94.)<3. or absf(d-113.)<3.):continue
		bushy.append(Transform3D(axes,p-Vector3.UP*.16))
	# Small wind-swept clumps on open shoulders, away from the driving line.
	var fringe:=RandomNumberGenerator.new()
	fringe.seed=7883
	for j in 185:
		var along:=fringe.randf_range(136.,n-15.)
		if road.is_town(along):continue
		var gap:=fringe.randf_range(13.,31.)*(1. if j%2 else -1.)
		if absf(along-road.EXIT_D)<12.:continue
		if absf(gap-road.bypass(along))<7. or (gap<0. and road.valley(along)>.1):continue
		for k in 4:
			var root:Vector3=road.land(along+fringe.randf_range(-2.,2.),gap+fringe.randf_range(-1.,1.))
			if root.y<.08:continue
			var pose:=Transform3D(Basis(Vector3.UP,j+k).scaled(Vector3.ONE*fringe.randf_range(.5,1.08)),root-Vector3.UP*.06)
			if k==0:bushy.append(pose)
			elif j%4==0:tufts.append(pose)
	instances(palms,palm_mesh,160.0)
	instances(trees,tree_mesh,190.0,true)
	instances(bushy,bush_mesh,90.0)
	instances(tufts,grass_mesh,62.0)
	instances(blooms,flower_mesh,58.0)
	cedar_groves()

func cedar_groves()->void:
	# Crossed branch silhouettes keep distant stands inexpensive.
	var forest:=RandomNumberGenerator.new()
	forest.seed=2501
	var stands:Array[Transform3D]=[]
	for i in 3:
		var right:=Vector3.RIGHT.rotated(Vector3.UP,PI*i/3.)*(2.85+i*.33)
		var top:=Vector3.UP*(10.-i*.38)
		g.quad("cedar",-right,right,top+right,top-right)
	var tree:MeshInstance3D=g.finish(road,"Himalayan cedar")
	tree.visible=false
	for i in 156:
		var along:float=road.length*forest.randf_range(.061,.39)
		var offset:=forest.randf_range(-88.,-46.) if i%3 else forest.randf_range(18.,70.)
		for j in forest.randi_range(6,21):
			var d:=along+forest.randfn(0,12)
			var x:=offset+forest.randfn(0,6)
			if (x<13. and x>-41.) or absf(x-road.bypass(d))<8.:continue
			if x>0. and absf(d-road.EXIT_D)<8.:continue
			var p:Vector3=road.land(d,x)
			var size:=forest.randf_range(.49,1.19)
			var scale_x:=size*forest.randf_range(.81,1.37)
			var axes:=Basis(Vector3.UP,forest.randf()*TAU).scaled(Vector3(scale_x,size,scale_x))
			stands.append(Transform3D(axes,p-Vector3.UP*(size+.49)))
	instances(stands,tree.mesh,329.)

func instances(transforms:Array[Transform3D],mesh:Mesh,reach:float,mixed:bool=false)->void:
	var bins:Dictionary={}
	for xf in transforms:
		var span:=160. if reach>300. else 80.
		var cell:=Vector2i(floori(xf.origin.x/span),floori(xf.origin.z/span))
		if not bins.has(cell):bins[cell]=[]
		bins[cell].append(xf)
	for cell in bins:
		var list:Array=bins[cell]
		var obj:=MultiMeshInstance3D.new()
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=mesh
		if mixed and posmod(cell.x+cell.y,3)!=0:
			m.mesh=preload("res://world/neighborhood.gd").mesh("tree_oak" if posmod(cell.x,2)==0 else "tree_pine")
		m.instance_count=list.size()
		for i in m.instance_count:
			m.set_instance_transform(i,list[i])
			if reach in [160.,190.]:
				road.solid(list[i].origin,Vector2.ONE*.19,Basis.IDENTITY,i>=ceili(m.instance_count*.54))
			var v:=0.82+0.3*random.randf()
			m.set_instance_color(i,Color(v*random.randf_range(.9,1.08),v,v*(0.85+0.25*random.randf()),1.0))
		obj.multimesh=m
		obj.visibility_range_end=reach
		road.foliage[obj]=reach
		obj.visibility_range_end_margin=18.0
		obj.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		road.add_child(obj)
		if mixed:preload("res://world/neighborhood.gd").lod(obj)

func make_palm()->Mesh:
	var lean:=Vector3(1.12,0,.29)
	var pts:Array[Vector3]=[]
	var seg:=9
	for i in seg+1:
		var t:=float(i)/seg
		pts.append(Vector3(lean.x*t*t*1.15,9.4*t,lean.z*t*t*1.15))
	for i in seg:
		var r0:=lerpf(.238,.113,float(i)/seg)
		var r1:=lerpf(.238,.113,float(i+1)/seg)
		g.rod("bark",pts[i],pts[i+1],r0,r1,Color(.9,.84,.74),7)
	var top:Vector3=pts[seg]
	g.ball("bark",top-Vector3.UP*.12,.3,Color(.66,.58,.46),7,4)
	for i in 25:
		var ang:=i*2.39996+random.randf_range(-.12,.12)
		var side:=Vector3(cos(ang),0,sin(ang))
		var normal:=side.cross(Vector3.UP)
		var droop:=.87+.38*cos(i*1.76)
		var length:=random.randf_range(3.38,4.86)
		var tilt:=random.randf_range(.54,1.46)+(.73 if i%5==0 else 0.)
		if i%5==0:
			length*=.55
			droop*=.37
		var prev_l:=top+side*.1
		var prev_r:=top+side*.1+normal*.03
		var steps:=5
		for j in steps:
			var t0:=float(j)/steps
			var t1:=float(j+1)/steps
			var c0:=top+side*(t0*length)+Vector3.UP*(sin(t0*PI*.65)*tilt*1.84-t0*t0*droop*2.84)
			var c1:=top+side*(t1*length)+Vector3.UP*(sin(t1*PI*.65)*tilt*1.84-t1*t1*droop*2.84)
			var w0:float=0.074+0.66*pow(maxf(0.,sin(t0*PI)),.62)
			var w1:float=0.074+0.66*pow(maxf(0.,sin(t1*PI)),.62)
			var l0:=c0-normal.rotated(side,.56*sin(ang+3.*t0))*w0
			var r0:=c0+normal.rotated(side,.56*sin(ang+3.*t0))*w0
			var l1:=c1-normal.rotated(side,.56*sin(ang+3.*t1))*w1
			var r1:=c1+normal.rotated(side,.56*sin(ang+3.*t1))*w1
			if j==0:
				l0=prev_l-normal*.05
				r0=prev_r+normal*.05
			var shade:float=.75+.18*random.randf()
			g.quad_uv("palm_leaf",l0,r0,r1,l1,Vector2(0,t0),Vector2(1,t0),Vector2(1,t1),Vector2(0,t1),Color(shade*(.97+.16*droop),shade,shade*.82))
	for i in 4:
		var a:=i*1.55
		g.ball("bark",top+Vector3(cos(a)*.28,-.42,sin(a)*.28),.2,Color(.5,.42,.28),6,4)
	var node:MeshInstance3D=g.finish(road,"Palm")
	node.visible=false
	return node.mesh

func make_tree(depth:int)->Mesh:
	branch(Vector3.ZERO,Vector3(.06,1,.02).normalized(),2.7,.3,depth)
	var node:MeshInstance3D=g.finish(road,"Broadleaf")
	node.visible=false
	return node.mesh

func branch(start:Vector3,dir:Vector3,length:float,radius:float,depth:int)->void:
	var end:=start+dir*length
	g.rod("bark",start,end,radius,radius*.66,Color(.82,.78,.7),6 if depth>1 else 5)
	if depth<=0 or radius<.035:
		leaf_cluster(end,radius*9.0+1.0)
		return
	var kids:=2+(1 if random.randf()<.4 else 0)
	for i in kids:
		var axis:=Vector3(random.randf_range(-1,1),random.randf_range(-.15,.35),random.randf_range(-1,1)).normalized()
		var nd:=dir.rotated(axis,random.randf_range(.38,.82))
		nd.y=maxf(nd.y,.28)
		branch(end,nd.normalized(),length*random.randf_range(.62,.8),radius*.66,depth-1)
	if depth>=2:
		leaf_cluster(end,1.25)
	leaf_cluster(end+dir*length*.2,radius*6.0+1.1)

func leaf_cluster(c:Vector3,size:float)->void:
	var cards:=5
	for i in cards:
		var ang:=random.randf()*TAU
		var el:=random.randf_range(-.5,1.0)
		var dir:=Vector3(cos(ang)*cos(el),sin(el),sin(ang)*cos(el)).normalized()
		var side:=dir.cross(Vector3.UP if absf(dir.y)<.9 else Vector3.RIGHT).normalized()
		var up:=side.cross(dir).normalized()
		var s:=size*random.randf_range(.42,.62)
		var off:=dir*random.randf_range(0.0,size*.35)
		var tint:=Color(random.randf_range(.82,1.12),random.randf_range(.9,1.14),random.randf_range(.72,1.0))
		var key:String="leaf_a" if i%2==0 else "leaf_b"
		g.quad(key,c+off-side*s-up*s,c+off+side*s-up*s,c+off+side*s+up*s,c+off-side*s+up*s,tint)

func make_bush()->Mesh:
	for i in 19:
		var a:=random.randf()*TAU
		var r:=random.randf_range(.15,1.0)
		var h:=random.randf_range(.25,1.15)
		var c:=Vector3(cos(a)*r,h*.73,sin(a)*r)
		var side:=Vector3(-sin(a),0,cos(a))*random.randf_range(.35,.6)
		var up:=Vector3(cos(a)*.29,random.randf_range(.44,.8),sin(a)*.29)
		var tint:=Color(random.randf_range(.8,1.05),random.randf_range(.9,1.1),random.randf_range(.75,1.0))
		g.quad("leaf_a" if i%3 else "leaf_b",c-side-up,c+side-up,c+side+up,c-side+up,tint)
	var node:MeshInstance3D=g.finish(road,"Bush")
	node.visible=false
	return node.mesh

func make_grass()->Mesh:
	for i in 7:
		var a:=random.randf()*TAU
		var base:=Vector3(cos(a)*.06,0,sin(a)*.06)
		var side:=Vector3(-sin(a),0,cos(a))*.05
		var tip:=Vector3(cos(a)*.22,random.randf_range(.5,.95),sin(a)*.22)
		g.quad_uv("grass_blade",base-side,base+side,tip+side*.4,tip-side*.4,Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1),Color(random.randf_range(.8,1.1),random.randf_range(.9,1.1),.8))
	var node:MeshInstance3D=g.finish(road,"Grass")
	node.visible=false
	return node.mesh

func make_flower()->Mesh:
	var col:Color=CLOTH[random.randi()%CLOTH.size()].lerp(Color.WHITE,.25)
	for i in 5:
		var a:=random.randf()*TAU
		var h:=random.randf_range(.25,.5)
		var top:=Vector3(cos(a)*.12,h,sin(a)*.12)
		g.rod("grass_blade",Vector3(cos(a)*.04,0,sin(a)*.04),top,.014,.01,col*Color(1,1,1),4)
		g.quad_uv("flower",top-Vector3(.11,0,0)-Vector3(0,.11,0),top+Vector3(.11,0,0)-Vector3(0,.11,0),top+Vector3(.11,0,.0)+Vector3(0,.11,0),top-Vector3(.11,0,0)+Vector3(0,.11,0),Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1),col)
	var node:MeshInstance3D=g.finish(road,"Flowers")
	node.visible=false
	return node.mesh

# ---------------------------------------------------------------- bazaar

func bazaar()->void:
	var n:float=road.length
	var d:float=n*.406
	var chunk_start:=d
	var detail_start:=d
	var slot:=0
	while d<n*.708:
		var width:=random.randf_range(9.6,12.6)
		var step:=width+random.randf_range(.5,1.6)
		for s in [-1.0,1.0]:
			if absf(road.bypass(d+step*.5))>1.5:continue
			if random.randf()<.09:
				# Narrow lane between blocks with a tree.
				continue
			building(s,d+step*.5,width,slot)
			slot+=1
		if absf(road.bypass(d+step*.5))<1.5 and slot%5==0:
			stall(d+step*.5,-1.0 if random.randf()<.5 else 1.0)
		if absf(road.bypass(d+step*.5))<1.5 and slot%7==0:
			stall(d+step*.5,-1.0 if random.randf()<.5 else 1.0)
		d+=step
		if d-detail_start>39. or d>=n*.708:
			details.flush(road)
			detail_start=d
		if d-chunk_start>95. or d>=n*.708:
			if not g.batches.is_empty():road.town_chunks.append(g.finish(road,"Bazaar blocks"))
			chunk_start=d

func building(side:float,d:float,width:float,slot:int)->void:
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	var face:float=side*(13.0+random.randf_range(0.0,1.4))
	var depth:=10.0
	var floors:=random.randi_range(1,4)
	var storey:=3.2
	var hgt:=floors*storey+1.25
	var tint:Color=PAINT[(slot*7+random.randi())%PAINT.size()]
	tint=tint.darkened(random.randf_range(0.0,.12)).lerp(Color("ffe5c4"),.23)
	random.randf_range(-.02,.02) # Keep the original seeded shop layout.
	var lat_c:=face+side*depth*.5
	road.solid(road.pos(d,lat_c),Vector2(depth,width)*.5,b)
	var base_y:=0.1
	# Plinth and plaster body.
	g.box("brick",bp(d,b,lat_c,base_y+.45),Vector3(depth+.16,.9,width+.1),Color(.92,.86,.8),b)
	g.box("plaster",bp(d,b,lat_c,base_y+.9+(hgt-.9)*.5),Vector3(depth,hgt-.9,width),tint,b)
	# Floor bands.
	for f in range(1,floors):
		g.box("kerb",bp(d,b,lat_c,base_y+f*storey+.04),Vector3(depth+.22,.2,width+.16),tint.lightened(.35),b)
	# Roof.
	var roof_style:=slot%3
	if roof_style==0:
		# Pitched tiled roof with ridge along the street.
		var eave_y:=base_y+hgt
		var ridge_y:=eave_y+depth*.3
		var front_lat:=face-side*.5
		var back_lat:=face+side*(depth+.5)
		var mid_lat:=face+side*depth*.5
		for z in [-width*.5-.3,width*.5+.3]:
			g.tri("plaster",bp(d,b,front_lat,eave_y,z),bp(d,b,mid_lat,ridge_y,z),bp(d,b,back_lat,eave_y,z),tint.darkened(.1))
		var z0:=-width*.5-.3
		var z1:=width*.5+.3
		g.quad("roof",bp(d,b,front_lat,eave_y,z0),bp(d,b,front_lat,eave_y,z1),bp(d,b,mid_lat,ridge_y,z1),bp(d,b,mid_lat,ridge_y,z0),Color(1,1,1))
		g.quad("roof",bp(d,b,back_lat,eave_y,z0),bp(d,b,back_lat,eave_y,z1),bp(d,b,mid_lat,ridge_y,z1),bp(d,b,mid_lat,ridge_y,z0),Color(.94,.94,.94))
		g.rod("kerb",bp(d,b,mid_lat,ridge_y+.02,z0),bp(d,b,mid_lat,ridge_y+.02,z1),.13,.13,tint.lightened(.3),5)
	else:
		# Flat roof with parapet, water tank and roof access.
		g.box("kerb",bp(d,b,lat_c,base_y+hgt+.32),Vector3(depth+.2,.66,width+.2),tint.darkened(.06),b)
		g.box("plaster",bp(d,b,lat_c,base_y+hgt+.6),Vector3(depth-.5,.12,width-.5),tint.darkened(.18),b)
		if roof_style==1:
			var tl:=bp(d,b,lat_c+side*1.6,base_y+hgt+1.35,width*.18)
			g.rod("black",tl-Vector3.UP*.55,tl+Vector3.UP*.55,.72,.72,Color.WHITE,10)
			g.rod("steel",tl+Vector3.UP*.56,tl+Vector3.UP*.64,.78,.78,Color.WHITE,10)
		else:
			g.box("iron",bp(d,b,lat_c-side*1.5,base_y+hgt+.05+1.05,width*.2),Vector3(3.2,2.1,3.6),tint.lightened(.2),b)
	# Front facade.
	var f_lat:=face-side*.06
	var shop_z:=random.randf_range(-width*.09,width*.09)
	var shop_id:=(slot*3)%SHOPS.size()
	var accent:Color=CLOTH[(slot*3+random.randi())%CLOTH.size()]
	var warm:=room_tint(slot,0,0)
	warm.a=.76
	var front:=bp(d,b,face,base_y,shop_z)
	var lights:Array[Color]=[]
	road.shop_fronts.append({"d":d,"p":front-b.x*side*1.72+Vector3.UP*2.17,"color":Color(warm,1.),"energy":3.1+float(slot%4)*.67})
	# Upper floor windows with frames, sills and shutters.
	for f in range(1,floors):
		var wy:=base_y+f*storey+1.85
		var cols:=3 if width>10.8 else 2
		for c in cols:
			var wz:=lerpf(-width*.3,width*.3,float(c)/maxf(1.0,float(cols-1)))
			g.box("wood",bp(d,b,f_lat,wy,wz),Vector3(.1,1.72,1.28),Color(.62,.5,.38),b)
			lights.append(room_tint(slot,f,c))
			g.box("window",bp(d,b,f_lat-side*.065,wy,wz),Vector3(.08,1.46,1.04),lights.back(),b)
			g.box("kerb",bp(d,b,f_lat-side*.1,wy-.9,wz),Vector3(.22,.14,1.5),tint.lightened(.5),b)
			if (slot+c+f)%2==0:
				for sg in [-1.0,1.0]:
					g.box("wood",bp(d,b,f_lat-side*.06,wy,wz+sg*.82),Vector3(.08,1.6,.42),tint.darkened(.25),b)
		# Balcony on the first floor of some buildings.
		if f==1 and floors>=2 and slot%3!=2:
			var bz0:float=-width*.36
			var bz1:float=width*.36
			var bx:float=face-side*1.0
			g.box("kerb",bp(d,b,bx,base_y+storey+.1,0),Vector3(2.1,.16,width*.76),tint.lightened(.4),b)
			for k in 7:
				var zz:=lerpf(bz0,bz1,float(k)/6.0)
				g.rod("steel",bp(d,b,bx-side*.92,base_y+storey+.18,zz),bp(d,b,bx-side*.92,base_y+storey+1.0,zz),.028,.028,Color.WHITE,5)
			g.rod("steel",bp(d,b,bx-side*.92,base_y+storey+1.02,bz0),bp(d,b,bx-side*.92,base_y+storey+1.02,bz1),.045,.045,Color.WHITE,5)
			if slot%4<2:
				# Cloth on the railing fixes at the top and moves with the flags.
				for j in 3:
					var p:=bp(d,b,bx-side*.99,base_y+storey+1.05,bz0+.48+j*1.22)
					var low:=p-Vector3.UP*(.67+.19*(j%2))
					g.quad("fabric",p,p+b.z,low+b.z,low,CLOTH[(slot+j*2)%7].lightened(.19))
	details.facade(bp(d,b,face,base_y),b,side,width,floors,slot,tint,lights)
	storefront(front,b,side,width,shop_id,accent,warm,slot)
	# Side wall windows and drain pipe.
	if floors>1:
		for sg in [-1.0,1.0]:
			for f in range(1,floors):
				g.box("window",bp(d,b,lat_c,base_y+f*storey+1.85,sg*(width*.5+.04)),Vector3(1.0,1.35,.08),room_tint(slot,f,3+int(sg)),b)
	g.rod("steel",bp(d,b,face-side*.14,base_y+.2,width*.47),bp(d,b,face-side*.14,base_y+hgt-.1,width*.47),.055,.055,Color(.7,.72,.74),5)
	# Wall lamp.
	g.rod("black",bp(d,b,face-side*.05,base_y+3.85,-width*.44),bp(d,b,face-side*.5,base_y+4.0,-width*.44),.04,.04,Color.WHITE,5)
	g.ball("bulb",bp(d,b,face-side*.56,base_y+3.93,-width*.44),.11,Color.WHITE,6,4)

func room_tint(slot:int,floor_id:int,col:int)->Color:
	var key:=float(slot*753+floor_id*117+col*43)
	var heat:=fposmod(sin(key+6.)*397.,1.)
	var power:=fposmod(cos(key)*327.,1.)
	var hue:=Color("ff984a").lerp(Color("ffe2ab"),heat)
	if (slot+floor_id)%5==1 or heat>.89:hue=Color("94bddf").lerp(Color("f5f5da"),heat)
	hue.a=smoothstep(.18,.92,power)*.98
	return hue

# Stitched canvas follows a bowed rib, with a rounded drop per stripe.
func awning(root:Vector3,tip:Vector3,span:Vector3,color:Color)->void:
	var last:=root
	for j in 3:
		var t:float=(j+1)/3.
		var end:=root.lerp(tip,t)+Vector3.UP*.102*sin(t*PI)
		g.quad("fabric",last,last+span,end+span,end,color)
		last=end
	for j in 4:
		var a:=tip+span*j*.25
		var z:=a+span*.25
		var drop_a:=Vector3.UP*(.098+.106*sin(j*PI*.25))
		var drop_b:=Vector3.UP*(.098+.106*sin((j+1)*PI*.25))
		g.quad("fabric",a,z,z-drop_b,a-drop_a,color)

func storefront(o:Vector3,b:Basis,side:float,width:float,id:int,accent:Color,light:Color,slot:int)->void:
	var out:Vector3=-b.x*side
	var up:=Vector3.UP
	var half:=width*(.35 if id%3 else .29)
	var bay:=b.z*half
	var textile:=id in [1,3,12]
	var cafe:=id in [0,5,7,11,15]
	var glazed:=id in [6,9,14]
	var deep:=1.23 if glazed else (2.46 if cafe else 1.84)
	var edge:=o+out*deep+up*(2.91 if glazed else 2.64)
	var board:Color=[Color("194b49"),Color("943a2d"),Color("284058"),Color("672437"),Color("396052")][slot%5]
	# Separate the glazing, joinery and goods so the street sees real depth.
	g.box("wood",o+out*.13+up*1.37,Vector3(.26,2.68,half*2.+.42),Color(.6,.53,.44),b)
	var sill:=o+out*.29+up*.19
	var bays:=4 if glazed else 3
	for i in bays:
		var a:=sill+bay*(2.*i/bays-1.)
		var end:=a+bay*2./bays
		var pane:=Color(light,.24 if i==0 else .72+.13*sin(slot+i))
		g.quad("window",a,end,end+up*2.36,a+up*2.36,pane)
		g.box("wood",a+up*1.18+out*.05,Vector3(.15,2.4,.12),Color(.91,.84,.76),b)
	if textile:
		for i in 7:
			var p:=o+out*.58+up*2.48+bay*(i*.24-.91)
			var dy:=up*(1.27+.47*sin(i+slot))
			g.quad("fabric",p,p+b.z*.55,p+b.z*.55-dy,p-dy,CLOTH[(slot+i)%7])
			g.quad("fabric",p-dy,p+b.z*.55-dy,p+b.z*.55-dy-up*.14,p-dy-up*.14,Color("efc983"))
	elif not glazed:
		var counter:=o+out*.85+up*.46-bay*.22
		g.box("brick" if cafe else "wood",counter,Vector3(.78,.89,half*1.5),Color(.88,.83,.74),b)
		g.box("wood",counter+up*.5,Vector3(.93,.11,half*1.6),Color.WHITE,b)
		for i in 5:
			var p:=counter+up*.55+bay*(i*.295-.6)
			if cafe or id==13:
				var h:=.32+.17*cos(slot+i)
				g.rod("metal" if cafe else "rust",p,p+up*h,.16,.126,Color.WHITE,6)
				g.rod("wood",p+up*h,p+up*(h+.065),.155,.086,Color.WHITE,6)
			else:
				g.box("wood",p+up*.12,Vector3(.64,.26,.68),Color.WHITE,b)
				var produce:="f_green" if i%3==0 else ("f_orange" if i%2 else "f_red")
				for k in 3:
					var center:=p+up*(.28+.068*(k%2))+b.z*(k-1)*.17
					g.ball(produce,center,.135,Color(.91,.79,.65),4,2)
	if cafe or textile:
		var stripes:=11 if cafe else 7
		for i in stripes:
			var a:=bay*(2.*i/stripes-1.)
			var end:=a+bay*2./stripes
			var hue:=Color("fff1d1") if cafe and i%2 else accent.lerp(board,.24)
			awning(o+up*3.16+a,edge+a,end-a,hue)
	else:
		g.box("iron" if glazed else "roof",edge-out*deep*.5,Vector3(deep,.17,2.*half+.42),Color.WHITE,b)
	for s in [-1.,1.]:
		var p:Vector3=edge+bay*s
		if not glazed:g.rod("wood",p,p-up*2.64,.066,.084,Color.WHITE,5)
		g.rod("bulb" if light.b<.8 else "bulb_cool",p-out*.33-bay*s*.34-up*.14,p-out*.33-bay*s*.34-up*.24,.054,.084,Color.WHITE,6)
	var sign_at:=edge+up*.37 if cafe else o+out*.64+up*3.68
	if not textile and not cafe:sign_at=o+out*(deep+.08)+up*3.036
	details.shop(o,half,deep,2.64,sign_at,board,glazed)
	g.box("sign",sign_at,Vector3(.23,.72,half*1.62),board,b)
	shop_label(sign_at+out*.14,b,side,SHOPS[id],Color("fff2ce"))
	if slot%3==1 and SHOPS[id].contains(" "):
		var blade:=o+bay+out*1.28+up*3.78
		g.box("sign",blade,Vector3(2.01,1.05,.16),board,b)
		shop_label(blade+b.z*.1,b.rotated(Vector3.UP,side*PI*.5),side,SHOPS[id].get_slice(" ",0),Color("ffdb89"))

func shop_label(at:Vector3,b:Basis,side:float,text:String,col:Color)->void:
	var label:=Label3D.new()
	label.text=text
	if text in ["BAY   FUEL","GELATO","SURF HIRE","LIME BAR","MARINA"]:label.set_meta("promenade",true)
	label.font_size=64
	label.pixel_size=.009 if text.length()>7 else .0072
	label.outline_size=3
	label.modulate=col
	label.outline_modulate=Color(.08,.05,.02)
	label.position=at
	label.basis=Basis.looking_at(b.x*signf(side),Vector3.UP)
	label.visibility_range_end=58.0
	label.no_depth_test=false
	road.add_child(label)
	road.small_props.append(label)

func stall(d:float,side:float)->void:
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	var lat:float=side*10.1
	road.solid(road.pos(d,lat),Vector2(.65,1.22),b)
	var y:float=.1
	var cloth:Color=CLOTH[random.randi()%CLOTH.size()]
	# Table and crates.
	g.box("wood",bp(d,b,lat,y+.52,0),Vector3(1.3,1.04,2.4),Color(.82,.72,.58),b)
	for i in 3:
		var z:float=-.8+i*.8
		g.box("wood",bp(d,b,lat,y+1.16,z),Vector3(.95,.24,.68),Color(.7+.08*i,.6+.06*i,.46),b)
		var fruit:String=["f_orange","f_red","f_green","f_yellow","f_purple"][(i+random.randi())%5]
		for k in 4:
			var fx:float=-.3+(k%2)*.6
			var fz:float=-.2+int(k/2)*.4
			g.ball(fruit,bp(d,b,lat+fx,y+1.4+random.randf_range(0,.06),z+fz),.15,Color.WHITE,6,4)
	# Posts and sloping canopy.
	for sx in [-1.0,1.0]:
		for sz in [-1.25,1.25]:
			g.rod("wood",bp(d,b,lat+sx*.68,y,sz),bp(d,b,lat+sx*.68,y+(2.6 if sx<0 else 2.15),sz),.045,.045,Color(.62,.52,.4),5)
	var top_z0:float=-1.4
	var top_z1:float=1.4
	var stripes:=5
	for i in stripes:
		var za:=lerpf(top_z0,top_z1,float(i)/stripes)
		var zb:=lerpf(top_z0,top_z1,float(i+1)/stripes)
		var col:Color=Color(.95,.93,.86) if i%2==0 else cloth
		g.quad_uv("fabric",bp(d,b,lat-1.0,y+2.62,za),bp(d,b,lat-1.0,y+2.62,zb),bp(d,b,lat+.95,y+2.12,zb),bp(d,b,lat+.95,y+2.12,za),Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1),col)
	g.ball("bulb",bp(d,b,lat-.1,y+2.3,0),.09,Color.WHITE,6,4)
	# Scanned market props: crates, earthen pots, baskets and brass diya lanterns.
	stall_count+=1
	if stall_count%2==1:model_add("crate",bp(d,b,lat+.98,y+.02,-1.15),random.randf()*TAU,.62)
	if stall_count%3==1:model_add("ceramic",bp(d,b,lat+.12,y+1.04,1.06),random.randf()*TAU,.6)
	if stall_count%3==2:model_add("pot",bp(d,b,lat-.12,y+1.04,-1.06),random.randf()*TAU,.36)
	if stall_count%3==0:
		model_add("planter",bp(d,b,lat-.92,y+.02,1.42),random.randf()*TAU,.32)
		model_add("pot",bp(d,b,lat+.3,y+1.06,.0),random.randf()*TAU,.3)
	if stall_count<=2:
		model_add("basket",bp(d,b,lat+.62,y+.02,-1.2),random.randf()*TAU,.44)
	if stall_count<=3:
		model_add("diya",bp(d,b,lat-1.0,y+2.02,0.0),stall_count*1.3,.36)

# ---------------------------------------------------------------- scanned props

func model_add(name:String,at:Vector3,yaw:float,h:float)->void:
	if not model_props.has(name):model_props[name]=[]
	var b:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*h)
	(model_props[name] as Array).append(Transform3D(b,at))

func collect_parts(node:Node,xf:Transform3D,out:Array)->void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
		out.append([(node as MeshInstance3D).mesh,xf])
	for c in node.get_children():
		var lxf:=xf
		if c is Node3D:lxf=xf*(c as Node3D).transform
		collect_parts(c,lxf,out)

func flush_models(library:Dictionary={})->void:
	for name in model_props:
		var file:String=MODEL_FILES[name]
		var path:String="res://assets/models/"+file.trim_suffix("_2k.gltf")+"/"+file
		if not ResourceLoader.exists(path):continue
		var scene:PackedScene=load(path) as PackedScene
		if scene==null:continue
		var list:Array=model_props[name]
		if list.is_empty():continue
		var root:=scene.instantiate()
		var parts:Array=[]
		if SPECIMENS.has(name):
			for child in root.get_children():
				var id:=String(child.name)
				var wanted:String=SPECIMENS[name]
				if id==wanted or (wanted.begins_with("fire_") and id.begins_with(wanted+"_") and id.contains("_aged")==wanted.ends_with("_aged")):
					collect_parts(child,child.transform,parts)
		else:
			collect_parts(root,Transform3D.IDENTITY,parts)
		if parts.is_empty():
			root.free();continue
		var box:=AABB()
		var first:=true
		for part in parts:
			var part_xf:Transform3D=part[1]
			var a:AABB=part_xf*(part[0] as Mesh).get_aabb()
			if first:box=a;first=false
			else:box=box.merge(a)
		var s:float=1.0/maxf(.001,box.size.y)
		var center:=box.get_center()
		var norm:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),Vector3(-center.x*s,-box.position.y*s,-center.z*s))
		if road==null:
			library[name]=[]
			for part in parts:library[name].append([part[0],norm*(part[1] as Transform3D)])
			root.free()
			continue
		var reach:float=float(MODEL_REACH.get(name,60.0))
		var cells:Dictionary={}
		for xf in list:
			var cell:=Vector2i(floori(xf.origin.x/72.),floori(xf.origin.z/72.))
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(xf)
		for part in parts:
			var local:Transform3D=norm*(part[1] as Transform3D)
			for group in cells.values():
				var mm:=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.mesh=part[0]
				mm.instance_count=group.size()
				for k in group.size():mm.set_instance_transform(k,(group[k] as Transform3D)*local)
				var node:=MultiMeshInstance3D.new()
				node.name="Prop "+name
				node.multimesh=mm
				node.visibility_range_end=reach
				node.visibility_range_end_margin=8.0
				road.add_child(node)
				if name in ["lamp","bench","basket","planter","potted","bucket","buoy","pot","diya","ceramic","crate","table","hydrant","old_hydrant","service","trough","shrub","myrtle","rescue","bistro"]:road.small_props.append(node)
				if not road.props.has(name):road.props[name]=node
		root.free()

func props_bank()->void:
	var n:float=road.length
	# Real scanned street lamps on the promenade near the start and by the pier.
	for i in 4:
		var d:=10.0+i*24.0
		var side:float=-1.0 if i%2==1 else 1.0
		var p:Vector3=road.land(d,side*9.7)
		g.rod("iron",p-Vector3.UP*.3,p+Vector3.UP*4.66,.097,.062)
		model_add("lamp",p+Vector3.UP*3.45,PI if side>0 else 0.0,1.55)
	for sign_x in [-1,1]:
		var p:Vector3=road.land(n*.868,10.*sign_x)
		g.rod("iron",p-Vector3.UP*.3,p+Vector3.UP*4.66,.097,.062)
		model_add("lamp",p+Vector3.UP*3.45,0.,1.55)
	# Potted plants at the lamp bases and pier mouth.
	for i in 3:
		model_add("potted",road.pos(12.0+i*24.0,-11.87,-.055),i*1.1,.87)
	# Scanned painted benches along the coast promenade.
	for i in 18:
		var d:=14.0+i*52.0
		if absf(road.bypass(d))>1.4 or road.valley(d)>.0:continue
		if road.valley(d)>.25 or road.is_town(d):continue
		var p:Vector3=road.pos(d,-10.5,-.056) if d<131. else road.land(d,-10.5)
		model_add("bench",p,road.orient(d).get_euler().y+PI*.5,.98)
	# Wooden picnic tables: one at the beach, one at the valley overlook.
	model_add("table",road.land(n*.012,-14.25),.5,.86)
	model_add("table",road.land(n*.026,-14.25),.3,.86)
	# Wooden buckets by the pier and the fishing boats.
	model_add("bucket",road.pos(n*.888,8.95,.12),.4,.42)
	model_add("bucket",road.pos(n*.896,8.9,.12),1.9,.4)
	model_add("bucket",road.land(n*.048,-12.4)+Vector3.UP*.02,2.6,.42)
	# Two sea buoys floating off the pier.
	for i in 2:
		var p:Vector3=road.pos(n*.892+i*26.0,-15.0-i*9.0)
		p.y=-1.4
		model_add("buoy",p,i*1.4,1.7)

func valley_basin()->void:
	var n:float=road.length
	var d0:=n*.062
	var d1:=n*.382
	var rows:Array[float]=[131.72,145.,170.,202.,235.]
	var cols:=46
	for i in cols:
		var a:=lerpf(d0,d1,float(i)/cols)
		var b:=lerpf(d0,d1,float(i+1)/cols)
		for k in rows.size()-1:
			var p0:Vector3=road.land(a,rows[k])
			var q0:Vector3=road.land(a,rows[k+1])
			var r0:Vector3=road.land(b,rows[k+1])
			var t0:Vector3=road.land(b,rows[k])
			p0.y=minf(p0.y,2.0)
			q0.y=minf(q0.y,2.0)
			r0.y=minf(r0.y,2.0)
			t0.y=minf(t0.y,2.0)
			g.quad("rock",p0,q0,r0,t0,Color(.97,.98,.94),(rows[k+1]-rows[k])/7.0,(b-a)/7.0)
	g.terrain(road,"Valley basin")

func valley_props()->void:
	var n:float=road.length
	# Scanned river boulders with water foaming around them.
	for i in 10:
		var d:=n*(.084+.032*i+random.randf_range(-.004,.004))
		var x:float=-random.randf_range(19.0,30.0)
		var hgt:=random.randf_range(1.5,2.2)
		var p:Vector3=road.pos(d,x)
		p.y=road.river_y(d)-hgt*.42
		model_add("rock",p,random.randf()*TAU,hgt)
	# Riverbank and roadside boulders, loose stones and fallen rocks on the tarmac edges.
	for i in 7:
		var d:=random.randf_range(n*.07,n*.392)
		var x:float=-random.randf_range(8.9,10.6)
		var p:Vector3=road.land(d,x)
		var r:float=random.randf_range(.45,.95)
		rock(p-Vector3.UP*r*.2,Vector3(r*1.3,r*.85,r*1.1),Color(.86,.83,.76))
	for i in 40:
		var d:=random.randf_range(n*.06,n*.393)
		var side:=1.0 if random.randf()<.5 else -1.0
		var x:float=side*random.randf_range(7.9,10.2)
		var p:Vector3=road.land(d,x)
		var r:float=random.randf_range(.1,.42)
		rock(p-Vector3.UP*r*.15,Vector3(r*random.randf_range(1.0,1.7),r*.7,r*random.randf_range(1.0,1.6)),Color(.88,.84,.76))
	for i in 16:
		var d:=random.randf_range(n*.06,n*.393)
		var x:float=-random.randf_range(13.0,38.0)
		var p:Vector3=road.land(d,x)
		var r:float=random.randf_range(.35,.9)
		rock(p-Vector3.UP*r*.15,Vector3(r*1.25,r*.8,r*1.1),Color(.8,.8,.74))

# ---------------------------------------------------------------- street furniture

func street_furniture()->void:
	var n:float=road.length
	var count:=46
	for i in count:
		var d:float=n*(float(i)+.5)/count
		if absf(road.bypass(d))>1.2:continue
		# The start promenade uses real scanned lamp posts; the valley stays uncluttered.
		if d<110.0 or road.valley(d)>.05:continue
		var side:float=1.0 if i%2==0 else -1.0
		lamp(d,side)
	# Bunting across the bazaar street.
	for i in 16:
		var d:float=n*(.411+i*.0181)
		if absf(road.bypass(d))>1.2:continue
		bunting(d)
		# Bins.
	for i in 22:
		var d:float=9.0+i*44.0
		if absf(road.bypass(d))>1.4 or road.valley(d)>.0:continue
		g.rod("iron",road.pos(d,-8.9,.1),road.pos(d,-8.9,.85),.24,.28,Color(.4,.52,.46),7)
	g.finish(road,"Street furniture")

func lamp(d:float,side:float)->void:
	var town:bool=road.is_town(d)
	var x:float=side*(8.45 if not town else 11.25)
	var base:Vector3=road.pos(d,x,.1 if town else -.05)
	var inward:Vector3=-road.crossroad(d)*side
	road.solid(base,Vector2.ONE*.115)
	road.lamps.append({"d":d,"p":base+Vector3.UP*8.31+inward*2.,"color":Color("ffc17b") if town else Color("cee0ff")})
	g.rod("metal",base,base+Vector3.UP*7.8,.11,.07,Color.WHITE,6)
	g.rod("metal",base+Vector3.UP*7.8,base+Vector3.UP*8.45+inward*1.9,.07,.05,Color.WHITE,6)
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	g.box("steel",base+Vector3.UP*8.42+inward*2.0,Vector3(.95,.16,.42),Color.WHITE,b)
	g.box("bulb" if town else "bulb_cool",base+Vector3.UP*8.31+inward*2.0,Vector3(.8,.08,.32),Color.WHITE,b)
	if town:
		# Twin decorative lanterns and flower basket.
		for sg in [-1.0,1.0]:
			g.ball("bulb",base+Vector3.UP*6.6+road.crossroad(d)*side*sg*.42,.17,Color.WHITE,7,5)
			g.rod("black",base+Vector3.UP*6.9,base+Vector3.UP*6.9+road.crossroad(d)*side*sg*.42,.03,.03,Color.WHITE,5)
		var yb:float=road.land(d,x).y
		if yb<3.5:
			g.rod("steel",base+Vector3.UP*3.0,base+Vector3.UP*3.0+Vectors(side),.02,.02,Color.WHITE,4)
			g.ball("leaf_a",base+Vector3.UP*2.72, .26, Color(1,1,1), 6, 4, Vector3(1,1.3,1))

func Vectors(side:float)->Vector3:
	return Vector3(-side*.5,0,0)

func bunting(d:float)->void:
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	var p0:Vector3=road.pos(d,-11.6,6.0)
	var p1:Vector3=road.pos(d,11.6,6.0)
	var segs:=14
	var prev:=p0
	for i in range(1,segs+1):
		var t:=float(i)/segs
		var cur:=p0.lerp(p1,t)-Vector3.UP*sin(t*PI)*1.15
		g.rod("black",prev,cur,.02,.02,Color.WHITE,4)
		if i<segs:
			var mid:=prev.lerp(cur,.5)
			var dirv:=(cur-prev).normalized()
			var w:=dirv*.3
			var col:Color=CLOTH[i%CLOTH.size()]
			g.quad_uv("fabric",mid-w+Vector3.UP*.02,mid+w+Vector3.UP*.02,mid+w+Vector3.UP*.7,mid-w+Vector3.UP*.7,Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1),col)
		prev=cur

func bench(d:float,side:float)->void:
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	var x:float=side*9.1
	var p:Vector3=road.pos(d,x,.14)
	road.solid(p,Vector2(.31,1.03),b)
	g.box("wood",p+Vector3.UP*.46,Vector3(.55,.09,1.9),Color(.72,.58,.42),b)
	g.box("wood",p+Vector3.UP*.86+road.crossroad(d)*side*.26,Vector3(.08,.55,1.9),Color(.72,.58,.42),b)
	for z in [-.75,.75]:
		g.box("black",p+Vector3.UP*.23+road.tangent(d)*z,Vector3(.5,.46,.08),Color.WHITE,Basis.IDENTITY)

# ---------------------------------------------------------------- beach and rocks

func beach_and_rocks()->void:
	var n:float=road.length
	for i in 90:
		var d:float=random.randf()*n
		var f:float=road.frac(d)
		if (f>.407 and f<.706) or road.valley(d)>.02:continue
		var x:float=-random.randf_range(19.0,34.0)
		# Leave room for the rock radius and for the sweep of the outside
		# tyres as the rescue bypass curves back towards the highway.
		if absf(x-road.bypass(d))<9.:continue
		var p:Vector3=road.land(d,x)
		var s:=random.randf_range(.5,1.9)
		if absf(d-62.)<11. and x>-28.:continue
		rock(p-Vector3.UP*s*.25,Vector3(s*random.randf_range(.9,1.6),s*.75,s*random.randf_range(.9,1.5)),Color(.9,.86,.8))
	# Beach umbrellas and loungers.
	for i in 14:
		var d:float=16.0+i*46.0
		var f:float=road.frac(d)
		if (f>.407 and f<.706) or absf(road.bypass(d))>2.0 or road.valley(d)>.02:continue
		var x:float=-random.randf_range(15.5,22.0)
		var p:Vector3=road.land(d,x)
		if p.y<-0.2 or absf(d-62.)<9.:continue
		road.solid(p,Vector2.ONE*.055)
		road.solid(p+Vector3(cos(i)*1.2,.22,sin(i)*1.2),Vector2(.375,.95),Basis(Vector3.UP,i*1.3))
		var col:Color=CLOTH[i%CLOTH.size()]
		g.rod("steel",p,p+Vector3.UP*2.5,.035,.035,Color.WHITE,5)
		for k in 8:
			var a0:=TAU*k/8.0
			var a1:=TAU*(k+1)/8.0
			var c0:=p+Vector3.UP*2.5
			var t0:=c0+Vector3(cos(a0),-.42,sin(a0))*1.7
			var t1:=c0+Vector3(cos(a1),-.42,sin(a1))*1.7
			g.tri("fabric" if k%2 else "white",c0,t0,t1,col if k%2 else Color(.96,.94,.88))
		g.box("wood",p+Vector3(cos(i)*1.2,.22,sin(i)*1.2),Vector3(.75,.1,1.9),Color(.86,.76,.6),Basis(Vector3.UP,i*1.3))
	# Fishing boats pulled onto the sand.
	for i in 6:
		var d:float=30.0+i*95.0
		if d<133.:continue
		var f:float=road.frac(d)
		if (f>.407 and f<.706) or absf(road.bypass(d))>2.0 or road.valley(d)>.02:continue
		var p:Vector3=road.land(d,-14.2)
		if p.y<-.6:continue
		boat(p,i)
	road.district_items.append(g.finish(road,"Beach"))

func rock(c:Vector3,r:Vector3,tint:Color)->void:
	if r.y>.53:road.solid(c,Vector2(r.x,r.z)*.72)
	var seg:=8
	var rings:=5
	for i in rings:
		var a0:=PI*float(i)/rings
		var a1:=PI*float(i+1)/rings
		for j in seg:
			var b0:=TAU*float(j)/seg
			var b1:=TAU*float(j+1)/seg
			var p00:Vector3=c+Vector3(sin(a0)*cos(b0),cos(a0),sin(a0)*sin(b0))*r*(0.78+0.4*road.terrain.get_noise_3d(c.x+p00h(a0,b0,0),c.y+.5,c.z+p00h(a0,b0,1)))
			var p01:Vector3=c+Vector3(sin(a0)*cos(b1),cos(a0),sin(a0)*sin(b1))*r*(0.78+0.4*road.terrain.get_noise_3d(c.x+p00h(a0,b1,0),c.y+.5,c.z+p00h(a0,b1,1)))
			var p10:Vector3=c+Vector3(sin(a1)*cos(b0),cos(a1),sin(a1)*sin(b0))*r*(0.78+0.4*road.terrain.get_noise_3d(c.x+p00h(a1,b0,0),c.y+.5,c.z+p00h(a1,b0,1)))
			var p11:Vector3=c+Vector3(sin(a1)*cos(b1),cos(a1),sin(a1)*sin(b1))*r*(0.78+0.4*road.terrain.get_noise_3d(c.x+p00h(a1,b1,0),c.y+.5,c.z+p00h(a1,b1,1)))
			g.quad("boulder",p00,p10,p11,p01,tint)

func p00h(a:float,b:float,axis:int)->float:
	return sin(a)*cos(b)*.6 if axis==0 else sin(a)*sin(b)*.6

func boat(p:Vector3,idx:int)->void:
	var b:=Basis(Vector3.UP,idx*1.9+.5)
	var col:Color=[Color(1.2,.42,.3),Color(.36,.72,1.1),Color(1.1,.95,.4),Color(.4,1.0,.6)][idx%4]
	var len:=4.4
	var wd:=1.5
	g.box("wood",p+Vector3.UP*.42,Vector3(wd,0.62,len),Color(.82,.72,.58),b)
	g.box("plaster",p+Vector3.UP*.74,Vector3(wd*1.04,.14,len*1.04),col,b)
	g.quad("wood",p+b*Vector3(-wd*.5,.7,-len*.5),p+b*Vector3(wd*.5,.7,-len*.5),p+b*Vector3(wd*.3,1.15,-len*.5),p+b*Vector3(-wd*.3,1.15,-len*.5),Color(.86,.78,.66))
	g.box("wood",p+Vector3.UP*.95+b*Vector3(0,0,len*.18),Vector3(wd*.8,.12,1.2),Color(.7,.58,.44),b)

# ---------------------------------------------------------------- landmarks

# A seam follows each change in direction so the ridges catch the sun.
func kiosk_roof(roof:Vector3,b:Basis,j:int,trim:Color,white:Color)->void:
	var up:=Vector3.UP
	var x:=b.x*2.23
	var z:=b.z*2.52
	if j%2:
		# Barrel vault with exposed ribs and wooden end panels.
		for segment in 16:
			var t:=PI*segment/16.
			var u:=PI*(segment+1)/16.
			var a:=roof+z*cos(t)+up*(.062+.93*sin(t))
			var c:=roof+z*cos(u)+up*(.062+.93*sin(u))
			g.quad("iron",a+x,c+x,c-x,a-x,Color("89bac1"))
			for s in [-1.,1.]:
				var dx:Vector3=x*s
				g.tri("wood",roof+dx*.952,a+dx*.952,c+dx*.952,trim)
				g.rod("white",a+dx,c+dx,.066,.066,white,6)
			if segment%2==0:g.rod("white",a-x,a+x,.027,.027,white,5)
		var eye:=roof+x+up*.461
		g.rod("white",eye-b.x*.14,eye,.347,.347,white,20)
		g.rod("glass",eye,eye+b.x*.018,.277,.277,Color.WHITE,20)
		for i in 4:
			g.box("white",eye+b.x*.044+up*(i-1.5)*.124,Vector3(.043,.031,.49),white,b)
	else:
		# Four hips, a clerestory with dark louvers and a second cap.
		var summit:=roof+up*.91
		var ink:=Color("efae81") if j==0 else Color("bfddd2")
		for i in 4:
			var a:Vector3=[x+z,-x+z,-x-z,x-z][i]
			var c:Vector3=[-x+z,-x-z,x-z,x+z][i]
			g.quad("roof",roof+a,roof+c,summit+c*.23,summit+a*.23,ink)
			g.rod("white",roof+a,summit+a*.23,.049,.049,white,6)
			g.rod("white",roof+a,roof+c,.081,.081,white,6)
			g.tri("roof",summit+a*.34+up*.43,summit+c*.34+up*.43,summit+up*.86,ink)
			g.rod("white",summit+a*.34+up*.43,summit+c*.34+up*.43,.045,.045,white,6)
		g.box("wood",summit+up*.21,Vector3(1.06,.48,1.23),trim,b)
		for k in 4:
			g.box("white",summit+up*(.03+k*.111),Vector3(1.21,.042,1.36),white,b)
		g.ball("white",summit+up*.88,.096,white,8,4)

func kiosk_joinery(face:Vector3,b:Basis,trim:Color,white:Color)->void:
	var up:=Vector3.UP
	for s in [-1.,1.]:
		var post:Vector3=face+b.z*s*2.045
		for h in [.22,1.04,2.54]:
			g.box("white",post+up*h-b.x*.014,Vector3(.39,.093,.41),white,b)
		# Bent awning support and pendant lantern.
		var hook:Vector3=post+up*2.48+b.x*.967
		g.rod("steel",post+up*1.85,hook,.031)
		g.rod("steel",hook,post+up*2.69,.034)
		g.rod("steel",hook,hook-up*.148,.014)
		g.rod("black",hook-up*.21,hook-up*.129,.154,.041)
		g.ball("bulb",hook-up*.296,.113,white,10,5,Vector3(1.,1.23,1.))
		g.rod("black",hook-up*.46,hook-up*.416,.041,.093)
		for k in 6:
			g.box("white",post-b.x*1.472+b.z*.258*s+up*(1.435+k*.151),Vector3(1.24,.057,.135),white,b)
		# Lap siding along both end walls.
		for k in 8:
			g.box("wood",post-b.x*1.62+b.z*.154*s+up*(.04+k*.141),Vector3(2.79,.114,.116),trim,b)
	for k in 26:
		g.box("white",face+b.x*.032+b.z*(k-12.5)*.147+up*.436,Vector3(.058,1.12,.022),white,b)
	g.box("white",face+b.x*.044+up*.894,Vector3(.1,.083,3.85),white,b)
	g.rod("white",face+b.x*.428+up*1.08-b.z*2.08,face+b.x*.428+up*1.08+b.z*2.08,.064,.064,trim,10)

func promenade_props()->void:
	# The paved shelf is 5 cm below the centreline. Leave the centre of the
	# path clear and space the two-chair sets around each serving window.
	for d in [25.,94.]:
		var b:Basis=road.orient(d)
		var yaw:=b.get_euler().y
		for side in [-1.,1.]:
			var at:float=d+side*1.59
			model_add("bistro",road.pos(at,-11.73,-.05),yaw+.19*side,.896)
		for at in [d-2.98,d+2.98]:
			model_add("trough",road.pos(at,-11.84,-.05),yaw+PI*.5,.52)
			for j in 2:
				var stem:Vector3=road.pos(at,-11.84,.34)+b.z*(j-.5)*.61
				model_add("myrtle" if j else "shrub",stem,yaw+j*1.17,.67+.19*j)
	for d in [29.7,88.]:
		var b:Basis=road.orient(d)
		var p:Vector3=road.pos(d,-12.12,-.05)
		var post:=p+Vector3.UP*.86
		g.box("wood",post,Vector3(.124,1.86,.124),Color("b59873"),b)
		g.box("metal",p+Vector3.UP*.089,Vector3(.245,.178,.245),Color("716c65"),b)
		g.box("white",p+Vector3.UP*1.82,Vector3(.164,.061,.164),Color("f4e7cd"),b)
		var hook:=p+Vector3.UP*1.425+b.x*.25
		g.rod("metal",hook-b.x*.24,hook,.019,.019,Color("605343"),12)
		g.rod("metal",hook,hook+Vector3.UP*.059,.019,.019,Color("605343"),12)
		model_add("rescue",p+Vector3.UP*.688+b.x*.164,b.get_euler().y+PI*.5,.91)
	for d in [19.4,70.7]:
		var b:Basis=road.orient(d)
		model_add("hydrant" if d<30. else "old_hydrant",road.pos(d,8.98,-.049),b.get_euler().y-1.37,.92)
		var foot:Vector3=road.pos(d+1.64,9.84,-.046)
		g.box("kerb",foot,Vector3(.7,.11,.81),Color("9c978c"),b)
		model_add("service",foot+Vector3.UP*.055,b.get_euler().y-PI*.5,1.24)
		model_add("myrtle",road.land(d+1.2,11.91),.41,1.68)
	# Keep structural pieces on the same quality tier as the scanned rings.
	var mounts:MeshInstance3D=g.finish(road,"Rescue posts")
	mounts.visibility_range_end=65.
	road.small_props.append(mounts)
	# One soft ground-contact batch for the paved promenade, including
	# individual chair feet groups. The taller parts still cast sun shadows.
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://world/footprint.gdshader")
	g.mats["footprint"]=shade
	for key in ["hydrant","old_hydrant","service","bistro","trough","rescue"]:
		for pose:Transform3D in model_props[key]:
			var p:=pose.origin
			var b:=pose.basis.orthonormalized()
			match key:
				"bistro":
					for j in [-1.,0.,1.]:
						contact_patch(p+Vector3.UP*.014+b.z*(.611*j),b,.46,.452)
				"trough":contact_patch(p+Vector3.UP*.014,b,1.19,.47)
				"service":contact_patch(p-Vector3.UP*.042,b,.64,.53)
				"rescue":contact_patch(p-Vector3.UP*.674-b.z*.164,b,.252,.252)
				_:contact_patch(p+Vector3.UP*.013,b,.332,.332)
	var shadows:MeshInstance3D=g.finish(road,"Promenade contact shadows")
	shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadows.visibility_range_end=38.
	road.small_props.append(shadows)

func contact_patch(p:Vector3,b:Basis,width:float,depth:float)->void:
	var x:=b.x*width
	var z:=b.z*depth
	g.quad("footprint",p-x-z,p+x-z,p+x+z,p-x+z)

func promenade()->void:
	# Keep the active route and its shoulders free. The upper terraces step up
	# the bank, while the waterside path follows the gradient of the road.
	var rng:=RandomNumberGenerator.new()
	rng.seed=455
	var white:=Color("fff3dc")
	var blue:=Color("276775")
	for i in 44:
		var d:=i*3.
		for side in [-1.,1.]:
			var inside:float=side*8.44
			var outside:float=side*(12.6 if side<0 else 10.75)
			g.quad("cobble",road.pos(d,inside,-.05),road.pos(d,outside,-.05),road.pos(d+3.,outside,-.05),road.pos(d+3.,inside,-.05),Color("dfd4be"))
			if side>0:
				road.solid(road.pos(d+1.5,outside),Vector2(.11,1.53),road.orient(d))
				g.quad("brick",road.pos(d,outside,-.52),road.pos(d,outside,1.05),road.pos(d+3.,outside,1.05),road.pos(d+3.,outside,-.52),white)
				g.quad("kerb",road.pos(d,10.57,1.06),road.pos(d,11.13,1.06),road.pos(d+3.,11.13,1.06),road.pos(d+3.,10.57,1.06),white)
	for i in 4:
		var d:=17.+i*30.2
		var side:=1. if i%2 else -1.
		var b:Basis=road.orient(d)
		var p:Vector3=road.pos(d,side*9.2)
		g.rod("metal",p-Vector3.UP*.12,p+Vector3.UP*5.2,.064,.039)
		var col:Color=[Color("f07448"),Color("208687"),Color("ecbf4b")][i%3]
		# Curled canvas pennants with stitched hems.
		for j in 10:
			var a:=p+Vector3.UP*(5.-j*.195)+b.z*sin(j*.72)*.078
			var c:=p+Vector3.UP*(5.-(j+1)*.195)+b.z*sin((j+1)*.72)*.078
			var w:Vector3=b.x*side*.86
			g.quad_uv("fabric",a,a+w,c+w,c,Vector2(0,j*.1),Vector2(1,j*.1),Vector2(1,(j+1)*.1),Vector2(0,(j+1)*.1),col.darkened(.27))
		g.rod("white",p+Vector3.UP*5.03,p+Vector3.UP*5.03+b.x*side*.91,.027)
	for i in 6:
		var d:=16.+i*19.8
		var b:Basis=Basis.looking_at(road.tangent(d),Vector3.UP)
		var p:Vector3=road.pos(d,21.+rng.randf_range(0.,2.),2.36)
		var floors:=2+(i%3)
		var tone:Color=[Color("c1d9d7"),Color("efece1"),Color("e59277"),Color("a3b9ce")][i%4]
		var trim:Color=blue if i%2 else Color("955637")
		var span:=rng.randf_range(10.,15.4)
		road.solid(p,Vector2(4.8,span*.5),b)
		g.box("brick",p-Vector3.UP*1.96,Vector3(9.6,4.,span+.43),white,b)
		g.box("plaster",p+Vector3.UP*floors*1.65,Vector3(9.,floors*3.3,span),tone,b)
		for f in floors:
			var base:=p-b.x*4.56+Vector3.UP*(f*3.3)
			var step:=span/4.
			for k in 4:
				var door:=base+b.z*step*(k-1.5)+Vector3.UP*1.32
				g.box("window",door,Vector3(.14,2.42,step*.58),room_tint(i+142,f,k),b)
				for edge in [-1.,1.]:
					g.box("wood",door+b.z*edge*step*.361,Vector3(.17,2.44,.37),trim,b)
			var deck:=base-b.x*1.39
			if i%2 and f<floors-1:
				# Shaded colonnade facing the water.
				for j in 5:
					var foot:=deck+b.z*step*(j-2)
					g.rod("white",foot,foot+Vector3.UP*2.33,.146,.107,white,8)
					g.box("white",foot+Vector3.UP*2.27,Vector3(.37,.16,.37),white,b)
					if j==4:continue
					var prev:=foot+Vector3.UP*2.32
					for k in 10:
						var t:float=(k+1)*PI*.1
						var end:=foot+b.z*step*.5*(1.-cos(t))+Vector3.UP*(2.32+.81*sin(t))
						g.quad("white",prev,end,end+Vector3.UP*(3.23-end.y+foot.y),prev+Vector3.UP*(3.23-prev.y+foot.y),tone)
						g.rod("white",prev,end,.069,.069,white,5)
						prev=end
			g.box("kerb",base-b.x*.72,Vector3(1.73,.19,span+.18),Color("d3c9b9"),b)
			for k in 11:
				var post:=deck+b.z*span*(k*.1-.5)
				g.box("metal",post+Vector3.UP*.54,Vector3(.041,1.06,.041),Color("736d62"),b)
			for h in [.29,.66,1.04]:
				g.box("wood" if h>1. else "metal",deck+Vector3.UP*h,Vector3(.067,.047,span),Color("a38973") if h>1. else Color("746f6a"),b)
			if i%2==0 or f==floors-1:
				var ledge:=base+Vector3.UP*2.92
				var lip:=ledge-b.x*1.85-Vector3.UP*.46
				var end:Vector3=b.z*span*.5
				g.quad("fabric",ledge-end,ledge+end,lip+end,lip-end,trim)
				g.quad("fabric",lip-end,lip+end,lip+end-Vector3.UP*.18,lip-end-Vector3.UP*.18,white)
		var peak:=p+Vector3.UP*floors*3.3
		# Distinct rooflines for the six seafront houses.
		if i in [1,3,4]:
			g.box("white",peak,Vector3(9.76,.27,span+.7),white,b)
			for side in [-1.,1.]:
				g.box("plaster",peak+b.x*side*4.43+Vector3.UP*.32,Vector3(.23,.64,span),tone,b)
				g.box("plaster",peak+b.z*side*span*.5+Vector3.UP*.32,Vector3(9.,.64,.23),tone,b)
			var crown:=peak+b.z*span*.19
			if i==1:
				# Cedar pergola with a striped canvas shade.
				for s in [-1.,1.]:
					for t in [-1.,1.]:
						var post:Vector3=crown+b.x*s*3.6+b.z*t*2.32
						g.rod("wood",post,post+Vector3.UP*2.71,.087,.076,trim,8)
				for slat in 14:
					g.box("wood",crown+Vector3.UP*2.71+b.z*(slat-6.5)*.38,Vector3(7.85,.163,.127),trim,b)
				g.box("fabric",crown+Vector3.UP*2.64,Vector3(7.27,.043,4.66),white,b)
			elif i==3:
				g.box("plaster",crown+Vector3.UP*1.63,Vector3(5.,3.26,5.1),tone,b)
				g.box("window",crown-b.x*2.51+Vector3.UP*1.5,Vector3(.08,1.86,4.64),room_tint(i,2,1),b)
				g.box("white",crown+Vector3.UP*3.27,Vector3(6.35,.23,6.2),white,b)
			else:
				g.rod("plaster",crown,crown+Vector3.UP*3.24,2.39,2.39,tone,24)
				g.rod("window",crown+Vector3.UP*2.,crown+Vector3.UP*3.,2.41,2.41,room_tint(i,1,2),24)
				g.rod("roof",crown+Vector3.UP*3.24,crown+Vector3.UP*5.4,2.99,.06,trim,24)
			continue
		var rise:float=[1.42,0.,2.61,0.,0.,1.18][i]
		var tiles:Color=[Color("d99879"),white,Color("724737"),white,white,Color("51696b")][i]
		var roof:=b.z*(span*.5+.37)
		for side in [-1.,1.]:
			var edge:Vector3=peak+b.x*side*5.06
			var ridge:=peak+Vector3.UP*rise
			g.quad("roof",edge-roof,edge+roof,ridge+roof,ridge-roof,tiles)
			var gable:Vector3=peak+roof*side
			g.tri("plaster",gable-b.x*5.,gable+b.x*5.,gable+Vector3.UP*rise,tone)
	for j in 4:
		var d:float=[25.,44.,94.,113.][j]
		var b:Basis=Basis.looking_at(road.tangent(d),Vector3.UP)
		var p:Vector3=road.land(d,-16.5)
		road.solid(p,Vector2(1.71,2.2),b)
		var trim:Color=blue if j%2 else Color("cf6443")
		var face:=p+b.x*1.67
		# Model the recess so the shelves and counter cast separate shadows.
		g.box("wood",p-b.x*.52+Vector3.UP*1.41,Vector3(2.13,3.36,4.36),white,b)
		g.box("wood",face-b.x*.5+Vector3.UP*.39,Vector3(1.01,1.41,4.36),trim,b)
		g.box("wood",face-b.x*.52+Vector3.UP*2.88,Vector3(1.08,.65,4.41),white,b)
		for sign_z in [-1.,1.]:
			var edge:Vector3=face+b.z*2.045*sign_z
			g.box("wood",edge-b.x*.54+Vector3.UP*1.5,Vector3(1.27,3.48,.37),white,b)
			g.box("white",edge+b.x*.108+Vector3.UP*1.66,Vector3(.084,3.36,.11),white,b)
			# A window with shutters on the short wall.
			var win:Vector3=edge-b.x*1.47+b.z*sign_z*.211+Vector3.UP*1.84
			g.box("window",win,Vector3(1.18,1.19,.061),Color("ffd4a49c"),b)
			for s in [-1.,1.]:
				g.box("wood",win+b.x*s*.75,Vector3(.31,1.23,.11),trim,b)
			g.box("white",win-Vector3.UP*.65,Vector3(1.75,.073,.26),white,b)
		var counter:=face+Vector3.UP*1.08
		g.box("wood",counter,Vector3(.88,.113,4.16),white,b)
		g.box("white",counter-b.x*.81+Vector3.UP*.66,Vector3(.31,.062,3.93),white,b)
		# A glazed back bar with inset shelving and brass catches.
		for k in 9:
			var bottle:=counter-b.x*.843+Vector3.UP*.695+b.z*(k-4)*.344
			if k%3==1:
				var badge:=Label3D.new()
				badge.text="LIME" if k==1 else ("MALT" if k==4 else "SODA")
				badge.pixel_size=.00053
				badge.font_size=47
				badge.modulate=Color("44251c")
				badge.outline_size=0
				badge.position=bottle+Vector3.UP*.107+b.x*.069
				badge.basis=b*Basis(Vector3.UP,PI*.5)
				badge.visibility_range_end=8.
				road.add_child(badge)
			var neck:=bottle+Vector3.UP*(.235+.053*sin(2.*k))
			g.rod("glass",bottle,neck,.064,.062,white,16)
			g.rod("glass",neck,neck+Vector3.UP*.058,.062,.026,white,16)
			g.rod("glass",neck+Vector3.UP*.058,neck+Vector3.UP*.144,.026,.024,white,14)
			g.rod("metal",neck+Vector3.UP*.136,neck+Vector3.UP*.164,.027,.027,trim,14)
			g.rod("plaster",bottle+Vector3.UP*.049,bottle+Vector3.UP*.164,.065,.065,Color("cba670") if k%2 else white,16)
		for k in 3:
			var at:=counter-b.x*.641+Vector3.UP*.986+b.z*(k-1)*1.24
			g.box("window",at,Vector3(.036,.61,1.22),Color("e6bd85a0"),b)
			for edge in [-.61,.61]:
				g.box("wood",at+b.z*edge,Vector3(.071,.66,.038),trim,b)
			g.box("metal",at+b.x*.053+b.z*.49,Vector3(.063,.127,.024),white,b)
		for side in [-1.,1.]:
			var end:Vector3=counter+b.z*2.08*side
			g.rod("wood",end-b.x*.44,end+b.x*.44,.057,.057,white,16)
		g.rod("wood",counter+b.x*.434-b.z*2.08,counter+b.x*.434+b.z*2.08,.056,.056,white,16)
		g.box("bulb",face+Vector3.UP*2.543,Vector3(.052,.024,3.64),white,b)
		var roof:=p+Vector3.UP*3.33
		kiosk_joinery(face,b,trim,white)
		g.box("wood",roof-Vector3.UP*.135,Vector3(3.57,.33,4.56),trim,b)
		g.box("white",roof,Vector3(4.27,.099,4.93),white,b)
		kiosk_roof(roof,b,j,trim,white)
		g.box("sign",face+b.x*.157+Vector3.UP*3.05,Vector3(.18,.54,4.25),trim,b)
		shop_label(face+b.x*.278+Vector3.UP*3.036,b,-1.,["GELATO","SURF HIRE","LIME BAR","MARINA"][j],white)
		# Surfboards lean against the side wall facing approaching drivers.
		if j==1 or j==3:
			for k in 3:
				var center:=p+b.z*2.56+b.x*(k*.52-.54)+Vector3.UP*1.1
				var ink:Color=[Color("5ebfbf"),Color("f7cf66"),Color("ec6a55")][k]
				for strip in 10:
					var t:=PI*strip/10.
					var u:=PI*(strip+1)/10.
					var a:=center+Vector3.UP*1.11*cos(t)-b.z*.16*cos(t)
					var c:=center+Vector3.UP*1.11*cos(u)-b.z*.16*cos(u)
					g.quad("white",a-b.x*.23*sin(t),a+b.x*.23*sin(t),c+b.x*.23*sin(u),c-b.x*.23*sin(u),white if strip==3 or strip==7 else ink)
			g.box("wood",p+b.z*2.69+Vector3.UP*.51,Vector3(1.98,.08,.11),trim,b)
		for k in 9:
			var aw:=face+Vector3.UP*2.77+b.z*(k-4.5)*.48
			var end:=aw+b.x*1.34-Vector3.UP*.43
			var canvas:=trim if k%2 else white
			awning(aw,end,b.z*.48,canvas)
	var block:MeshInstance3D=g.finish(road,"Marina terraces and kiosks")
	block.visibility_range_end=218.
	road.small_props.append(block)

func marina()->void:
	# One hull and rig, instanced across the sheltered water outside the wheel.
	# The keel sits below the troughs of the surface wave.
	var hull:=Color("edece0")
	var trim:=Color("165473")
	var half_beam:=[.09,1.08,1.62,1.71,1.69,1.5,1.23]
	for side in [-1.,1.]:
		var s:float=side
		for i in half_beam.size()-1:
			var a:=Vector3(half_beam[i]*s,1.+.035*(i-3)*(i-3),i*1.97-6.)
			var b:=Vector3(half_beam[i+1]*s,1.+.035*(i-2)*(i-2),i*1.97-4.03)
			var keel:=Vector3(.63,0.,1.)
			g.quad("white",a,b,b*keel-Vector3.UP*.99,a*keel-Vector3.UP*.99,hull)
			g.quad("white",a,b,b*Vector3(0,1,1),a*Vector3(0,1,1),hull)
			g.rod("white",a,b,.087,.087,trim,5)
		for j in 4:
			g.box("glass",Vector3(.99*s,1.57,.16+j*.94),Vector3(.04,.35,.82),trim)
		for j in 5:
			var foot:=Vector3(s*1.34,1.02,j*1.58-2.48)
			g.rod("metal",foot,foot+Vector3.UP*.55,.026,.026,hull,6)
			if j<4:g.rod("metal",foot+Vector3.UP*.55,foot+Vector3.UP*.55+Vector3.BACK*1.58,.025,.025,hull,6)
	g.box("white",Vector3(0,1.42,1.6),Vector3(1.95,.91,4.43),hull)
	g.box("white",Vector3(0,1.89,1.6),Vector3(2.22,.15,4.56),hull)
	g.rod("white",Vector3(0,1.,-.97),Vector3(0,16.3,-.97),.103,.061,hull,6)
	g.rod("white",Vector3(0,2.71,-.97),Vector3(0,2.71,5.5),.089,.089,hull,6)
	g.rod("white",Vector3(0,1.38,-6.),Vector3(0,14.,-.97),.023,.023,hull,4)
	for j in 2:
		var sheet:=6.22 if j==0 else -4.24
		for i in 12:
			var a:=i/12.
			var b:=(i+1)/12.
			var low:=Vector3(0,2.78+a*(12.9-2.*j),-.97)
			var high:=Vector3(0,2.78+b*(12.9-2.*j),-.97)
			for k in 5:
				var corners:Array[Vector3]=[]
				for uv:Vector2 in [Vector2(k*.2,a),Vector2((k+1)*.2,a),Vector2((k+1)*.2,b),Vector2(k*.2,b)]:
					var bulge:=sin(uv.x*PI)*(.9 if j==0 else .53)
					var corner:=low if is_equal_approx(uv.y,a) else high
					corner+=Vector3(bulge+.44*uv.x,0,uv.x*sheet)*(1.-uv.y*.982)
					corners.append(corner)
				var color:=trim if (j==0 and i==8) else (Color("e8693e") if j==0 and i==9 else hull)
				g.quad_uv("fabric",corners[0],corners[1],corners[2],corners[3],Vector2(k*.2,a),Vector2((k+1)*.2,a),Vector2((k+1)*.2,b),Vector2(k*.2,b),color.darkened(.13 if k%2 else .04))
				if k==4:g.rod("wood",corners[1],corners[2],.027,.024,trim,6)
				if i%3==0:g.rod("fabric",corners[0],corners[1],.024,.024,trim,5)
	var source:MeshInstance3D=g.finish(road,"Cutter")
	source.visible=false
	var boats:=MultiMesh.new()
	boats.transform_format=MultiMesh.TRANSFORM_3D
	boats.mesh=source.mesh
	boats.instance_count=road.moorings.size()
	var node:=MultiMeshInstance3D.new()
	node.multimesh=boats
	node.name="Outer moorings"
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.visibility_range_end=325.
	road.add_child(node)
	road.small_props.append(node)
	road.boats=boats
	road.swing_at_anchor(0.)

func landmarks()->void:
	# Lighthouse on the headland (unchanged landmark position).
	var base:=Vector3(-44,0,-179)
	g.rod("brick",base-Vector3.UP*10,base+Vector3.UP*1.6,27,16,Color(.95,.88,.8),16)
	for i in 8:
		var y0:=1.6+i*3.5
		var y1:=y0+3.5
		g.rod("rust" if i%2 else "kerb",base+Vector3.UP*y0,base+Vector3.UP*y1,5.6-i*.34,5.26-i*.34,Color(.98,.96,.94) if i%2==0 else Color(.86,.2,.14),18)
	g.rod("kerb",base+Vector3.UP*29.7,base+Vector3.UP*30.1,4.7,4.9,Color(.9,.9,.88),18)
	for i in 14:
		var a:=TAU*i/14.0
		var pp:=base+Vector3(cos(a)*4.7,30.1,sin(a)*4.7)
		g.rod("steel",pp,pp+Vector3.UP*1.05,.05,.05,Color.WHITE,4)
	g.rod("steel",base+Vector3.UP*31.15,base+Vector3.UP*31.25,4.78,4.78,Color.WHITE,16)
	g.rod("glass",base+Vector3.UP*30.1,base+Vector3.UP*32.9,2.55,2.35,Color.WHITE,14)
	g.rod("bulb",base+Vector3.UP*31.25,base+Vector3(0,3.5,0)+Vector3.UP*31.05,1.5,1.4,Color.WHITE,12)
	g.rod("rust",base+Vector3.UP*32.95,base+Vector3.UP*35.3,3.1,.12,Color(.82,.25,.16),14)
	g.ball("gold",base+Vector3.UP*35.35,.26,Color.WHITE,6,4)
	g.finish(road,"Lighthouse").visibility_range_end=425.0
	# Pier with planks, posts, lamps and a small kiosk.
	var pier_d:float=road.length*.892
	var pb:=Basis.looking_at(road.tangent(pier_d),Vector3.UP)
	var pv:Vector3=road.crossroad(pier_d)
	for i in 22:
		var p:Vector3=road.pos(pier_d,-9.2-2.6*i)
		var py:float=-1.4+minf(i*0.14,1.25)
		g.box("wood",Vector3(p.x,py,p.z),Vector3(2.7,.22,2.9),Color(.84,.74,.58) if i%2 else Color(.76,.66,.52),pb)
		g.box("wood",p+pv*1.1+Vector3.UP*(py+.95),Vector3(.9,.08,.08),Color(.6,.5,.4),pb)
		for sg in [-1.0,1.0]:
			g.rod("wood",p+pv*sg*1.2+Vector3.UP*(py-1.2),p+pv*sg*1.2+Vector3.UP*(py+1.1),.13,.11,Color(.52,.42,.32),6)
		if i%6==0:
			g.rod("steel",p+pv*1.25+Vector3.UP*(py+.2),p+pv*1.25+Vector3.UP*(py+3.3),.06,.05,Color.WHITE,5)
			g.ball("bulb",p+pv*1.25+Vector3.UP*(py+3.42),.17,Color.WHITE,7,5)
	g.finish(road,"Pier").visibility_range_end=224.0
	# Ferris wheel on the beach near the promenade.
	ferris_wheel(Vector3(-28.0,7.6,-68.0))
	# Clock tower rising over the bazaar.
	clock_tower(road.length*.52)
	g.finish(road,"Clock and skyline").visibility_range_end=430.
	# Wind turbines on the far ridge.
	for i in 6:
		turbine(ridge(84+i*6,7+i*2,0),i)


func ferris_wheel(center:Vector3)->void:
	var frame:=Node3D.new()
	frame.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	frame.name="Seafront observation wheel"
	frame.position=center
	frame.rotation.y=-.61
	road.add_child(frame)
	var radius:=13.6
	var pivot:=Vector3.UP*16.82
	var enamel:=Color("f4efe0")
	var blue:=Color("276f86")
	g.box("kerb",Vector3.DOWN*3.25,Vector3(10.,6.8,22.4))
	g.box("wood",Vector3.UP*.24,Vector3(10.16,.22,22.56))
	for side in [-1.,1.]:
		var axis:Vector3=Vector3.RIGHT*side
		var joint:=pivot+axis*2.38
		for foot in [-1.,1.]:
			var p:Vector3=axis*3.58+Vector3.BACK*foot*7.9
			g.rod("white",p,joint,.49,.29,enamel,10)
			g.box("metal",p+Vector3.UP*.55,Vector3(1.31,1.23,1.29))
		g.rod("white",joint-axis*.7,joint+axis*.5,1.26,1.06,enamel,24)
		g.rod("white",joint+axis*.5,joint+axis*.55,.89,.87,blue,24)
		g.rod("bulb",joint+axis*.55,joint+axis*.59,.32,.32,Color.WHITE,16)
		for j in 10:
			var p:Vector3=axis*4.73+Vector3.BACK*(j*2.3-10.4)
			g.rod("steel",p,p+Vector3.UP*1.51,.044)
		g.box("white",axis*4.73+Vector3.UP*1.51,Vector3(.08,.09,21.))
	# Ticket window and split queue on the end of the timber deck, outside the sweep.
	var booth:=Vector3(2.5,.35,9.87)
	g.box("white",booth+Vector3.UP*1.23,Vector3(2.62,2.46,1.84),enamel)
	g.box("white",booth+Vector3(0,1.53,.93),Vector3(2.28,.81,.05),Color("24434c"))
	g.box("wood",booth+Vector3(0,1.09,1.),Vector3(2.48,.09,.39))
	g.box("white",booth+Vector3.UP*2.53,Vector3(3.04,.24,2.55),blue)
	var sign_frame:=Basis(Vector3.UP,-.61)
	shop_label(center+sign_frame*(booth+Vector3(0,2.19,.96)),Basis(Vector3.UP,-.61-PI*.5),1.,"TICKETS",blue)
	for row in [-3.,-1.]:
		for z in [6.,8.4,10.8]:
			var foot:=Vector3(row,.35,z)
			g.rod("steel",foot,foot+Vector3.UP,.056)
		g.box("white",Vector3(row,1.34,8.4),Vector3(.09,.085,4.86),blue)
	g.finish(frame,"Foundations and legs").visibility_range_end=285.
	var rot:=Node3D.new()
	frame.add_child(rot)
	rot.position=pivot
	road.ferris=rot
	for i in 72:
		var a:=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/72.)
		var b:=Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+1)/72.)
		for side in [-1.,1.]:
			var off:Vector3=Vector3.RIGHT*side*1.48
			for r in [radius,radius-.94]:
				g.rod("white",off+a*r,off+b*r,.104,.104,enamel,5)
			g.rod("white",off+a*(radius if i%2 else radius-.94),off+b*(radius-.94 if i%2 else radius),.047,.047,enamel,4)
			if i%2==0:
				g.rod("steel",off*.67+a*.78,off+a*(radius-.94),.04,.04,Color.WHITE,4)
			g.rod("white",off*.7+a*3.2,off*.7+b*3.2,.084,.084,blue,5)
			if side>0:
				var led:=off+Vector3.RIGHT*.12
				g.rod("bulb",led+a*radius,led+b*radius,.037,.037,Color.WHITE,4)
		if i%4==0:
			g.rod("steel",a*radius-Vector3.RIGHT*1.67,a*radius+Vector3.RIGHT*1.67,.11,.11)
	g.rod("steel",Vector3.LEFT*2.4,Vector3.RIGHT*2.4,.83)
	var truss:MeshInstance3D=g.finish(rot,"Trussed rims")
	truss.visibility_range_end=285.
	road.small_props.append(truss)
	for i in 36:
		var a:=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/36.)
		var b:=Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+1)/36.)
		g.rod("white",a*radius,b*radius,.19,.19,enamel,4)
		if i%2==0:g.rod("white",Vector3.ZERO,a*radius,.062,.062,enamel,4)
	road.simple_rim=g.finish(rot,"Low rim")
	road.simple_rim.visibility_range_end=205.
	# One upright gondola mesh with two-tone panels and panoramic glazing.
	g.rod("steel",Vector3.ZERO,Vector3.DOWN*.46,.08)
	g.rod("white",Vector3.DOWN*.52,Vector3.DOWN*.36,1.04,.72,enamel,12)
	g.rod("glass",Vector3.DOWN*1.55,Vector3.DOWN*.52,.92,1.01,Color.WHITE,12)
	g.rod("white",Vector3.DOWN*1.98,Vector3.DOWN*1.53,.68,.97,Color.WHITE,12)
	g.rod("white",Vector3.DOWN*1.57,Vector3.DOWN*1.46,.98,.98,enamel,12)
	for j in 6:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.)
		g.rod("white",v*.94-Vector3.UP*1.51,v*1.02-Vector3.UP*.49,.036,.036,enamel,4)
	var source:MeshInstance3D=g.finish(frame,"Cabin prototype")
	source.visible=false
	var cabins:=MultiMesh.new()
	cabins.transform_format=MultiMesh.TRANSFORM_3D
	cabins.use_colors=true
	cabins.mesh=source.mesh
	cabins.instance_count=18
	var node:=MultiMeshInstance3D.new()
	node.multimesh=cabins
	node.visibility_range_end=270.
	frame.add_child(node)
	road.cabins=cabins
	for i in 18:
		cabins.set_instance_color(i,[Color("d4503e"),Color("f7f1d7"),Color("2aabb8"),Color("ffc656")][i%4])
	road.turn_wheel(0.)

func clock_tower(d:float)->void:
	var base:Vector3=road.pos(d,18.2,0.0)
	var b:=Basis.looking_at(road.tangent(d),Vector3.UP)
	var w:=4.4
	var h:=25.0
	g.box("brick",base+Vector3.UP*(h*.5-1),Vector3(w,h,w),Color(1.2,.86,.72),b)
	g.box("plaster",base+Vector3.UP*(h*.5-1)+Vector3.UP*2.5,Vector3(w+.3,.5,w+.3),Color(1.3,1.1,.8),b)
	g.box("plaster",base+Vector3.UP*(h-1.8),Vector3(w+1.0,.6,w+1.0),Color(1.25,1.05,.8),b)
	g.box("plaster",base+Vector3.UP*(h+3.4),Vector3(w-1.4,4.4,w-1.4),Color(1.2,1.0,.76),b)
	# Clock faces on four sides.
	for i in 4:
		var dir:=b.z if i==0 else (-b.z if i==1 else (b.x if i==2 else -b.x))
		var fpos:=base+Vector3.UP*(h+3.3)+dir*(w*.5-0.63)
		var rotb:=Basis.looking_at(-dir,Vector3.UP)
		g.box("black",fpos,Vector3(2.5,2.5,.16),Color.WHITE,rotb)
		g.box("gold",fpos+dir*.1,Vector3(2.1,2.1,.06),Color.WHITE,rotb)
		g.box("bulb",fpos+dir*.14,Vector3(1.9,1.9,.04),Color.WHITE,rotb)
		g.box("black",fpos+dir*.2+Vector3.UP*.25,Vector3(.12,.95,.05),Color.WHITE,rotb)
		g.box("black",fpos+dir*.2+rotb.x*.32+Vector3.UP*.1,Vector3(.1,.7,.05),Color.WHITE,rotb*Basis(Vector3.BACK,-1.2))
	# Dome and finial.
	g.ball("roof",base+Vector3.UP*(h+5.6),2.35,Color(1.1,.95,.86),12,6,Vector3(1,.85,1))
	g.rod("gold",base+Vector3.UP*(h+7.4),base+Vector3.UP*(h+10.6),.14,.05,Color.WHITE,6)
	g.ball("gold",base+Vector3.UP*(h+10.75),.34,Color.WHITE,7,5)

func turbine(base:Vector3,idx:int)->void:
	var hub:=base+Vector3.UP*52.0
	g.rod("kerb",base-Vector3.UP*2,base+Vector3.UP*1.2,4.6,3.6,Color(.86,.86,.84),10)
	g.rod("white",base,hub,.95,.62,Color(.96,.96,.94),9)
	g.box("white",hub+Vector3(0,0,-.25),Vector3(1.9,1.9,2.0),Color(.94,.94,.92),Basis.IDENTITY)
	var rot:=Node3D.new()
	g.finish(road,"Wind tower").visibility_range_end=520.
	rot.name="Turbine"
	rot.position=hub+Vector3(0,0,-1.3)
	road.add_child(rot)
	var phase:=idx*1.1
	for k in 3:
		var a:=TAU*k/3.0+phase
		var dir:=Vector3(cos(a),sin(a),0)
		var tip:=hub+Vector3(0,0,0)+dir*24.0
		g.rod("white",hub,Vector3(hub.x,hub.y,hub.z)+dir*24.0,.42,.14,Color(.97,.97,.96),6)
	var node:MeshInstance3D=g.finish(rot,"Turbine rotor")
	node.position=-hub
	node.visibility_range_end=520.
	road.turbines.append(rot)

# Far mountain ranges closing the eastern side of the valley, layered for depth haze.
func east_ranges()->void:
	for layer in 3:
		var foot:=947.0+layer*175.0
		var spread:=210.0
		var cols:=144
		var rows:=9
		for i in cols:
			var z0:float=-760.0+i*(1400.0/cols)
			var z1:float=z0+1400.0/cols
			for j in rows:
				var t0:=float(j)/rows
				var t1:=float(j+1)/rows
				var a:=east_ridge(z0,t0,foot,spread,layer)
				var b:=east_ridge(z1,t0,foot,spread,layer)
				var c:=east_ridge(z1,t1,foot,spread,layer)
				var d:=east_ridge(z0,t1,foot,spread,layer)
				var h:float=(a.y+b.y+c.y+d.y)*.25
				var col:Color=Color(.22,.32,.2).lerp(Color(.44,.42,.4),clampf((h+10.0)/300.0,0.0,1.0)).darkened(.1*float(layer))
				g.quad("rock",a,b,c,d,col)
	g.terrain(road,"Valley ranges")

func east_ridge(z:float,t:float,foot:float,spread:float,layer:int)->Vector3:
	var x:float=foot+t*spread
	var h:=massif(z,t,layer,foot)-8.
	return Vector3(x,h,z)

func massif(s:float,t:float,layer:int,seed_z:float)->float:
	var noise:FastNoiseLite=road.terrain
	var drift:=noise.get_noise_2d(s*.42,seed_z)*42.
	var u:=s+drift+t*47.
	var broad:=noise.get_noise_2d(u*.28,seed_z+t*18.)
	var ridge_line:=1.-absf(noise.get_noise_2d(u*.53,seed_z+t*29.))
	var facets:=noise.get_noise_2d(s*2.3,seed_z+t*170.)
	var spine:=smoothstep(.34,.93,t+facets*.13)
	return pow(t,1.24)*(83.+layer*68.+broad*109.+facets*16.)+spine*ridge_line*ridge_line*38.

func mountains()->void:
	for layer in 2:
		for i in 240:
			for j in 15:
				var a:=ridge(i,j,layer)
				var b:=ridge(i+1,j,layer)
				var c:=ridge(i+1,j+1,layer)
				var d:=ridge(i,j+1,layer)
				var h:float=(a.y+b.y+c.y+d.y)*.25
				# Forest green lower slopes fading to hazy brown-grey rock at the summits.
				var col:Color=Color(.2,.34,.19).lerp(Color(.4,.42,.38),clampf(h/235.0,0.0,1.0)).darkened(.12*float(layer))
				g.quad("rock",a,b,c,d,col)
	g.terrain(road,"Western Ghats")

func ridge(i:int,j:int,layer:int)->Vector3:
	var x:=i*7.75-940.0
	var z:float=-815-j*11.52-layer*210
	var t:=float(j)/15.
	var h:=massif(x,t,layer,-815.-layer*210.)-16.
	return Vector3(x,h,z)
