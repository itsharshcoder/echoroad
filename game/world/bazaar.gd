extends RefCounted
# A strip of three independent shop houses. Geometry stays local to the strip
# for stable material coordinates and is shared across streamed tiles.
const Geo=preload("res://core/geometry.gd")
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT
const FRONT:=Vector3.BACK
const KEY:="market"
const CREAM:=Color("ead4a9")
const STEEL:=Color("3a4141")
const GLASS:=Color("2b454e",.3)
const LIGHT:=Color("ffd495",.4)
const PALETTE:=["d6a16e","8ba3a1","e5c79b","d58b69","d5d3bc","ae6861","b7b19d","e1b680","9eb7af","b2a7a3"]
const SHADE:=["195857","ac3b2a","e7a737","284960","8b3040","40604a","b24d24","41465b"]
const SIGNS:=["Kesar Sweets","Doon Tea Co.","The Book Room","Ajanta Optics","Noor Textiles","Rana Cycles","Tara Bakery","Clock Cafe","Asha Pharmacy","Kite Corner","Himal Wool","New India Tailors","Pahadi Spice","Bun Tikki","Aster Hotel","Bamboo House","Saffron Chai","Ganga Jewels","Ridge Records","Maya Silks","Deodar Lodge","Rajpur Coffee","Doon Cameras","Hill Stationery"]
var mat:=ShaderMaterial.new()
var g:=Geo.new()
var kit:Dictionary={}
var signs:Dictionary={}
var rng:=RandomNumberGenerator.new()

func setup()->void:
	mat.shader=preload("res://world/bazaar.gdshader")
	mat.set_shader_parameter("plaster",preload("res://assets/tex/clay_plaster_diff_1k.jpg"))
	mat.set_shader_parameter("brick",preload("res://assets/tex/brick_wall_001_diff_1k.jpg"))
	g.mats[KEY]=mat

func box(p:Vector3,x:float,y:float,z:float,w:float,h:float,d:float,t:Color)->void:
	g.box(KEY,p+Vector3(x,y,z),Vector3(w,h,d),t)

func panel(p:Vector3,w:float,h:float,col:Color)->void:
	var x:=RIGHT*w*.5
	g.quad(KEY,p-x,p+x,p+x+UP*h,p-x+UP*h,col)

func arch(p:Vector3,r:float,width:float,col:Color)->void:
	for j in 10:
		var a:=RIGHT.rotated(FRONT,PI*j/10.)
		var b:=RIGHT.rotated(FRONT,PI*(j+1)/10.)
		g.quad(KEY,p+a*r,p+a*(r+width),p+b*(r+width),p+b*r,col)
		g.tri(KEY,p,p+a*r,p+b*r,GLASS)

func canopy(p:Vector3,span:float,fabric:Color,drop:float)->void:
	var cover:=Color(fabric,.5)
	for j in 10:
		var a:=p+RIGHT*span*(j*.1-.5)
		var b:=a+RIGHT*span*.1
		var lip:=FRONT*1.72-UP*drop
		var shade:=CREAM if j%4==1 else cover
		g.quad(KEY,a,a+lip,b+lip,b,shade)
		g.quad(KEY,a+lip-UP*.19,b+lip-UP*.19,b+lip,a+lip,shade)
		g.tri(KEY,a+lip-UP*.18,b+lip-UP*.18,(a+b)*.5+lip-UP*.29,shade)

