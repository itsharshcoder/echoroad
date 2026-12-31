extends RefCounted
# Local architecture uses the same tile coordinates and PBR materials as the boulevard.
const UP:=Vector3.UP
const CREAM:=Color("eee0bf")
const IRON:=Color("3e4645")
const TIMBER:=Color("805434")
const SHOPS:=["Juniper Lodge","Alto Books","Ironworks","Citrus","Exchange","Copper & Clay","Palm House","Harbour Fish","Regent","Deodar Tea Room","Paltan Textiles","Raft House"]
const MARKET:=["Chai Gali","Kesar Sweets","Spice Lane","Pahadi Wool","Mango Lassi","River Rafts","Hill Bakery","Cycle Works","Tea Garden","Kite House","Copper Kettle","Momo Corner"]
var g:RefCounted
var world:Node3D

func init(owner:Node3D)->void:
	world=owner
	g=owner.g

func shopfront(parent:Node3D,p:Vector3,b:Basis,seed_id:int,word:String,upper_owned:bool=false)->void:
	var address:=posmod(roundi(p.x*3.+p.z*7.)+seed_id,17)
	var kind:=posmod(word.hash()+(0 if world.low else address),5)
	var palette:=["c84c41","137972","dda137","414b88","418db1","9c3560","235875","65945c","7962a3","db7444","197f98","334453"]
	var tone:=Color(palette[posmod(word.hash()+roundi(p.x+p.z),palette.size())])
	var raised:=not upper_owned and kind in [3,4]
	if raised:
		var floor_at:=p+UP*4.82-b.z*1.98
		g.box("market",floor_at,Vector3(8.68,2.72,4.39),Color(tone.lerp(CREAM,.57),.1),b)
		g.box("stripe",floor_at+UP*1.44,Vector3(9.05,.22,4.81),CREAM,b)
		var screened:bool=not world.low and address%4==0
		var bays:=3 if screened else 2+address%3
		var step:=8./bays
		for j in bays:
			var glass:=floor_at+b.z*2.24+b.x*((j+.5)*step-4.)
			g.box("market",glass,Vector3(step-.48,1.65,.11),Color("425867",.3),b)
			if screened and j==1:
				world.Neighborhood.place(parent,"jali_bay",glass-UP*1.07+b.z*.068,b.get_euler().y,57.,.72)
			else:
				g.box("stripe",glass+UP*.94+b.z*.13,Vector3(step-.15,.11,.42),CREAM,b)
		if kind==3:
			g.rod("stripe",floor_at+UP*1.49,floor_at+UP*2.82,1.14,1.02,IRON,10)
		else:
			g.box("stripe",floor_at+UP*1.88,Vector3(5.3,.81,2.76),tone,b)
	elif not upper_owned and not world.low and address%2==0:
		var roof:=p+UP*3.52-b.z*2.
		var ridge:=roof+UP*(1.05+.18*(address%4))
		var eave:=b.x*4.48
		for side:float in [-1.,1.]:
			var edge:=roof+b.z*2.38*side
			g.quad("roof",edge-eave*side,edge+eave*side,ridge+eave*side,ridge-eave*side,tone.darkened(.24))
			var end:=roof+eave*side
			g.tri("stripe",end+b.z*2.38*side,end-b.z*2.38*side,ridge+eave*side,CREAM)
	g.box("plaster" if kind%2 else "brick",p+UP*1.67-b.z*2.,Vector3(8.7,3.44,4.46),tone.lerp(CREAM,.35),b)
	g.box("metal",p+UP*3.46-b.z*2.,Vector3(8.91,.15,4.61),tone.darkened(.28),b)
	var entrance:=1 if kind in [0,1,3] else (2 if address%2 else 0)
	for j in 3:
		var pane:=p+b.x*(j-1)*2.72
		var sill:=.065 if j==entrance else (.55 if kind%2 else .28)
		g.box("window",pane+UP*(1.39+sill*.5)+b.z*.24,Vector3(2.57,2.78-sill,.06),Color("d6b48c98") if world.low else Color(.95,.59+kind*.058,float(address+1)/19.,.025),b)
		g.box("wood",pane+UP*sill*.5+b.z*.45,Vector3(2.68,sill,.47),CREAM,b)
		if world.low or j==entrance:continue
		# Make the frontage legible from the side. The frame projects beyond the glazing.
		var reveal:=pane+b.z*.34
		if kind==3:
			var spring:=reveal+UP*1.94
			for k in 8:
				var t:=PI*k/8.
				var u:=PI*(k+1)/8.
				var a:=b.x*cos(t)*1.28+UP*sin(t)*.72
				var end:=b.x*cos(u)*1.28+UP*sin(u)*.72
				g.quad("wood",spring+a,spring+end,spring+end*1.09,spring+a*1.09,CREAM)
			g.box("wood",spring,Vector3(2.6,.089,.12),TIMBER,b)
		elif kind==4:
			for divider in [-.46,.46]:
				g.box("metal",reveal+b.x*divider+UP*1.57,Vector3(.052,2.31,.074),IRON,b)
			g.box("metal",reveal+UP*2.19,Vector3(2.55,.061,.096),IRON,b)
	# The return walls are the first faces visible from the driver's seat.
	if not world.low:
		for side:float in [-1.,1.]:
			var corner:=p+b.x*side*4.37-b.z*2.
			var trim:=tone.darkened(.44)
			g.box("kerb",corner+UP*.22,Vector3(.16,.44,4.47),trim,b)
			g.box("metal",corner-b.z*1.96+UP*1.73,Vector3(.13,3.46,.12),IRON,b)
			var pane:=corner+b.z*.82+UP*1.56
			g.box("wood",pane,Vector3(.12,2.08,2.39),TIMBER,b)
			g.box("window",pane+b.x*side*.07,Vector3(.04,1.89,2.21),Color("9daca59a"),b)
			g.box("metal",pane+b.x*side*.105,Vector3(.05,1.96,.062),IRON,b)
			g.box("kerb",pane-UP*1.04,Vector3(.42,.13,2.51),CREAM,b)
		var middle:=p+UP*1.44+b.z*.32
		var door:=middle+b.x*(entrance-1)*2.72
		g.box("metal",door,Vector3(.063,2.48,.065),IRON,b)
		g.box("metal",door+b.x*.16+UP*.02,Vector3(.043,.61,.08),CREAM,b)
		for side:float in [-1.,1.]:
			g.box("wood",middle+b.x*side*1.345,Vector3(.112,2.6,.14),TIMBER,b)
	var lip:=p+UP*2.69+b.z*1.63
	var top:=p+UP*3.17+b.z*.22
	if kind==2 or kind==4:
		g.box("metal",p+UP*2.83+b.z*.76,Vector3(9.18,.24,2.13),tone,b)
		g.box("bulb",p+UP*2.73+b.z*1.69,Vector3(8.78,.044,.055),CREAM,b)
		for side in [-1.,1.]:
			g.box("wood",p+b.x*side*4.22+UP*1.44+b.z*.45,Vector3(.3,2.91,.53),TIMBER,b)
	elif kind==1:
		g.box("japanese_cedar_planks",p+UP*2.87+b.z*.87,Vector3(9.1,.21,1.7),TIMBER,b)
		for j in 3:
			var pos:=p+b.x*(j-1)*2.72+UP*2.76+b.z*1.35
			g.rod("metal",pos,pos-UP*.21,.018,.018,IRON,5)
			g.rod("metal",pos-UP*.19,pos-UP*.36,.055,.215,IRON,8)
			g.rod("bulb",pos-UP*.36,pos-UP*.4,.155,.123,CREAM,8)
	for i in (0 if kind in [1,2,4] else 12):
		var a:=b.x*(i-6)*.75
		var end:=a+b.x*.75
		var tint:=CREAM if i%(3 if kind==0 else 6)==0 else tone
		g.quad("fabric",top+a,top+end,lip+end,lip+a,tint)
		g.quad("fabric",lip+a,lip+end,lip+end-UP*.14,lip+a-UP*.14,tint)
	g.box("stripe",top+UP*.41,Vector3(8.8,.83,.29),tone.darkened(.42),b)
	world.signboard(parent,top+UP*.4+b.z*.165,word,b.get_euler().y)
	for side in [-1.,1.]:
		var pole:Vector3=lip+b.x*side*4.32
		g.rod("stripe",pole,pole-UP*2.77,.047,.058,IRON,7)
		if kind in [2,4] or seed_id%2:continue
		var counter:=pole-UP*1.85-b.x*signf(side)*1.24
		g.box("wood",counter-UP*.47,Vector3(2.12,.95,.69),CREAM,b)
		for k in 5:
			var item:=counter+b.x*(k-2)*.34+UP*.09
			if not world.low and kind==1:
				g.rod("metal",item-UP*.079,item+UP*.23,.111,.098,tone,7)
				g.rod("stripe",item+UP*.194,item+UP*.25,.104,.107,CREAM,7)
			else:
				g.ball("stripe",item,.173,Color("e39738") if k%2 else Color("9ea333"),6,4)

