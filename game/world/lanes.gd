extends RefCounted
# Coordinates are east and metres north of the district entrance.
const UP:=Vector3.UP
const Profile=preload("res://world/districts.gd")
const SWEEP:=[21.,-27.,13.,-18.,24.,-29.,17.,-22.,27.,-25.,20.,-19.]
const WIDTH:=[4.45,5.8,6.3,4.95,6.8,4.1,4.8,5.3,5.65,4.18,4.38,4.47]
const TRIM:=Color("d9cdb1")
const IRON:=Color("354144")
var brick_row:=preload("res://world/brick_row.gd").new()
var mat:=ShaderMaterial.new()

func setup(g:RefCounted)->void:
	mat.shader=preload("res://world/lanes.gdshader")
	mat.set_shader_parameter("asphalt",preload("res://assets/tex/asphalt_02_diff_1k.jpg"))
	mat.set_shader_parameter("paving",preload("res://assets/tex/cobblestone_floor_08_diff_1k.jpg"))
	g.mats["lanes"]=mat

static func origin(world:Node3D,n:int)->Vector2:
	return world.centre(n)+Vector2(600. if n==10 else 0.,0.)

static func bend(n:int,d:float)->float:
	if d<=0. or d>=240.:return 0.
	var t:=fposmod(d,120.)/120.
	var wave:=sin(t*PI)
	var scale:float=SWEEP[n] if d<120. else -SWEEP[n]*(.65+.1*(n%4))
	return scale*wave*wave*(1.+.18*sin(t*TAU)*((n%3)-1))

static func width(n:int,d:float)->float:
	var opening:=absf(fposmod(d+60.,120.)-60.)
	return lerpf(9.,WIDTH[n],smoothstep(4.,24.,opening))

static func branch(n:int,d:float)->float:
	return -signf(bend(n,60. if d<120. else 180.))

static func lane_point(n:int,d:float,offset:float)->Vector2:
	var w:=width(n,d)
	var lane:=minf(absf(offset),w*.47)
	if absf(offset)>4.:lane=lerpf(5.75,w*.47,smoothstep(0.,20.,minf(d,240.-d)))
	return Vector2(bend(n,d)+signf(offset)*lane,-d)

func ground(world:Node3D,hub:Vector2,n:int,side:float,start:float)->void:
	for j in 30:
		var d:=start+j*4.
		var lo:=minf(0.,120.*side)
		var hi:=maxf(0.,120.*side)
		var a:=Vector2(lo,d)
		var b:=Vector2(hi,d)
		var c:=Vector2(hi,d+4.)
		var e:=Vector2(lo,d+4.)
		var st:SurfaceTool=world.g.batch("lanes")
		for uv:Vector2 in [a,c,b,a,e,c]:
			var tint:=Color(.5+bend(n,uv.y)/80.,width(n,uv.y)/10.,1. if branch(n,start+60.)>0. else 0.)
			world.g.point(st,world.surface(hub+Vector2(uv.x,-uv.y)),UP,uv,tint)

# Follow the curb vertices, including the flare into each intersection.
static func curb(n:int,d:float,side:float)->float:
	var a:=floorf(d*.5)*2.
	var b:=a+2.
	return lerpf(bend(n,a)+side*width(n,a),bend(n,b)+side*width(n,b),(d-a)*.5)

static func on_walk(world:Node3D,hub:Vector2,n:int,side:float,at:Vector3,inset:float)->Vector3:
	var depth:=hub.y-at.z
	at.x=hub.x+curb(n,depth,side)+side*inset
	at.y=world.height(at.z)+.135
	return at

static func shop_footprint(world:Node3D,c:Vector2i,store:Vector3,frame:Basis)->void:
	# Four slices along the 8.7 m facade. Rotate their projected half extents
	# with the shop, without extending box corners into the walking strip.
	var along:=Vector2(frame.x.x,frame.x.z)
	var across:=Vector2(frame.z.x,frame.z.z)
	var half_size:=along.abs()*1.09+across.abs()*2.18
	half_size-=Vector2.ONE*absf(along.x*along.y)*1.25
	for k in 4:
		world.block(c,world.flat(store)+along*(k-1.5)*2.175,half_size)

