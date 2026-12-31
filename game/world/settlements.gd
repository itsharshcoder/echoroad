extends RefCounted
const Bharat=preload("res://world/bharat.gd")
# One 120 m parcel per chunk. The 14 m setback reserves through roads
# and shoulders regardless of which side of a seam loads first.
const UP:=Vector3.UP
const STEEL:=Color("384448")
const LIGHT:=Color("d7cbb1")
const SERVICES:=["Trail Clinic","Science Centre","Foundry Supply","Solana Autos","Medical Centre","Mesa Pottery","Orchid Nursery","Sailmakers","Music Academy","Mountain School","Valley Clinic","River Outfitters"]
const DINERS:=["Fox & Fir","Hilltop Kitchen","Freight Stop","Lemon Grove","Atlas Coffee","Dusty Grill","Laguna Kitchen","Marina Diner","Rose Room","Pine Tea","Chai House","Sangam Cafe"]

static func vacant(world:Node3D,c:Vector2i,q:Vector2,r:Vector2)->bool:
	var site:=Rect2(q-r,r*2.)
	for box:Rect2 in world.obstacles[c]:
		if box.intersects(site):return false
	for pavement:Rect2 in world.forecourts[c]:
		if pavement.intersects(site):return false
	return true

static func tree_count(c:Vector2i,n:int,low:bool)->int:
	var count:=33 if n in [0,6,9] else (13 if n in [2,5] else 21)
	count+=posmod(c.x*23+c.y*53,7)
	return mini(10,count) if low else count

static func access_span(x:float,side:float)->float:
	# Join paved highways or farm roads. Terminate at the final driveway
	# where the adjacent parcel has no public through lane.
	var edge:=x+signf(side)*60.
	if is_zero_approx(fmod(edge,600.)):return 50.8
	if is_zero_approx(fmod(edge,240.)):return 55.6
	return 36.

static func has_access(c:Vector2i,n:int)->bool:
	var q:=Vector2(c)*120.+Vector2(60,60)
	var dist:Vector2=(q-q.snapped(Vector2.ONE*600.)).abs()
	return minf(dist.x,dist.y)<70. or posmod(c.x*47+c.y*23+n*13,13)>=7

static func plant_site(world:Node3D,c:Vector2i,q:Vector2,rng:RandomNumberGenerator,j:int)->Vector2:
	# Cluster near the perimeter but retain a clear central service lane.
	var grove_id:=posmod(c.x*31+c.y*13+j/4,4)
	for attempt in 9:
		var x:=rng.randf_range(-45.,45.)
		var z:=rng.randf_range(-45.,45.)
		if attempt<4 and j%5!=0:
			x=(1. if grove_id%2 else -1.)*rng.randf_range(30.,45.)
			z=(1. if grove_id<2 else -1.)*rng.randf_range(29.,45.)
		var site:=q+Vector2(x,z)
		if absf(z)<6.5 or not vacant(world,c,site,Vector2.ONE*2.9):continue
		return site
	return Vector2.INF