func gable(p:Vector3,s:Vector2,h:float,tone:Color)->void:
	var peak:=p+UP*(h+3.9)
	var r:=Vector3.RIGHT*(s.x+1.25)
	for side in [-1.,1.]:
		var offset:Vector3=Vector3.BACK*side*(s.y+1.24)
		var edge:=p+UP*h+offset
		g.quad("roof",edge-r,edge+r,peak+r,peak-r,tone)
		g.rod("wood",edge-r,edge+r,.15,.15,CREAM,6)
		var mid:Vector3=p+UP*h+r*side
		g.tri("wood",mid-offset,mid+offset,mid+UP*3.9,CREAM)
	g.box("brick",p+Vector3(s.x*.64,h+3.,-2.),Vector3(1.4,5.,1.64))
	for j in 3:
		var window:=p+Vector3((j-1)*s.x*.55,h+1.,s.y*.81)
		g.box("wood",window,Vector3(3.,2.5,3.6),CREAM)
		g.box("window",window+Vector3.BACK*1.83,Vector3(2.34,1.87,.06),Color("dbbc8ea3"))
		g.box("stripe",window+UP*1.32,Vector3(3.28,.18,4.),IRON)

func pavement(p:Vector3)->void:
	# Graded paving follows the terrain at both ends of every slab.
	for side in [-1.,1.]:
		for j in 24:
			var a:=p+Vector3(side*50.95,0,j*4.-48.)
			var end:=a+Vector3.BACK*3.986
			a.y=world.height(a.z)+.119
			end.y=world.height(end.z)+.119
			var back:Vector3=Vector3.RIGHT*side*4.53
			if side>0.:
				var swap:=a
				a=end
				end=swap
			g.quad("cobble",a-back,a,end,end-back,Color("c2bbae"))
			g.quad("kerb",a-UP*.14,end-UP*.14,end,a,CREAM)
			g.quad("kerb",a-back*.042+UP*.007,a+UP*.007,end+UP*.007,end-back*.042+UP*.007,CREAM)

