extends RefCounted

# World coordinates in metres. The historic plaza, the airfield approach and
# the Shivghat waterfront have fixed local landmarks.
const TOWNS:=[Vector2(-2640,-2400),Vector2(-240,-2040),Vector2(2160,-2400),
	Vector2(-2400,0),Vector2.ZERO,Vector2(2520,120),
	Vector2(-2760,2400),Vector2(-120,2760),Vector2(2640,2280),
	Vector2(-2640,-4800),Vector2(0,-4800),Vector2(2400,-4800)]
# West to east or north to south. Third number selects the course of the
# valley. The east-west roads cross eight distinct river basins.
const LINKS:=[[9,10,120],[10,11,-120],[0,1,-120],[1,2,120],
	[3,4,120],[4,5,-120],[6,7,-120],[7,8,120],
	[9,0,-174],[10,1,78],[11,2,114],[0,3,-185],[1,4,146],
	[2,5,183],[3,6,163],[4,7,-216],[5,8,-155]]
const TITLES:=["Cedar Viaduct","Temple Water","Orchard Lake","Copper Narrows",
	"Lemon Sound","Lotus Lake","Laguna Inlet","Crown Bay","Pine Run","Summit Cut",
	"Boulder Pass","Palm Road","Meridian Way","East Ridge","Garden Way","Harbour Road","Mesa Trail"]
const Lanes=preload("res://world/lanes.gd")
const STEP:=120.
const EAST:=Vector2(120.,0.)
const SOUTH:=Vector2(0.,120.)
const HUB:=Vector2(120.,120.)
var paths:Array[PackedVector2Array]=[]
var samples:Dictionary={}
var cells:Dictionary={}
var lake_tiles:Dictionary={}
var basins:Dictionary={}
var graph:=AStar2D.new()
var junctions:Dictionary={}
var last_start:=-1
var last_end:=-1
var cached:=PackedVector2Array()

static func nearest(q:Vector2)->int:
	var best:=INF
	var index:=0
	for i in TOWNS.size():
		var d:Vector2=(q-TOWNS[i]).abs()
		var cost:=maxf(d.x,d.y)+minf(d.x,d.y)*.18
		if cost<best:
			index=i
			best=cost
	return index

static func hub(i:int)->Vector2:return TOWNS[i]+HUB
static func tile(p:Vector2)->Vector2i:return Vector2i((p/STEP).floor())

func node_at(p:Vector2)->int:
	if not junctions.has(p):
		var index:=junctions.size()
		graph.add_point(index,p)
		junctions[p]=index
	return junctions[p]

func index_span(a:Vector2,b:Vector2,k:int,j:int)->void:
	var key:=tile((a+b)*.5)
	if not cells.has(key):cells[key]=[]
	cells[key].append(Vector2i(k,j))
	var lo:=tile(a.min(b)-Vector2.ONE*28.)
	var hi:=tile(a.max(b)+Vector2.ONE*28.)
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var cell:=Vector2i(x,y)
			if not samples.has(cell):samples[cell]=[]
			samples[cell].append(Vector2i(k,j))

func add_path(line:PackedVector2Array)->void:
	var k:=paths.size()
	paths.append(line)
	for j in line.size()-1:
		index_span(line[j],line[j+1],k,j)
		graph.connect_points(node_at(line[j]),node_at(line[j+1]))

