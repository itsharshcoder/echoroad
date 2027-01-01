extends RefCounted

const UP:=Vector3.UP
const COLORS:=[Color("a9452c"),Color("467b85"),Color("237061"),Color("944239"),
	Color("cb892b"),Color("516181"),Color("267487"),Color("846147")]
var pavement:=ShaderMaterial.new()

func setup(g:RefCounted)->void:
	pavement.shader=preload("res://world/highway.gdshader")
	pavement.set_shader_parameter("paving",preload("res://assets/tex/asphalt_02_diff_1k.jpg"))
	pavement.set_shader_parameter("normal_tex",preload("res://assets/tex/asphalt_02_nor_gl_1k.jpg"))
	g.mats["intercity"]=pavement

# Terrain and wheel heights use the same piecewise-linear basin profile.
func basin_floor(world:Node3D,p:Vector2,mid:Vector2)->Vector3:
	var d:=(p-mid).abs()
	var depth:=3.2*clampf((60.-d.x)/24.,0.,1.)*clampf((120.-d.y)/36.,0.,1.)
	return world.surface(p,-depth)

func lake(world:Node3D,node:Node3D,c:Vector2i,k:int)->void:
	var mid:Vector2=world.roads.basins[k]
	var g:RefCounted=world.g
	var west:=Vector2(c).x*120.
	var north:=Vector2(c).y*120.
	for i in 10:
		var z:=north+i*12.
		for j in 10:
			var p:=Vector2(west+j*12.,z)
			g.quad_uv("avenue",basin_floor(world,p,mid),basin_floor(world,p+Vector2(0,12),mid),basin_floor(world,p+Vector2(12,12),mid),basin_floor(world,p+Vector2(12,0),mid),mid,mid,mid,mid,Color.BLACK)
		var x:=maxf(west,mid.x-58.)
		var end:=minf(west+120.,mid.x+58.)
		g.quad("current",world.surface(Vector2(x,z),-1.94),world.surface(Vector2(x,z+12.),-1.94),world.surface(Vector2(end,z+12.),-1.94),world.surface(Vector2(end,z),-1.94))
	var water:=g.finish(node,"Water and sloping banks")
	water.layers=1
	var side:=signf(west+60.-mid.x)
	var bank:=signf(north+60.-mid.y)
	var center:Vector3=world.surface(mid)
	var rail:=center+Vector3(side*30.,.52,bank*9.94)
	var tint:Color=COLORS[k]
	g.box("stripe",rail-UP*.9-Vector3.BACK*bank*4.94,Vector3(60.,.75,10.02),Color("64666a"))
	g.box("stripe",rail-UP*.39,Vector3(60.,.39,.56),Color("c9c6bd"))
	g.box("stripe",rail+UP*.52,Vector3(60.,.16,.22),tint)
	world.block(c,world.flat(rail),Vector2(30.,.32))
	for j in 12:
		var post:Vector3=rail+Vector3.RIGHT*(j*5.-27.5)
		g.box("stripe",post,Vector3(.15,1.1,.16),tint)
	var height:=7.+(k%3)*2.
	var pier:=center+Vector3(side*34.,0.,bank*10.35)
	g.box("stripe",pier+UP*(height*.5-2.),Vector3(1.1,height+4.,1.),tint)
	g.box("stripe",pier+UP*height,Vector3(1.34,.32,1.28),Color("f6e2b4"))
	if k%2==0:
		for j in 6:
			var base:=center+Vector3(side*(3.+j*10.),1.1,bank*10.)
			g.rod("stripe",pier+UP*(height-.35),base,.068,.068,Color("e9dec8"),5)
	else:
		for j in 6:
			var a:=center+Vector3(side*j*10.,1.1,bank*10.)
			var b:=a+Vector3.RIGHT*side*10.
			var peak:=(a+b)*.5+UP*(2.5+sin((j+.5)*PI/6.)*2.)
			g.rod("stripe",a,peak,.16,.16,tint,5)
			g.rod("stripe",peak,b,.16,.16,tint,5)

func offset(line:PackedVector2Array,i:int)->Vector2:
	var t:=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
	return Vector2(-t.y,t.x)*10.

func build(world:Node3D,node:Node3D,c:Vector2i)->void:
	var network:RefCounted=world.roads
	var g:RefCounted=world.g
	for seg:Vector2i in network.cells.get(c,[]):
		var points:PackedVector2Array=network.paths[seg.x]
		var j:=seg.y
		var a:=points[j]
		var b:=points[j+1]
		var x:=offset(points,j)
		var y:=offset(points,j+1)
		var s:=j*12.
		g.quad_uv("intercity",world.surface(a-x,.046),world.surface(a+x,.046),world.surface(b+y,.046),world.surface(b-y,.046),Vector2(-10,s),Vector2(10,s),Vector2(10,s+12.),Vector2(-10,s+12.))
		if seg.x>=network.LINKS.size():continue
		if j==7 or j==points.size()-9:
			var sign_dir:=1. if j==7 else -1.
			var town:int=network.LINKS[seg.x][1 if sign_dir>0. else 0]
			var at:=a+x*sign_dir*1.46
			var angle:=atan2(a.x-b.x,a.y-b.y)+(PI if sign_dir<0. else 0.)
			world.route_board(node,c,at,angle,world.NAMES[town]+"  >")
		if j%4==0 and not world.low and not network.lake_tiles.has(c):
			var post:Vector3=world.surface(a+x*(1.16 if j%8==0 else -1.16))
			g.box("stripe",post+UP*.43,Vector3(.12,.86,.12),Color("f4edce"))
			g.box("stripe",post+UP*.68,Vector3(.14,.18,.14),Color("bc642d"))
