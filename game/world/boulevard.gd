extends RefCounted
# The hotel district sits above the existing marina. Keep this independent
# from the route RNG so that changing a balcony never moves gameplay props.
var road:Node3D
var g:RefCounted
var shade:=preload("res://core/geometry.gd").new()
var rng:=RandomNumberGenerator.new()
const UP:=Vector3.UP
const CAP:=Color("b5aa98")
const SHADOW:=Color("423f3b")

func build(route:Node3D,builder:RefCounted)->void:
	road=route
	g=builder
	shade.mats=g.mats
	rng.seed=71231
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://world/loggia.gdshader")
	glass.set_shader_parameter("stucco",preload("res://assets/tex/clay_plaster_diff_1k.jpg"))
	glass.set_shader_parameter("masonry",preload("res://assets/tex/brick_wall_001_diff_1k.jpg"))
	glass.set_shader_parameter("siding",preload("res://assets/lane/japanese_cedar_planks_diff_1k.jpg"))
	g.mats["loggia"]=glass
	var leaves:=ShaderMaterial.new()
	leaves.shader=preload("res://world/leaves.gdshader")
	g.mats["litter"]=leaves
	# Distinct heights, footprints and setbacks follow the bend inland.
	for site in [[49.,47.,11,10.3,16.],[87.,48.,18,12.,12.],[122.,41.,14,10.,13.],
		[156.,36.,17,11.5,12.],[184.,61.,13,13.,15.],[225.,44.,10,11.,14.],
		[266.,80.,9,12.,19.]]:
		var d:float=site[0]
		var base:Vector3=road.land(d,site[1])
		base.y=minf(base.y,road.at(d).y)-8.
		hotel(base,site[2],Vector2(site[3],site[4]),rng.randf_range(-.29,.31))
	# A narrower sea-facing lodge at the end of the promenade. Align its
	# long side with the terraces, leaving clearance behind the kiosks.
	var lodge:Vector3=road.pos(117.,-25.6,-7.3)
	hotel(lodge,11,Vector2(5.05,10.7),road.orient(117.).get_euler().y)
	var district:MeshInstance3D=g.finish(road,"Hillside hotels")
	district.layers|=4
	district.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proxy:=shade.finish(road,"Hotel shadows")
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	road.small_props.append(proxy)
	district.visibility_range_end=435.
	road.small_props.append(district)
	for segment in 3:
		garden(3.+segment*43.)
		kerb_details(3.+segment*43.)
		var planting:MeshInstance3D=g.finish(road,"Promenade garden")
		planting.layers|=4
		planting.visibility_range_end=108.
		road.small_props.append(planting)

# Straight glass walls alternate with curved corners. Balconies cast real
# shadows, with fine window and railing detail resolved in the material.
func hotel(p:Vector3,floors:int,r:Vector2,yaw:float)->void:
	var b:=Basis(UP,yaw)
	road.solid(p,r,b)
	var height:=floors*3.38
	shade.box("white",p+UP*height*.5,Vector3(r.x*1.91,height,r.y*1.91),CAP,b)
	var curve:=.29 if floors%2 else .67
	var color:Color=[Color("e5ebea"),Color("7ab0b9"),Color("a2aecf"),Color("edb081")][floors%4]
	var rim:Array[Vector3]=[]
	for corner in 4:
		var start:=corner*PI*.5
		var x:=1. if corner==0 or corner==3 else -1.
		var z:=1. if corner<2 else -1.
		for k in 4:
			var a:=start+PI*k/6.
			rim.append(b.x*r.x*(x*(1.-curve)+curve*cos(a))+b.z*r.y*(z*(1.-curve)+curve*sin(a)))
	g.box("plaster",p+UP*4.,Vector3(r.x*2.05,10.,r.y*2.06),color,b)
	for f in range(2,floors+1):
		var base:=p+UP*(f*3.38)
		var shrink:=.81 if f>=floors-2 and floors%3==0 else 1.
		var station:=0.
		for i in rim.size():
			var a:=rim[i]*shrink
			var c:=rim[(i+1)%rim.size()]*shrink
			var repeat:=a.distance_to(c)/2.45
			var l:=base+a
			var h:=base+c
			var lip:=base+a*1.116
			var edge:=base+c*1.116
			g.quad("kerb",lip,edge,edge+UP*.25,lip+UP*.25,color)
			g.quad("white",base+a*.68,base+c*.68,edge,lip,SHADOW)
			if f<floors:
				# Clockwise rim. Keep the outer normals facing the street.
				g.quad_uv("loggia",h,l,l+UP*3.38,h+UP*3.38,Vector2(station+repeat,f),Vector2(station,f),Vector2(station,f+1),Vector2(station+repeat,f+1),color)
				if floors%2==0 or i%4!=3 or i==7:
					g.quad("white",lip+UP*.25,edge+UP*.25,edge+UP*1.13,lip+UP*1.13,Color("52666a"))
					g.quad("plaster",lip+UP*1.13,edge+UP*1.13,edge+UP*1.21,lip+UP*1.21,CAP)
			else:
				g.tri("white",base+UP*.25,lip+UP*.25,edge+UP*.25,color)
			station+=repeat
	for side in [-1.,1.]:
		var spine:Vector3=p+b.x*side*r.x*1.029+UP*(floors*1.69)
		g.box("plaster",spine,Vector3(2.4,floors*3.38+1.3,3.15),color,b)
		g.box("white",spine+b.x*side*1.21,Vector3(.07,floors*3.38,.74),SHADOW,b)
	var roof:=p+UP*floors*3.38
	g.box("plaster",roof+UP*1.53,Vector3(r.x*.96,3.1,r.y*.68),color,b)
	g.box("white",roof+UP*3.16,Vector3(r.x*1.02,.19,r.y*.75),CAP,b)
	for k in 3:
		var mast:=roof+b.z*(k-1)*1.53+UP*3.12
		g.rod("metal",mast,mast+UP*(2.+3.*rng.randf()),.063,.035,Color.WHITE,5)

