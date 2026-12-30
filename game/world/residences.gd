extends RefCounted
const UP:=Vector3.UP
const PAINT:=["f1debe","bfcab9","c67852","73979a","deb067","ceb6a7","b66f62","b7c2cc","9f8474","e2ce91"]
const ROOF:=["9e5137","535966","784034","3e625d"]
const TRIM:=Color("f1e4ca")
const STEEL:=Color("343c43")
var g:RefCounted
var b:=Basis.IDENTITY
var base:=Vector3.ZERO
var rand:=RandomNumberGenerator.new()

func box(key:String,q:Vector3,w:float,h:float,d:float,tone:Color)->void:
	g.box(key,base+b*q,Vector3(w,h,d),tone,b)

func wing(x:float,z:float,w:float,d:float,h:float,col:Color,pitched:bool)->void:
	box("market",Vector3(x,h*.5-1.,z),w,h+2.,d,Color(col,.1))
	box("stripe",Vector3(x,h,z),w+.66,.36,d+.8,TRIM)
	if not pitched:
		box("stripe",Vector3(x,h+.44,z+d*.5),w,.71,.22,col)
		box("stripe",Vector3(x,h+.47,z-d*.5),w,.82,.22,col)
		return
	var roof:=Color(Color(ROOF[rand.randi_range(0,3)]),.6)
	var ridge:=base+b*Vector3(x,h+2.4,z)
	var half:=b.x*w*.24
	for sign_z in [-1.,1.]:
		var end:Vector3=b.z*sign_z*(d*.5+.48)
		var side:Vector3=b.x*sign_z*(w*.5+.51)
		var foot:=base+b*Vector3(x,h+.17,z)
		g.quad("market",foot+end-side,foot+end+side,ridge+half*sign_z,ridge-half*sign_z,roof)
		g.tri("market",foot+side+end,foot+side-end,ridge+half*sign_z,roof)

func frontage(x:float,z:float,w:float,h:float,luxury:bool)->void:
	var count:=maxi(2,int(w/2.7))
	for i in count:
		var q:=Vector3(x+w*((i+.5)/count-.5),h+1.69,z+.08)
		var span:=w/count-(.24 if luxury else .93)
		box("market",q,span,2.29,.15,Color("344f59",.3))
		box("stripe",q, .08,2.36,.22,STEEL)
		box("stripe",q+UP*1.24,span+.28,.15,.65,TRIM)
		box("stripe",q-UP*1.19,span+.28,.13,.39,TRIM)
		if not luxury:
			for side in [-1.,1.]:
				box("market",q+Vector3(side*span*.53,0.,.13),.29,2.41,.13,Color("415a52",.6))

