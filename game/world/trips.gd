extends RefCounted
# Two 600 x 1200 m reserves with exits on the surrounding through roads.
const RIDGE:=Vector2(3300.,-3600.)
const FIELD:=Vector2(-3300.,0.)
const UP:=Vector3.UP
const STEP:=6.
const DARK:=Color("3c4547")
const IVORY:=Color("dad6c6")
var material:=ShaderMaterial.new()
# Immutable 101 x 201 height samples, shared across all fifty ridge cells.
# The worker owns the array until joined. It never touches Nodes or the GPU.
var grid:=PackedFloat32Array()
var grid_job:=-1

func prepare_grid()->void:
	var data:=PackedFloat32Array()
	data.resize(101*201)
	for z in 201:
		for x in 101:
			data[z*101+x]=raised(RIDGE+Vector2(x-50,z-100)*STEP)
	grid=data

func anticipate(q:Vector2)->void:
	if grid_job>=0 or not grid.is_empty():return
	if q.distance_squared_to(RIDGE)<1500.*1500.:
		grid_job=WorkerThreadPool.add_task(prepare_grid,false,"Cloud Pass heights")

func join_grid()->void:
	if grid_job<0:return
	WorkerThreadPool.wait_for_task_completion(grid_job)
	grid_job=-1

func sample_grid(p:Vector2)->float:
	if grid_job>=0 or grid.is_empty():return raised(p)
	var k:=Vector2i(((p-RIDGE)/STEP).round())+Vector2i(50,100)
	if k.x<0 or k.y<0 or k.x>100 or k.y>200:return raised(p)
	return grid[k.y*101+k.x]

static func kind(q:Vector2)->int:
	var d:=(q-RIDGE).abs()
	if d.x<300. and d.y<600.:return 1
	d=(q-FIELD).abs()
	return 2 if d.x<300. and d.y<600. else 0

static func bend(z:float)->float:
	var t:=clampf((-z-3000.)/1200.,0.,1.)
	return sin(t*TAU*3.)*161.*smoothstep(0.,.15,t)*smoothstep(0.,.15,1.-t)

static func route(z:float)->Vector2:
	return Vector2(RIDGE.x+bend(z),z)

static func lateral(p:Vector2)->float:
	var slope:=(bend(p.y+1.)-bend(p.y-1.))*.5
	return (p.x-RIDGE.x-bend(p.y))/sqrt(1.+slope*slope)

static func raised(p:Vector2)->float:
	var d:=(p-RIDGE).abs()
	var edge:=smoothstep(12.,115.,minf(300.-d.x,600.-d.y))
	if edge==0.:return 0.
	var distance:=lateral(p)
	var strip:=absf(distance)
	var ridge_detail:=absf(sin(.074*p.x-.051*p.y)+.45*sin(.143*p.x+.11*p.y))
	var mass:=28.+ridge_detail*6.+.93*sin(.31*p.x+.17*p.y)+14.*sin(p.x*.041+p.y*.014)+8.*cos(p.y*.087)+3.*sin(p.x*.136-p.y*.081)
	var crest:=46.*sin(PI*clampf((-p.y-3000.)/1200.,0.,1.))
	var bank:=sin((p.y+3000.)*.015708)*clampf(distance,-10.,10.)*.03
	return edge*(crest+bank+mass*smoothstep(12.,76.,strip))

static func level(world:Node3D,p:Vector2)->float:
	if kind(p)!=1:return world.height(p.y)
	# Follow the identical triangle split used by Geometry.quad.
	var a:Vector2=(p/STEP).floor()*STEP
	var f:Vector2=(p-a)/STEP
	var b:=a+Vector2.ONE*STEP
	var c:=Vector2(b.x,a.y) if f.x>f.y else Vector2(a.x,b.y)
	var relief:=raised(a)*(1.-maxf(f.x,f.y))+raised(b)*minf(f.x,f.y)+raised(c)*absf(f.x-f.y)
	return world.height(p.y)+relief

static func road(p:Vector2)->bool:
	if kind(p)==1:
		var rel:=(p-RIDGE).abs()
		return absf(lateral(p))<6. or rel.x>291. or rel.y>591.
	return absf(p.x-FIELD.x)<21. or absf(p.y)<10. or absf(p.y)>590. or absf(p.x-FIELD.x)>290.

