extends Node3D
# The atlas is independent of the race spline. Tiles share materials, never collision state.
const District=preload("res://world/districts.gd")
const Settlements=preload("res://world/settlements.gd")
var stunts:=preload("res://world/stunts.gd").new()
const Neighborhood=preload("res://world/neighborhood.gd")
const Lanes=preload("res://world/lanes.gd")
var lanes:=Lanes.new()
const Geo=preload("res://core/geometry.gd")
const CELL:=120.
const EDGE:=4200.
const Boundary=preload("res://world/boundary.gd")
var damage_fx:=preload("res://world/fractures.gd").new()
var coast:=Boundary.new()
const Trips=preload("res://world/trips.gd")
var trips:=Trips.new()
const Bharat=preload("res://world/bharat.gd")
var detail:=preload("res://world/detail_kit.gd").new()
var sprint:=preload("res://missions/sprint.gd").new()

# The river bed follows the same linear grade as the water mesh.
func river_depth(at:Vector2)->float:
	if roads.lake_tiles.has(tile(at)):return roads.depth(at)
	if at.x<2537. or at.x>2623. or at.y< -5280. or at.y>=-4320.:return 0.
	var z:=floorf(at.y/120.)*120.
	var t:=at.y-z
	if t<=10. or t>=110.:return 0.
	# Depth below the bank, independent of curvature in the surrounding terrain.
	return 2.48*smoothstep(0.,8.,43.-absf(at.x-2580.))

func river_bed(at:Vector2,depth:float)->float:
	if roads.lake_tiles.has(tile(at)):return height(at.y)-depth
	var z:=floorf(at.y/120.)*120.
	var bank:=lerpf(height(z+10.),height(z+110.),(at.y-z-10.)*.01)
	return bank-depth

const COAST_EXIT:=Vector2(-3960.,-2400.)
const BRIDGE:=Vector2(2670.,-4797.)
var sidewalks:Dictionary={}
func curb_height(at:Vector2)->float:
	if low:return 0.
	var town:=nearest(at)
	var rel:=at-Lanes.origin(self,town)
	var d:=-rel.y
	if d>0. and d<240. and absf(rel.x)<120.:
		var t:=fposmod(d,120.)
		var side:=signf(rel.x-Lanes.bend(town,d))
		if t<14. or t>106. or (side==Lanes.branch(town,d) and absf(t-60.)<6.):return 0.
		var inset:=side*(rel.x-Lanes.curb(town,d,side))
		return .135 if inset>=0. and inset<=5. else 0.
	if not sidewalks.has(tile(at)):return 0.
	var local:=(at-Vector2(tile(at))*CELL-Vector2(60,60)).abs()
	if local.y>49.:return 0.
	return .119*smoothstep(45.8,46.5,local.x)*(1.-smoothstep(50.9,51.6,local.x))*(1.-smoothstep(48.,49.,local.y))

func wheel_ground(at:Vector2)->float:
	var depth:=river_depth(at)
	if depth>0.:return river_bed(at,depth)
	if Boundary.margin(at)<120.:
		if Boundary.pier(at):return .24*clampf((at.x-4134.)/6.,0.,1.)
		return Boundary.altitude(self,at)
	return Trips.level(self,at)+maxf(curb_height(at),road_lift(at))
const CLOCK:=Vector2(-120.,-4800.)
var solana:=preload("res://world/solana.gd").new()
var homes:=preload("res://world/residences.gd").new()
var life:=preload("res://world/street_life.gd").new()
var crossing:=preload("res://world/crossings.gd").new()
var verge:=preload("res://world/verge.gd").new()
var bazaar:=preload("res://world/bazaar.gd").new()

static func radius(n:int)->float:
	return 960. if n==10 else 480.

const UP:=Vector3.UP
const NAMES:=["Pinecrest","Bellavista","Ironbridge","Solana","Aurelia","Red Mesa","Laguna","Port Azure","Kingswell","Devgarh","Doonpur","Shivghat"]
const PLACES:=["Forest lodge","Observatory","Freight terminal","Palm court","Central exchange","Copper works","Garden pavilion","Marina market","Grand hotel","Cedar Ridge","Ghanta Bazaar","Riverbend Plaza"]
const FUELS:=["Evergreen","Summit","Forge","Suncrest","Meridian","Copperline","Lagoon","Harbour","Crown","Cedar Pass","Doon Valley","Riverbend"]
const TONES:=["8c7257","b5b8b4","784737","cb9366","75929a","a86e50","92a985","449097","bda078","997759","cb8662","db9761"]
const TASKS:=["Park in the gold bay","Drift in the marked yard","Checkpoint sprint","Intercity delivery","Reverse ramp","Drag race","Street circuit","VIP transfer","City shuttle","Speed traps"]
const PAY:=[40,75,120,185,135,80,165,250,145,105]
var streets:=preload("res://world/streets.gd").new()
var g:=Geo.new()
var fronts:=Geo.new()
var shadow_geo:=Geo.new()
var chunks:Dictionary={}
var obstacles:Dictionary={}
var forecourts:Dictionary={}
var palm:Mesh
var tree:Mesh
var station:Mesh
var station_pose:Transform3D
var marker:MeshInstance3D
var last:=Vector2i(999,999)
var destination:=4
const Trial=preload("res://missions/trials.gd")
var trial:Trial
var task:=-1
var goal:=Vector2(60,60)
var clock:=0.
var progress:=0.
var stage:=0
var route:Array[Vector2]=[]
var damage:=0
var parked:=0.
var low:=false
var asphalt:ShaderMaterial
var contacts:=preload("res://world/ground_contact.gd").new()
var shrubs:Mesh

# A continuous rise toward the northern ridge. Central plazas stay level.
static func elevation(z:float)->float:
	return 68.*smoothstep(3600.,4600.,-z)+47.*smoothstep(4810.,5330.,-z)+14.*smoothstep(5350.,5740.,-z)