static func podium(world:Node3D,c:Vector2i,site:Vector3,s:Vector2,h:float,corner:Vector2,n:int)->void:
	# Recessed doors, a projecting entrance and a return wing break up
	# the box silhouette. The service alley runs parallel to each frontage.
	var g:RefCounted=world.g
	var frame:=Basis(UP,PI if corner.y>0. else 0.)
	var door:=site+frame.z*(s.y+.06)
	var variant:=posmod(c.x*19+c.y*31+int(corner.x)*2+int(corner.y)*3+n,7)
	var material:="brick" if n in [0,2,5,10] or variant==2 else "plaster"
	var warm:=Color(world.District.COLORS[n][variant%2]).lerp(LIGHT,.19+.072*variant)
	var w:=minf(6.8,s.x*(.42+.035*variant))
	g.box(material,door+UP*1.8,Vector3(2.*w,3.6,.78),warm,frame)
	if n in [2,5,7]:
		world.detail.put("workshop",door+frame.z*.41,frame)
	elif variant%2==0:
		world.detail.put("entry",door+frame.z*.41,frame)
		for flank in [-1.,1.]:world.detail.put("slim",door+frame.x*flank*2.16+frame.z*.42+UP*.31,frame)
	else:
		g.box("window",door+UP*1.49+frame.z*.41,Vector3(w,2.81,.099),Color("90b7beac"),frame)
		g.box("stripe",door+UP*1.46+frame.z*.473,Vector3(.089,2.9,.12),STEEL,frame)
	var reach:=2.97 if variant%2==0 else 1.43
	g.box("stripe",door+UP*3.24+frame.z*reach*.5,Vector3(w*2.14,.26,reach+.29),STEEL,frame)
	g.box("bulb",door+UP*3.084+frame.z*reach,Vector3(w*1.43,.061,.097),LIGHT,frame)
	for side in [-1.,1.]:
		var post:Vector3=door+frame.z*(reach-.47)+frame.x*w*side*.91
		if variant%2==0:
			g.rod("stripe",post-UP*.35,post+UP*3.2,.17,.12,LIGHT,7)
			world.block(c,world.flat(post),Vector2.ONE*.17)
		else:
			g.box(material,post-frame.z*.74+UP*1.53,Vector3(.63,3.15,1.27),warm,frame)
		var joinery:Vector3=site+frame.x*w*.91*side+frame.z*s.y
		g.box("stripe",joinery+UP*h*.5,Vector3(.24,h,.56),warm,frame)
	var wing:=site+Vector3(-corner.x*(s.x+1.64),0.,corner.y*(variant-3)*.83)
	var span:=minf(6.1,s.y*.55)
	var roof:=minf(h-.51,4.16+float(variant%3)*2.6)
	g.box(material,wing+UP*(roof*.5-.38),Vector3(3.8,roof+.76,span*2.),warm)
	g.box("stripe",wing+UP*roof,Vector3(4.23,.28,span*2.+.66),STEEL)
	world.block(c,world.flat(wing),Vector2(1.9,span))
	for i in 3:
		var pane:=wing+Vector3(-corner.x*1.96,2.09,(i-1)*span*.61)
		g.box("window",pane,Vector3(.11,1.74,span*.44),Color("a9bfcaab"))
		g.box("stripe",pane+UP*.99,Vector3(.63,.12,span*.5),LIGHT)
	if n in [5,9,10,11] and h>7.4:
		# The rear face of each screen sits flush against the tangent of the wall.
		var pane:=door+UP*3.77
		g.box("window",pane+UP*1.4,Vector3(3.12,2.47,.085),Color("aebdacb2"),frame)
		world.Neighborhood.place(world.chunks[c],"jali_bay",pane+frame.z*.047,frame.get_euler().y,79.)
	elif n in [1,3,4,6,8] and h>9.:
		for f in mini(4,floori((h-5.8)/3.37)+1):
			var shift:float=(-.38 if f%2 else .38) if variant>3 else 0.
			var span_x:=w*(1.02 if variant>3 else 1.81)
			var at:=door+UP*(4.44+f*3.37)+frame.z*.62+frame.x*shift*w
			g.box("stripe",at,Vector3(span_x,.18,1.89),warm,frame)
			g.box("window",at+UP*.57+frame.z*.91,Vector3(span_x-.02,.92,.077),Color("8aabbc80"),frame)
			g.box("stripe",at+UP*1.06+frame.z*.91,Vector3(span_x+.03,.07,.094),STEEL,frame)

