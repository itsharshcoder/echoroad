extends Node3D
# Dedicated stunt controller. Unrolled ground speed is kept in the existing
# motor so its engine, brakes, boost and gearing remain active in the loop.
const Data=preload("res://world/stunt_data.gd")
const CENTER:=Vector2(-1500.,900.)
const ORIGIN:=Vector3(-1500.,0.,900.)
const G:=9.81
const LOOP_ENTRY:=sqrt(5.*G*Data.RADIUS)
const UP:=Vector3.UP
var oriented:=false
var normal:=UP
var air:=false
var score:=0
var best:=0
var notice:=""
var landing:=0.
var _timer:=0.
var _arc:=0.
var _radius:=0.
var _root:=Vector3.ZERO
var _sign:=1.
var _loop:=false
var _air_time:=0.
var _vertical:=0.
var _roll:=0.
var _pitch:=0.
var _yaw:=0.
var _chain:=0.
var _bonus:=1
var _inside:=false
var _edges:Array=[]

func contains(q:Vector2)->bool:
	var r:Vector2=(q-CENTER).abs()
	return r.x<180. and r.y<180.

func tile(world:Node3D,node:Node3D,q:Vector2)->bool:
	if not contains(q):return false
	# The lot has its own asphalt and a real opening for the sunken bowl.
	var rel:=q-CENTER
	var lo:=rel-Vector2.ONE*60.
	var hi:=rel+Vector2.ONE*60.
	var g:RefCounted=world.g
	var x0:=lo.x
	for x1:float in [-112.,-90.,90.,112.,hi.x]:
		if x1<=x0 or x1>hi.x:continue
		var z0:=lo.y
		for z1:float in [-83.,-62.,-51.,-39.,39.,53.,62.,83.,hi.y]:
			if z1<=z0 or z1>hi.y:continue
			if x1<=-90. or x0>=90. or z1<=-62. or z0>=62.:
				var a:=ORIGIN+Vector3(x0,-.02,z0)
				var b:=ORIGIN+Vector3(x1,-.02,z1)
				# Continue the rural shader's actual through roads into the site.
				var apron:=x0>=-112. and x1<=112. and z0>=-83. and z1<=83.
				var lane:=(x1<=-112. and z0>=-51. and z1<=-39.) or (x0>=112. and z0>=39. and z1<=53.)
				var tint:=Color(0.,1.,0.) if apron or lane else Color.BLACK
				g.quad("avenue",a,Vector3(a.x,a.y,b.z),b,Vector3(b.x,b.y,a.z),tint)
			z0=z1
		x0=x1
	if rel==Vector2.ZERO:
		var path:="res://assets/stunts/arena_mobile.glb" if world.low else "res://assets/stunts/arena.glb"
		var arena:Node3D=(load(path) as PackedScene).instantiate()
		arena.position=ORIGIN
		node.add_child(arena)
		_perimeter(world,node)
		for x in [-86.,86.]:
			for z in [-58.,58.]:world.life.register(world.tile(q),ORIGIN+Vector3(x,11.8,z))
		world.signboard(node,ORIGIN+Vector3(-34.,5.15,-45.),"LOOP   %d+ km/h"%ceili(LOOP_ENTRY*3.9),-PI*.5)
	else:
		if rel==Vector2(-120.,0.):
			# Approach alignment, with a clear 101 m acceleration zone.
			for j in 10:
				for side in [-1.,1.]:
					var at:=ORIGIN+Vector3(-169.+j*8.,.002,-45.+side*3.5)
					g.box("stripe",at,Vector3(5.,.014,.126),Color("eab143"))
			world.signboard(node,ORIGIN+Vector3(-103.,2.28,-50.),"STUNT PARK",-PI*.5)
		g.finish(node,"Stunt apron")
	return true