func garden(start:float)->void:
	# Hedge, dwarf palms and flowering understory. Each cluster is rooted
	# individually and leaves the paved footpath free.
	for i in 75:
		var d:=start+i*.57
		var b:Basis=road.orient(d)
		var x:=12.34+.31*sin(d*.74)
		var base:Vector3=road.land(d,x)
		var height:=1.14+.23*sin(d*.32)+rng.randf_range(-.12,.22)
		var foliage:=Color("aecf76").lerp(Color("718955"),rng.randf())
		for k in 11:
			var t:=k*2.4
			var offset:=b.x*sin(t)+b.z*cos(t)
			var root:=base+offset*.24+UP*rng.randf_range(-.15,.4)
			var top:=base+UP*height*rng.randf_range(.81,1.19)+offset*rng.randf_range(.27,1.1)
			var edge:=offset.cross(UP)*.52
			g.quad("leaf_a",root-edge,root+edge,top+edge,top-edge,foliage)
		if i%13==2:
			rosette(road.land(d,13.43),1.14+.53*rng.randf())
		if i%5==2 and sin(d*.23)>.13:
			for k in 10:
				var a:=base+UP*height+b.z*rng.randf_range(-.75,.75)-b.x*rng.randf_range(.42,.96)
				var w:=b.z*.107
				var h:=UP*.196
				g.quad("flower",a-w,a+w,a+w+h,a-w+h,Color("ed725b") if i%2 else Color("ffdd91"))
		if i%6==0 and absf(d-62.)>10. and absf(d-25.)>4. and absf(d-44.)>4. and absf(d-94.)>4. and absf(d-113.)>4. and absf(d-36.)>4. and absf(d-79.)>4.:
			rosette(road.land(d,-13.35),rng.randf_range(.51,1.07))
	# Set stone joints, pier caps and curb drainage.
	for i in 7:
		var d:=start+i*6.1
		var b:Basis=road.orient(d)
		var foot:Vector3=road.pos(d,10.84)
		g.box("kerb",foot+UP*.58,Vector3(.61,1.34,.57),CAP,b)
		g.box("white",foot+UP*1.26,Vector3(.69,.087,.69),CAP,b)
		if i%3:continue
		var drain:Vector3=road.pos(d,7.32,.029)
		g.box("white",drain,Vector3(.39,.034,.74),Color("292722"),b)
		for k in 8:
			g.box("metal",drain+UP*.023+b.z*(k-3.5)*.09,Vector3(.39,.009,.027),Color("91877e"),b)