static func courtyard(world:Node3D,c:Vector2i,p:Vector3,n:int)->void:
	var g:RefCounted=world.g
	# Internal two-way access with short-stay parking on alternating sides.
	var side:=1. if posmod(c.x+c.y,2) else -1.
	for i in 11:
		var stripe:=p+Vector3(-17.+i*3.4,0.,side*6.25)
		var a:=stripe-Vector3.BACK*2.49
		var b:=stripe+Vector3.BACK*2.49
		a.y=world.height(a.z)+.026
		b.y=world.height(b.z)+.026
		g.quad("stripe",a,b,b+Vector3.RIGHT*.108,a+Vector3.RIGHT*.108,LIGHT)
	if world.low:return
	var site:=p+Vector3(0.,0.,-side*27.)
	site.y=world.height(site.z)
	var key:=posmod(c.x*17+c.y*41+n,4)
	if key==0:
		if n not in [2,4,7] and absf(world.height(site.z+2.)-world.height(site.z-2.))<.04:
			paving(world,c,site,6.1,4.82,Color("998475"))
			world.Neighborhood.place(world.chunks[c],"garden_arbour",site+UP*.035,0. if side>0. else PI,85.)
			world.block(c,world.flat(site),Vector2(2.4,1.73))
			return
		g.rod("kerb",site-UP*.29,site+UP*.28,4.4,4.4,LIGHT,16)
		g.rod("metal",site+UP*.26,site+UP*2.95,1.02,.47,STEEL,10)
		g.ball("stripe",site+UP*3.21,1.42,Color("ae7241"),12,7,Vector3(1.,1.21,1.))
		world.block(c,world.flat(site),Vector2.ONE*4.4)
		return
	var face:=Basis(UP,0. if side>0. else PI)
	var words:String=SERVICES[n] if key==1 else DINERS[n]
	world.streets.shopfront(world.chunks[c],site,face,key,words)
	world.block(c,world.flat(site-face.z*2.),Vector2(4.58,2.32))
	world.life.register(c,site+face.z*1.92+UP*2.53)

static func roadside(world:Node3D,c:Vector2i,q:Vector2)->void:
	var g:RefCounted=world.g
	var offset:=snappedf(q.x,600.)-q.x
	if absf(offset)>60.:return
	# The utility run follows only the eastern verge of the highway.
	if offset>0.:return
	var previous:=Vector3.ZERO
	for i in 3:
		var foot:Vector3=world.surface(q+Vector2(-45.8,(i-1)*42.))
		var top:=foot+UP*8.35
		g.rod("stripe",foot,top,.135,.087,STEEL,6)
		g.box("stripe",top-UP*.34,Vector3(2.64,.143,.135),STEEL)
		world.block(c,world.flat(foot),Vector2.ONE*.14)
		if i>0:
			for wire in [-1.,1.]:
				var last:Vector3=previous+Vector3(wire,-.27,0.)
				for j in 6:
					var t:float=(j+1)/6.
					var end:=previous.lerp(top,t)+Vector3(wire,-.27-sin(t*PI)*.98,0.)
					g.quad("stripe",last,end,end+UP*.047,last+UP*.047,STEEL)
					last=end
		previous=top

static func paving(world:Node3D,c:Vector2i,center:Vector3,width:float,depth:float,tone:Color)->void:
	world.g.box("cobble",center+UP*.008,Vector3(width,.046,depth),tone)
	var span:=Vector2(width,depth)
	world.forecourts[c].append(Rect2(world.flat(center)-span*.5,span))

static func shops(world:Node3D,c:Vector2i,market:Vector3,q:Vector2,store:bool)->void:
	var g:RefCounted=world.g
	var lot:=Vector3(q.x-30.,market.y,q.y-10.)
	paving(world,c,lot,20.8,13.14,Color("786f64"))
	for i in 5:
		var stripe:=lot+Vector3(-6.2+i*3.1,.043,0.)
		g.box("stripe",stripe,Vector3(.097,.01,5.36),LIGHT)
		if i<4:
			var stop:=stripe+Vector3(1.55,.04,-2.28)
			g.box("kerb",stop,Vector3(1.66,.12,.24),Color("c3ad76"))
	for side in [-1.,1.]:
		var bed:Vector3=lot+Vector3.RIGHT*side*9.7
		g.box("kerb",bed+UP*.11,Vector3(1.4,.22,12.7),Color("887966"))
		g.box("brown_mud_leaves_01",bed+UP*.218,Vector3(1.12,.065,12.43))
		for j in 4:world.verge.add("shrub",bed+Vector3(0.,.17,(j-1.5)*2.78),j*.77,.96+j*.14)
		world.block(c,world.flat(bed),Vector2(.7,6.35))
		if not store:
			var seat:Vector3=lot+Vector3(7.87*side,.03,-3.75)
			world.verge.add("bistro",seat,side*.57,1.04)
			world.verge.add("potted",seat+Vector3.BACK*1.78,side,1.18)
	if not store:
		g.box("kerb",market+Vector3(0,.049,1.74),Vector3(10.1,.174,4.1),LIGHT)
		world.verge.add("bench",market+Vector3(.07,.14,1.57),.0,.91)