func house(villa:bool,n:int)->void:
	var tone:=Color(PAINT[rand.randi_range(0,PAINT.size()-1)]).lerp(Color(preload("res://world/districts.gd").COLORS[n][rand.randi_range(0,1)]),.58)
	var w:=rand.randf_range(14.,18.) if villa else rand.randf_range(9.,12.)
	var split:=rand.randf_range(-1.8,1.8)
	var h:=rand.randf_range(3.43,3.93)
	var two:=villa or rand.randf()>.37
	var pitched:=n in [0,9,10] or (n not in [2,4,5,7] and (not villa or rand.randf()>.62))
	wing(0.,-6.,w,12.,h,tone,pitched and not two)
	frontage(0.,0.,w,0.,villa)
	for side in [-1.,1.]:
		for j in 3:
			var q:=Vector3(side*(w*.5+.04),1.72,-2.4-j*3.4)
			box("market",q,.11,1.93,1.87,Color("345663",.3))
			box("stripe",q-UP,.53,.14,2.16,TRIM)
			box("stripe",q,.18,2.,.088,STEEL)
	var roof:=h
	if two:
		wing(split,-6.,w*.78,9.,h*2.,tone.lerp(TRIM,.52),pitched)
		frontage(split,-1.5,w*.78,h,villa)
		box("stripe",Vector3(split,h,.18),w*.89,.29,3.59,TRIM)
		box("stripe",Vector3(split,h+1.18,1.88),w*.89,.1,.14,STEEL)
		for j in 15:box("stripe",Vector3(split+(j/14.-.5)*w*.88,h+.61,1.88),.084,1.18,.1,STEEL)
		roof=h*2.
	if villa:
		wing(w*.43,-3.,6.94,11.,h+.1,Color("b6957b"),false)
		box("market",Vector3(w*.43,1.56,2.58),5.71,3.14,.16,Color("654b37",.6))
		box("stripe",Vector3(-w*.22,h,2.6),w*.57,.32,3.35,TRIM)
		for j in 3:
			var p:=base+b*Vector3(-w*.47+j*3.4,0.,3.85)
			g.rod("stripe",p,p+UP*h,.25,.19,TRIM,10)
		for j in 4:box("stripe",Vector3(-3.,.08+j*.14,5.-j*.39),4.8,.17,.41,TRIM)
		box("market",Vector3(-w*.24,roof*.5,.07),1.98,roof,.88,Color("b09373",.2))
	else:
		box("market",Vector3(split,1.41,.17),1.38,2.89,.29,Color("6c4633",.6))
		box("stripe",Vector3(split,2.97,1.02),3.9,.23,2.21,tone)
		box("stripe",Vector3(-w*.34,roof,-4.),.92,3.7,1.12,STEEL)
		for i in 2:box("stripe",Vector3(split,.1+i*.18,1.3-i*.42),2.6,.21,.53,TRIM)
	for side in [-1.,1.]:
		for shrub in 5:
			var loc:=base+b*Vector3(side*(5.51+shrub*1.48),.92,5.46)
			var color:=Color("58713a").lerp(Color("839a45"),rand.randf()*.61)
			g.ball("stripe",loc,rand.randf_range(.83,1.08),color,9,6,Vector3(1.19,.89,.81))
			for j in 9:
				var stem:=loc+b*Vector3(rand.randf_range(-.73,.73),rand.randf_range(.18,.65),.55)
				var lean:=b.x*rand.randf_range(.16,.38)
				g.quad("leaf_a",stem-lean,stem+lean,stem+lean+UP*.53,stem-lean+UP*.53)
		box("stripe",Vector3(side*8.4,.47,6.35),7.6,.94,.27,tone)
		box("stripe",Vector3(side*8.4,1.,6.35),7.74,.14,.43,TRIM)
		box("market",Vector3(side*4.6,.83,6.35),.56,1.66,.58,Color(tone,.2))
		box("market",Vector3(side*4.6,1.8,6.35),.44,.29,.44,Color("fbc887",.4))

func district(world:Node3D,c:Vector2i,p:Vector3,n:int)->void:
	g=world.g
	rand.seed=4709*c.x+c.y*1729
	var rich:=n in [1,3,4,6,8] or posmod(c.x+c.y,3)==0
	for side in [-1.,1.]:
		b=Basis(UP,PI*.5*side)
		for k in 3:
			var villa:=rich if k!=1 else not rich
			base=p+b.z*39.+b.x*(k-1)*31.
			base.y=world.height(base.z)
			if k==1 and absf(world.height(base.z+10.)-world.height(base.z-10.))<.17:
				world.Neighborhood.home(world,c,base-b.z*6.,b,n in [1,3,4,6,7,8])
				continue
			house(villa,n)
			world.block(c,world.flat(base-b.z*4.),Vector2(8.3,11.2 if villa else 6.3))
			for end in [-1.,1.]:world.block(c,world.flat(base+b.z*6.35+b.x*end*8.4),Vector2(.24,3.92))
	# Shared rear gardens and a service lane between the two rows.
	for j in 4:
		var pos:=p+Vector3(13. if j%2 else -13.,0.,-24. if j<2 else 24.)
		pos.y=world.height(pos.z)
		if j%2==0 and absf(world.height(pos.z-9.)-world.height(pos.z+9.))<.28:
			var id:int=world.District.HOME[n][j/2]
			var size:Vector3=world.solana.place(world.chunks[c],world.solana.HOUSES[id],pos-UP*.09,PI*.5,8.1,138.)
			world.block(c,world.flat(pos),Vector2(size.z,size.x)*.47)
			continue
		world.tower(pos,Vector2(9.,12.),rand.randf_range(7.,15.),n,rand.randi_range(0,4))
		world.block(c,world.flat(pos),Vector2(9.,12.))