# Multi-stem fan palms beneath the taller feather palms. Each fan has a
# folded centre and split, drooping tips instead of a flat canopy card.
func fan_palm(root:Vector3,height:float,angle:float)->void:
	var lean:=Vector3(cos(angle),0,sin(angle))
	var crown:=root+UP*height+lean*height*.21
	g.rod("bark",root-UP*.32,crown,.132,.088,Color("ceb599"),10)
	for k in 8:
		var p:=root.lerp(crown,.65+k*.044)
		g.rod("bark",p,p+UP*.108,.093,.153,Color("af9270"),9)
	for i in 14:
		var theta:=angle+i*2.39996
		var outward:=Vector3(cos(theta),0,sin(theta))
		var tangent:=outward.cross(UP)
		var tilt:=1.22-i*.127
		var axis:=outward*cos(tilt)+UP*sin(tilt)
		var fold:=tangent.cross(axis)
		var base:=crown+axis*(.47+.28*sin(theta))
		var hue:=Color("87a642").lerp(Color("295a40"),i/14.)
		if i==13:hue=Color("96703c")
		g.rod("white",crown,base,.024,.013,hue,5)
		var reach:=.89+.24*cos(theta*4.)
		for j in 15:
			var arc:=(j-7)*.157
			var ray:=axis*cos(arc)+tangent*sin(arc)
			var mid:=base+ray*reach*.68
			var left:=mid-ray.cross(fold)*.054*reach
			var right:=mid+ray.cross(fold)*.054*reach
			var ridge:=mid-fold*.039
			var tip:=base+ray*reach*(.97+.115*sin(theta+j*4.))-UP*(.16+.19*absf(arc))
			g.quad("white",base,left,tip,ridge,hue)
			g.quad("white",base,ridge,tip,right,hue.darkened(.23))

func kerb_details(start:float)->void:
	for item in [[8.,12.7,2.9],[10.3,13.4,1.76],[15.,-13.7,2.1],[30.,13.,3.8],[32.,12.8,2.1],
			[49.,-13.8,2.54],[51.,-14.,1.38],[60.,13.1,2.06],[73.,-13.8,3.23],[84.,12.8,3.51],
			[82.,13.46,1.69],[99.,-13.4,2.3],[110.,13.2,3.4],[123.,-14.,2.72]]:
		var d:float=item[0]
		if d>=start and d<start+43.:
			fan_palm(road.land(d,item[1]),item[2],d*.87)
	# Slatted waste bins with domed rims on the promenade, clear of the lane.
	for d in [21.,40.,91.,117.]:
		if d<start or d>=start+43.:continue
		var base:Vector3=road.pos(d,-11.73,-.054)
		var top:=base+UP*.94
		g.rod("white",base,top,.285,.31,SHADOW,20)
		for k in 18:
			var b:=Basis(UP,k*TAU/18.)
			g.box("wood",base+b.x*.306+UP*.474,Vector3(.046,.811,.089),Color("b48256"),b)
		for h in [.058,.883,.97]:
			g.rod("white",base+UP*h,base+UP*(h+.057),.349,.349,Color("344946"),24)
		for k in 24:
			var b:=Basis(UP,k*TAU/24.)
			g.box("white",top+UP*.073+b.x*.258,Vector3(.175,.057,.095),Color("435854"),b)
	# Each curled leaf shares a wind phase across all of its triangles.
	for k in 124:
		var d:=start+fmod(k*17.791,42.9)
		var x:=(7.15+.5*sin(d*.43)+.47*cos(k*.61))*(-1. if k%3 else 1.)
		var root:Vector3=road.pos(d,x,.038+road.ground_offset(d,x))
		var b:Basis=road.orient(d)*Basis(UP,k*1.41)
		var tip:=root+b.z*(.135+.071*sin(d))+UP*.018
		var mid:=root.lerp(tip,.54)-UP*.008
		var tint:Color=[Color("c68942"),Color("cea955"),Color("888139"),Color("8f532b")][k%4]
		tint.a=fmod(k*.31271,1.)
		for s in [-1.,1.]:
			var edge:Vector3=mid+b.x*.039*s+UP*.014
			g.quad("litter",root,edge,tip,mid,tint)

func rosette(base:Vector3,size:float)->void:
	# Arched leaves grow upright in the centre, then curl down on the outside.
	# Bend the blade around the midrib so each half catches different light.
	for k in 16:
		var angle:=k*2.39996+base.x
		var dir:=Vector3(cos(angle),0,sin(angle))
		var edge:=dir.cross(UP)
		var age:=k/16.
		var tint:=Color("718755").lerp(Color("224733"),age)
		var reach:=size*(.28+.69*age)
		var root:=base+dir*age*.13
		var left:=root-edge*.012
		var right:=root+edge*.012
		var mid:=root
		for j in 4:
			var t:float=(j+1)*.25
			var arc:=size*(t*(1.86-age*.43)-t*t*(.68+.73*age))
			var ridge:=root+dir*(reach*t)+UP*arc
			var width:=size*.082*sin(t*PI*.98)
			var side:=edge.rotated(dir,.62*sin(angle+t*2.))*width
			var a:=ridge-side-UP*width*.49
			var b:=ridge+side-UP*width*.49
			g.quad("white",left,mid,ridge,a,tint.darkened(.31-.061*j))
			g.quad("white",mid,right,b,ridge,tint.darkened(.18-.055*j))
			mid=ridge
			left=a
			right=b