static func garden(world:Node3D,c:Vector2i,q:Vector2,pos:Vector3,half:Vector2,style:int,house:bool)->void:
	var g:RefCounted=world.g
	var side:=signf(pos.z-q.y)
	var front:=Vector3(pos.x,pos.y,q.y+side*3.45)
	var length:=absf(pos.z-front.z)-half.y+.48
	var width:=7.6 if house else 4.72
	var stone:=Color("988674") if style%2==0 else Color("777167")
	g.box("dry_river_pebbles",pos+UP*.015,Vector3(half.x*2.+1.61,.058,half.y*2.+1.61))
	if length<2.:return
	paving(world,c,front+Vector3.BACK*side*length*.5,width,length,Color("aea28d"))
	if not house:
		var entry:=pos-Vector3.BACK*side*half.y
		g.box("brick",entry+UP*1.59,Vector3(5.64,3.28,.76),LIGHT)
		g.box("window",entry+UP*1.43-Vector3.BACK*side*.41,Vector3(3.31,2.72,.12),Color("7ba4b8c2"))
		g.box("stripe",entry+UP*2.94-Vector3.BACK*side*.98,Vector3(5.83,.2,2.28),STEEL)
		g.box("stripe",entry+UP*1.44-Vector3.BACK*side*.48,Vector3(.1,2.81,.1),STEEL)
		g.box("kerb",entry+UP*.079-Vector3.BACK*side*.81,Vector3(4.18,.15,1.43),stone)
	var gate:=front+Vector3.BACK*side*2.61
	var wall:=minf(10.7,half.x+2.7)-width*.5
	for direction in [-1.,1.]:
		var pier:Vector3=gate+Vector3.RIGHT*direction*(width*.5+.29)
		var center:Vector3=pier+Vector3.RIGHT*direction*wall*.5
		var high:=.58+(style%3)*.16
		g.box("brick" if style%2 else "plaster",center+UP*high*.5,Vector3(wall,high,.29),stone)
		g.box("kerb",center+UP*high,Vector3(wall+.04,.094,.37),LIGHT)
		g.box("kerb",pier+UP*.63,Vector3(.54,1.31,.51),stone)
		g.box("bulb",pier+UP*1.37,Vector3(.35,.15,.32),LIGHT)
		g.box("stripe",pier+UP*1.48,Vector3(.5,.06,.46),STEEL)
		world.block(c,world.flat(center),Vector2(wall*.5+.2,.23))
		if style%2:
			for rail in 2:g.box("stripe",center+UP*(high+.17+rail*.17),Vector3(wall,.102,.081),STEEL)
			for post in 3:g.box("stripe",center+UP*(high+.2)+Vector3.RIGHT*(post-1)*wall*.48,Vector3(.08,.43,.08),STEEL)
		var bed:=center-Vector3.BACK*side*1.18
		g.box("brown_mud_leaves_01",bed,Vector3(wall,.079,1.76))
		world.detail.beds(bed+UP*.03,style,wall,Basis.IDENTITY)
		for k in 2:world.verge.add("shrub",bed+Vector3.RIGHT*wall*(k-.5)*.53,k+style,.86+.18*((style+k)%4))
		if house:world.verge.add("potted",front+Vector3(direction*(width*.5+.6),.02,side*(length-1.52)),direction,1.31)