func upper(p:Vector3,w:float,style:int,trim:Color,detail:bool)->void:
	var count:=3 if w<13. else 4
	var fw:=w/count
	for j in count:
		var pane:=p+RIGHT*(j-(count-1)*.5)*fw
		var width:=fw*(.78 if style==2 else .57)
		var h:=1.56 if style==0 else 2.17
		panel(pane+Vector3(0,.42,.041),width,h,GLASS)
		if not detail:continue
		for side in [-1.,1.]:
			var edge:float=side*(width*.5+.08)
			box(pane,edge,1.51,.117,.17,2.46,.25,trim)
			if style==1:
				box(pane,edge*1.32,1.51,.144,.53,2.12,.16,Color("536359",.6))
		box(pane,0,.37,.22,width+.65,.15,.5,trim)
		box(pane,0,1.49,.086,.08,2.16,.09,STEEL)
		if style==0:arch(pane+Vector3(0,1.97,.058),width*.5,.19,trim)
		else:
			box(pane,0,2.66,.23,width+.56,.16,.54,trim)
			box(pane,0,2.1,.09,width,.08,.09,STEEL)
	if style in [0,2,4]:
		var reach:=w*.47
		box(p,0,.08,.69,reach*2.,.24,1.56,trim)
		box(p,0,1.14,1.42,reach*2.,.108,.13,STEEL)
		if style==2:box(p,0,.57,1.4,reach*2.,.79,.105,GLASS)
		elif detail:
			box(p,0,.38,1.43,reach*2.,.075,.09,STEEL)
			for i in 23:box(p,(i/11.-1.)*reach,.65,1.42,.056,.94,.067,STEEL)
		if detail:
			for s in [-1.,1.]:
				box(p,reach*s,.68,.75,.12,.87,1.37,trim)
				if style==0:box(p,reach*s,1.68,1.27,.22,3.32,.22,trim)
	elif detail and style==3:
		box(p,w*.31,.74,.39,1.32,.82,.78,Color("b8b5a8",.6))
		g.rod(KEY,p+Vector3(w*.31,.74,.78),p+Vector3(w*.31,.74,.82),.31,.31,STEEL,12)

func house(p:Vector3,w:float,style:int,levels:int,tint:Color,cloth:Color,detail:bool)->void:
	var trim:=tint.lerp(CREAM,.69)
	var h:=3.98+levels*3.32
	var finish:=Color(tint,.2 if style==3 else .1)
	var depth:=11.+style
	box(p,0,h*.5-1.3,-depth*.5,w,h+2.6,depth,finish)
	box(p,0,h,-depth*.5,w+.27,.31,depth+.5,trim)
	box(p,0,h+.43,.01,w,.68,.29,finish)
	box(p,0,h+.81,.04,w+.12,.11,.4,trim)
	# Recessed shop glazing and a framed entrance with an upper transom.
	box(p,0,.06,.62,w,.31,1.37,Color("887966"))
	box(p,0,3.22,.45,w+.05,.28,1.14,trim)
	for j in 4:
		var entry:=p+RIGHT*(j-1.5)*w*.24
		panel(entry+Vector3(0,.19,.06),w*.235,2.95,Color("716454",.6) if style==4 and j<2 else GLASS)
		if detail:
			box(entry,-w*.119,1.62,.19,.155,3.,.35,STEEL)
			box(entry,0,2.47,.22,w*.24,.11,.14,STEEL)
			box(entry,0,2.93,.43,w*.19,.063,.15,LIGHT)
			if j!=2:box(entry,0,.56,.48,w*.237,.84,.86,Color(cloth,.1))
	for side in [-1.,1.]:
		box(p,side*(w*.5-.23),1.65,.41,.47,3.45,1.,trim)
	box(p,0,3.59,.74,w-.46,.99,.43,cloth.darkened(.39))
	for k in levels:upper(p+UP*(3.98+3.32*k),w,style,trim,detail)
	if not detail:return
	if style!=3:canopy(p+Vector3(0,3.08,.69),w-.51,cloth,.37+style*.1)
	else:box(p,0,2.98,1.35,w,.18,2.5,cloth)
	var roof:=p+UP*h
	match style:
		0,1:
			var r:=w*.5+.28
			for sign_x in [-1.,1.]:
				var e:Vector3=RIGHT*r*sign_x
				var top:=UP*3.02
				g.quad(KEY,roof+e+FRONT,roof+e-FRONT*depth,roof+top-FRONT*depth,roof+top+FRONT,Color("7e4634",.6))
			g.tri(KEY,roof-RIGHT*r+FRONT*.4,roof+RIGHT*r+FRONT*.4,roof+UP*3.02+FRONT*.4,finish)
			box(roof,0,1.23,.48,1.55,.84,.28,Color("3a4c4d",.6))
		2:
			box(roof,1.,1.43,-5.,w*.64,3.,5.6,finish)
			box(roof,1.,3.,-5.,w*.69,.22,6.2,trim)
			panel(roof+Vector3(1.,.48,-2.13),w*.54,1.98,GLASS)
		_:
			var tank:=roof+Vector3(-w*.27,.17,-2.56)
			g.rod(KEY,tank,tank+UP*2.31,1.12,1.07,Color("354248",.6),12)
			g.rod(KEY,tank+UP*2.31,tank+UP*2.54,1.07,.44,STEEL,12)
			var pole:=roof+Vector3(w*.33,0,-3.2)
			g.rod(KEY,pole,pole+UP*4.4,.051,.035,STEEL,5)
			for k in 3:box(pole,0,3.1+k*.5,0,1.72,.054,.08,STEEL)
	box(p,w*.45,h*.5,.31,.085,h,.09,STEEL)

