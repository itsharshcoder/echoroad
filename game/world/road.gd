extends Node3D
const Geo=preload("res://core/geometry.gd")
const Forest=preload("res://world/scenery.gd")
var curve:=Curve3D.new()
var length:float
var g:=Geo.new()
var settings:Dictionary
var rng:=RandomNumberGenerator.new()
var terrain:=FastNoiseLite.new()
var sea:MeshInstance3D
var details:Array[MeshInstance3D]=[]
var ramp:bool=false
var shop:bool=false
var gate:bool=false
var flooding:bool=false
var obstacles:MeshInstance3D
var ground:StaticBody3D
var closed:Array[MeshInstance3D]=[]
var route_road:StandardMaterial3D
var water:ShaderMaterial
var ramp_node:MeshInstance3D
var market_gate:MeshInstance3D

func at(d:float)->Vector3:
	return curve.sample_baked(fposmod(d,length),true)

func tangent(d:float)->Vector3:
	return (at(d+.7)-at(d-.7)).normalized()

func crossroad(d:float)->Vector3:
	return tangent(d).cross(Vector3.UP).normalized()

func pos(d:float,side:float=0.0,y:float=0.0)->Vector3:
	return at(d)+crossroad(d)*side+Vector3.UP*y

func orient(d:float)->Basis:
	return Basis.looking_at(tangent(d),Vector3.UP)

func delta(d:float,p:float)->float:
	return fposmod(d-p+length*.5,length)-length*.5

func bypass(d:float)->float:
	for path in settings.bypasses:
		if d>=path[0]*length and d<=path[1]*length:
			var t:float=(d/length-path[0])/(path[1]-path[0])
			return path[2]*sin(t*PI)*sin(t*PI)
	return 0

func rest_height(d:float,x:float)->float:
	if d/length>.029 and d/length<.041 and x>2.0 and x<6.7:
		return clampf((d/length-.029)*length/18,0,1)*(2.4 if ramp else 1.3)
	return 0

func build()->void:
	rng.seed=947
	terrain.frequency=.016
	terrain.fractal_octaves=5
	settings=JSON.parse_string(FileAccess.get_file_as_string("res://data/route.json"))
	var pts:Array[Vector3]=[]
	for a in settings.points:pts.append(Vector3(a[0],a[1],a[2]))
	curve.bake_interval=1.8
	for i in pts.size():
		var arm:Vector3=(pts[(i+1)%pts.size()]-pts[i-1])*.165
		curve.add_point(pts[i],-arm,arm)
	curve.add_point(pts[0],curve.get_point_in(0),curve.get_point_out(0))
	length=curve.get_baked_length()
	g.texture("asphalt","asphalt_02","696b6c",.165)
	route_road=g.mats.asphalt
	g.texture("rock","rocky_terrain_02","877669",.44)
	g.texture("grass","grass_path_2","50743c",.43)
	g.mat("white","dedaca")
	g.mat("line","ed9b20")
	g.mat("metal","939699",.34,.55)
	g.mat("tar","262633")
	g.mat("stone","ae967c")
	g.mat("rust","cf4420")
	g.mat("wood","58483e")
	g.mat("leaf","f4ffa4")
	g.mat("building","ffedce")
	g.mat("glass","24394a",.22,.37)
	g.mat("bulb","ffc364",.16,0,1.1)
	var n:=ceili(length/4.0)
	var step:=length/n
	for i in n:
		var d:=step*i
		var e:=d+step
		strip("asphalt",d,e,-7.8,7.8,0,0,2.0,step/8)
		if bypass(d)!=0 or bypass(e)!=0:
			g.quad("asphalt",pos(d,bypass(d)-4,-.018),pos(d,bypass(d)+4,-.018),pos(e,bypass(e)+4,-.018),pos(e,bypass(e)-4,-.018),Color("b9afa9"),1,step/8)
	g.finish(self,"Coastal Highway",true)
	for i in n:
		var d:=step*i
		var e:=d+step
		for sign_x in [-1.0,1.0]:
			var s:float=sign_x
			strip("line",d,e,.085*s,.205*s,.017,.017)
			strip("white",d,e,6.81*s,6.98*s,.019,.019)
			if i%3==0:strip("white",d,e,3.54*s,3.675*s,.018,.018)
			for x in [1.09,2.65,4.47,5.99]:
				strip("asphalt",d,e,(x-.17)*s,(x+.17)*s,.009,.009,.048,step/8,Color(.87,.87,.87))
			strip("stone",d,e,7.8*s,8.5*s,-.02,-.14)
			if bypass(d)==0 and bypass(e)==0 and (d/length<.35 or d/length>.69):
				if i%2==0:
					g.box("metal",pos(d,7.57*s,.32),Vector3(.114,.91,.13),Color.WHITE,orient(d))
					g.box("white",pos(d,7.57*s,.826),Vector3(.14,.14,.15),Color.WHITE,orient(d))
					g.box("rust",pos(d,7.57*s,.83),Vector3(.13,.08,.172),Color.WHITE,orient(d))
				for h in [.48,.661]:
					g.quad("metal",pos(d,7.51*s,h),pos(d,7.56*s,h+.148),pos(e,7.56*s,h+.148),pos(e,7.51*s,h))
				strip("white",d,e,7.51*s,7.66*s,.79,.79)
			if i%6==0 and d/length>.32 and d/length<.72:
				strip("white",d,e,7.03*s,7.37*s,.12,.12)
	g.finish(self,"Lane paint and rails")
	# Terrain ribbons hug the road and descend into the ocean on the seaward edge.
	for i in n:
		var d:=step*i
		var e:=d+step
		for sign_x in [-1.0,1.0]:
			var s:float=sign_x
			for j in 15:
				var a:=8.3+float(j*j)*.45
				var b:=8.3+float((j+1)*(j+1))*.45
				var p:=land(d,a*s)
				var q:=land(d,b*s)
				var r:=land(e,b*s)
				var t:=land(e,a*s)
				var kind:="rock"
				if s<0:g.quad(kind,q,p,t,r,Color.WHITE,(b-a)/7,step/7)
				else:g.quad(kind,p,q,r,t,Color.WHITE,(b-a)/7,step/7)
	g.terrain(self,"Cliff cut")
	for i in 12:
		var d:float=i*length/12
		if absf(bypass(d))>1.0:continue
		var b:=orient(d)
		for s in [-1,1]:g.box("metal",pos(d,s*8.4,3.1),Vector3(.2,6.5,.22),Color.WHITE,b)
		for s in [-1.0,1.0]:
			g.box("metal",pos(d,0,6.48+s*.3),Vector3(17,.09,.12),Color.WHITE,b)
		g.box("glass",pos(d,2.9,6.3),Vector3(6.6,1.47,.19),Color.WHITE,b)
		g.box("white",pos(d,2.9,5.63),Vector3(6.6,.05,.22),Color.WHITE,b)
		var label:=Label3D.new()
		label.text=tr("COAST" if d/length<.32 or d/length>.68 else "BAZAAR")+"   ↑"
		label.font_size=80
		label.pixel_size=.009
		label.outline_size=3
		label.position=pos(d,2.9,6.34)+b.z*.118
		label.basis=b
		label.visibility_range_end=115
		add_child(label)
	g.finish(self,"Sign frames")
	var scenery:=Forest.new()
	scenery.populate(self,g)
	make_water()
	build_barriers()
	update_ramp()