static func height(z:float)->float:
	var key:=floorf(z/12.)*12.
	return lerpf(elevation(key),elevation(key+12.),(z-key)/12.)

static func surface(q:Vector2,offset:float=0.)->Vector3:
	return point(q,height(q.y)+offset)

func land_strip(a:Vector2,b:Vector2,tint:Color)->void:
	var town:=centre(nearest((a+b)*.5))
	g.quad_uv("avenue",surface(a),surface(Vector2(a.x,b.y)),surface(b),surface(Vector2(b.x,a.y)),town,town,town,town,tint)

func ground(q:Vector2,city:bool,lot:bool,river:bool,gardens:bool=false)->void:
	var corner:=q-Vector2(60,60)
	var tint:=Color(float(city),float(lot),float(gardens))
	if river:
		land_strip(corner,corner+Vector2(120,10),tint)
		land_strip(corner+Vector2(0,110),corner+Vector2(120,120),tint)
		for x in [0.,103.]:
			land_strip(corner+Vector2(x,10),corner+Vector2(x+17.,110),tint)
		var a:=surface(corner+Vector2(17,10),-1.94)
		var b:=surface(corner+Vector2(103,110),-1.94)
		g.quad("current",a,Vector3(a.x,b.y,b.z),b,Vector3(b.x,a.y,a.z))
	elif q.y< -3600.:
		for j in 10:land_strip(corner+Vector2(0,j*12),corner+Vector2(120,j*12+12),tint)
	else:land_strip(corner,corner+Vector2(120,120),tint)

const Routes=preload("res://world/routes.gd")
var bridges:=preload("res://world/viaducts.gd").new()
static func centre(i:int)->Vector2:return Routes.TOWNS[i]
static func nearest(q:Vector2)->int:return Routes.nearest(q)
static func tile(q:Vector2)->Vector2i:
	return Vector2i(floori(q.x/CELL),floori(q.y/CELL))
static func flat(q:Vector3)->Vector2:return Vector2(q.x,q.z)
static func point(q:Vector2,h:float=0.)->Vector3:return Vector3(q.x,h,q.y)

func setup(road:Node3D)->void:
	add_child(stunts)
	add_child(coast)
	coast.setup()
	coast.surf.set_shader_parameter("ripples",preload("res://assets/tex/coast_sand_01_nor_gl_1k.jpg"))
	g.mats=road.g.mats.duplicate()
	g.mats["current"]=road.river_mat
	roads.build(self)
	bridges.setup(g)
	for id in ["dry_river_pebbles","brown_mud_leaves_01","japanese_cedar_planks"]:
		var mat:=ORMMaterial3D.new()
		mat.albedo_texture=load("res://assets/lane/"+id+"_diff_1k.jpg")
		mat.orm_texture=load("res://assets/lane/"+id+"_arm_1k.jpg")
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*.56
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		g.mats[id]=mat
	add_child(life)
	add_child(crossing)
	crossing.clear()
	streets.init(self)
	lanes.setup(g)
	bazaar.setup()
	g.mats["market"]=bazaar.mat
	var flora:=preload("res://world/scenery.gd").new()
	flora.g=g
	flora.road=self
	flora.random.seed=616
	palm=flora.make_palm()
	tree=flora.make_tree(2)
	shrubs=flora.make_bush()
	var depot:=road.get_node("Bay Fuel") as MeshInstance3D
	station=depot.mesh
	station_pose=Transform3D(Basis(Vector3.UP,road.orient(62.).get_euler().y),road.pos(62.,-17.3,.035))
	asphalt=ShaderMaterial.new()
	asphalt.shader=preload("res://world/avenue.gdshader")
	asphalt.set_shader_parameter("pavement",load("res://assets/tex/asphalt_02_diff_1k.jpg"))
	asphalt.set_shader_parameter("field",load("res://assets/tex/leafy_grass_diff_1k.jpg"))
	g.mats["avenue"]=asphalt
	for pair in [["grass_normal","nor_gl"],["grass_rough","rough"],["grass_ao","ao"]]:
		asphalt.set_shader_parameter(pair[0],load("res://assets/tex/leafy_grass_"+pair[1]+"_1k.jpg"))
	trips.setup(g)
	for surface_mat in [asphalt,lanes.mat,trips.material]:
		surface_mat.set_shader_parameter("road_detail",not low)
		surface_mat.set_shader_parameter("grain_normal",preload("res://assets/tex/asphalt_02_nor_gl_1k.jpg"))
		surface_mat.set_shader_parameter("grain_rough",preload("res://assets/tex/asphalt_02_rough_1k.jpg"))
	g.mat("stripe","e6dfcb",.77)
	fronts.mats=g.mats
	shadow_geo.mats=g.mats
	g.mat("gold","f4ab45",.5,0,.52)
	for j in 56:
		var a:=Vector3.RIGHT.rotated(UP,j*TAU/56.)
		var b:=Vector3.RIGHT.rotated(UP,(j+1)*TAU/56.)
		g.quad("gold",a,b,b*.956,a*.956)
		if j%7==0:
			g.rod("gold",a,a+UP*1.38,.018,.009)
			g.rod("gold",a+UP*1.38,a*.92+UP*1.15,.021)
	marker=g.finish(self,"Destination")
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_detail(reduced:bool,q:Vector2)->void:
	if reduced==low:return
	low=reduced
	for surface_mat in [asphalt,lanes.mat,trips.material]:surface_mat.set_shader_parameter("road_detail",not low)
	for node in chunks.values():
		node.visible=false
		node.queue_free()
	chunks.clear()
	life.anchors.clear()
	obstacles.clear()
	sidewalks.clear()
	contacts.cells.clear()
	forecourts.clear()
	last=Vector2i(999,999)
	stream(q)