func streets(c:Vector2i,node:Node3D,p:Vector3,n:int,lot:bool)->void:
	var busy:=n>=9 and not lot
	var rng:=RandomNumberGenerator.new()
	rng.seed=791+c.x*397+c.y*11
	for j in (4 if lot else 8):
		var side:=1. if j%2==0 else -1.
		var x:=side*48.1
		var z:float=[-39.,-15.,15.,39.][j/2]
		if lot:z*=.82
		var at:=p+Vector3(x,0,z)
		at.y=world.height(at.z)
		var arm:=Vector3.RIGHT*side*1.49
		g.rod("stripe",at,at+UP*6.,.106,.049,IRON,6)
		g.rod("stripe",at+UP*6.,at+arm+UP*6.41,.069,.051,IRON,6)
		g.box("stripe",at+arm+UP*6.4,Vector3(.94,.096,.28),IRON)
		g.box("bulb",at+arm+UP*6.33,Vector3(.81,.044,.22),CREAM)
		world.life.register(c,at+arm+UP*6.17)
		world.block(c,Vector2(at.x,at.z),Vector2.ONE*.105)
		if busy and j>=2:
			var prior:=p+Vector3(x,0,[-39.,-15.,15.,39.][j/2-1])
			prior.y=world.height(prior.z)
			var old:=prior+UP*5.2
			for k in 13:
				var t:float=(k+1)/13.
				var knot:=prior.lerp(at,t)+UP*(5.2-1.23*sin(PI*t))
				g.rod("stripe",old,knot,.026,.026,IRON,4)
				g.tri("stripe",old,knot,old.lerp(knot,.5)-UP*.68,[Color("e09637"),CREAM,Color("4b8780"),Color("c85d44")][k%4])
				old=knot
	if lot:return
	var which:=posmod(c.x+c.y,4)
	for street in [-1.,1.]:
		var b:=Basis(UP,PI*.5*float(street))
		var count:=7 if busy else (5 if n in [1,3,4,6,7,8] else 3)
		for j in count:
			var z:float=(j-(count-1)*.5)*10.7
			var front:=p+Vector3(44.6*float(street),0.,z)
			front.y=world.height(front.z)
			var idx:=rng.randi_range(0,MARKET.size()-1)
			var word:String=world.District.SHOPS[n][posmod(j+c.x*3+c.y+int(street),5)]
			shopfront(node,front,b,idx,word if j<5 else MARKET[idx])
			if j%2==1:world.life.register(c,front+b.z*2.04+UP*2.61)
			world.block(c,Vector2(front.x-b.z.x*1.4,front.z),Vector2(2.91,4.5))
	if which==0 or busy:
		for k in 4:
			var entry:=p+Vector3((k-1.5)*11.,0,45.)
			entry.y=world.height(entry.z)
			shopfront(node,entry,Basis.IDENTITY,k,world.District.SHOPS[n][(k+which)%5])
			world.block(c,Vector2(entry.x,entry.z-1.4),Vector2(4.5,2.91))