func sidewalk(world:Node3D,hub:Vector2,n:int,side:float,start:float)->void:
	var g:RefCounted=world.g
	for j in range(7,53):
		var d:=start+j*2.
		if side==branch(n,d) and absf(d+1.-start-60.)<6.:continue
		var a:Vector3=world.surface(hub+Vector2(bend(n,d)+side*width(n,d),-d))
		var b:Vector3=world.surface(hub+Vector2(bend(n,d+2.)+side*width(n,d+2.),-d-2.))
		if side<0.:
			var temp:=a
			a=b
			b=temp
		var lip:=UP*.135
		var edge:=Vector3.RIGHT*side
		g.quad("kerb",a,a+lip,b+lip,b,TRIM)
		g.quad("kerb",a+lip,a+lip+edge*.24,b+lip+edge*.24,b+lip,TRIM)
		g.quad("cobble",a+lip+edge*.24,a+lip+edge*5.,b+lip+edge*5.,b+lip+edge*.24,Color("ccc1ae"))

func courtyards(world:Node3D,node:Node3D,c:Vector2i,hub:Vector2,n:int,side:float,start:float)->void:
	var g:RefCounted=world.g
	var plantings:Array[Vector3]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=c.x*377+c.y*163
	# Follow the back of the shop row. Sample its widest point over each parcel.
	for parcel in 4:
		var d:float=start+[21.,39.,81.,99.][parcel]
		if n==2 and side>0. and start==120. and parcel<2:
			# Step down from the mill to the low shops. Both doors face public space.
			var plot:Vector3=world.surface(hub+Vector2(29.,-d))
			brick_row.place(world,node,c,plot,"Exchange" if parcel==0 else "Lodge",0. if parcel==0 else -PI*.5)
			continue
		var edge:=0.
		for j in 5:
			var depth:=d+j*5.-10.
			edge=maxf(edge,side*bend(n,depth)+width(n,depth)+10.7)
		var space:=38.-edge
		if space<4.:continue
		var at:Vector3=world.surface(hub+Vector2(side*(38.-space*.5),-d))
		if space>12.:
			var id:int=Profile.HOME[n][parcel%2]
			var h:=minf(space*.44,7.5)
			if id in [1,4,5]:h=minf(space*.72,10.2)
			var size:Vector3=world.solana.place(node,world.solana.HOUSES[id],at-UP*.11,-side*PI*.5,h,97.)
			world.block(c,world.flat(at),Vector2(size.z,size.x)*.47)
			at.x-=side*(size.z*.5+1.4)
		g.box("kerb",at+UP*.19,Vector3(2.87,.42,6.7),TRIM)
		g.box("brown_mud_leaves_01",at+UP*.39,Vector3(2.53,.08,6.36))
		plantings.append(at+UP*.35)
		world.block(c,world.flat(at),Vector2(1.4,3.33))
	# Put a transverse row on each side of the T, leaving both exits open.
	if side==branch(n,start+60.):
		for direction in [-1.,1.]:
			var face:=Basis(UP,0. if direction>0. else PI)
			for j in 4:
				var pos:Vector3=world.surface(hub+Vector2(side*(4.+j*9.85),-start-60.-direction*7.3))
				var word:String=world.streets.MARKET[posmod(j+n+int(direction)*2,12)]
				world.streets.shopfront(node,pos,face,j,word)
				world.block(c,world.flat(pos-face.z*2.),Vector2(4.31,2.16))
			plantings.append(world.surface(hub+Vector2(side*39.,-start-60.-direction*6.)))
	for k in 4:
		if n==2 and side>0. and start==120. and k==0:continue
		var tree_pos:Vector3=world.surface(hub+Vector2(side*60.9,-start-18.-k*27.))
		plantings.append(tree_pos)
		world.block(c,world.flat(tree_pos),Vector2.ONE*.23)
	var grove:=MultiMesh.new()
	grove.transform_format=MultiMesh.TRANSFORM_3D
	grove.mesh=world.palm if n in [3,6,7] else world.Neighborhood.mesh("tree_pine" if n in [0,1,9] else "tree_oak")
	grove.instance_count=plantings.size()
	for k in plantings.size():
		var size:=rng.randf_range(.94,1.59)
		grove.set_instance_transform(k,Transform3D(Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*size),plantings[k]))
	var row:=MultiMeshInstance3D.new()
	row.multimesh=grove
	row.layers|=4
	row.visibility_range_end=125.
	node.add_child(row)
	world.Neighborhood.lod(row)