func row(index:int,detailed:bool)->ArrayMesh:
	var key:=index+(100 if detailed else 0)
	if kit.has(key):return kit[key]
	rng.seed=983+index*977
	signs[index]=[]
	var cursor:=-20.
	for j in 3:
		var w:=40./3.+rng.randf_range(-2.25,2.25) if j<2 else 20.-cursor
		var y:=rng.randi_range(1,3 if index<11 else 5)
		var style:=rng.randi_range(0,4)
		var tint:=Color(PALETTE[rng.randi_range(0,PALETTE.size()-1)])
		var shade:=Color(SHADE[rng.randi_range(0,SHADE.size()-1)])
		var where:=Vector3(cursor+w*.5,0,rng.randf_range(-1.3,0.))
		signs[index].append(where+Vector3(0,3.62,1.))
		house(where,w-.13,style,y,tint,shade,detailed)
		cursor+=w
	var mesh:ArrayMesh=g.batches[KEY].commit()
	g.batches.clear()
	kit[key]=mesh
	return mesh

func instance(parent:Node3D,pose:Transform3D,index:int,near:bool)->void:
	var node:=MeshInstance3D.new()
	node.mesh=row(index,near)
	node.transform=pose
	node.layers|=4
	node.visibility_range_begin=0. if near else 105.
	node.visibility_range_end=105. if near else 260.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func strip(world:Node3D,parent:Node3D,c:Vector2i,centre:Vector3,b:Basis,index:int,diagonal:bool)->void:
	var pose:=Transform3D(b,centre)
	if world.low:world.g.batch(KEY).append_from(row(index,false),0,pose)
	else:
		instance(parent,pose,index,true)
		instance(parent,pose,index,false)
		for j in 3:
			var anchor:Vector3=signs[index][j]
			var title:String=SIGNS[posmod(index*3+j+c.x*7+c.y*5,SIGNS.size())]
			world.signboard(parent,pose*anchor,title,b.get_euler().y)
	var mid:=centre-b.z*5.55
	if diagonal:
		for k in 10:
			var box_at:=mid+b.x*(k*4.-18.)
			for side in [-1.,1.]:
				world.block(c,world.flat(box_at+b.z*side*3.6),Vector2.ONE*3.46)
	else:
		world.block(c,world.flat(mid),world.flat(b.x).abs()*20.+world.flat(b.z).abs()*7.25)

