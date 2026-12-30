extends RefCounted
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
	return true

static func tree_count(c:Vector2i,n:int,low:bool)->int:
	var count:=23 if n in [0,6,9] else (9 if n in [2,5] else 16)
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
	for attempt in 6:
		var x:=rng.randf_range(-45.,45.)
		var z:=rng.randf_range(-45.,45.)
		if attempt<2 and j%3!=0:
			x=(1. if j%2 else -1.)*rng.randf_range(35.,45.)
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
	var material:="brick" if n in [0,2,5,10] else "plaster"
	var warm:=Color(world.District.COLORS[n][1]).lerp(LIGHT,.42)
	var w:=minf(6.8,s.x*.61)
	g.box(material,door+UP*1.8,Vector3(2.*w,3.6,.78),warm,frame)
	g.box("window",door+UP*1.49+frame.z*.41,Vector3(w,2.81,.099),Color("90b7beac"),frame)
	g.box("stripe",door+UP*1.46+frame.z*.473,Vector3(.089,2.9,.12),STEEL,frame)
	g.box("stripe",door+UP*3.24+frame.z*1.47,Vector3(w*2.14,.26,3.34),STEEL,frame)
	g.box("bulb",door+UP*3.084+frame.z*2.93,Vector3(w*1.43,.061,.097),LIGHT,frame)
	for side in [-1.,1.]:
		var post:Vector3=door+frame.z*2.49+frame.x*w*side*.91
		g.rod("stripe",post-UP*.35,post+UP*3.2,.17,.12,LIGHT,7)
		world.block(c,world.flat(post),Vector2.ONE*.17)
		var joinery:Vector3=site+frame.x*s.x*.67*side+frame.z*s.y
		g.box("stripe",joinery+UP*h*.5,Vector3(.24,h,.34),warm,frame)
	var wing:=site+Vector3(-corner.x*(s.x+1.64),0.,corner.y*1.3)
	var span:=minf(6.1,s.y*.55)
	var roof:=minf(h-.51,4.16+float(posmod(c.y+int(corner.x)+n,3))*2.6)
	g.box(material,wing+UP*(roof*.5-.38),Vector3(3.8,roof+.76,span*2.),warm)
	g.box("stripe",wing+UP*roof,Vector3(4.23,.28,span*2.+.66),STEEL)
	world.block(c,world.flat(wing),Vector2(1.9,span))
	for i in 3:
		var pane:=wing+Vector3(-corner.x*1.96,2.09,(i-1)*span*.61)
		g.box("window",pane,Vector3(.11,1.74,span*.44),Color("a9bfcaab"))
		g.box("stripe",pane+UP*.99,Vector3(.63,.12,span*.5),LIGHT)
	if n in [1,3,4,6,8] and h>11.:
		for f in 2:
			var at:=door+UP*(4.44+f*3.37)+frame.z*.62
			g.box("stripe",at,Vector3(w*1.81,.18,1.89),warm,frame)
			g.box("window",at+UP*.57+frame.z*.91,Vector3(w*1.79,.92,.077),Color("8aabbc80"),frame)
			g.box("stripe",at+UP*1.06+frame.z*.91,Vector3(w*1.84,.07,.094),STEEL,frame)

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
	var count:=0 if preserve else (5 if close else (4 if highway else 2))
	if count>0:
		var a:Vector3=world.surface(q+Vector2(-access_span(q.x,-1.),-3.45),.022)
		var b:Vector3=world.surface(q+Vector2(access_span(q.x,1.),3.45),.022)
		g.quad("stripe" if world.low else "cobble",a,Vector3(a.x,b.y,b.z),b,Vector3(b.x,a.y,a.z),Color("887f70"),(b.x-a.x)*.5,3.45)
	for j in count:
		var x:float=[-30.,29.,-28.,30.,0.][j]
		var z:float=[-24.,24.,26.,-25.,-26.][j]
		var at:=q+Vector2(x+rng.randf_range(-2.,2.),z+rng.randf_range(-2.,2.))
		var half:=Vector2(rng.randf_range(7.5,11.1),rng.randf_range(7.8,12.2))
		if not vacant(world,c,at,half+Vector2.ONE*1.4):continue
		var pos:Vector3=world.surface(at)
		var local_grade:=absf(world.height(at.y+half.y)-world.height(at.y-half.y))
		var foundation:=local_grade*.5
		var level:=pos+UP*foundation
		if local_grade>.04:g.box("stripe",pos-UP*.16,Vector3(half.x*2.+.68,local_grade+.39,half.y*2.+.68),Color("807767"))
		var facing:=Basis(UP,0. if z<0. else PI)
		if j==0 and grade<.15 and not world.low and highway:
			var market:=pos+facing.z*4.
			if seed_id%3==0:
				world.Neighborhood.place(node,"corner_store",market,facing.get_euler().y,125.)
				world.life.register(c,market+facing.z*6.+UP*3.1)
				world.block(c,world.flat(market),Vector2(7.42,5.64))
			else:
				world.streets.shopfront(node,market,facing,seed_id,DINERS[n] if seed_id%2==0 else SERVICES[n])
				world.life.register(c,market+facing.z*1.94+UP*2.66)
				world.block(c,world.flat(market-facing.z*2.),Vector2(4.56,2.32))
			continue
		var height:=rng.randf_range(5.3,11.5) if not close else rng.randf_range(7.2,17.4)
		if j==1 and grade<.15 and not world.low and n not in [2,4]:
			var id:int=world.District.HOME[n][seed_id%2]
			var size:Vector3=world.solana.place(node,world.solana.HOUSES[id],pos-UP*.09,facing.get_euler().y,7.6,140.)
			world.block(c,at,Vector2(size.x,size.z)*.48)
		else:
			world.tower(level,half,height,n,rng.randi_range(0,3))
			world.block(c,at,half)
		if not world.low and grade<.15:
			var length:=absf(at.y-q.y)-3.45
			var path:=Vector3(pos.x,pos.y+.018,at.y-signf(z)*length*.5)
			g.box("cobble",path,Vector3(4.8,.028,length),Color("b4a99a"))
	if not world.low:
		if highway:roadside(world,c,q)
		world.verge.prepare()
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