static func side_yard(world:Node3D,c:Vector2i,q:Vector2,site:Vector3,half:Vector2,style:int,house:bool)->void:
	# Test both side setbacks after every foundation and driveway has been reserved.
	var center:Vector2=world.flat(site)
	var side:=signf(center.y-q.y)
	var direction:=1. if style%2 else -1.
	for sign_x:float in [direction,-direction]:
		var yard:=center+Vector2(sign_x*(half.x+4.64),side*1.94)
		var local:=(yard-q).abs()
		if local.x>41.8 or local.y>42. or local.y<13.:continue
		if not vacant(world,c,yard,Vector2(3.8,4.3)):continue
		var pad:Vector3=world.surface(yard)
		paving(world,c,pad,5.8,4.34,Color("94877b") if style%2 else Color("907963"))
		if house or style%3==0:
			world.Neighborhood.place(world.chunks[c],"garden_arbour",pad+UP*.035,PI if side>0. else 0.,66.)
			world.block(c,yard,Vector2(2.4,1.73))
		else:
			world.verge.add("bistro",pad+UP*.036,style*.44,1.07)
			world.block(c,yard,Vector2.ONE*1.12)
		for j in 4:
			world.verge.add("shrub",pad+Vector3((j-1.5)*1.52,-.09,side*3.02),j*.72,1.34+.21*((style+j)%3))
		var bed:=pad+Vector3.BACK*side*3.02
		world.g.box("brown_mud_leaves_01",bed,Vector3(6.5,.074,1.45))
		world.block(c,world.flat(bed),Vector2(3.25,.74))
		return

