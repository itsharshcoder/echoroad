extends RefCounted
# Near-field vernacular architecture. Coordinates run out from the wall, up,
# then along the street. Detail shares the road materials and weather uniforms.
var mesh:=preload("res://core/geometry.gd").new()
var origin:Vector3
var out:Vector3
var along:Vector3
var frame:Basis
const UP:=Vector3.UP
const STONE:=Color("fff1d4")
const SHADE:=Color("997656")
const TEAL:=Color("30655c")
const WALNUT:=Color("784031")

func flush(road:Node3D)->void:
	if mesh.batches.is_empty():return
	var node:=mesh.finish(road,"Market joinery")
	node.visibility_range_end=84.
	road.small_props.append(node)

func p(x:float,y:float,z:float)->Vector3:
	return origin+out*x+UP*y+along*z

func trim(c:Vector3,size:Vector3,col:Color=STONE)->void:
	mesh.box("white",c,size,col,frame)

# Elliptical opening with a deep reveal and a raised moulding at the lip.
func arch(at:Vector3,r:float,rise:float,depth:float,col:Color)->void:
	var back:=out*depth
	for i in 12:
		var t:=PI*i/12.
		var u:=PI*(i+1)/12.
		var a:=at+along*r*cos(t)+UP*rise*sin(t)
		var b:=at+along*r*cos(u)+UP*rise*sin(u)
		var c:=at+along*r*cos(u)+UP*(rise+.13)
		var d:=at+along*r*cos(t)+UP*(rise+.13)
		mesh.quad("white",a,b,c,d,col)
		mesh.quad("white",a,a-back,b-back,b,SHADE)
		mesh.quad("white",a-back,d-back,c-back,b-back,col)
		var lip:=out*.019
		mesh.quad("white",a+lip,b+lip,b+lip+(b-at).normalized()*.085,a+lip+(a-at).normalized()*.085,STONE)

func arcade(y:float,span:float,count:int,paint:Color)->void:
	var step:=span/count
	var sill:=p(1.88,y,0.)
	for i in count+1:
		var foot:=sill+along*(step*i-span*.5)
		mesh.rod("white",foot,foot+UP*2.15,.122,.087,STONE,8)
		for h in [.12,2.08]:
			trim(foot+UP*h,Vector3(.32,.21,.32))
			trim(foot+UP*(h+.115),Vector3(.38,.06,.38),paint)
		if i<count:
			arch(foot+along*step*.5+UP*2.17+out*.119,step*.5,.76,.24,paint)
	# Rail returns and closely spaced turned balusters.
	for i in count*7:
		var a:=sill+along*(step*(i+.5)/7.-span*.5)+UP*.09
		mesh.rod("white",a,a+UP*.83,.036,.029,TEAL,4)
	for s in [-1.,1.]:
		trim(sill+along*span*.5*s-out*.92+UP*.95,Vector3(1.84,.068,.078),TEAL)
	hood(sill+UP*3.07,span+.72,.53,.21)

func hood(at:Vector3,span:float,depth:float,drop:float)->void:
	var edge:=at+out*depth-UP*drop
	var end:=along*span*.5
	mesh.quad("roof",at-end,at+end,edge+end,edge-end,Color("ebad81"))
	trim(edge-UP*.066,Vector3(.12,.145,span),WALNUT)
	trim(edge+out*.037-UP*.127,Vector3(.11,.032,span+.05))
	for s in [-1.,1.]:
		var tip:Vector3=edge+end*s
		mesh.tri("wood",at+end*s,tip,tip-out*depth,WALNUT)