func _perimeter(world:Node3D,node:Node3D)->void:
	# The centre stays resident anywhere in the park. Batch its entire perimeter
	# once, leaving the runway, landing field and the two rural lanes clear.
	var g:RefCounted=world.g
	_edges.clear()
	var rng:=RandomNumberGenerator.new()
	rng.seed=8534
	var grove:=MultiMesh.new()
	grove.transform_format=MultiMesh.TRANSFORM_3D
	grove.mesh=world.palm
	var count:=9 if world.low else 18
	grove.instance_count=count*2
	var index:=0
	for side:float in [-1.,1.]:
		for i in count:
			var x:float=-153.+(i+.5)*304./count+rng.randf_range(-4.,4.)
			if absf(x-60.)<10.:x=49.
			var z:=side*rng.randf_range(90.,125.)
			var size:=rng.randf_range(.8,1.65)
			var trunk:=Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
			grove.set_instance_transform(index,Transform3D(trunk,ORIGIN+Vector3(x,-.13,z)))
			_edges.append(Vector4(x-.27,z-.27,x+.27,z+.27))
			index+=1
		for x:float in [-96.,-50.,-4.,88.]:
			var z:=side*82.4
			for j in 8:
				var base:=ORIGIN+Vector3(x+2.*j,.34,z)
				var tint:=Color("a53123") if j%2 else Color("e7deca")
				g.box("stripe",base,Vector3(1.99,.72,.4),tint)
				g.box("stripe",base-UP*.21,Vector3(1.99,.29,.72),tint)
			_edges.append(Vector4(x-1.,z-.36,x+15.,z+.36))
	var trees:=MultiMeshInstance3D.new()
	trees.multimesh=grove
	trees.layers|=4
	node.add_child(trees)
	g.finish(node,"Circuit boundary")

func reset()->void:
	score=0
	notice=""
	_timer=0.
	_chain=0.
	_bonus=1
	_radius=0.
	_arc=0.
	_air_time=0.
	air=false
	oriented=false
	normal=UP
	landing=0.
	_inside=false

func spawn(m:RefCounted)->void:
	reset()
	m.free_map.stream(CENTER)
	m.velocity=Vector3.ZERO
	m.lift=0.
	m.speed=0.
	m.yaw_rate=0.
	m.heading=-PI*.5
	m.car.transform=Transform3D(Basis(UP,m.heading),ORIGIN+Vector3(-125.,.004,-45.))
	m.car.reset_physics_interpolation()
	m.car.shadow.visible=true
	m.airborne=false

func _award(label:String,amount:int)->void:
	_bonus=mini(4,_bonus+1) if _chain>0. else 1
	_chain=5.
	score+=amount*_bonus
	best=maxi(best,score)
	notice="%s   +%d   ×%d"%[label,amount*_bonus,_bonus]
	_timer=2.4

func _ring_height(index:int,r:float)->float:
	var band:Array=Data.RINGS[index]
	if r>=band[0]:return 0.
	if r<=band[22]:return -5.6
	var lo:=0
	var hi:=22
	while hi-lo>1:
		var mid:=(lo+hi)>>1
		if band[mid]>r:lo=mid
		else:hi=mid
	var heights:Array=Data.HEIGHTS[index]
	return lerpf(heights[lo],heights[hi],inverse_lerp(band[lo],band[hi],r))

func _bowl(x:float,z:float)->float:
	var r:=sqrt(x*x+z*z)
	if r<14.:return -5.6
	var u:=atan2(absf(z),absf(x))*96./PI
	var ring:=mini(47,floori(u))
	return lerpf(_ring_height(ring,r),_ring_height(ring+1,r),u-ring)

func _floor(p:Vector3)->float:
	if absf(p.x)<40. and absf(p.z)<28.:return _bowl(p.x,p.z)
	if absf(p.z+45.)<3.5 and absf(p.x+24.)<12.:return .1
	if absf(absf(p.x)-89.4)<.6 and absf(p.z)<61. or absf(absf(p.z)-61.5)<.5 and absf(p.x)<88.5:return .16
	return -.02

func _ramp_height(row:Array,t:float)->float:
	var u:=clampf(t,0.,1.)*16.
	var i:=mini(15,floori(u))
	return lerpf(row[4][i],row[4][i+1],u-i)

func _pose(m:RefCounted,forward:Vector3,up:Vector3)->void:
	oriented=true
	normal=up.normalized()
	m.car.basis=Basis.looking_at(forward.normalized(),normal)

func _launch(m:RefCounted,v:Vector3,angle:float)->void:
	air=true
	_radius=0.
	_air_time=0.
	_vertical=v.y
	_pitch=angle
	_roll=0.
	_yaw=m.heading
	m.velocity=Vector3(v.x,0.,v.z)
	m.airborne=true
	# Disable engine and tyre impulses while flying in handling.gd.
	m.lift=.25
	m.car.shadow.visible=false

func _begin(root:Vector3,radius:float,sign_x:float,loop:bool)->void:
	_root=root
	_radius=radius
	_sign=sign_x
	_loop=loop
	_arc=0.