# Prebuild one hidden tile per interval, closest to the predicted lane first.
# Limit speculative work to a single extra row, including after sharp turns.
func anticipate(pos:Vector2,velocity:Vector2)->void:
	if velocity.length_squared()<4. or chunks.size()>=34 or tile(pos)!=last:return
	var future:=tile(pos+velocity*.85+velocity.normalized()*12.)
	var delta:=future-last
	if delta==Vector2i.ZERO:return
	if absf(velocity.x)>absf(velocity.y) and delta.x!=0:delta.y=0
	elif delta.y!=0:delta.x=0
	var side:=Vector2i(-delta.y,delta.x)
	for offset:int in [0,1,-1,2,-2]:
		var key:=last+delta*3+side*offset
		if chunks.has(key):continue
		build(key)
		chunks[key].visible=false
		break

func _exit_tree()->void:
	trips.join_grid()

func stream(q:Vector2)->void:
	var key:=tile(q)
	if last==key:return
	last=key
	trips.anticipate(q)
	if not low:preload("res://world/brick_row.gd").anticipate(q)
	coast.stream(Vector2(key)*CELL+Vector2.ONE*60.,low)
	var radius:=2
	for c:Vector2i in chunks.keys():
		if abs(c.x-key.x)>radius or abs(c.y-key.y)>radius:
			chunks[c].queue_free()
			chunks.erase(c)
			life.anchors.erase(c)
			obstacles.erase(c)
			sidewalks.erase(c)
			forecourts.erase(c)
	for x in range(-radius,radius+1):
		for z in range(-radius,radius+1):
			var c:=key+Vector2i(x,z)
			if not chunks.has(c):build(c)
			else:chunks[c].visible=true
	contacts.sync(self,key)

func block(c:Vector2i,q:Vector2,s:Vector2)->void:
	obstacles[c].append(Rect2(q-s,s*2.))

func signboard(parent:Node,p:Vector3,title:String,side:float=0.)->Label3D:
	var label:=Label3D.new()
	label.text=title.to_upper()
	label.position=p
	label.rotation.y=side
	label.font_size=60
	label.pixel_size=.011
	label.outline_size=3
	label.modulate=Color("fff1cc")
	label.visibility_range_end=54.
	parent.add_child(label)
	return label

func line(p:Vector3,w:float,d:float,tint:Color=Color.WHITE)->void:
	var a:=Vector3.RIGHT*w*.5
	var b:=Vector3.BACK*d*.5
	g.quad("stripe",p-a-b,p-a+b,p+a+b,p+a-b,tint)

func court(c:Vector2i,p:Vector3,parent:Node3D,n:int)->void:
	for j in 15:
		for s in [-1.,1.]:
			line(p+Vector3((j-7)*3.6,.014,s*41.),.124,6.3)
	for s in [-1.,1.]:
		line(p+Vector3(0,.014,s*44.1),50.5,.13)
		for j in 14:
			g.box("kerb",p+Vector3((j-6.5)*3.6,.073,s*44.7),Vector3(1.75,.15,.28))
	for j in 72:
		var a:=Vector3.RIGHT.rotated(UP,j*TAU/72.)
		var b:=Vector3.RIGHT.rotated(UP,(j+1)*TAU/72.)
		for r in [18.,29.]:
			if j%3!=0:g.quad("stripe",p+a*r+UP*.018,p+b*r+UP*.018,p+b*(r+.19)+UP*.018,p+a*(r+.19)+UP*.018,Color("d3a569"))
	# Distinct central landmark with a ribbed crown.
	var base:=p+Vector3(39,0,-22)
	var height:float=[12.,37.,22.,15.,54.,27.,11.,20.,43.,14.,23.,13.][n]
	tower(base,Vector2(7.,11.),height,n,2+n%3)
	if not low:
		var stop:=p+Vector3(-47.2,.025,22.)
		Neighborhood.place(parent,"bus_stop_shelter",stop,-PI*.5,68.)
		block(c,flat(stop),Vector2(1.26,2.62))
		Neighborhood.place(parent,"park_bench",stop-Vector3.BACK*6.,-PI*.5,47.)
		block(c,flat(stop)-Vector2(0,6.),Vector2(.42,.92))
		for j in 3:
			var tyres:=p+Vector3(46.,.013,3.+j*1.08)
			Neighborhood.place(parent,"tire_stack",tyres,0.,54.)
			block(c,flat(tyres),Vector2.ONE*.38)
	if n!=10:streets.spire(base+UP*height,n)
	block(c,flat(base),Vector2(7.,11.))
	signboard(parent,base+Vector3(-7.18,4.,0),PLACES[n],-PI*.5)
	var depot:=MeshInstance3D.new()
	depot.mesh=station
	depot.transform=Transform3D(Basis(UP,PI),p+Vector3(-37,.013,0))*station_pose.affine_inverse()
	depot.layers|=4
	depot.visibility_range_end=70. if low else 122.
	parent.add_child(depot)
	signboard(parent,p+Vector3(-40.83,4.57,0),FUELS[n]+" Fuel",-PI*.5)
	block(c,flat(p)+Vector2(-34.,0.),Vector2(6.,8.))

