extends RefCounted
const UP:=Vector3.UP
const IRON:=Color("3a4548")
const TRIM:=Color("d3c2a2")
# The order matches Atlas.NAMES. Each district has a skyline and a local trade.
const SHOPS:=[
	["Trailhead","Pine & Pitch","Lodge Bakery","Fir Outfitters","Forest Post"],
	["Alto Books","Luna Optics","Orrery Cafe","Vista Gallery","Astral Hotel"],
	["Foundry Tools","Railway Canteen","Union Tyres","Bay Six","Freight Office"],
	["Citrus Club","Casa Verde","Solana Florist","Lido Salon","Palm Roasters"],
	["Meridian Bank","Avenue Coffee","Linea Design","Exchange Hall","Aurelia Press"],
	["Kiln Studio","Copper Tea","Mesa Leather","Clay Market","Terracotta"],
	["Lotus Garden","Laguna Juices","Reed Nursery","Canopy Cafe","Water Lily"],
	["Anchor Club","Salt House","Marina Supply","Harbour Fish","Blue Sail"],
	["The Regent","Royal Arcade","Pearl Jewels","Crown Cloth","Rose Patisserie"],
	["Deodar Chai","Cedar Wool","Ridge Bakery","Summit Gear","Himalaya Inn"],
	["Paltan Looms","Rajpur Coffee","Doon Sweets","Valley Music","Hill Books"],
	["Ghat Flowers","River Guide","Raft House","Sangam Tea","Ganga Crafts"]]
const HEIGHT:=[12.,24.,15.,15.,74.,12.,16.,26.,39.,14.,20.,13.]
const WINDOW:=[2.25,3.1,2.,3.45,1.85,2.58,3.6,2.7,2.3,2.1,2.5,2.4]
const HOME:=[[5,4],[2,4],[3,1],[0,2],[2,0],[1,3],[4,0],[3,2],[0,5],[5,1],[1,4],[1,5]]
const COLORS:=[["70513e","374b43"],["d1bc9a","718999"],["8e4939","536269"],["d29468","f0dbac"],["304956","839ca5"],["b96142","d39963"],["437b68","b3bb86"],["32768d","d9d5ba"],["c69b65","796050"],["654533","96755c"],["aa6045","e2b579"],["edac68","b85839"]]

# Alternate rooflines use the existing material batches. Keep all overhangs
# inside the frontage setback and avoid extra roof clutter on distant LODs.
static func hip(g:RefCounted,top:Vector3,s:Vector2,pitch:float,tint:Color)->void:
	var x:=Vector3.RIGHT*(s.x+.43)
	var z:=Vector3.BACK*(s.y+.43)
	var ridge:=top+UP*pitch
	var half:=x*.43
	for sign_x:float in [-1.,1.]:
		var end:=top+x*sign_x
		g.tri("roof",end+z*sign_x,end-z*sign_x,ridge+half*sign_x,tint.darkened(.1))
		var edge:=top+z*sign_x
		g.quad("roof",edge-x*sign_x,edge+x*sign_x,ridge+half*sign_x,ridge-half*sign_x,tint)
	g.box("stripe",top,Vector3(x.x*2.,.27,z.z*2.),IRON)

static func terrace(g:RefCounted,top:Vector3,s:Vector2,key:int,tone:Color,detail:bool)->void:
	var side:=1. if key%2 else -1.
	var base:=top+Vector3(s.x*.23*side,0.,s.y*.19)
	var size:=Vector3(s.x*1.13,2.96,s.y*.87)
	g.box("stripe",base+UP*1.48,size,tone.darkened(.18))
	g.box("stripe",base+UP*3.03,Vector3(size.x+.79,.22,size.z+.79),TRIM)
	if not detail:return
	var face:=base-Vector3.BACK*size.z*.5
	g.box("window",face+UP*1.52,Vector3(size.x*.87,2.32,.12),Color("83a6b49b"))
	for k in 4:g.box("stripe",face+UP*1.48+Vector3.RIGHT*(k-1.5)*size.x*.218,Vector3(.12,2.93,.22),IRON)
	var shade:=face-Vector3.BACK*2.8
	for end:float in [-1.,1.]:
		g.box("stripe",shade+Vector3.RIGHT*end*size.x*.41+UP*1.44,Vector3(.17,2.86,.17),IRON)
	g.box("stripe",shade+UP*2.88,Vector3(size.x,.15,.14),IRON)
	for j in 7:
		g.box("stripe",shade+Vector3((j-3)*size.x*.154,2.95,1.36),Vector3(.27,.16,3.61),tone)