func spire(p:Vector3,n:int)->void:
	var copper:=Color("ac6942")
	if n==10 or n==1:
		g.box("stripe",p+UP*4.,Vector3(6.,8.,6.),Color("aa694a"))
		for side in 4:
			var face:=Basis(UP,side*PI*.5)
			var at:=p+face.z*3.12+UP*5.6
			g.rod("stripe",at-face.z*.12,at+face.z*.08,1.74,1.74,CREAM,28)
			for j in 12:
				var v:=UP.rotated(face.z,j*TAU/12.)
				g.rod("stripe",at+face.z*.14+v*1.26,at+face.z*.14+v*1.56,.056,.051,IRON,5)
			for t in [-1.,.7]:
				g.rod("stripe",at+face.z*.18,at+face.z*.18+UP.rotated(face.z,t)*1.14,.079,.048,IRON,6)
		g.rod("roof",p+UP*8.,p+UP*14.6,5.46,.22,IRON,8)
	elif n in [6,11]:
		for k in 4:
			g.rod("stripe",p+UP*k*2.,p+UP*(k*2.+2.),6.-k,4.-k,copper if k%2 else CREAM,12)
		g.rod("stripe",p+UP*8.,p+UP*13.,1.9,.07,copper,14)
	elif n in [2,5]:
		for s in [-1.,1.]:
			var root:Vector3=p+Vector3.RIGHT*s*3.
			for j in 8:g.rod("stripe",root+UP*j*1.7,root+UP*(j+1)*1.7,1.08,.94,CREAM if j%2 else copper,12)
	else:
		g.rod("stripe",p,p+UP*6.,3.6,2.1,CREAM,20)
		g.rod("stripe",p+UP*6.,p+UP*8.,4.4,4.4,IRON,24)
		g.rod("stripe",p+UP*8.,p+UP*15.,3.,.08,copper,20)