func tower(p:Vector3,s:Vector2,height:float,n:int,style:int,alley_side:float=0.,skyline_shadow:bool=false)->void:
	var hue:=posmod(roundi(p.x*7.+p.z*13.+height*31.),homes.PAINT.size())
	var finishes:=["86acb7","b6ccc6","c47564","728ca9","e5d8ba","789e91","aca0bc","e4b56d","577681","e0e4da"]
	var tint:=Color(finishes[posmod(hash(Vector2i(roundi(p.x),roundi(p.z))),finishes.size())])
	var tone:=Color(District.COLORS[n][hue%2]).lerp(tint,.48+style*.075)
	var steps:=3 if style>1 and not low else 1
	var radius:=minf(s.x,s.y)*(.09 if n in [9,10,11] else (.12+.105*style if n in [1,3,4,6,7] else .075+.046*style))
	var rim:Array[Vector3]=[]
	for i in 4:
		var a:=i*PI*.5
		var pos:=Vector3(signf(cos(a+.7))*(s.x-radius),0.,signf(sin(a+.7))*(s.y-radius))
		for j in steps+1:
			var t:=a+PI*.5*j/steps
			rim.append(pos+Vector3(cos(t),0,sin(t))*radius)
	var floors:=maxi(1,roundi(height/3.36))
	var h:=UP*height
	var station_u:=0.
	for i in rim.size():
		var u:=rim[i]
		var v:=rim[(i+1)%rim.size()]
		var end:=station_u+u.distance_to(v)/float(District.WINDOW[n])
		g.quad_uv("loggia",p+v,p+u,p+u+h,p+v+h,Vector2(end,0),Vector2(station_u,0),Vector2(station_u,floors),Vector2(end,floors),Color(tone,(n+1)/16.))
		g.tri("stripe",p+h,p+h+v,p+h+u,tone.darkened(.27))
		for y in [0.,height-.38,3.12]:
			var a:Vector3=p+u*1.013+UP*y
			var b:Vector3=p+v*1.013+UP*y
			g.quad("stripe",b,a,a+UP*.39,b+UP*.39,tone.darkened(.34 if y<4 else .07))
		if i%(steps+1)==0:
			g.box("stripe",p+u+h*.5,Vector3(.43,height,.43),tone)
		station_u=end
	if not low and (alley_side!=0. or skyline_shadow):
		# Approximate the rounded silhouette, excluding small trim and windows.
		var inset:=radius*.35
		shadow_geo.box("stripe",p+UP*height*.5,Vector3(s.x*2.-inset,height,s.y*2.-inset))
	if not low:District.fronts(fronts,p,s,height,radius,n,style,tone,alley_side)
	District.crown(self,p,s,height,n,style,tone)

func build(c:Vector2i)->void:
	if not low:detail.prepare()
	build_cell(c)
	if not shadow_geo.batches.is_empty():
		var caster:=shadow_geo.finish(chunks[c],"Block shadows")
		caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if not fronts.batches.is_empty():
		var relief:=fronts.finish(chunks[c],"Facade relief")
		relief.visibility_range_end=92.
		relief.visibility_range_end_margin=6.
		relief.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not low:detail.flush(chunks[c])
	contacts.bake(c,obstacles[c])

# A two-post route board on the verge. Keep the same footprint for the
# visible supports and the collision grid, including on reduced detail.
func route_board(node:Node3D,c:Vector2i,site:Vector2,angle:float,title:String)->void:
	var frame:=Basis(UP,angle)
	var p:=surface(site,3.)
	for s in [-1.,1.]:
		var post:Vector3=p+frame.x*s*2.2
		g.box("stripe",post-UP*1.84,Vector3(.14,3.8,.14),Color("727d80"))
		block(c,flat(post),Vector2.ONE*.1)
	g.box("stripe",p,Vector3(6.5,1.4,.14),Color("e1eee7"),frame)
	g.box("stripe",p+frame.z*.085,Vector3(6.35,1.26,.05),Color("096363"),frame)
	var face:=signboard(node,p+frame.z*.14,title,angle)
	face.pixel_size=.008
	face.visibility_range_end=96.