func setup(g:RefCounted)->void:
	material.shader=preload("res://world/trips.gdshader")
	for key in ["pavement","field"]:
		material.set_shader_parameter(key,g.mats.avenue.get_shader_parameter(key))
	material.set_shader_parameter("crags",preload("res://assets/tex/coast_land_rocks_01_diff_1k.jpg"))
	material.set_shader_parameter("rock_ao",preload("res://assets/tex/coast_land_rocks_01_ao_1k.jpg"))
	material.set_shader_parameter("rock_normal",preload("res://assets/tex/coast_land_rocks_01_nor_gl_1k.jpg"))
	material.set_shader_parameter("rock_rough",preload("res://assets/tex/coast_land_rocks_01_rough_1k.jpg"))
	g.mats["trips"]=material

func build(world:Node3D,node:Node3D,c:Vector2i,q:Vector2,zone:int)->void:
	var g:RefCounted=world.g
	var rng:=RandomNumberGenerator.new()
	rng.seed=78191+c.x*1229+c.y*17
	if zone==2:
		airfield(world,node,c,q)
	else:
		if grid_job>=0 and WorkerThreadPool.is_task_completed(grid_job):join_grid()
		# Reuse grid vertices within each streamed patch. Edges are integer-aligned.
		var rows:=PackedVector3Array()
		for z in 21:
			for x in 21:
				var at:=q-Vector2.ONE*60.+Vector2(x,z)*STEP
				rows.append(world.surface(at,sample_grid(at)))
		for z in 20:
			for x in 20:
				var i:=z*21+x
				g.quad("trips",rows[i],rows[i+21],rows[i+22],rows[i+1])
		for j in 15:
			var z:=q.y-56.+j*8.
			var pos:=route(z)
			if absf(pos.x-q.x)>=60. or absf(z-RIDGE.y)>570.:continue
			var slope:=(bend(z+1.)-bend(z-1.))*.5
			for side in [-1.,1.]:
				var edge:=pos+Vector2(side*7.2*sqrt(1.+slope*slope),0.)
				var foot:Vector3=world.point(edge,level(world,edge))
				g.box("stripe",foot+UP*.43,Vector3(.14,.92,.14),IVORY)
				g.box("stripe",foot+UP*.75,Vector3(.15,.19,.15),DARK)
				if j==6 and absf(slope)<.5 and side*bend(z)>0.:
					world.signboard(node,foot+UP*1.8,"‹ ‹ ‹" if side>0. else "› › ›",0.)
					g.rod("metal",foot,foot+UP*1.8,.053,.053,DARK,5)
		var grove:=MultiMesh.new()
		grove.transform_format=MultiMesh.TRANSFORM_3D
		grove.mesh=world.Neighborhood.mesh("tree_pine_far" if world.low else "tree_pine")
		grove.instance_count=38 if world.low else 56
		var previous_tree:=q
		if not world.low:world.verge.prepare()
		var used:=0
		for j in grove.instance_count:
			var at:=q+Vector2(rng.randf_range(-56.,56.),rng.randf_range(-56.,56.))
			if used>0 and j%3!=0:
				at=previous_tree+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(4.8,10.2)
			if world.tile(at)!=c or not world.Settlements.vacant(world,c,at,Vector2.ONE*2.8):continue
			if absf(lateral(at))<11. or absf(at.x-RIDGE.x)>286. or absf(at.y-RIDGE.y)>586.:continue
			var foot:Vector3=world.point(at,level(world,at)-.62)
			if j%9==0:
				var stone:=rng.randf_range(2.1,3.4)
				if world.low:g.ball("boulder",foot,stone,Color("bdb1a1"),7,4,Vector3(1.,.92,1.))
				else:world.verge.add("rock",foot,j+at.y,stone)
				world.block(c,at,Vector2.ONE*stone*.89)
			else:
				var size:=rng.randf_range(.83,1.93)
				grove.set_instance_transform(used,Transform3D(Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*size),foot))
				world.block(c,at,Vector2.ONE*.31)
				used+=1
				previous_tree=at
		if not world.low:
			var prior_reach:float=world.verge.reach
			world.verge.reach=122.
			world.verge.flush(node)
			world.verge.reach=prior_reach
		grove.visible_instance_count=used
		var forest:=MultiMeshInstance3D.new()
		forest.multimesh=grove
		forest.visibility_range_end=131. if world.low else 164.
		node.add_child(forest)
		if not world.low:world.Neighborhood.lod(forest)
		world.undergrowth(node,c,grove,used,true)
	var finish_z:=(580. if zone==1 else 500.)*signf(q.y-(RIDGE.y if zone==1 else 0.))
	var gate_x:=route(finish_z+RIDGE.y).x if zone==1 else FIELD.x
	var gate_z:=finish_z+(RIDGE.y if zone==1 else 0.)
	if absf(q.x-gate_x)<60. and absf(q.y-gate_z)<60.:
		for side in [-1.,1.]:
			var edge:=Vector2(gate_x+side*(7. if zone==1 else 23.),gate_z)
			var at:Vector3=world.point(edge,level(world,edge))
			g.rod("metal",at,at+UP*5.,.088,.044,DARK,6)
			var colour:=Color("ffa72f") if finish_z>0. else Color("36b8b3")
			g.box("stripe",at+UP*3.3,Vector3(.92,3.25,.051),colour)
			g.box("stripe",at+UP*2.1,Vector3(.93,.22,.06),IVORY)
			if side>0.:world.signboard(node,at+UP*5.45,"START" if finish_z>0. else "FINISH")
	var mesh:MeshInstance3D=g.finish(node,"Reserve")
	mesh.layers|=4