func build(world)->void:
	graph.reserve_space(6000)
	for n in TOWNS.size():
		var r:=int(world.radius(n)/STEP)
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var p:Vector2=TOWNS[n]+Vector2(x,y)*STEP
				for axis:Vector2 in [EAST,SOUTH]:
					var end:=p+axis
					if (axis==EAST and x==r) or (axis==SOUTH and y==r):continue
					if p==world.CLOCK or end==world.CLOCK:continue
					graph.connect_points(node_at(p),node_at(end))
	for k in LINKS.size():
		var link:Array=LINKS[k]
		var horizontal:=k<8
		var axis:=Vector2.RIGHT if horizontal else Vector2.DOWN
		var side:=Vector2.DOWN if horizontal else Vector2.RIGHT
		var a:Vector2=hub(link[0])+axis*(world.radius(link[0])-STEP)
		var b:Vector2=hub(link[1])-axis*(world.radius(link[1])+STEP)
		var length:float=(b-a).dot(axis)
		var rise:float=(b-a).dot(side)
		var mid:=((a+b)*.5).snapped(Vector2.ONE*STEP)+side*float(link[2])
		var ridge:float=(mid-a).dot(side)
		var half:float=(mid-a).dot(axis)
		if horizontal:
			basins[k]=mid
			for dx in [-1,0]:
				for dy in [-1,0]:lake_tiles[tile(mid)+Vector2i(dx,dy)]=k
		var line:=PackedVector2Array()
		for j in range(roundi(length/12.)+1):
			var d:=j*12.
			var t:=d/length
			var shift:=rise*smoothstep(0.,1.,t)+float(link[2])*pow(sin(PI*t),2.)
			if horizontal:
				shift=ridge*smoothstep(0.,half-96.,d)+(rise-ridge)*smoothstep(half+96.,length,d)
			line.append(a+axis*d+side*shift)
		line[0]=a
		line[-1]=b
		add_path(line)
	# Feeder roads for the coastal descent, runway, stunt arena and pass.
	for points in [[Vector2(-3120,-2400),world.COAST_EXIT],
			[Vector2(-2880,0),Vector2(-3000,0)],
			[Vector2(-480,360),Vector2(-1080,360),Vector2(-1080,900),Vector2(-1320,900)],
			[Vector2(2880,-4800),Vector2(3300,-4800),Vector2(3300,-4200)],
			[Vector2(2640,-2400),Vector2(3300,-2400),Vector2(3300,-3000)]]:
		var spur:=PackedVector2Array()
		for j in points.size()-1:
			var start:Vector2=points[j]
			var stop:Vector2=points[j+1]
			var count:=ceili(start.distance_to(stop)/12.)
			for l in count:spur.append(start.lerp(stop,float(l)/count))
		spur.append(points[-1])
		add_path(spur)

func closest(at:Vector2)->Vector2i:
	var best:=INF
	var result:=Vector2i(-1,-1)
	for seg:Vector2i in samples.get(tile(at),[]):
		var line:=paths[seg.x]
		var d:=at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,line[seg.y],line[seg.y+1]))
		if d<best:
			best=d
			result=seg
	return result

func on_road(at:Vector2,margin:float=10.)->bool:
	for seg:Vector2i in samples.get(tile(at),[]):
		var line:=paths[seg.x]
		if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,line[seg.y],line[seg.y+1]))<margin*margin:return true
	return false

func basin(at:Vector2)->Vector2:
	return basins.get(lake_tiles.get(tile(at),-1),Vector2.INF)

func depth(at:Vector2)->float:
	var lake:=basin(at)
	if not lake.is_finite():return 0.
	var d:=(at-lake).abs()
	if d.y<=10. and d.x<=60.:return 0.
	return 3.2*clampf((60.-d.x)/24.,0.,1.)*clampf((120.-d.y)/36.,0.,1.)

func directions(world:Node3D,at:Vector2,goal:Vector2)->PackedVector2Array:
	if graph.get_point_count()==0:build(world)
	var start:int=junctions.get(at.snapped(Vector2.ONE*STEP),-1)
	var seg:=closest(at)
	if seg.x>=0:
		var line:=paths[seg.x]
		var j:=seg.y
		if at.distance_squared_to(line[j+1])<at.distance_squared_to(line[j]):j+=1
		if start<0 or graph.get_point_position(start).distance_to(at)>line[j].distance_to(at):start=junctions[line[j]]
	if start<0:start=graph.get_closest_point(at)
	var finish:int=graph.get_closest_point(goal) if last_end<0 or goal!=cached_goal else last_end
	if last_start!=start or last_end!=finish or cached_goal!=goal:
		last_start=start
		last_end=finish
		cached_goal=goal
		cached=graph.get_point_path(start,finish)
		if cached.size()>0 and cached[-1]!=goal:cached.append(goal)
	var path:=PackedVector2Array([at])
	for i in cached.size():
		var p:=cached[i]
		if i==0 and cached.size()>1:
			var next:=cached[1]
			if (at-p).dot(next-p)>0. and at.distance_to(Geometry2D.get_closest_point_to_segment(at,p,next))<13.:
				continue
		if i>0 and p.x==cached[i-1].x and absf(p.y-cached[i-1].y)>110.:
			var town:int=world.nearest(p)
			var hub:=Lanes.origin(world,town)
			var prev:=cached[i-1]
			if hub.x==p.x and minf(p.y,prev.y)>=hub.y-240. and maxf(p.y,prev.y)<=hub.y:
				for j in range(1,12):
					var z:=lerpf(prev.y,p.y,j/12.)
					if i==1 and (z-at.y)*(p.y-prev.y)<0.:continue
					path.append(Vector2(p.x+Lanes.bend(town,hub.y-z),z))
		if p.distance_squared_to(path[-1])>.01:path.append(p)
	return path

var cached_goal:=Vector2.INF