func _on_arc(m:RefCounted,p:Vector3,dt:float)->Vector3:
	# Integrate arc length with gravity projected onto the tyre tangent.
	var v:float=m.velocity.x*_sign
	var end:=TAU if _loop else PI*.5
	var steps:=maxi(1,ceili(absf(v)*dt/.24))
	var h:=dt/steps
	for i in steps:
		v-=G*sin(_arc)*h
		_arc+=v*h/_radius
		if _arc>=end or _arc<0.:break
	var angle:=clampf(_arc,0.,end)
	var sn:=sin(angle)
	var cs:=cos(angle)
	var tangent:=Vector3(cs*_sign,sn,0.)
	var up:=Vector3(-sn*_sign,cs,0.)
	var pos:=_root+Vector3(_radius*sn*_sign,_radius*(1.-cs),0.)
	pos.z=p.z
	m.velocity=Vector3(v*_sign,0.,clampf(m.velocity.z,-3.,3.))
	m.heading=-_sign*PI*.5
	m.yaw_rate=0.
	_pose(m,tangent,up)
	if _arc<0. or (_loop and _arc>=TAU):
		if _arc>=TAU:_award("Full loop",500)
		_radius=0.
		pos.x+=signf(v)*_sign*.07
		pos.y=_floor(pos)+.004
		normal=UP
		oriented=false
		m.car.basis=Basis(UP,m.heading)
	elif v*v/_radius+G*cs<0. or absf(pos.z-_root.z)>(3.22 if _loop else 4.) or (not _loop and _arc>=end):
		# No normal force means the tyres cannot follow the track.
		_launch(m,tangent*v+Vector3.BACK*m.velocity.z,angle)
		if _loop:
			notice="Lost grip • Enter above 75 km/h"
			_timer=2.1
	return pos

func _fly(m:RefCounted,old:Vector3,p:Vector3,dt:float,input:Vector3)->Vector3:
	_air_time+=dt
	_vertical-=G*dt
	_yaw-=input.x*dt*.72
	_roll-=input.x*dt*2.6
	_pitch+=(input.y-input.z)*dt*.54
	if absf(input.y-input.z)<.12:_pitch=move_toward(_pitch,0.,dt*.68)
	m.car.basis=Basis(UP,_yaw)*Basis(Vector3.RIGHT,_pitch)*Basis(Vector3.BACK,_roll)
	normal=m.car.basis.y
	oriented=true
	p.y=old.y+_vertical*dt
	var floor_y:=_floor(p)+.004
	m.lift=maxf(.25,p.y-floor_y)
	if _vertical<=0. and p.y<=floor_y:
		p.y=floor_y
		landing=clampf(-_vertical/22.,0.,1.)
		m.shake=maxf(m.shake,landing*.56)
		m.airborne=false
		m.lift=0.
		m.car.shadow.visible=true
		air=false
		oriented=false
		if normal.y>.47:
			m.heading=_yaw
			var flips:=floori(absf(_roll)/TAU+.13)
			if _air_time>.44:_award("%.1f s air • landed"%_air_time,roundi(80.*_air_time)+flips*250)
		else:
			m.velocity*=.19
			m.hits+=1
			notice="Hard landing"
			_timer=1.7
		normal=UP
		m.car.basis=Basis(UP,m.heading)
	return p

func _ground(m:RefCounted,old:Vector3,p:Vector3,dt:float)->Vector3:
	oriented=false
	normal=UP
	var vx:float=m.velocity.x
	if absf(p.z+45.)<2.88 and old.x< -24. and p.x>=-24. and vx>1.:
		_begin(Data.LOOP,Data.RADIUS,1.,true)
		return _on_arc(m,p,(p.x+24.)/vx)
	for pipe in Data.PIPES:
		if p.z<pipe[2] or p.z>pipe[3]:continue
		var sx:=signf(pipe[1]-pipe[0])
		if (old.x-pipe[0])*sx<0. and (p.x-pipe[0])*sx>=0. and vx*sx>1.:
			_begin(Vector3(pipe[0],.06,(pipe[2]+pipe[3])*.5),4.6,sx,false)
			return _on_arc(m,p,(p.x-pipe[0])/vx)
	for row in Data.RAMPS:
		var len_x:float=row[1]-row[0]
		var t:float=(p.x-row[0])/len_x
		var previous:float=(old.x-row[0])/len_x
		var before:bool=previous>=0. and previous<=1. and old.z>=row[2] and old.z<=row[3]
		var inside:bool=t>=0. and t<=1. and p.z>=row[2] and p.z<=row[3]
		if not inside and not before:continue
		var deck:=_ramp_height(row,t)
		if inside and not before and deck>old.y+.48:
			var n:=Vector3(signf(len_x),0.,0.) if previous>1. else Vector3(0.,0.,signf(old.z-(row[2]+row[3])*.5))
			m.crash(n,absf(m.velocity.dot(n)))
			return old
		var u:=clampf(t,.02,.98)
		var slope:=(_ramp_height(row,u+.02)-_ramp_height(row,u-.02))/(len_x*.04)
		if before and not inside and previous>.04:
			var v:Vector3=Vector3(vx,slope*vx,m.velocity.z).normalized()*m.velocity.length()
			_launch(m,v,atan(absf(slope)))
			p.y=old.y+v.y*dt
			return p
		p.y=deck+.004
		m.velocity.x-=G*slope*dt/sqrt(1.+slope*slope)
		var front:=Vector3(-sin(m.heading),-sin(m.heading)*slope,-cos(m.heading))
		_pose(m,front,Vector3(-slope,1.,0.))
		return p
	p.y=_floor(p)+.004
	if absf(p.x)<34. and absf(p.z)<22.:
		var dx:=(_bowl(p.x+.46,p.z)-_bowl(p.x-.46,p.z))/.92
		var dz:=(_bowl(p.x,p.z+.46)-_bowl(p.x,p.z-.46))/.92
		var up:=Vector3(-dx,1.,-dz).normalized()
		var f:=Vector3(-sin(m.heading),0.,-cos(m.heading))
		f.y=f.x*dx+f.z*dz
		m.velocity+=Vector3(up.x,0.,up.z)*G*dt
		_pose(m,f,up)
	else:m.car.basis=Basis(UP,m.heading)
	return p