# A three-sided oriel projects beyond the old window. Angled lights catch
# different parts of the sky and the roof returns into the plaster.
func oriel(at:Vector3,light:Color,wood:Color)->void:
	var corners:=[at-along*1.09,at+out*.8-along*.61,at+out*.8+along*.61,at+along*1.09]
	for i in 3:
		var a:Vector3=corners[i]
		var b:Vector3=corners[i+1]
		var n:=((a+b)*.5-at).normalized()
		var A:=a-UP*.83
		var B:=b-UP*.83
		mesh.quad("window",A,B,B+UP*1.69,A+UP*1.69,light)
		mesh.quad("white",A,B,B-UP*.27,A-UP*.27,wood)
		mesh.quad("white",A-UP*.27,B-UP*.27,B.lerp(at,.36)-UP*1.37,A.lerp(at,.36)-UP*1.37,STONE)
		mesh.rod("white",a-UP*.83,b-UP*.83,.058,.058,STONE,6)
		mesh.rod("white",a+UP*.86,b+UP*.86,.075,.075,wood,6)
		var lip_a:=a+(a-at)*.23+UP*.92
		var lip_b:=b+(b-at)*.23+UP*.92
		mesh.quad("roof",lip_a,lip_b,b.lerp(at,.53)+UP*1.32,a.lerp(at,.53)+UP*1.32,Color.WHITE)
		mesh.rod("white",lip_a,lip_b,.054,.054,WALNUT,6)
		mesh.rod("white",a-UP*1.07,a+UP*.93,.057,.057,wood,6)
		if i==1:
			var mid:=(a+b)*.5+n*.018
			mesh.rod("white",mid-UP*.8,mid+UP*.84,.026,.026,wood,4)
	mesh.rod("white",corners[3]-UP*1.07,corners[3]+UP*.93,.057,.057,wood,6)
	trim(at+UP*1.31+out*.17,Vector3(.48,.09,1.05),WALNUT)

func planter(at:Vector3,variant:int)->void:
	var terra:=Color("b85836") if variant%2 else TEAL
	mesh.rod("white",at,at+UP*.56,.207,.338,terra,10)
	mesh.rod("white",at+UP*.47,at+UP*.58,.365,.36,terra.lightened(.14),10)
	for i in 18:
		var angle:=i*2.4+variant
		var dir:=along*cos(angle)+out*sin(angle)
		var r:=dir.cross(UP)*.278
		var tip:=at+UP*(.91+.55*sin(angle*3.)+.38*(variant%2))+dir*.497
		var foot:=at+UP*.48+dir*.14
		mesh.quad("leaf_a",foot-r,foot+r,tip+r,tip-r,Color("eaf2bf"))
		if i%3==0:
			var color:=Color("ec406f") if variant%2 else Color("ffc65d")
			mesh.quad("flower",tip-along*.092,tip+along*.092,tip+along*.092+UP*.183,tip-along*.092+UP*.183,color)

func shop(at:Vector3,half:float,deep:float,y:float,board:Vector3,wood:Color,glazed:bool)->void:
	# Three shallow steps meet the paving and close the gap below the counters.
	for i in 3:
		var depth:=deep+.67-i*.31
		mesh.box("kerb",at+out*depth*.5+UP*(i*.049-.04),Vector3(depth,.127,half*2.+1.14-i*.16),STONE,frame)
	var casing:=half*.81
	for s in [-1.,1.]:
		var post:Vector3=at+along*s*(half+.096)+out*.22
		trim(post+UP*1.47,Vector3(.38,2.78,.27),wood)
		for h in [.27,2.72]:
			trim(post+UP*h,Vector3(.51,.24,.4))
		# Brass inlay runs around the painted sign.
		trim(board+out*.122+UP*.319*s,Vector3(.021,.02,casing*2.-.09),Color("ffc568"))
		trim(board+out*.122+along*(casing-.05)*s,Vector3(.021,.646,.022),Color("ffc568"))
		if glazed:continue
		var bracket:Vector3=at+along*half*s+out*deep+UP*y
		mesh.rod("white",bracket-UP*.72,bracket-along*s*.71,.037,.037,wood,6)
		mesh.rod("white",bracket-UP*.22,bracket-UP*.08,.097,.133,STONE,8)
	# Slim transom and a glazed entrance with inset timber panels.
	trim(at+out*.374+UP*2.19,Vector3(.094,.083,2.*half),wood)
	var door:=at+out*.412+along*(half-.66)
	for s in [-1.,1.]:
		trim(door+along*.544*s+UP*1.15,Vector3(.13,2.13,.086),wood)
	trim(door+UP*.52,Vector3(.135,.81,1.03),wood)
	trim(door+out*.081+UP*.52,Vector3(.047,.59,.85),wood.lightened(.13))
	mesh.rod("white",door+out*.105-along*.4+UP*.92,door+out*.105-along*.4+UP*1.31,.032,.032,Color("ffc568"),6)