func build_cell(c:Vector2i)->void:
	var node:=Node3D.new()
	add_child(node)
	chunks[c]=node
	sidewalks.erase(c)
	obstacles[c]=[]
	forecourts[c]=[]
	var q:=Vector2(c)*CELL+Vector2(60,60)
	var shore:=Boundary.margin(q)
	if shore<0.:return
	if shore<120.:
		coast.cliff(self,node,q)
		return
	if stunts.tile(self,node,q):return
	var zone:=Trips.kind(q)
	if zone!=0:
		trips.build(self,node,c,q,zone)
		return
	var p:=surface(q)
	var n:=nearest(q)
	var rel:=q-centre(n)
	var city:=maxf(absf(rel.x),absf(rel.y))<radius(n)
	var hub:=Lanes.origin(self,n)
	var local:=q-hub
	if absf(local.x)<120. and local.y<0. and local.y> -240.:
		if not low:verge.prepare()
		lanes.build(self,node,c,hub,n,local)
		return
	var lot:=rel==Vector2(60,60)
	var corridor:=roads.samples.has(c)
	if roads.lake_tiles.has(c):
		bridges.lake(self,node,c,roads.lake_tiles[c])
		bridges.build(self,node,c)
		g.finish(node,"Lake viaduct").layers|=4
		return
	if corridor:bridges.build(self,node,c)
	if c==tile(COAST_EXIT+Vector2(30.,14.)):
		route_board(node,c,COAST_EXIT+Vector2(30.,14.),PI*.5,"Coast  /  30 m")
	elif c==tile(BRIDGE-Vector2(210.,-10.)):
		route_board(node,c,BRIDGE-Vector2(210.,-10.),-PI*.5,"Shivghat Bridge")
	var old_town:=n==10 and absf(rel.x)<480. and absf(rel.y)<480. and not lot
	var rng:=RandomNumberGenerator.new()
	rng.seed=9881+c.x*2113+c.y
	var river:=c.x==21 and c.y>=-44 and c.y< -36
	var residential:=city and not river and not low and not old_town and not lot and (absf(rel.y)==300. or (absf(rel.x)>=180. and posmod(c.x*7+c.y,3)==1))
	var garden_lane:=residential and absf(rel.x)==60. and rel.y==300. and n in [1,3,5,6,7,8]
	if garden_lane:verge.prepare()
	elif not low and (city or river):verge.dress(self,node,c,p,city,river,lot,residential)
	if old_town:bazaar.block(self,node,c,p)
	elif city and not river and not low and not residential:
		streets.streets(c,node,p,n,lot)
		var front:=g.finish(node,"Shopfronts")
		front.layers|=4
		front.visibility_range_end=125.
		front.visibility_range_end_margin=10.
	if city and not (low or old_town or garden_lane or river or lot):
		streets.pavement(p)
		sidewalks[c]=true
	ground(q,city,lot,river,residential)
	if not low and not river and (city or not corridor):g.finish_pavement(node,"avenue")
	if river:
		# Keep the sampling surface out of its own reflection capture.
		var bank:=g.finish(node,"Waterline")
		bank.layers=1
		streets.crossing(c,p)
	if lot: court(c,p,node,n)
	elif garden_lane:solana.build(self,node,c,p,rel,n)
	elif residential:homes.district(self,c,p,n)
	elif old_town:
		pass
	elif city and not river:
		var entries:Array=[]
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				var pos:=p+Vector3(x*25.,0.,z*25.)
				var s:=Vector2(rng.randf_range(9.,13.6),rng.randf_range(10.,13.8))
				var high:float=District.HEIGHT[n]
				pos.y=height(pos.z)
				var h:=rng.randf_range(8.,high)
				if pos.z< -3600.:
					g.box("kerb",pos-UP*1.22,Vector3(s.x*2.,3.5,s.y*2.))
				var style:=rng.randi_range(0,4)
				if not low and x==1. and z==-1. and posmod(c.x*3+c.y+n,4)!=0 and absf(height(pos.z+9.)-height(pos.z-9.))<.2:
					var selection:=posmod(c.x+3*c.y+n,7)
					var shop_id:String=Bharat.SHOPS[selection] if selection%2==0 else Bharat.HOMES[n]
					g.box("cobble",pos,Vector3(19.,.18,20.),Color("a3998e"))
					Bharat.place(self,c,shop_id,pos+UP*.094,Basis.IDENTITY)
					Bharat.frontage(self,c,pos,shop_id,selection)
					var hydrant:=pos+Vector3(-8.8,.09,9.)
					Neighborhood.place(node,"fire_hydrant",hydrant,PI*.4,52.)
					block(c,flat(hydrant),Vector2.ONE*.21)
					continue
				tower(pos,s,h,n,style,0.,true)
				block(c,flat(pos),s)
				if not low:entries.append([pos,s,h,Vector2(x,z)])
				if low and z>0 and x<0:signboard(node,pos+Vector3(0,2.1,s.y+.21),streets.SHOPS[n])
		if not low:
			# Keep the skyline and road visible beyond the ground-floor detail.
			var skyline:=g.finish(node,"Skyline")
			skyline.layers|=4
			skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for entry:Array in entries:
				Settlements.podium(self,c,entry[0],entry[1],entry[2],entry[3],n)
		Settlements.courtyard(self,c,p,n)
	elif not river and not corridor:
		Settlements.rural(self,node,c,q,n,rng)
	var mesh:MeshInstance3D=g.finish(node,"District")
	mesh.layers|=4
	if (city and not (low or lot or residential or old_town or river)) or node.has_node("Rural skyline"):
		mesh.visibility_range_end=132.
		mesh.visibility_range_end_margin=12.
	if river or garden_lane:return
	var grove:=MultiMesh.new()
	grove.transform_format=MultiMesh.TRANSFORM_3D
	grove.mesh=palm if n in [3,4,6,7] else tree
	if not low and not lot and (not city or posmod(c.x*3+c.y,4)!=0):
		var species:="tree_pine" if n in [0,1,9] else "tree_oak"
		if posmod(c.x*13+c.y*7+n,5)<2:
			species="tree_island_tree_01" if n in [3,5,6,7,11] else "tree_tree_small_02"
		grove.mesh=Neighborhood.mesh(species)
	var amount:=4 if lot else ((16 if not low and n in [0,6,9] else 8) if city else Settlements.tree_count(c,n,low))
	grove.instance_count=amount
	var planted:=0
	for j in amount:
		var loc:=Vector2(rng.randf_range(-44,44),rng.randf_range(-44,44))
		if city:loc=Vector2((-47 if j%2 else 47),(-41. if j%4<2 else 41.)-signf(-41. if j%4<2 else 41.)*(j/4)*18.)
		if j>=8 and city:loc=Vector2((-46. if j%2 else 46.)-(j/12)*18.*signf(-46. if j%2 else 46.),-47. if j%4<2 else 47.)
		if old_town:
			loc=Vector2((-50. if j%2 else 50.),(-30. if j%4<2 else 30.)*(1.-(j/4)*.45))
			if absf(q.x+q.y+4920.)<.1:loc.y=signf(loc.x)*absf(loc.y)*(.63 if j%4<2 else 1.28)
		if residential:
			var setback:float=[42.,27.,34.,17.][j/4]
			var along:float=[43.,14.5,44.,42.][j/4]
			loc=Vector2(setback*(-1. if j%2 else 1.),along*(-1. if j%4<2 else 1.))
		var tr:=q+loc
		if city and not Settlements.vacant(self,c,tr,Vector2.ONE*.74):continue
		if not city:
			tr=Settlements.plant_site(self,c,q,rng,j)
			if tr==Vector2.INF or (corridor and roads.on_road(tr,17.)):continue
		var size:=rng.randf_range(.73,1.27)*(1.24 if n in [0,9] else (.77 if n in [2,5] else 1.))
		if not low and grove.mesh.get_aabb().size.y<4.8:size*=1.56
		if residential:size*=.76
		grove.set_instance_transform(planted,Transform3D(Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*size),surface(tr,-.11)))
		planted+=1
		block(c,tr,Vector2.ONE*.18)
	grove.visible_instance_count=planted
	var trees:=MultiMeshInstance3D.new()
	trees.multimesh=grove
	trees.layers|=4
	trees.visibility_range_end=82. if low else 176.
	node.add_child(trees)
	if not low:Neighborhood.lod(trees)
	if not city or residential:undergrowth(node,c,grove,planted)