static func clerestory(g:RefCounted,top:Vector3,s:Vector2,key:int,tone:Color)->void:
	# A glazed roof lantern with two oversailing eaves on a stepped plinth.
	var turn:=Basis(UP,PI*.5 if s.y>s.x else 0.)
	var x:=maxf(s.x,s.y)*.66
	var z:=minf(s.x,s.y)*.46
	var base:=top+turn.x*x*(.24 if key%2 else -.24)
	g.box("stripe",base+UP*.42,Vector3(2.*x+.62,.92,2.*z+.62),tone,turn)
	g.box("window",base+UP*1.94,Vector3(2.*x,2.19,2.*z),Color("a1bac8a8"),turn)
	g.box("stripe",base+UP*3.06,Vector3(2.*x+1.44,.23,2.*z+1.23),IRON,turn)
	for side:float in [-1.,1.]:
		var line:=base+turn.z*side*(z+.12)
		for k in 5:
			g.box("stripe",line+turn.x*(k-2)*x*.5+UP*1.94,Vector3(.14,2.21,.31),TRIM,turn)
		var ridge:=base+UP*4.54
		var edge:=base+UP*3.14+turn.z*side*(z+.53)
		var half:=turn.x*(x+.64)*side
		g.quad("metal",edge-half,edge+half,ridge+half,ridge-half,IRON)
		var end:=base+turn.x*(x+.64)*side
		var eave:=end+UP*3.14
		var depth:=turn.z*(z+.53)*side
		g.tri("stripe",eave+depth,eave-depth,end+UP*4.54,tone)