func block(world:Node3D,parent:Node3D,c:Vector2i,p:Vector3)->void:
	var rand:=RandomNumberGenerator.new()
	rand.seed=337+c.x*371+c.y*2957
	var dist:float=world.flat(p).distance_to(world.centre(10))
	var diagonal:=absf(p.x+p.z+4920.)<.1 and absf(p.x+120.)<240.
	for i in 4:
		var basis:=Basis(UP,i*PI*.5)
		for sign_x in [-1.,1.]:
			var q:Vector3=p+basis.z*46.3+basis.x*sign_x*23.
			if diagonal and absf(q.x+q.z+4920.)<40.:continue
			q.y=world.height(q.z)
			strip(world,parent,c,q,basis,rand.randi_range(0,16 if dist<510. else 10),false)
	if diagonal:
		for side in [-1.,1.]:
			var b:=Basis(UP,PI*.25 if side>0. else PI*1.25)
			var pos:=p-b.z*10.2
			pos.y=world.height(pos.z)
			strip(world,parent,c,pos,b,rand.randi_range(0,16),true)
	else:
		# Two rear courts leave a driveable lane through each block.
		for side in [-1.,1.]:
			var b:=Basis(UP,PI*.5 if side>0. else -PI*.5)
			strip(world,parent,c,p-b.z*5.7,b,rand.randi_range(0,10),false)
	if c==Vector2i(-1,-40):tower(world.g,world.surface(Vector2(-120.,-4800.)))
	if world.low:return
	for i in 4:
		var b:=Basis(UP,i*PI*.5)
		var prev:=Vector3.ZERO
		for k in 3:
			var post:=p+b.z*49.95+b.x*(k-1)*39.
			if diagonal and absf(post.x+post.z+4920.)<22.:
				prev=Vector3.ZERO
				continue
			post.y=world.height(post.z)
			world.block(c,world.flat(post),Vector2.ONE*.115)
			var cap:=post+UP*7.3
			world.g.rod(KEY,post,cap,.128,.075,STEEL,6)
			world.g.rod(KEY,cap-UP*.69,cap+b.z*1.68,.08,.063,STEEL,5)
			world.g.box(KEY,cap+b.z*1.61,Vector3(.49,.195,1.14),STEEL,b)
			world.g.box(KEY,cap+b.z*1.61-UP*.1,Vector3(.45,.086,1.04),LIGHT,b)
			if prev!=Vector3.ZERO:
				for line in 2:
					var offset:=UP*(line*.47-.98)
					var a:=prev+offset
					for j in 7:
						var t:float=(j+1)/7.
						var end:=prev.lerp(cap,t)+offset-UP*((.9+line*.38)*sin(t*PI))
						world.g.quad(KEY,a,end,end+UP*.041,a+UP*.041,STEEL)
						a=end
			prev=cap

func tower(geo:RefCounted,p:Vector3)->void:
	var red:=Color("a04833",.2)
	geo.rod(KEY,p,p+UP*.5,3.68,3.68,STEEL,36)
	geo.rod(KEY,p+UP*.5,p+UP*2.,3.22,2.94,CREAM,12)
	geo.rod(KEY,p+UP*1.98,p+UP*17.2,2.73,2.42,red,6)
	for level in [2.,3.3,15.6,17.1,21.8,22.4]:
		var base:Vector3=p+UP*level
		geo.rod(KEY,base,base+UP*.31,2.91,3.01,CREAM,12)
	geo.rod(KEY,p+UP*17.3,p+UP*21.84,2.8,2.8,red,6)
	for i in 6:
		var b:=Basis(UP,PI*i/3.+PI/6.)
		var center:=p+UP*19.65+b.z*2.45
		var x:=b.x*1.26
		var y:=UP*1.26
		geo.quad(KEY,center-x-y,center+x-y,center+x+y,center-x+y,Color(Color.WHITE,.7))
		var rib:=p+b.z*2.39
		geo.box(KEY,rib+UP*9.63,Vector3(.65,12.,.24),CREAM,b)
		geo.box(KEY,rib+UP*9.98+b.z*.14,Vector3(.29,10.,.15),LIGHT,b)
		var corner:=p+Basis(UP,PI*i/3.).z*2.69
		geo.rod(KEY,corner+UP*17.,corner+UP*23.2,.19,.147,CREAM,9)
		geo.rod(KEY,corner+UP*23.2,corner+UP*24.05,.29,.022,red,9)
	geo.rod(KEY,p+UP*22.55,p+UP*24.25,2.96,1.63,red,12)
	geo.rod(KEY,p+UP*24.25,p+UP*24.53,1.74,1.74,CREAM,12)
	geo.rod(KEY,p+UP*24.53,p+UP*26.92,1.65,.16,red,12)
	geo.rod(KEY,p+UP*26.9,p+UP*28.6,.135,.045,CREAM,9)