func undergrowth(parent:Node3D,c:Vector2i,grove:MultiMesh,count:int,ridge:bool=false)->void:
	if low or count==0 or posmod(c.x*11+c.y*7,5)<2:return
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(c)+8361
	var b:=MultiMesh.new()
	b.transform_format=MultiMesh.TRANSFORM_3D
	b.mesh=shrubs
	b.instance_count=mini(22,count*2)
	var planted:=0
	for j in b.instance_count:
		var trunk:=flat(grove.get_instance_transform(j%count).origin)
		var at:=trunk+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.3,3.5)
		if tile(at)!=c or not Settlements.vacant(self,c,at,Vector2.ONE*.61):continue
		if ridge and absf(Trips.lateral(at))<9.:continue
		var y:=wheel_ground(at)
		var scale_y:=rng.randf_range(.36,1.02)
		var frame:=Basis(UP,rng.randf()*TAU).scaled(Vector3(scale_y*1.24,scale_y,scale_y*1.24))
		b.set_instance_transform(planted,Transform3D(frame,point(at,y-.1)))
		planted+=1
	if planted==0:return
	b.visible_instance_count=planted
	var layer:=MultiMeshInstance3D.new()
	layer.multimesh=b
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.visibility_range_end=73.
	layer.visibility_range_end_margin=5.
	parent.add_child(layer)

func road_lift(at:Vector2)->float:
	return .046 if roads.on_road(at) else 0.

func grass(q:Vector2)->bool:
	if roads.on_road(q):return false
	if stunts.contains(q):return false
	if Trips.kind(q)!=0:return not Trips.road(q)
	if Boundary.margin(q)<120.:return not Boundary.pier(q) and Boundary.shoreline(q)<35.
	var rel:Vector2=(q-centre(nearest(q))).abs()
	var road:Vector2=(q-q.snapped(Vector2.ONE*600.)).abs()
	var lane:Vector2=(q-q.snapped(Vector2.ONE*240.)).abs()
	if maxf(rel.x,rel.y)<=radius(nearest(q))+9. or minf(road.x,road.y)<=10. or minf(lane.x,lane.y)<=4.4:return false
	var c:=tile(q)
	for pavement:Rect2 in forecourts.get(c,[]):
		if pavement.has_point(q):return false
	var parcel:=Vector2(c)*CELL+Vector2(60,60)
	var local:=q-parcel
	if absf(local.y)>3.45 or absf(local.x)>Settlements.access_span(parcel.x,local.x):return true
	var n:=nearest(parcel)
	var suburb:=(parcel-centre(n)).abs()
	return maxf(suburb.x,suburb.y)>=radius(n)+250. and not Settlements.has_access(c,n)

func nearby_blocks(at:Vector2)->Array:
	var key:=tile(at)
	var boxes:Array=obstacles.get(key,[])
	var edge:=at-Vector2(key)*CELL
	var dx:=-1 if edge.x<1.1 else (1 if edge.x>CELL-1.1 else 0)
	var dz:=-1 if edge.y<1.1 else (1 if edge.y>CELL-1.1 else 0)
	if dx:boxes=boxes+obstacles.get(key+Vector2i(dx,0),[])
	if dz:boxes=boxes+obstacles.get(key+Vector2i(0,dz),[])
	if dx and dz:boxes=boxes+obstacles.get(key+Vector2i(dx,dz),[])
	var n:=nearest(at)
	var rel:=at-Lanes.origin(self,n)
	if rel.y<0. and rel.y> -240. and absf(rel.x)<43.:
		# Both sides of a curved market can occupy the same streaming cell.
		var other:=tile(Vector2(at.x-2.*rel.x-signf(rel.x+.00001)*.001,at.y))
		if other!=key and other!=key+Vector2i(dx,0) and obstacles.has(other):return boxes+obstacles[other]
	return boxes

func drive(m:RefCounted,p:Vector3)->Vector3:
	var pos:=flat(p)
	stream(pos)
	if Boundary.margin(pos)<0.:return coast.drive(self,m,pos)
	var axis:=Vector2(sin(m.heading),cos(m.heading))
	var previous:=flat(m.car.position)
	var travel:=pos-previous
	# Subdivide normal driving only. Fast travel and recovery are explicit placements.
	var steps:=ceili(travel.length()/.52) if travel.length_squared()<16. else 1
	if steps>1:
		pos=previous
		for step in steps:pos=resolve_contact(m,pos+travel/steps,axis)
	else:pos=resolve_contact(m,pos,axis)
	if Boundary.margin(pos)<120.:return coast.drive(self,m,pos)
	if Trips.kind(pos)==1:
		var side:=Vector2(axis.y,-axis.x)
		var pitch:float=(Trips.level(self,pos-axis)-Trips.level(self,pos+axis))*.5
		var bank:float=(Trips.level(self,pos+side)-Trips.level(self,pos-side))*.5
		m.car.rotation.x=atan(pitch)
		m.car.rotation.z=atan(bank)
		return point(pos,Trips.level(self,pos)+.004)
	var depth:=river_depth(pos)
	var axle:Vector2=axis*m.car.axle
	var across:=Vector2(axis.y,-axis.x)*.86
	var kerb:=maxf(curb_height(pos),road_lift(pos))
	for wheel in [axle+across,axle-across,-axle+across,-axle-across]:
		kerb=maxf(kerb,curb_height(pos+wheel))
	var y:=height(pos.y)+kerb
	if depth>0.:
		var side:=Vector2(axis.y,-axis.x)
		m.car.rotation.x=atan((wheel_ground(pos-axis)-wheel_ground(pos+axis))*.5)
		m.car.rotation.z=atan((wheel_ground(pos+side)-wheel_ground(pos-side))*.5)
		return point(pos,river_bed(pos,depth)+.004)
	var slope:float=(height(pos.y-1.)-height(pos.y+1.))*.5
	if task==4 and trial:
		var z:=pos.y-trial.position.z
		y+=trial.deck(z)+.026
		slope=(trial.deck(z-1.)-trial.deck(z+1.))*.5
	m.car.rotation.x=atan(slope*axis.y)
	m.car.rotation.z=atan(slope*axis.x)
	return point(pos,y+.004)