func facade(base:Vector3,b:Basis,side:float,width:float,floors:int,slot:int,tint:Color,lights:Array[Color])->void:
	origin=base
	out=-b.x*side
	along=b.z
	frame=b
	var height:=floors*3.2+1.25
	var paint:=tint.lerp(STONE,.58)
	var wood:=TEAL if slot%4<2 else WALNUT
	var span:=width*.72
	var cols:=3 if width>10.8 else 2
	var gallery:=floors>1 and slot%3!=2
	# Dressed corners and a shadow line beneath the cornice.
	for s in [-1.,1.]:
		var z:float=s*(width*.5-.24)
		trim(p(.087,height*.5,z),Vector3(.21,height,.34),paint)
		for f in floors:
			trim(p(.13,f*3.2+.38,z),Vector3(.34,.56,.46))
			trim(p(.13,f*3.2+.7,z),Vector3(.37,.1,.51),wood)
	trim(p(.12,height-.24,0),Vector3(.33,.23,width+.04),paint)
	trim(p(.23,height-.073,0),Vector3(.52,.13,width+.27))
	trim(p(.19,height-.39,0),Vector3(.19,.065,width),SHADE)
	if gallery:
		arcade(3.36,span,cols,paint)
		planter(p(1.51,3.38,span*.41),slot)
	if slot%3!=1:planter(p(1.24,-.06,-width*.421),slot+1)
	for f in range(1,floors):
		for k in cols:
			var z:=lerpf(-width*.3,width*.3,k/float(cols-1))
			var mid:=p(.185,3.2*f+1.85,z)
			if (not gallery or f>1) and k==(slot+f)%cols and (f>1 or (slot*3)%16 not in [1,3,12]):
				oriel(mid,lights[(f-1)*cols+k],wood)
			else:
				trim(mid+UP*.87,Vector3(.23,.15,1.57),paint)
				trim(mid-UP*.98,Vector3(.34,.12,1.63))
				if slot%2==0:
					arch(mid+UP*.87+out*.1,.77,.42,.24,paint)
				else:
					hood(mid+UP*1.13,1.84,.48,.19)
	# Roofline variants include recessed rooftop verandas and raised gables.
	if slot%3==1:
		for j in 5:
			var foot:=p(-.54,height+.64,(j-2)*width*.202)
			mesh.rod("white",foot,foot+UP*1.78,.089,.066,wood,6)
		for s in [-1.,1.]:
			mesh.rod("white",p(-2.96,height+.64,width*.4*s),p(-2.96,height+1.54,width*.4*s),.1,.08,wood,6)
		var top:=p(-.54,height+2.41,0)
		hood(top,width*.87,1.2,.61)
		mesh.quad("roof",top-along*width*.435,top+along*width*.435,top+along*width*.435-out*2.6-UP*.97,top-along*width*.435-out*2.6-UP*.97,Color.WHITE)
	elif slot%3==2:
		var foot:=p(.21,height+.6,0)
		var apex:=foot+UP*1.47
		for s in [-1.,1.]:
			var edge:Vector3=foot+along*width*.33*s
			mesh.tri("white",foot,edge,apex,paint)
			mesh.quad("roof",edge+out*.24,apex+out*.24,apex-out*2.14,edge-out*2.14,Color.WHITE)
			mesh.rod("white",edge+out*.24,apex+out*.24,.096,.096,STONE,6)
		var eye:=foot+UP*.56
		mesh.rod("white",eye,eye+out*.093,.396,.379,STONE,16)
		mesh.rod("white",eye+out*.09,eye+out*.115,.288,.288,wood,16)
		trim(eye+out*.13,Vector3(.035,.046,.59))
		trim(eye+out*.13,Vector3(.035,.59,.046))
	else:
		hood(p(0,height,0),width+.55,.85,.24)