static func crown(world:Node3D,p:Vector3,s:Vector2,h:float,n:int,style:int,tone:Color)->void:
	var g:RefCounted=world.g
	var top:=p+UP*h
	var span:=minf(s.x,s.y)
	var wide:=Vector3(s.x*1.94,.31,s.y*1.94)
	var detail:bool=not world.low
	var key:=posmod(roundi(p.x*11.+p.z*23.+h*19.)+style,11)
	if detail and n in [1,3,4,6,7,8] and key in [2,7,10]:
		clerestory(g,top,s,key,tone)
		return
	if detail and n in [0,1,3,6,7,8,9,10,11] and key in [1,4,8]:
		var tile:=Color("904833") if n in [3,6,10,11] else Color("485451")
		hip(g,top,s,span*(.23+.026*key),tile.lerp(tone,.19))
		return
	if n!=2 and key in [0,3,6]:
		terrace(g,top,s,key,tone,detail)
		return
	if n==2 and key<6:
		var width:=s.x*2./3.
		var z:=Vector3.BACK*s.y*.94
		for j in 3:
			var a:=top+Vector3.RIGHT*(width*j-s.x)
			var b:=a+Vector3.RIGHT*width+UP*2.4
			g.quad("metal",a+z,b+z,b-z,a-z,tone)
			g.quad("stripe",b-z,b+z,b+z-UP*2.4,b-z-UP*2.4,Color("61838c"))
			g.tri("stripe",a+z,b+z-UP*2.4,b+z,IRON)
			g.tri("stripe",a-z,b-z,b-z-UP*2.4,IRON)
		return
	match n:
		0,9,10:
			world.streets.gable(p,s,h,Color("354b40") if n==0 else (Color("96422f") if n==9 else Color("555562")))
			if detail and n==9:
				for j in 2:
					var ledge:=top-UP*(j*3.27+.61)
					g.box("wood",ledge,wide*1.09,Color("80573d"))
					for k in [-1.,1.]:
						var at:Vector3=ledge+Vector3.BACK*k*s.y
						g.box("wood",at+UP*.83,Vector3(s.x*1.99,.11,.15),TRIM)
						for l in 11:g.box("wood",at+UP*.45+Vector3.RIGHT*(l-5)*s.x*.192,Vector3(.11,.91,.14),TRIM)
		1:
			g.box("stripe",top,wide,TRIM)
			if style%2==0:
				g.rod("stripe",top,top+UP*1.23,span*.51,span*.49,TRIM,12)
				g.ball("stripe",top+UP*1.18,span*.48,Color("567c80"),12,6,Vector3(1.,.79,1.))
			else:g.box("stripe",top+UP*1.39,Vector3(s.x,2.78,s.y),tone.darkened(.25))
		2:
			g.box("metal",top,wide,IRON)
			for k in (3 if detail else 1):
				var a:=top+Vector3((k-1)*s.x*.51,0,0)
				var end:=a+UP*(3.+style*1.85)
				g.rod("brick",a,end,1.32,.92,Color("994f39"),8)
				g.rod("stripe",end-UP*.74,end,1.,1.,TRIM,8)
		3,6:
			for j in (maxi(1,floori(h/3.4)) if detail else 1):
				var at:=top-UP*j*3.4
				g.box("stripe",at,wide*1.075,TRIM)
				if n==6 and detail:
					for side in [-1.,1.]:
						var lip:Vector3=at+Vector3(s.x*side,.14,0)
						g.box("wood",lip,Vector3(.58,.32,s.y*1.57),IRON)
						for k in 9:
							var sprig:=lip+Vector3.BACK*(k-4)*s.y*.17
							var r:=Vector3.BACK*s.y*.124
							var lean:=Vector3(side*.56,.91+.28*sin(k),0)
							g.quad("leaf_b",sprig-r,sprig+r,sprig+r+lean,sprig-r+lean)
			if n==3 and style%2==1:world.streets.gable(p,s,h,Color("a44f35"))
		4:
			g.box("stripe",top+UP*1.52,Vector3(s.x*1.35,3.04,s.y*1.35),IRON)
			if style>1:g.rod("metal",top,top+UP*12.,.28,.08,IRON,6)
		5:
			g.box("stripe",top,wide,tone.darkened(.17))
			g.box("stripe",top+UP*1.21,Vector3(s.x*.98,2.42,s.y*1.08),tone)
			if detail:
				for k in 9:g.box("wood",top+Vector3((k-4)*s.x*.205,-.78,0),Vector3(.28,.26,s.y*2.13),IRON)
		7:
			g.box("stripe",top,wide,TRIM)
			var mast:=top+UP*7.
			g.rod("metal",top,mast,.16,.083,TRIM,6)
			g.tri("fabric",mast,mast-UP*1.7,mast+Vector3(3.,-.91,.51),Color("d3563f"))
			if detail:
				for j in maxi(1,floori(h/4.)):g.box("stripe",top-UP*(j*4.),wide*1.04,TRIM)
		8:
			for k in 3:
				var f:=1.54-.32*k
				g.box("stripe",top+UP*(k*1.62+.81),Vector3(s.x*f,1.62,s.y*f),tone.lerp(TRIM,k*.28))
				g.box("stripe",top+UP*(k+1)*1.62,Vector3(s.x*f+.45,.22,s.y*f+.45),TRIM)
		11:
			g.box("stripe",top,wide,TRIM)
			g.rod("stripe",top,top+UP*1.68,span*.37,span*.37,tone,8)
			g.rod("roof",top+UP*1.68,top+UP*5.24,span*.46,.15,Color("ab4931"),8)
			g.rod("gold",top+UP*5.,top+UP*6.2,.15,.04,TRIM,6)