func land(d:float,x:float)->Vector3:
	var p:=pos(d,x)
	var a:=absf(x)-8.3
	var hill:=terrain.get_noise_2d(p.x*.69,p.z*.69)
	var coast:=d/length<.327 or d/length>.706
	var h:=minf(a,44.0)*(.51+hill*.59)+hill*minf(12,a*.45)
	if not coast:h=.016*a+hill*minf(3,a*.12)
	if x<0 and coast:h=-a*(.48+hill*.22)
	if d/length>.75 and x>0:h*=.32
	var f:=smoothstep(1.0,9.0,absf(x-bypass(d))-4)
	p.y+=-.23+h*f
	return p

func strip(k:String,d:float,e:float,l:float,r:float,h:float,j:float,u:float=1,v:float=1,color:Color=Color.WHITE)->void:
	if l<r:g.quad(k,pos(d,l,h),pos(d,r,j),pos(e,r,j),pos(e,l,h),color,u,v)
	else:g.quad(k,pos(d,r,j),pos(d,l,h),pos(e,l,h),pos(e,r,j),color,u,v)

func update_ramp()->void:
	if ramp_node:ramp_node.queue_free()
	var d:=length*.029
	var h:=2.4 if ramp else 1.3
	var end:=length*.041
	# Height follows the direction of travel, not the cross-section.
	for i in 13:
		var a:=lerpf(d,end,i/13.0)
		var b:=lerpf(d,end,(i+1)/13.0)
		var y:=.027+h*clampf((a-d)/18,0,1)
		var z:=.027+h*clampf((b-d)/18,0,1)
		g.quad("tar",pos(a,2,y),pos(a,6.7,y),pos(b,6.7,z),pos(b,2,z))
		for side in [2.,6.7]:
			g.quad("tar",pos(a,side),pos(b,side),pos(b,side,z),pos(a,side,y))
			var inner:float=side+.11*signf(4.-side)
			g.quad("line",pos(a,side,y+.012),pos(a,inner,y+.012),pos(b,inner,z+.012),pos(b,side,z+.012))
	for i in 4:
		var a:=d+3+i*4
		var y:=h*(a-d)/18+.055
		for side in [2.22,6.48]:
			g.quad("line",pos(a,side,y),pos(a+1.12,4.35,y+h*1.12/18),pos(a+1.79,4.35,y+h*1.79/18),pos(a+.67,side,y+h*.67/18))
	g.quad("rust",pos(end,2),pos(end,2,h),pos(end,6.7,h),pos(end,6.7))
	ramp_node=g.finish(self,"Jump")

func barrier(d:float,x:float)->MeshInstance3D:
	for i in 8:g.box("white" if i%2 else "rust",pos(d,x+i-.0-3.5,.55),Vector3(1,.83,.57),Color.WHITE,orient(d))
	return g.finish(self,"Detour")

func build_barriers()->void:
	obstacles=barrier(.47*length,3.5)
	market_gate=barrier(.457*length,bypass(.457*length))
	for i in 24:
		var d:=length*(.878+.047*i/24)
		var e:=length*(.878+.047*(i+1)/24)
		strip("asphalt",d,e,-8.2,8.2,.23,.23)
	var flood:=g.finish(self,"High tide")
	flood.material_override=water
	closed.append(flood)
	for f in [.878,.925]:
		closed.append(barrier(f*length,0))
	

func make_water()->void:
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(3600,3600)
	sea=MeshInstance3D.new()
	sea.mesh=mesh
	sea.position.y=-1.6
	water=ShaderMaterial.new()
	water.shader=load("res://world/sea.gdshader")
	sea.material_override=water
	add_child(sea)