func resolve_contact(m:RefCounted,pos:Vector2,axis:Vector2)->Vector2:
	# Three discs follow the chassis, including the front and rear overhang.
	var extent:=maxf(1.42,m.car.axle)
	for t in [0.,extent,-extent]:
		var at:Vector2=pos+axis*t
		var radial:=at-CLOCK
		if radial.length_squared()<21.16:
			var outward:=radial.normalized()
			m.crash(point(outward),absf(flat(m.velocity).dot(outward)))
			pos+=outward*4.6-radial
		for box:Rect2 in nearby_blocks(at):
			at=pos+axis*t
			var diff:=at-at.clamp(box.position,box.end)
			if diff.length_squared()>=1.:continue
			var n:=diff.normalized()
			if diff.is_zero_approx():
				var local:=at-box.get_center()
				var room:=box.size*.5-local.abs()
				n=Vector2.RIGHT*signf(local.x+.00001) if room.x<room.y else Vector2.DOWN*signf(local.y+.00001)
			pos+=(n-diff).limit_length(.62)
			var hard:=maxf(0.,-flat(m.velocity).dot(n))
			var prior:int=m.hits
			m.crash(point(n),hard)
			if hard>3. and m.hits>prior and maxf(box.size.x,box.size.y)>4. and minf(box.size.x,box.size.y)>1.:
				damage_fx.add(chunks[tile(at)],surface(at-diff,.81),point(n),hard)
	return pos

func spawn(m:RefCounted,i:int,entry:=Vector2.INF)->void:
	stunts.reset()
	coast.clear_fall(m)
	crossing.clear()
	m.place(0)
	var pos:=centre(i)+Vector2(3.5,91.)
	m.heading=-PI*.25 if i==10 else 0.
	if i==10:pos=CLOCK+Vector2(-79.,73.)
	if entry.is_finite():
		pos=entry
		m.heading=-PI*.5
	m.car.transform=Transform3D(Basis(UP,m.heading),surface(pos,.004))
	m.car.reset_physics_interpolation()
	stream(pos)

func choose(i:int,job:int,hits:int)->void:
	close_trial()
	destination=i
	task=job
	stage=0
	progress=0.
	clock=0.
	parked=0.
	damage=hits
	var q:=centre(i)
	route.clear()
	match job:
		0:route.append(q+Vector2(61.8,101))
		1:route.append(q+Vector2(60,60))
		2:
			for delta in [Vector2(0,-120),Vector2(360,-120),Vector2(360,240),Vector2(0,240),Vector2(0,0)]:route.append(q+delta)
		3:
			route.append(q+Vector2(32,60))
			destination=(i+1 if i%3!=2 else i-1)
			route.append(centre(destination)+Vector2(61.8,101))
		4:
			route.append(q+Vector2(60,30))
			route.append(q+Vector2(60,90))
		5:
			for j in 4:route.append(q-Vector2(0,240+180*(j+1)))
		6:
			var side:=1. if i%2 else -1.
			for pt in [Vector2(0,-240),Vector2(240*side,-240),Vector2(240*side,120),Vector2(0,120),Vector2.ZERO]:route.append(q+pt)
		7:
			route.append(q+Vector2(38,78))
			destination=i+1 if i%3!=2 else i-1
			route.append(centre(destination)+Vector2(78,81))
		8:
			for stop in [Vector2(6,120),Vector2(240,6),Vector2(354,-120),Vector2(55,86)]:route.append(q+stop)
		9:
			for gate in [Vector2(0,-120),Vector2(0,-360),Vector2(360,-360),Vector2(360,120)]:route.append(q+gate)
		_:route.append(Routes.hub(i))
	if job in [4,5,6]:
		trial=Trial.new()
		add_child(trial)
	aim()

func trial_start(game:Node,i:int)->void:
	var m:RefCounted=game.motor
	var q:=centre(i)
	if task==4:
		trial.position=surface(q+Vector2(60,60))
		trial.build_course(g.mats)
		trial.reset_car(m)
		clock=85.
	else:
		if task==5:q.y-=240.
		trial.position=surface(q)
		m.heading=0.
		m.car.transform=Transform3D(Basis.IDENTITY,surface(q+Vector2(2.,0.),.004))
		m.car.reset_physics_interpolation()
		var points:Array[Vector2]=[q+Vector2(-2.,0.)]
		if task==6 and i!=10:
			for j in range(1,40):
				points.append(q+Lanes.lane_point(i,j*6.,-2.))
		for leg in route:points.append(leg-Vector2(2.,0.))
		trial.race(game,points,([28.,34.,41.] if task==5 else [20.,25.,31.])[int(game.profile.data.difficulty)])
	game.race_started=true
	game.chasing=0.
	aim()

func close_trial()->void:
	if not trial:return
	trial.visible=false
	trial.queue_free()
	trial=null

