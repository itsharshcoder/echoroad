extends RefCounted
# All positions are local to the centre of the forecourt.
const UP:=Vector3.UP
const IVORY:=Color("e8ded0")
const TEAL:=Color("17595a")
const RED:=Color("b43c25")
const INK:=Color("272925")
var g:RefCounted
var p:Vector3
var b:Basis

func slab(key:String,x:float,y:float,z:float,w:float,h:float,l:float,c:Color)->void:
	g.box(key,p+b*Vector3(x,y,z),Vector3(w,h,l),c,b)

func build(scene:RefCounted)->void:
	var road:Node3D=scene.road
	g=scene.g
	b=Basis(Vector3.UP,road.orient(62.).get_euler().y)
	p=road.pos(62.,-17.3,.035)
	road.solid(p-b.x*6.96,Vector2(1.8,7.4),b)
	for side in [-1.,1.]:road.solid(p+b.z*side*3.18,Vector2(.8,2.17),b)
	slab("kerb",-2.,-.38,0.,14.,.75,19.,IVORY)
	slab("asphalt",.65,0.,0.,7.42,.018,18.3,Color("aaa299"))
	for z in [-6.,0.,6.]:
		slab("white",1.92,.014,z,4.52,.009,.085,Color("d9c297"))
	# Recessed storefront with a roller shutter and louvred plant enclosure.
	slab("brick",-6.96,1.78,0.,3.6,3.6,14.8,IVORY)
	slab("roof",-6.96,3.64,0.,4.16,.25,15.4,Color("827465"))
	slab("iron",-5.11,1.42,3.62,.13,2.84,5.35,Color("827e74"))
	for i in 21:slab("metal",-5.027,.08+i*.132,3.62,.046,.021,5.34,INK)
	for i in 4:
		slab("window",-5.1,1.58,-5.86+i*1.56,.14,2.29,1.49,Color("ffd4a699"))
		slab("metal",-4.998,1.56,-6.635+i*1.56,.1,2.54,.069,TEAL)
	slab("white",-4.99,3.1,-3.5,.49,.16,6.95,TEAL)
	for z in [-4.,-1.5]:
		slab("iron",-6.,4.18,z,1.24,.93,1.84,IVORY)
		for k in 8:slab("tar",-5.36,3.94+.075*k,z,.042,.04,1.56,INK)
	for s in [-1.,1.]:
		slab("kerb",0.,.097,s*3.18,1.58,.18,4.34,IVORY)
		slab("plaster",-.21,2.21,s*4.32,.5,4.32,.57,IVORY)
		pump(s*2.78)
		for x in [-.55,.55]:
			for z in [1.29,5.12]:
				var foot:=p+b*Vector3(x,.18,z*s)
				g.rod("line",foot,foot+UP*.69,.072,.072,Color("e7d38d"),14)
				g.rod("tar",foot+UP*.47,foot+UP*.56,.074,.074,INK,14)
	slab("iron",0.,4.4,0.,7.38,.43,13.37,IVORY)
	slab("white",0.,4.57,0.,7.56,.53,13.55,TEAL)
	slab("rust",0.,4.91,0.,7.62,.16,13.62,Color("ffb586"))
	slab("white",0.,4.27,0.,7.6,.084,13.59,IVORY)
	for side in [-1.,1.]:
		for k in 4:slab("bulb",side*2.,4.17,(k-1.5)*3.,.26,.033,1.42,IVORY)
	scene.shop_label(p+b*Vector3(3.805,4.57,0),b,-1.,"BAY   FUEL",IVORY)
	var node:MeshInstance3D=g.finish(road,"Bay Fuel")
	node.layers|=4
	node.visibility_range_end=139.
	road.small_props.append(node)

func pump(z:float)->void:
	slab("tar",0.,.276,z,.79,.19,1.29,INK)
	slab("white",0.,.8,z,.69,.92,1.15,TEAL)
	slab("white",.35,.82,z,.024,.72,1.02,Color("124648"))
	slab("rust",.37,1.12,z,.018,.066,1.02,Color("eaa77e"))
	for k in 6:slab("tar",.367,.524+k*.037,z,.018,.012,.73,INK)
	for side in [-1.,1.]:
		var rim:Vector3=p+b*Vector3(.33,.35,z+side*.552)
		g.rod("metal",rim,rim+UP*.89,.034,.034,IVORY,12)
	slab("white",0.,1.67,z,.72,.87,1.18,IVORY)
	slab("tar",.366,1.72,z,.038,.61,.94,INK)
	slab("white",.39,1.86,z,.018,.19,.71,Color("9cbdab"))
	# Recessed card reader, keypad and unpowered LCD segment outlines.
	slab("metal",.395,1.58,z+.16,.04,.204,.32,IVORY)
	for i in 5:
		var centre:=z+(i-2)*.114
		for row in [-1.,1.]:
			slab("tar",.402,1.86+.059*row,centre,.006,.011,.067,INK)
			slab("tar",.402,1.86,centre+.035*row,.006,.119,.011,INK)
	slab("tar",.402,1.8,z-.17,.006,.015,.014,INK)
	for i in 3:
		for j in 3:slab("white",.396,1.528+i*.047,z-.264+j*.059,.024,.031,.041,Color("a49f8f"))
	for side in [-1.,1.]:
		var socket:Vector3=p+b*Vector3(.39,1.39,z+side*.299)
		g.rod("white",socket,socket+b.x*.033,.049,.048,RED if side>0 else TEAL,14)
	for i in 3:slab("tar",.418,1.52+i*.058,z+.16,.016,.028,.24,INK)
	slab("white",0.,2.16,z,.8,.13,1.29,TEAL)
	for side in [-1.,1.]:
		var tip:=p+b*Vector3(.22,1.46,z+side*.65)
		var start:=p+b*Vector3(-.19,1.97,z+side*.58)
		var prev:=start
		for j in 24:
			var t:float=(j+1)/24.
			var at:Vector3=start.lerp(tip,t)+b*Vector3(-.14*sin(TAU*t),-1.28*sin(PI*t),side*.39*sin(PI*t))
			g.rod("tar",prev,at,.025,.025,INK,8)
			prev=at
		g.rod("metal",tip,tip+UP*.212,.042,.032,IVORY,10)
		g.rod("metal",tip+UP*.212,tip+UP*.244-b.z*.098*side,.029,.022,IVORY,10)
		g.rod("white",tip-UP*.17,tip+UP*.066,.067,.056,TEAL if side>0 else RED,10)