# Build only on the straight spans between rounded corners. All of this
# relief is merged per block and drops out before the main skyline.
static func fronts(g:RefCounted,p:Vector3,s:Vector2,h:float,radius:float,n:int,style:int,tone:Color,alley_side:float)->void:
	var key:=posmod(roundi(p.x*13.+p.z*7.+h)+style,17)
	var floors:=maxi(2,roundi(h/3.36))
	var level:=h/floors
	var trim:=TRIM.lerp(tone,.17+.07*(key%4))
	var timber:=Color("674531") if n==0 else Color("873e29")
	for i in 2:
		var sign_out:=signf(fposmod(p.x if i==1 else p.z,120.)-60.)
		if i==1 and alley_side!=0.:sign_out=alley_side
		var face:=Basis(UP,(PI*.5 if i==1 else 0.)+(PI if sign_out<0. else 0.))
		var width:=(s.x if i==0 else s.y)-radius
		var mid:=p+face.z*(s.y if i==0 else s.x)
		var span:=minf(width-.28,3.4+float(key%4)*.77)
		if span<1.65:continue
		var offset:=(width-span-.15)*(.66 if (key+i)%2==0 else -.66)
		var bay:=mid+face.x*offset
		if i==1 and alley_side!=0. and n in [2,7]:
			# Loading bays face the service lane. Keep the canopy above cars.
			var navy:=Color("254a60") if n==7 else Color("62362b")
			var reach:=minf(3.75,width-.2)
			g.box("stripe",mid+UP*1.79,Vector3(reach*2.,3.63,.29),navy,face)
			for j in 2:
				var shutter:=mid+face.x*(j-.5)*reach+face.z*.17
				var paint:=Color("617880") if (key+j)%3 else Color("8e523d")
				g.box("stripe",shutter+UP*1.58,Vector3(reach-.26,3.14,.12),paint,face)
				for k in 6:
					g.box("stripe",shutter+UP*(.31+k*.48)+face.z*.069,Vector3(reach-.27,.062,.056),IRON,face)
			g.box("stripe",mid+UP*3.65+face.z*.79,Vector3(reach*2.+.55,.22,1.86),navy,face)
			g.box("stripe",mid+UP*3.65+face.z*1.72,Vector3(reach*2.+.55,.16,.09),trim,face)
		match n:
			0,9,10,11:
				# Timber galleries, painted valley verandas and stone river balconies.
				var paint:=timber if n in [0,9] else (Color("3d685e") if n==10 else Color("aa5138"))
				var deck:=bay+UP*level+face.z*.49
				g.box("stripe",deck,Vector3(span*2.,.22,1.14),trim,face)
				g.box("stripe",deck+UP*.99+face.z*.51,Vector3(span*2.,.1,.1),paint,face)
				for j in 7:
					var post:=deck+face.x*(j-3)*span*.32+face.z*.51
					var height:=level if j in [0,3,6] else .98
					g.box("stripe",post+UP*height*.5,Vector3(.113,height,.13),paint,face)
				g.box("stripe",deck+UP*level,Vector3(span*2.+.29,.17,1.39),paint,face)
			2,5,8:
				# Brick piers, ochre sun screens or classical capitals.
				var paint:=tone.darkened(.24) if n==2 else trim
				var rise:=minf(h,level*(2 if n!=8 else 3))
				var count:=4 if n==5 else 2
				for j in count+1:
					var pier:=bay+face.x*span*(2.*j/count-1.)
					g.box("stripe",pier+UP*rise*.5,Vector3(.23 if n==5 else .46,rise,.62),paint,face)
					if n==8:g.box("stripe",pier+UP*(rise-.31),Vector3(.89,.48,.93),trim,face)
				g.box("stripe",bay+UP*rise,Vector3(span*2.+.99,.31,1.06),paint,face)
				if n==2:
					g.box("stripe",bay+UP*(level+.1)+face.z*.82,Vector3(span*1.8,.24,1.81),IRON,face)
			4:
				# Narrow silver fins stay seated even on rounded glass towers.
				if i==0:continue
				for j in 5:
					var fin:=mid+face.x*(j-2)*width*.46
					g.box("stripe",fin+UP*h*.5,Vector3(.18,h,.5),Color("87969a"),face)
			1,3,6,7:
				var accent:=Color("336076") if n==7 else (Color("41644e") if n==6 else trim)
				for j in range(2 if n==7 and alley_side!=0. and i==1 else 1,mini(floors,4)):
					var deck:=bay+UP*(level*j)+face.z*.48
					g.box("stripe",deck,Vector3(span*2.,.21,1.23),trim,face)
					g.box("stripe",deck+UP*.83+face.z*.54,Vector3(span*2.,.16,.1),accent,face)
					for k in [-1.,0.,1.]:
						g.box("stripe",deck+face.x*float(k)*(span-.11)+UP*.4+face.z*.54,Vector3(.091,.82,.09),accent,face)
