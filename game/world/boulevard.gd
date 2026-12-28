extends RefCounted
# The hotel district sits above the existing marina. Keep this independent
# from the route RNG so that changing a balcony never moves gameplay props.
var road:Node3D
var g:RefCounted
var rng:=RandomNumberGenerator.new()
const UP:=Vector3.UP
const CAP:=Color("e6ddcb")
const SHADOW:=Color("423f3b")

func build(route:Node3D,builder:RefCounted)->void:
	road=route
	g=builder
	rng.seed=71231
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://world/loggia.gdshader")
	g.mats["loggia"]=glass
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
	district.visibility_range_end=435.
	road.small_props.append(district)
	for segment in 3:
		garden(3.+segment*43.)
		var planting:MeshInstance3D=g.finish(road,"Promenade garden")
		planting.layers|=4
		planting.visibility_range_end=108.
		road.small_props.append(planting)

# Straight glass walls alternate with curved corners. Balconies cast real
# shadows, with fine window and railing detail resolved in the material.
func hotel(p:Vector3,floors:int,r:Vector2,yaw:float)->void:
	var b:=Basis(UP,yaw)
	var curve:=.29 if floors%2 else .67
	var color:Color=[Color("eadfcb"),Color("cbb9a3"),Color("d2d4cf"),Color("c79d7d")][floors%4]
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
			g.quad("white",lip,edge,edge+UP*.25,lip+UP*.25,color)
			g.quad("white",base+a*.68,base+c*.68,edge,lip,SHADOW)
			if f<floors:
				# Clockwise rim. Keep the outer normals facing the street.
				g.quad_uv("loggia",h,l,l+UP*3.38,h+UP*3.38,Vector2(station+repeat,f),Vector2(station,f),Vector2(station,f+1),Vector2(station+repeat,f+1),color)
				if floors%2==0 or i%4!=3 or i==7:
					g.quad("white",lip+UP*.25,edge+UP*.25,edge+UP*1.13,lip+UP*1.13,Color("52666a"))
					g.quad("white",lip+UP*1.13,edge+UP*1.13,edge+UP*1.21,lip+UP*1.21,CAP)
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
		if i%6==0 and absf(d-25.)>4. and absf(d-44.)>4. and absf(d-94.)>4. and absf(d-113.)>4. and absf(d-36.)>4. and absf(d-79.)>4.:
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