func build(world:Node3D,node:Node3D,c:Vector2i,hub:Vector2,n:int,rel:Vector2)->void:
	var side:=signf(rel.x)
	var start:float=-rel.y-60.
	var g:RefCounted=world.g
	var rng:=RandomNumberGenerator.new()
	rng.seed=c.x*743+c.y*239+n*11
	ground(world,hub,n,side,start)
	if not world.low:g.finish_pavement(node,"lanes")
	# Leave the alley at 66 m and the cross street at 60 m driveable.
	for j in 4:
		var d:=start+22.5+j*23.+(6. if j>=2 else 0.)
		for row in 2:
			var x:=side*(89.+rng.randf_range(-1.5,1.5)) if row==0 else side*49.
			var room:=absf(x-bend(n,d))-width(n,d)-13.
			if room<7.:continue
			var size:=Vector2(14. if row==0 else minf(room,9.8),9.84)
			var site:Vector3=world.surface(hub+Vector2(x,-d))
			if row==0 and j==1 and side==branch(n,d) and not world.low:
				var market:Vector3=world.surface(hub+Vector2(x,-start-38.),.032)
				world.Neighborhood.place(node,"corner_store",market,PI,132.)
				world.block(c,world.flat(market),Vector2(7.16,5.2))
				world.life.register(c,market+Vector3(0,3.,-6.3))
				for k in 2:
					var cone:=market+Vector3(k*15.-7.5,.135,-12.8)
					world.verge.add("cone",cone,0.,1.)
				world.verge.flush(node)
				continue
			var h:=rng.randf_range(7.,maxf(9.,Profile.HEIGHT[n]))*(.66 if row else 1.)
			var style:=rng.randi_range(0,4)
			if n==2 and side>0. and start==120. and row==1 and j==0:
				if not world.low:
					brick_row.place(world,node,c,site,"Foundry",0.)
					continue
				size=Vector2(10.,8.)
				h=28.
				style=0
			if not world.low and row==1 and start==0. and j==0:
				if n==8 and side<0.:
					brick_row.place(world,node,c,site,"Exchange",0.)
					continue
				if n==7 and side>0.:
					brick_row.place(world,node,c,site,"Lodge",0.)
					continue
			var drop:float=site.y-world.height(site.z+size.y)
			if drop>.02:
				g.box("kerb",site-UP*(drop*.5),Vector3(size.x*2.,drop+.12,size.y*2.),TRIM)
			world.tower(site,size,h,n,style,side if row==1 else -side)
			world.block(c,world.flat(site),size)
	if not world.low:
		var stop:Vector3=world.surface(hub+Vector2(side*14.6,-start-12.3),.025)
		world.Neighborhood.place(node,"bus_stop_shelter",stop,0.,66.)
		world.block(c,world.flat(stop),Vector2(2.62,1.23))
		var mast:Vector3=world.surface(hub+Vector2(side*12.5,-start-107.4))
		world.Neighborhood.place(node,"street_lamp",mast,PI if side>0. else 0.,82.)
		world.life.register(c,mast+Vector3(-side*3.06,8.32,0))
		world.block(c,world.flat(mast),Vector2.ONE*.22)
	var base:MeshInstance3D=g.finish(node,"Market blocks")
	base.layers|=4
	if not world.low:base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not world.low:
		courtyards(world,node,c,hub,n,side,start)
		brick_row.flush(node)
		sidewalk(world,hub,n,side,start)
	for j in 8:
		var d:=start+18.+12.*j
		if side==branch(n,d) and absf(d-start-60.)<10.:continue
		var tangent:=Vector3(curb(n,d+4.,side)-curb(n,d-4.,side),0,-8.).normalized()
		var face:=tangent.cross(UP)*(-side)
		var frame:=Basis(UP,atan2(face.x,face.z))
		var loc:Vector3=world.surface(hub+Vector2(curb(n,d,side)+side*4.78,-d))
		var store:=loc-face*2.
		var index:=posmod(j+int(side)*2+c.y,5)
		var word:String=Profile.SHOPS[n][index] if j<5 else world.streets.MARKET[posmod(n+j+int(side),12)]
		shop_footprint(world,c,store,frame)
		var downhill:=store.z+absf(frame.x.z)*4.35+absf(face.z)*2.23
		var depth:float=loc.y-world.height(downhill)
		if depth>.015:
			g.box("kerb",store-UP*(depth*.5),Vector3(8.71,depth+.25,4.47),TRIM,frame)
		var accents:=["147a77","b34d64","347697","cd793c","7074a5","5d8a55","ddad52"]
		var tone:=Color(Profile.COLORS[n][j%2]).lerp(Color(accents[posmod(word.hash()+j+c.x,7)]),.72)
		if world.low:
			g.box("stripe",store+UP*1.78,Vector3(8.91,3.77,4.36),tone,frame)
			g.box("stripe",loc+UP*2.89+face*.92,Vector3(9.,.32,1.81),TRIM,frame)
			var glass:=loc+UP*1.51+face*.21
			g.box("stripe",glass,Vector3(7.71,2.22,.12),IRON,frame)
			# Colour and mullions in the existing opaque batch on Low.
			var canopy:=tone.darkened(.32)
			g.box("stripe",loc+UP*2.69+face*1.77,Vector3(9.,.32,.11),canopy,frame)
			for k in range(-2,3):
				g.box("stripe",glass+frame.x*k*1.88+face*.08,Vector3(.095,2.31,.09),TRIM,frame)
			if j%3!=1:
				g.box("stripe",store+UP*4.99,Vector3(8.65,2.71,4.2),tone.lerp(TRIM,.29),frame)
				for k in range(-1,2):
					g.box("stripe",loc+UP*4.97+frame.x*k*2.57+face*.13,Vector3(1.71,1.53,.1),IRON,frame)
				g.box("stripe",store+UP*6.39,Vector3(8.94,.22,4.59),canopy,frame)
			continue
		var style:=posmod(word.hash()+c.x*13+j*3,7)
		var tall:=style not in [1,5]
		world.streets.shopfront(node,loc+UP*.116,frame,j+n,word,tall)
		if tall:
			var storeys:=1 if style==2 and n not in [0,5,9,10] else 0
			var upper:=store+UP*(6.55+storeys*2.98)
			if storeys:
				var middle:=upper-UP*4.4
				g.box("brick",middle,Vector3(8.77,3.,4.2),TRIM.lerp(tone,.52),frame)
				g.box("kerb",middle+UP*1.41,Vector3(9.12,.15,4.81),TRIM,frame)
				for bay in [-1.,1.]:
					world.detail.put("pair",middle+frame.x*bay*1.97+face*2.11-UP*1.24,frame)
			if n in [0,5,9,10]:
				var ridge:=upper+UP*(4.08+.27*float(style%4))
				var r:=frame.x*4.82
				for sign_z in [-1.,1.]:
					var e:Vector3=upper+UP*3.+face*sign_z*2.81
					g.quad("roof",e-r,e+r,ridge+r,ridge-r,Color("8b4933") if n in [5,9] else Color("475949"))
				# Close the gable ends under the projecting eaves.
				for edge:float in [-1.,1.]:
					var offset:=frame.x*edge*4.39
					var foot:=upper+offset+UP*2.95
					g.tri("wood",foot-face*2.81*edge,foot+face*2.81*edge,ridge+offset,TRIM)
			var wall:="japanese_cedar_planks" if n in [0,9] else ("brick" if n in [2,10] else "plaster")
			g.box(wall,upper,Vector3(8.8,5.88,4.21),tone.lerp(TRIM,.19+.055*style),frame)
			for edge:float in [-1.,1.]:
				var flank:=upper+frame.x*edge*4.42
				g.box("metal",flank-face*1.84,Vector3(.124,5.9,.115),IRON,frame)
				var casement:=flank+UP*.81+face*.37
				g.box("wood",casement,Vector3(.15,2.23,2.04),IRON,frame)
				g.box("window",casement+frame.x*edge*.086,Vector3(.05,2.,1.86),Color("adc7d498"),frame)
				g.box("kerb",casement+UP*1.21,Vector3(.78,.135,2.36),TRIM,frame)
				g.box("metal",casement+frame.x*edge*.13,Vector3(.055,2.09,.066),IRON,frame)
				if style%2==0:
					var unit:=flank-UP*1.29+frame.x*edge*.19
					g.box("metal",unit,Vector3(.39,.68,.99),TRIM,frame)
					g.rod("metal",unit,unit+frame.x*edge*.215,.253,.253,IRON,10)
			g.box("metal",upper+UP*2.91,Vector3(9.41,.23,5.01),IRON,frame)
			for k in 3:
				var pane:=upper+frame.x*(k-1)*2.69+face*2.17+UP*.92
				var id:="steel" if n in [2,5,7] else ("slim" if style==3 else "sash")
				if style%2==0 or k==1:
					world.detail.put(id,pane-UP*1.17-face*.052,frame)
				else:
					g.box("window",pane,Vector3(1.94,1.99,.12),Color("9eafbd9a"),frame)
				g.box("kerb",pane-UP*1.04,Vector3(2.15,.13,.52),TRIM,frame)
			g.box("kerb",upper-UP*.37+face*2.65,Vector3(9.,.19,1.3),TRIM,frame)
			g.box("metal",upper+UP*.58+face*3.26,Vector3(8.91,.07,.09),IRON,frame)
			for k in 14:g.box("metal",upper+UP*.08+face*3.26+frame.x*(k-6.5)*.67,Vector3(.059,.97,.06),IRON,frame)
		if (j in [1,6] or (n in [0,1,3,6,9,10] and j==4)) and not (side==branch(n,d) and absf(d-start-60.)<18.):
			var garden:=on_walk(world,hub,n,side,loc+frame.x*4.79+face*2.85,1.72)+UP*.32
			g.box("kerb",garden,Vector3(.99,.78,1.),TRIM,frame)
			world.Neighborhood.place(node,"tree_island_tree_01" if n in [3,5,6,7] else "tree_tree_small_02",garden+UP*.35,d,97.,.96+float(style)*.073)
			world.block(c,world.flat(garden),Vector2.ONE*.42)
		var pole:=on_walk(world,hub,n,side,loc+face*3.96+frame.x*2.42,.68)
		if j%3==0:
			g.rod("metal",pole,pole+UP*5.1,.083,.054,IRON,7)
			g.rod("metal",pole+UP*4.76,pole+UP*5.26+face,.062,.04,IRON,7)
			g.box("bulb",pole+UP*5.21+face,Vector3(.52,.109,.56),TRIM,frame)
			world.life.register(c,pole+UP*5.+face)
			world.block(c,world.flat(pole),Vector2.ONE*.12)
		if style in [1,4,5]:
			world.life.register(c,loc+face*1.73+UP*2.66)
		if style in [2,4]:
			world.verge.add("potted",on_walk(world,hub,n,side,loc+face*2.46-frame.x*3.41,2.25),0.,1.32)
			world.verge.add("basket",on_walk(world,hub,n,side,loc+face*2.08+frame.x*2.09,2.72),0.,.62)
		elif style in [0,3] and absf(d-start-60.)>12.:
			world.verge.add("bench",on_walk(world,hub,n,side,loc+face*1.98-frame.x*2.61,2.65),frame.get_euler().y,.87)
		if j%2==1 and absf(d-start-60.)>10. and n in [0,3,5,6,9,10,11] and side<0.:
			var last:=loc+UP*5.85
			for k in 18:
				var t:float=(k+1.)/18.
				var end:=loc+Vector3.RIGHT*(width(n,d)+4.78)*2.*t+UP*(5.85-1.11*sin(t*PI))
				g.rod("metal",last,end,.021,.021,IRON,4)
				if k%2==0:g.tri("fabric",last,end,last.lerp(end,.5)-UP*.62,Color(Profile.COLORS[n][k/2%2]))
				else:g.ball("bulb",end-UP*.087,.08,TRIM,5,3)
				last=end
	if not world.low:
		world.verge.reach=32.
		world.verge.flush(node)
	var fronts:MeshInstance3D=g.finish(node,"Lane frontages")
	fronts.layers|=4
	fronts.visibility_range_end=122. if not world.low else 89.