func crossing(c:Vector2i,p:Vector3)->void:
	# Match the 100 m strip between the two decks, including its linear grade.
	var south:float=world.height(p.z+50.)
	var north:float=world.height(p.z-50.)
	var grade:=(south-north)*.01
	var slope:=Basis(Vector3.RIGHT,UP,Vector3(0.,grade,1.))
	p.y=(north+south)*.5
	# Bridge decks at both tile seams. Stepped stone banks contain the river.
	for side in [-1.,1.]:
		var sx:=float(side)
		var bank:=p+Vector3(43*sx,0,0)
		# Breaks in the promenade allow access to the shallow steps.
		for segment in [-33.,0.,33.]:
			world.block(c,Vector2(bank.x+sx*1.1,bank.z+segment),Vector2(.085,11.))
		for j in 7:
			g.box("kerb",bank-Vector3.RIGHT*(sx*j*1.27)-UP*(.28+j*.42),Vector3(1.36,.56,100.),CREAM,slope)
		if not world.low:
			var plants:=MultiMesh.new()
			plants.transform_format=MultiMesh.TRANSFORM_3D
			plants.mesh=world.shrubs
			plants.instance_count=21
			for j in plants.instance_count:
				var size:=.53+.42*absf(sin(j*14.63+p.z))
				var shore:=bank+Vector3(-sx*(2.68+.57*sin(j*2.52)),-.64,(j-10)*4.31)
				shore.y+=grade*(shore.z-p.z)
				plants.set_instance_transform(j,Transform3D(Basis(UP,j*2.31).scaled(Vector3(size*1.25,size*1.65,size*1.95)),shore))
			var margin:=MultiMeshInstance3D.new()
			margin.multimesh=plants
			margin.visibility_range_end=76.
			margin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.chunks[c].add_child(margin)
			for j in 4:
				var base:=bank+Vector3(sx*2.75,0.,[-33.,-6.6,6.6,33.][j])
				base.y=p.y+grade*(base.z-p.z)
				g.box("kerb",base+UP*.16,Vector3(1.52,.32,4.74),Color("908c7c"),slope)
				g.box("brown_mud_leaves_01",base+UP*.31,Vector3(1.25,.08,4.42),Color.WHITE,slope)
				world.block(c,world.flat(base),Vector2(.76,2.37))
				if j%2==0:
					# Keep the river sightline open from both promenades.
					world.detail.beds(base+UP*.3,j+c.y,4.,Basis(UP,PI*.5))
				else:
					var top:=base+UP*4.65
					g.rod("metal",base,top,.104,.066,IRON,7)
					g.rod("metal",top,top+UP*.15,.37,.23,IRON,7)
					g.rod("bulb",top+UP*.15,top+UP*.86,.22,.31,CREAM,7)
					g.rod("metal",top+UP*.86,top+UP*1.17,.46,.07,IRON,7)
					world.life.register(c,top)
					world.detail.beds(base+UP*.3,3,3.6,Basis(UP,PI*.5))
			var last:=Vector3.ZERO
			var crest:=Vector3.ZERO
			for j in 35:
				var toe:=bank+Vector3(-sx*(9.+1.65*sin(j*.83)+1.27*sin(j*.47+p.z)),-2.22,(j-17)*2.88)
				var lip:=bank+Vector3(-sx*3.3,-.88,toe.z-bank.z)
				toe.y+=grade*(toe.z-p.z)
				lip.y+=grade*(lip.z-p.z)
				if j>0:g.quad("dry_river_pebbles",last,crest,lip,toe)
				last=toe
				crest=lip
				if j%3==0:g.ball("dry_river_pebbles",toe+Vector3(sx,.19,0),.69+sin(j)*.33,CREAM,8,5,Vector3(1.,.83,1.72))
		for j in 9:
			var pos:=bank+Vector3(1.1*sx,0,(j-4)*11.)
			pos.y=p.y+grade*(pos.z-p.z)
			g.rod("stripe",pos,pos+UP*.95,.07,.062,IRON,6)
			if j<8 and j not in [2,5]:
				var next:=pos+Vector3.BACK*11.
				next.y=p.y+grade*(next.z-p.z)
				g.rod("stripe",pos+UP*.9,next+UP*.9,.048,.048,IRON,5)
		var rail:=p+Vector3(0,0,sx*49.8)
		rail.y=world.height(rail.z)
		world.block(c,world.flat(rail),Vector2(43.5,.34))
		g.box("kerb",rail-UP*.53,Vector3(87.,1.,.67),CREAM)
		g.box("stripe",rail+UP*.53,Vector3(87.,.16,.14),IRON)
		for j in 21:
			var foot:=rail+Vector3.RIGHT*(j-10)*4.2
			g.rod("stripe",foot,foot+UP*.62,.054,.054,IRON,6)
		if c.y not in [-41,-40]:continue
		var prev:=rail-Vector3.RIGHT*41.+UP*12.
		for j in 24:
			var t:float=(j+1)/24.
			var at:=rail+Vector3.RIGHT*(t-.5)*82.
			var end:=at+UP*(12.-9.*sin(PI*t))
			g.rod("stripe",prev,end,.14,.14,Color("b14524"),9)
			g.ball("bulb",end-UP*.18,.145,Color("ffe5ac"),6,4)
			if j in [5,11,17]:world.life.register(c,end-UP*.44)
			g.rod("stripe",at,end,.046,.046,IRON,6)
			prev=end
		for s in [-1.,1.]:
			var pier:Vector3=rail+Vector3.RIGHT*41.*s
			world.block(c,world.flat(pier),Vector2.ONE*.76)
			g.rod("stripe",pier-UP*1.,pier+UP*14.,.72,.48,CREAM,8)
			for h in [1.,11.86,13.68]:
				g.rod("stripe",pier+UP*h,pier+UP*(h+.26),.86,.83,IRON,12)
			g.rod("stripe",pier+UP*14.,pier+UP*16.,1.08,.06,Color("a34728"),8)