static func rural(world:Node3D,node:Node3D,c:Vector2i,q:Vector2,n:int,rng:RandomNumberGenerator)->void:
	var g:RefCounted=world.g
	var dist:Vector2=(q-q.snapped(Vector2.ONE*600.)).abs()
	var highway:=minf(dist.x,dist.y)<70.
	var suburb:Vector2=(q-world.centre(n)).abs()
	var close:=maxf(suburb.x,suburb.y)<float(world.radius(n))+250.
	var seed_id:=posmod(c.x*47+c.y*23+n*13,13)
	var preserve:=not close and not has_access(c,n)
	var grade:=absf(world.height(q.y+40.)-world.height(q.y-40.))
	# The hillside is terraced first. Flat sites can take imported houses.
	var count:=0 if preserve else (6 if close and not world.low else (4 if highway or close else 2))
	var gardens:Array=[]
	var shops_at:=Vector3.ZERO
	if not world.low:world.verge.prepare()
	if count>0:
		var a:Vector3=world.surface(q+Vector2(-access_span(q.x,-1.),-3.45),.022)
		var b:Vector3=world.surface(q+Vector2(access_span(q.x,1.),3.45),.022)
		g.quad("stripe" if world.low else "cobble",a,Vector3(a.x,b.y,b.z),b,Vector3(b.x,a.y,a.z),Color("887f70"),(b.x-a.x)*.5,3.45)
	for j in count:
		var x:float=[-30.,29.,-28.,30.,0.,0.][j]
		var z:float=[-24.,24.,26.,-25.,-26.,26.][j]
		var at:=q+Vector2(x+rng.randf_range(-2.,2.),z+rng.randf_range(-2.,2.))
		var half:=Vector2(rng.randf_range(7.5,11.1),rng.randf_range(7.8,12.2))
		if not vacant(world,c,at,half+Vector2.ONE*1.4):continue
		var pos:Vector3=world.surface(at)
		var local_grade:=absf(world.height(at.y+half.y)-world.height(at.y-half.y))
		var foundation:=local_grade*.5
		var level:=pos+UP*foundation
		if local_grade>.04:g.box("stripe",pos-UP*.16,Vector3(half.x*2.+.68,local_grade+.39,half.y*2.+.68),Color("807767"))
		var facing:=Basis(UP,0. if z<0. else PI)
		if j==0 and grade<.15 and not world.low and (highway or close):
			var market:=pos+facing.z*(1. if seed_id%3==0 else 4.)
			shops_at=market
			if seed_id%3==1:
				Bharat.place(world,c,Bharat.SHOPS[posmod(c.x+c.y*3+n,7)],market,facing)
				world.life.register(c,market+facing.z*5.+UP*3.)
			elif seed_id%3==0:
				world.Neighborhood.place(node,"corner_store",market,facing.get_euler().y,125.)
				world.life.register(c,market+facing.z*6.+UP*3.1)
				world.block(c,world.flat(market),Vector2(7.42,5.64))
			else:
				world.streets.shopfront(node,market,facing,seed_id,DINERS[n] if seed_id%2==0 else SERVICES[n])
				world.life.register(c,market+facing.z*1.94+UP*2.66)
				world.block(c,world.flat(market-facing.z*2.),Vector2(4.56,2.32))
			continue
		var height:=rng.randf_range(5.3,11.5) if not close else rng.randf_range(7.2,17.4)
		var house:bool=(j in [1,5] or (j==2 and close and seed_id%2==0)) and grade<.15 and not world.low and n not in [2,4]
		if j==1 and not world.low and local_grade<.14 and seed_id%4!=0:
			var region:=n if seed_id%4!=2 else posmod(n+c.x+3*c.y,12)
			half=Bharat.place(world,c,Bharat.HOMES[region],pos+UP*.095,facing)
			house=true
		elif house:
			var id:int=world.District.HOME[n][(seed_id+int(j==5))%2]
			if j==5 and seed_id%3==0:id=(id+1+n%4)%6
			if j==2:id=(id+3)%6
			var size:Vector3=world.solana.place(node,world.solana.HOUSES[id],pos-UP*.09,facing.get_euler().y,7.6,140.)
			half=Vector2(size.x,size.z)*.50
			world.block(c,at,half)
		else:
			world.tower(level,half,height,n,rng.randi_range(0,3))
			world.block(c,at,half)
		if not world.low and grade<.15:
			g.box("kerb",pos,Vector3(half.x*2.+.46,.22,half.y*2.+.46),Color("777167"))
			gardens.append([pos,half,j+seed_id,house])
	if not world.low:
		if highway:roadside(world,c,q)
		if close and grade<.15 and seed_id%3==0:
			var stop:=q+Vector2(13.,7.5)
			if vacant(world,c,stop,Vector2(3.,1.65)):
				var site:Vector3=world.surface(stop,.025)
				world.Neighborhood.place(node,"bus_stop_shelter",site,PI,90.)
				world.block(c,stop,Vector2(2.62,1.23))
				world.signboard(node,site+Vector3(0.,2.67,-1.29),DINERS[n],PI)
		if not gardens.is_empty():
			var buildings:MeshInstance3D=g.finish(node,"Rural skyline")
			buildings.layers|=4
			if shops_at!=Vector3.ZERO and seed_id%3!=1:shops(world,c,shops_at,q,seed_id%3==0)
			for plot:Array in gardens:garden(world,c,q,plot[0],plot[1],plot[2],plot[3])
			for plot:Array in gardens:
				if plot[3] or plot[2]%4==0:side_yard(world,c,q,plot[0],plot[1],plot[2],plot[3])
		world.verge.reach=56.
		for k in (14 if preserve else 7):
			var site:=q+Vector2(rng.randf_range(-43.,43.),rng.randf_range(-43.,43.))
			if absf(site.y-q.y)<6. or not vacant(world,c,site,Vector2.ONE*2.7):continue
			var root:Vector3=world.surface(site,-.09)
			world.verge.add("rock" if k%4==0 else "shrub",root,rng.randf()*TAU,rng.randf_range(.85,2.23))
		world.verge.flush(node)
	if preserve or grade>1.:
		for i in 3:
			var rock:=q+Vector2(rng.randf_range(-31.,31.),rng.randf_range(-31.,31.))
			var size:=rng.randf_range(3.6,10.)
			if not preserve and absf(rock.y-q.y)<size+4.:continue
			if not vacant(world,c,rock,Vector2.ONE*size):continue
			g.ball("boulder",world.surface(rock,-1.5),size,Color("928776"),9,5,Vector3(1.,rng.randf_range(.62,1.33),1.))
			world.block(c,rock,Vector2.ONE*size*.88)
