extends RefCounted

# Build junctions from the same 120 m city blocks and 600 m highways as
# avenue.gdshader. Approaches are directed along streets, never through lots.
const Lanes=preload("res://world/lanes.gd")
const STEP:=120.
const EAST:=Vector2(120.,0.)
const SOUTH:=Vector2(0.,120.)
var graph:=AStar2D.new()
var junctions:Dictionary={}
var last_start:=-1
var last_end:=-1
var cached:=PackedVector2Array()

func node_at(p:Vector2)->int:
	if not junctions.has(p):
		var index:=junctions.size()
		graph.add_point(index,p)
		junctions[p]=index
	return junctions[p]

func build(world:Node3D)->void:
	graph.reserve_space(6200)
	for x in range(-33,34):
		for y in range(-53,34):
			var p:=Vector2(x,y)*STEP
			for axis:Vector2 in [EAST,SOUTH]:
				var end:=p+axis
				var mid:=p+axis*.5
				var town:int=world.nearest(mid)
				var rel:Vector2=(mid-world.centre(town)).abs()
				var main:=posmod(y if axis==EAST else x,5)==0
				if not main and maxf(rel.x,rel.y)>world.radius(town):continue
				if world.Trips.kind(mid)!=0 or world.stunts.contains(mid):continue
				if p==world.CLOCK or end==world.CLOCK:continue
				if axis==SOUTH and p.x>2537. and p.x<2623. and p.y< -4320. and end.y> -5280.:continue
				graph.connect_points(node_at(p),node_at(end))

func directions(world:Node3D,at:Vector2,goal:Vector2)->PackedVector2Array:
	if graph.get_point_count()==0:build(world)
	var start:int=junctions.get(at.snapped(Vector2.ONE*STEP),-1)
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
		if i>0 and p.x==cached[i-1].x:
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