func airfield(world:Node3D,node:Node3D,c:Vector2i,q:Vector2)->void:
	var g:RefCounted=world.g
	var a:Vector3=world.surface(q-Vector2.ONE*60.)
	var b:Vector3=world.surface(q+Vector2.ONE*60.)
	g.quad("trips",a,Vector3(a.x,0.,b.z),b,Vector3(b.x,0.,a.z))
	var rel:=q-FIELD
	if absf(rel.x)<1.:
		for j in 6:
			for side in [-1.,1.]:
				var foot:Vector3=world.surface(q+Vector2(side*22.,j*20.-50.))
				if absf(foot.z)<13.:continue
				g.box("metal",foot+UP*.09,Vector3(.34,.18,.34),DARK)
				g.ball("bulb",foot+UP*.21,.13,IVORY,6,3)
		if absf(q.y)==540.:
			world.signboard(node,world.surface(q+Vector2(26.,0.),2.),"RAVEN FIELD   •   1 KM",PI if q.y<0. else 0.)
			g.rod("metal",world.surface(q+Vector2(26.,0.)),world.surface(q+Vector2(26.,0.),2.),.08,.08,DARK,6)
	if absf(rel.x)!=120.:return
	if rel.x>0. and q.y==300.:
		var tower:Vector3=world.surface(q-Vector2(48.,0.))
		world.block(c,world.flat(tower),Vector2.ONE*4.3)
		g.rod("kerb",tower,tower+UP*19.,4.3,2.85,IVORY,12)
		g.rod("metal",tower+UP*18.,tower+UP*20.4,3.2,6.4,DARK,12)
		g.rod("kerb",tower+UP*20.4,tower+UP*20.9,6.4,6.4,IVORY,12)
		g.rod("window",tower+UP*20.9,tower+UP*24.,5.2,6.25,Color("94bdcb98"),12)
		for j in 12:
			var axis:=Vector3(cos(j*TAU/12.),0.,sin(j*TAU/12.))
			g.rod("metal",tower+UP*20.9+axis*5.2,tower+UP*24.+axis*6.25,.105,.105,DARK,5)
		g.rod("metal",tower+UP*24.,tower+UP*24.6,6.8,6.8,DARK,12)
		g.rod("metal",tower+UP*24.6,tower+UP*30.,.16,.08,IVORY,6)
		g.ball("bulb",tower+UP*30.,.22,IVORY,5,3)
	if posmod(c.y,3)!=0:return
	var facing:=Basis(UP,-signf(rel.x)*PI*.5)
	var anchor:Vector3=world.surface(q-Vector2(signf(rel.x)*39.,0.))
	g.box("metal",anchor+UP*5.,Vector3(42.,10.,36.),Color("828b8d"),facing)
	world.block(c,world.flat(anchor),Vector2(18.,21.))
	for j in 12:
		var angle:=j*PI/12.
		var v:=Vector3(cos(angle)*21.,sin(angle)*8.,0.)
		var w:=Vector3(cos(angle+PI/12.)*21.,sin(angle+PI/12.)*8.,0.)
		var peak:=anchor+UP*10.
		var e:=facing.z*18.3
		g.quad("metal",peak+facing*v+e,peak+facing*w+e,peak+facing*w-e,peak+facing*v-e,IVORY)
		for s in [-1.,1.]:g.tri("metal",peak+e*s,peak+facing*v+e*s,peak+facing*w+e*s,IVORY)
	var front:=anchor+facing.z*18.1
	for k in 8:
		var door:=front+facing.x*(k-3.5)*4.4
		g.box("metal",door+UP*4.64,Vector3(4.32,9.3,.17),DARK,facing)
		g.box("window",door+UP*7.+facing.z*.1,Vector3(4.1,1.2,.12),Color("96abcd98"),facing)
	world.signboard(node,front+UP*11.6+facing.z*.4,"HANGAR   %02d"%posmod(c.y+11,20),facing.get_euler().y)