func finish_job(game:Node,won:bool,reason:String="")->void:
	var m:RefCounted=game.motor
	if won and task>=0:
		var payout:int=PAY[task]
		if task==7:payout-=90*clampi(m.hits-damage,0,1)
		if task==4:payout+=maxi(0,3-trial.strikes)*15
		if task==3 and m.hits==damage:payout+=40
		game.profile.data.coins+=payout
		if not game.review:game.profile.save()
		game.notify("Finished   +%d HM   •   Garage to upgrade"%payout,4.)
		game.sfx.play("chime",-3.)
	elif won:
		if goal==BRIDGE:game.notify("Shivghat Bridge    /    M   Choose your next drive")
		elif goal==COAST_EXIT:game.notify("Continue west to Coastal Highway")
		else:game.notify(PLACES[destination])
	else:game.notify(reason,3.)
	if trial and task==4:
		m.car.position.y=height(m.car.position.z)+.004
		m.car.rotation.x=0.
	close_trial()
	marker.visible=false
	task=-1

func trial_tick(game:Node,dt:float)->bool:
	if task==4:
		clock-=dt
		var event:=trial.course_step(game.motor,dt)
		if event==-1:
			game.notify("Gate hit • Try this leg again",1.3)
			game.sfx.play("crash",-6.)
		if event==1:
			stage=1
			aim()
			game.notify("Hold brake to reverse",2.6)
			game.sfx.play("chime",-4.)
		if clock<=0.:finish_job(game,false,"Time expired")
		elif event==2:finish_job(game,true)
		return true
	if trial.opponent and trial.race_step(dt,self):
		finish_job(game,false,"Rival finished first")
		return true
	return trial.delay>0.

func aim()->void:
	goal=route[stage]
	marker.position=surface(goal,.068)
	marker.rotation.x=atan((height(goal.y-1.)-height(goal.y+1.))*.5)
	var r:=1.55 if parking() else (27. if task==1 else (2.8 if task==4 else 7.))
	if task in [7,8]:r=5.
	marker.scale=Vector3(r,1,r*1.8 if parking() else r)
	marker.visible=true

func parking()->bool:return task==0 or (task==3 and stage==1)

var roads:=Routes.new()
func navigation(q:Vector2)->PackedVector2Array:
	if task>=0 and task not in [3,7]:return PackedVector2Array([q,goal])
	return roads.directions(self,q,goal)

func summary(q:Vector2)->String:
	var d:=q.distance_to(goal)
	var dist:="%.1f km"%(d/1000.) if d>999 else "%d m"%roundi(d)
	if not marker.visible:return "Select a city or a job on the map"
	if task==4:return ("Reverse back" if stage else "Drive forward")+" • Gates %d/2 • %d s"%[trial.passed,ceili(clock)]
	if task in [5,6]:
		if trial.delay>0.:return "Get ready   %d"%ceili(trial.delay)
		return "Gate %d/%d • %s • %.1f s"%[stage+1,route.size(),dist,trial.elapsed]
	if task==7:
		if stage==0:return "Stop to collect VIP • "+dist
		return "Drop off • %s • %ds • %d HM"%[dist,ceili(clock),PAY[7]-90*int(progress)]
	if task==8:return "Stop %d/4 • Hold 1 s • %s"%[stage+1,dist]
	if task==9:return "Gate %d/4 • 75 km/h or faster • %s"%[stage+1,dist]
	if parking() and d<16.:return "Centre the car in the bay and stop for 2 s"
	if task==1 and d<30.:return "Slide above 30 km/h    %.1f / 8 s"%progress
	if task==2:return "Gate %d/5    %s    %s"%[stage+1,dist,"%.1f s"%clock if stage>0 else "Start"]
	if task==3 and stage==0:return "Pick up the parcel    "+dist
	if goal==BRIDGE:return "Shivghat Bridge    "+dist
	if goal==COAST_EXIT:return "Coastal Highway    "+dist
	return NAMES[destination]+"    "+dist

func update_job(game:Node,dt:float)->void:
	if not marker.visible:return
	if trial and trial_tick(game,dt):return
	var m:RefCounted=game.motor
	var delta:=flat(m.car.position)-goal
	var dist:=delta.length()
	if task==2 and stage>0 or task==3 and stage>0:
		clock-=dt
		if clock<=0. or (task==3 and m.hits-damage>=3):
			game.notify("Time expired" if clock<=0. else "Parcel damaged")
			task=-1
			marker.visible=false
			return
	if task==7 and stage>0:
		clock-=dt
		var incidents:int=m.hits-damage
		if incidents>=2 or clock<=0.:
			finish_job(game,false,"VIP cancelled • Unsafe driving" if incidents>=2 else "VIP cancelled • Arrived late")
			return
		if incidents>progress:
			progress=incidents
			game.notify("VIP fare −200 • One more hit cancels",3.)
	if task in [7,8]:
		parked=parked+dt if dist<5. and m.velocity.length()<.45 else 0.
		if parked<1.:return
		parked=0.
		game.sfx.play("door",-2.)
		if task==7 and stage==0:
			damage=m.hits
			clock=185.
			game.notify("VIP aboard • Two hits cancel the ride",3.)
	elif task==9:
		if dist>7. or m.speed<75./3.6:return
	elif parking():
		var square:=absf(delta.x)<.82 and absf(delta.y)<1.25 and absf(sin(m.heading))<.32
		parked=parked+dt if square and m.velocity.length()<.4 else 0.
		if parked<2.:return
	elif task==1:
		if dist<27. and m.drift and absf(m.speed)>8.33:progress+=dt
		if progress<8.:return
	elif dist>7.:return
	if stage+1<route.size():
		stage+=1
		if task==2:clock+=26. if stage==1 else 18.
		elif task==3:
			clock=155.
			damage=m.hits
		aim()
		game.sfx.play("chime",-4.)
		return
	finish_job(game,true)