func drive(m:RefCounted,predicted:Vector3,dt:float,input:Vector3)->Vector3:
	var world:Node3D=m.free_map
	var q:=Vector2(predicted.x,predicted.z)
	if not contains(q) and not (air or _radius>0.):
		if _inside:
			reset()
			m.car.basis=Basis(UP,m.heading)
		return world.drive(m,predicted)
	world.stream(q)
	_inside=true
	_timer=maxf(0.,_timer-dt)
	_chain=maxf(0.,_chain-dt)
	landing=move_toward(landing,0.,dt*3.5)
	if _timer<=0.:notice=""
	var old:Vector3=m.car.position-ORIGIN
	var p:=predicted-ORIGIN
	if _radius>0.:return ORIGIN+_on_arc(m,p,dt)
	if air:return ORIGIN+_fly(m,old,p,dt,input)
	# Sweep fast approaches to narrow poles and barriers in bounded steps.
	var steps:=clampi(ceili(p.distance_to(old)/.65),1,12)
	for step in range(1,steps+1):
		var point:=old.lerp(p,float(step)/steps)
		var safe:=_resolve(m,point,old)
		if safe!=point:
			p=safe
			break
	return ORIGIN+_ground(m,old,p,dt)

func _resolve(m:RefCounted,p:Vector3,old:Vector3)->Vector3:
	var outside:=absf(p.z)>70.
	for bounds:Vector4 in (_edges if outside else Data.OBSTACLES):
		if p.x<bounds.x-1.1 or p.x>bounds.z+1.1 or p.z<bounds.y-1.1 or p.z>bounds.w+1.1:continue
		var closest:=Vector3(clampf(p.x,bounds.x,bounds.z),p.y,clampf(p.z,bounds.y,bounds.w))
		var diff:=p-closest
		if diff.length_squared()<1.1:
			var n:=diff.normalized()
			if n.is_zero_approx():n=(old-p).normalized()
			m.crash(n,absf(m.velocity.dot(n)))
			p=closest+n*1.06
	return p

func preview_loop(m:RefCounted)->void:
	spawn(m)
	_begin(Data.LOOP,Data.RADIUS,1.,true)
	_arc=PI*.96
	m.velocity=Vector3.RIGHT*19.
	m.car.position=ORIGIN+_on_arc(m,Data.LOOP,0.)
	m.car.reset_physics_interpolation()

func self_test(m:RefCounted)->bool:
	spawn(m)
	_begin(Data.LOOP,Data.RADIUS,1.,true)
	m.velocity=Vector3.RIGHT*25.
	var pos:=Data.LOOP
	for i in 180:
		pos=_on_arc(m,pos,.0166667)
		if _radius==0.:break
	var passed:=score>=500 and not air
	_begin(Data.LOOP,Data.RADIUS,1.,true)
	m.velocity=Vector3.RIGHT*17.5
	for i in 150:
		pos=_on_arc(m,pos,.0166667)
		if _radius==0.:break
	passed=passed and air
	spawn(m)
	m.velocity=Vector3.RIGHT*25.
	pos=_ground(m,Vector3(49.9,8.61,46.),Vector3(50.3,8.61,46.),1./60.)
	passed=passed and air and _vertical>8.
	for i in 250:
		pos=_fly(m,pos,pos+m.velocity/60.,1./60.,Vector3.ZERO)
		if not air:break
	passed=passed and not air and score>0 and absf(_bowl(0.,0.)+5.6)<.01
	spawn(m)
	return passed
