extends Control
# HUD and menu screens drawn immediately: compact speed readout and
# gear, NOS arc, minimap, objective banner, radio subtitles, drift combo,
# countdown/delta, touch controls, garage, mission map, settings and results.
const WHITE:=Color("f6f6f0")
const INK:=Color("10171de8")
const GOLD:=Color("def56a")
const BLUE:=Color("7bdace")
const RED:=Color("ff5a3c")
const MUTED:=Color("afbdc5")
var game:Node
var font:Font
var bold:Font
var pointers:Dictionary={}
var targets:Dictionary={}
var W:float
var H:float
var ratio:float
var margin:float
var pad:float
var subtitle:String=""
var subtitle_who:String=""
var subtitle_time:float=0.0
var popup_text:String=""
var popup_time:float=0.0

var controls_only:=false
var control_view:SubViewport
var panel:Control
var panel_state:Array=[]

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=preload("res://ui/fonts/Barlow-Medium.ttf")
	bold=preload("res://ui/fonts/Barlow-Bold.ttf")

func say(who:String,line:String,sec:float=4.6)->void:
	subtitle_who=who
	subtitle=line
	subtitle_time=sec

func popup(text:String)->void:
	popup_text=text
	popup_time=1.9

func label(pos:Vector2,s:String,px:int,tint:Color=WHITE,heavy:bool=false,center:bool=false,limit:float=1000)->void:
	var f:Font=bold if heavy else font
	var scale_text:float=1.12 if game and game.profile.data.large else 1.0
	var pt:=int(px*scale_text)
	var length:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if length>limit:
		pt=maxi(10,int(pt*limit/length))
		length=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if center:pos.x-=length*.5
	if game.mode=="drive" and px>=23:draw_string(f,pos+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("08101490"))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func width(s:String,px:int,heavy:bool=false)->float:
	return (bold if heavy else font).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

const DISPLAY:Font=preload("res://ui/fonts/BarlowCondensed-BoldItalic.ttf")
const PANEL:=Color("141c23f7")
const ACTIVE:=Color("e1fb65")
var boxes:Dictionary={}

func headline(p:Vector2,s:String,px:int,col:Color=WHITE)->void:
	draw_string(DISPLAY,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func section(r:Rect2,c:Color=INK,rad:int=14)->void:
	var radius:=mini(rad,8)
	var key:=int(c.to_rgba32())*16+radius
	var box:=boxes.get(key) as StyleBoxFlat
	if not box:
		box=StyleBoxFlat.new()
		box.bg_color=c
		box.set_corner_radius_all(radius)
		box.border_color=Color("ffffff21")
		box.set_border_width_all(1)
		if boxes.size()<64:boxes[key]=box
	draw_style_box(box,r)

func action(id:String,txt:String,x:float,y:float,w:float,h:float=59,hot:bool=false)->void:
	var r:=Rect2(x,y,w,h)
	targets[id]=r
	var primary:=hot and h>=60.
	var tint:=Color("0f1919") if hot else WHITE
	section(r,ACTIVE if hot else Color("202931f7"),6)
	var pt:=21 if h<60 else 24
	if primary:
		var tip:=r.end-Vector2(23,h*.5)
		draw_polyline([tip+Vector2(-7,-7),tip,tip+Vector2(-7,7)],tint,2.5,true)
		label(Vector2(x+20,y+h*.5+8),txt,pt,tint,true,false,w-61)
	else:
		label(r.get_center()+Vector2(0,pt*.34),txt,pt,tint,true,true,w-20)

func preference_row(key:String,title:String,at:Vector2)->void:
	var value:String=game.preference(key)
	var rect:=Rect2(at,Vector2(474,65))
	targets[key]=rect
	draw_line(at+Vector2(0,64),at+rect.size-Vector2(0,1),Color("ffffff21"),1.)
	label(at+Vector2(10,41),title,22,WHITE,false,false,254)
	label(at+Vector2(368,41),value,22,ACTIVE if value!="Off" else MUTED,true,true,145)
	draw_polyline([at+Vector2(449,26),at+Vector2(455,32),at+Vector2(449,38)],MUTED,2.,true)

func stripe_mark(at:Vector2,tint:Color)->void:
	for j in 3:
		var p:=at+Vector2(j*11,0)
		draw_colored_polygon([p,p+Vector2(7,0),p+Vector2(17,-20),p+Vector2(10,-20)],tint)

func held(id:String)->bool:
	return pointers.values().has(id)

func control_at(id:String,pos:Vector2)->Vector2:
	if game.profile.data.layout.has(id):
		var pt:Array=game.profile.data.layout[id]
		return Vector2(clampf(pt[0]*W,margin+61,W-margin-61),clampf(pt[1]*H,215,H-104))
	return pos

func disc(id:String,p:Vector2,r:float,txt:String="")->void:
	p=control_at(id,p)
	targets[id]=Rect2(p-Vector2.ONE*(r+6),Vector2.ONE*(2*r+12))
	var c:=GOLD if held(id) else WHITE
	var opacity:float=game.profile.data.opacity
	c.a=opacity
	draw_circle(p,r,Color(.03,.052,.065,.63*opacity))
	draw_arc(p,r,0,TAU,48,Color(c,.42*opacity),1.5,true)
	if txt!="":label(p+Vector2(0,6),txt,19,c,true,true,r*1.62)
	match id:
		"drift":
			draw_arc(p,14,0,TAU,28,c,2.6,true)
			for a in [0.,PI]:draw_arc(p,21,a-.75,a+.75,14,c,3,true)
			draw_line(p-Vector2(0,8),p+Vector2(0,2),c,3,true)
			draw_circle(p+Vector2(0,7),1.9,c)
		"nitro":
			draw_set_transform(p*ratio,.45,Vector2.ONE*ratio)
			draw_rect(Rect2(-10,-11,20,29),c,false,3)
			draw_rect(Rect2(-5,-18,10,7),c,false,3)
			draw_line(Vector2(-8,-19),Vector2(8,-19),c,3,true)
			draw_polyline([Vector2(3,-6),Vector2(-3,3),Vector2(3,3),Vector2(-3,12)],c,2.5,true)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE*ratio)
		"left","right":
			var sign_x:=1 if id=="right" else -1
			for x in [0]:
				draw_polyline(PackedVector2Array([p+Vector2(x-12*sign_x,-20),p+Vector2(x+9*sign_x,0),p+Vector2(x-12*sign_x,20)]),c,6,true)
		"pause":
			for i in [-1,1]:draw_rect(Rect2(p+Vector2(i*6-3,-10),Vector2(6,20)),c)
		"camera":
			draw_rect(Rect2(p-Vector2(13,8),Vector2(26,17)),c,false,3)
			draw_circle(p,4,c)
			draw_line(p+Vector2(-7,-12),p+Vector2(4,-12),c,3)
		"reset":
			draw_arc(p,12,-PI*.76,PI*.94,28,c,3,true)
			draw_colored_polygon([p+Vector2(-14,-15),p+Vector2(-16,0),p+Vector2(-2,-6)],c)

func _input(event:InputEvent)->void:
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag and pointers.has(event.index):
		touch(event.index,event.position,true,true)
	elif event is InputEventMouseMotion and pointers.has(-1):touch(-1,event.position,true,true)
	elif event is InputEventMouseButton and event.button_index==1 and event.device!=-1:
		touch(-1,event.position,event.pressed)

func touch(id:int,pos:Vector2,down:bool,moving:bool=false)->void:
	if moving and game.mode=="layout" and pointers.has(id):
		game.profile.data.layout[pointers[id]]=[pos.x/size.x,pos.y/size.y]
		queue_redraw()
		return
	pointers.erase(id)
	if not down or ratio<=0:return
	for key in targets:
		if targets[key].has_point(pos/ratio):
			if key in ["left","right","gas","brake","nitro","drift"]:pointers[id]=key
			elif not moving:
				pointers.clear();targets.clear()
				if key=="park_symbol":game.command("stunt_park")
				else:game.command("job"+key.right(1) if key.begins_with("pin") else key)
			return
	if moving and game.mode!="layout":pointers[id]=""

func _process(dt:float)->void:
	if subtitle_time>0:subtitle_time-=dt
	if popup_time>0:popup_time-=dt
	if game and game.mode=="drive" and game.hud_visible():
		queue_redraw()

func _draw()->void:
	if not game or size.x==0:return
	ratio=minf(size.y/720.0,size.x/1210.0)
	W=size.x/ratio;H=size.y/ratio
	margin=maxf(33,W*.044)
	pad=H-42
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*ratio)
	targets.clear()
	if controls_only:
		instruments(game.profile.data.size*.9)
		return
	if game.mode=="layout":
		draw_rect(Rect2(0,0,W,H),INK)
		label(Vector2(W*.5,78),tr("DRAG"),25,WHITE,true,true,W-570)
		action("defaults",tr("DEFAULTS"),margin,38,216)
		action("back",tr("BACK"),W-margin-200,38,193,59,true)
		controls(game.profile.data.size*.9)
	elif game.mode=="drive":hud()
	elif game.mode=="photo":pass
	else:menu()

func hud()->void:
	var state:RefCounted=game.motor
	var run:RefCounted=game.run

	var scale_pad:float=game.profile.data.size*.9
	if game.quality==0 and game.rain>.35:
		var time:float=game.world_time
		for i in 120:
			var q:=Vector2(fposmod(i*487-time*160,W),fposmod(i*101+time*857,H))
			draw_line(q,q+Vector2(-3,16),Color(1,1,1,.16),1.4)
	if state.boosting:
		for i in 26:
			var d:=Vector2(cos(i*2.4)*W,sin(i*2.4)*H)
			var t:=fposmod(game.world_time+i*.67,.27)+.31
			draw_line(Vector2(W,H)*.5+d*t,Vector2(W,H)*.5+d*(t+.09),Color("d9ffff80"),1.8)
	# Minimap.
	var map_p:=Vector2(margin+79,118)
	if game.atlas:atlas_hud(map_p)
	else:draw_map(map_p,73,false)
	targets["map"]=Rect2(map_p-Vector2.ONE*89,Vector2.ONE*178)
	if run.index<0 and not game.debug and not game.benchmark:
		action("map","WORLD MAP",map_p.x-84,218,168,44)
		if not game.atlas:action("jobs","COASTAL JOBS",map_p.x-84,272,168,44)
	if game.atlas and game.atlas.stunts.contains(Region.flat(game.driver.position)):
		var park:Node3D=game.atlas.stunts
		section(Rect2(W*.5-205,22,410,79),Color("071826de"),16)
		label(Vector2(W*.5,53),"STUNT PARK     %d    /    BEST %d"%[park.score,game.profile.data.stunt_best],21,GOLD,true,true,385)
		label(Vector2(W*.5,83),park.notice if not park.notice.is_empty() else "Clean landings earn HM",18,WHITE,false,true,385)
	# Top centre banner.
	if game.benchmark:
		section(Rect2(W*.5-230,28,460,60))
		label(Vector2(W*.5,68),tr("BENCH")+"    "+str(ceili(60-run.elapsed))+" s",26,WHITE,true,true)
	elif run.index>=0:
		var p:=Vector2(W*.5,24)
		section(Rect2(p.x-237,p.y,474,71),Color("11191fc2"),16)
		label(p+Vector2(-212,28),game.objective(),26,WHITE,true,false,300)
		draw_string(bold,p+Vector2(227-width(str(roundi(maxf(0,run.goal()-run.distance)))+" m",25,true)+2,28),str(roundi(maxf(0,run.goal()-run.distance)))+" m",HORIZONTAL_ALIGNMENT_LEFT,-1,25,GOLD)
		label(p+Vector2(-211,54),game.status_text(),18,BLUE,false,false,444)
		draw_rect(Rect2(p.x-214,p.y+62,428,5),Color("ffffff22"))
		draw_rect(Rect2(p.x-214,p.y+62,428*clampf(run.distance/maxf(1.0,float(run.job.gates.back())),0,1),5),GOLD)
	# Notice / warning.
	if game.notice_time>0 or state.wrong_way or game.warning!="":
		var words:String=tr("WRONG") if state.wrong_way else (game.warning if game.warning!="" else game.notice)
		var hot:bool=game.warning!="" and game.notice_time<=0
		section(Rect2(W*.5-238,122,476,46),Color("20140ad8") if hot else Color("071826d8"),23)
		label(Vector2(W*.5,153),words,20,GOLD,true,true,446)
	# Off-screen objective arrow.
	if run.index>=0:
		arrow(run,state)
	# Speedometer dial (bottom centre).
	speedo(Vector2(W*.5,H-54),state)
	# Drift combo popup, beside the car so it never covers it.
	if popup_time>0:
		var a:=clampf(popup_time/.4,0,1)
		_popup(Vector2(W*.5+250,H-250-(1.9-popup_time)*14),popup_text,a)
	if subtitle_time>0 and subtitle!="" and game.notice_time<=0 and not state.wrong_way and game.warning=="":
		var y:=119 if run.index>=0 else 31
		var cut:=subtitle.find(" ",46) if subtitle.length()>54 else -1
		section(Rect2(W*.5-260,y,520,62 if cut>0 else 39),Color("061422cf"),10)
		label(Vector2(W*.5,y+25),subtitle.left(cut) if cut>0 else subtitle,17,WHITE,false,true,494)
		if cut>0:label(Vector2(W*.5,y+48),subtitle.substr(cut+1),17,WHITE,false,true,494)
	if game.quality<=1:cached_controls(scale_pad)
	else:instruments(scale_pad)
	if game.quality>0 and targets.has("nitro") and state.nitro>.001:
		var tank:Rect2=targets.nitro
		draw_arc(tank.get_center(),tank.size.x*.5-8.,-PI*.5,TAU*state.nitro-PI*.5,42,Color(BLUE,game.profile.data.opacity),3.,true)
	if game.debug or game.benchmark:stats()

func instruments(scale_pad:float)->void:
	disc("pause",Vector2(W-margin-31,62),30)
	disc("camera",Vector2(W-margin-106,62),30)
	disc("reset",Vector2(W-margin-181,62),30)
	controls(scale_pad)

func prepare_cache()->void:
	control_view=SubViewport.new()
	control_view.disable_3d=true
	control_view.transparent_bg=true
	control_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(control_view)
	panel=get_script().new()
	panel.controls_only=true
	panel.game=game
	control_view.add_child(panel)
	panel.set_process_input(false)
	panel.set_process(false)

func cached_controls(scale_pad:float)->void:
	# Touch targets stay in canvas coordinates. Refresh the static art only
	# when a press, layout change or resize makes the previous texture stale.
	if not control_view:
		prepare_cache.call_deferred()
		instruments(scale_pad)
		return
	var state:=[size,scale_pad,game.profile.data.opacity,game.profile.data.large,game.profile.data.layout.hash(),pointers.hash()]
	if panel_state!=state:
		panel_state=state
		control_view.size=Vector2i(size)
		panel.pointers=pointers.duplicate()
		panel.queue_redraw()
		control_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		instruments(scale_pad)
	elif panel.targets.is_empty():instruments(scale_pad)
	else:
		draw_texture_rect(control_view.get_texture(),Rect2(0,0,W,H),false)
		targets.merge(panel.targets,true)

func _popup(p:Vector2,text:String,a:float)->void:
	label(p,text,27,Color(GOLD,a),true,true,460)

func arrow(run:RefCounted,state:RefCounted)->void:
	var dest:Vector3=game.road.pos(game.start_d+run.goal(),run.storm_lane())-game.driver.position
	var local:=Vector2(dest.x,dest.z).rotated(state.heading)
	var dir:=Vector2(local.x,local.y)
	if dir.y<0 and absf(dir.x)<-dir.y*1.38:return
	if dir.length()<12:return
	var d:=dir.normalized()
	var c:=Vector2(W*.5,H*.5)
	var edge:=Vector2(W*.5-280,H*.5-202)
	var t:float=minf(edge.x/maxf(absf(d.x),.001),edge.y/maxf(absf(d.y),.001))
	var at:=c+d*t
	var side:=Vector2(-d.y,d.x)
	draw_colored_polygon([at+d*20,at-d*8+side*12,at-d*8-side*12],GOLD)
	draw_arc(at-d*4,24,0,TAU,24,Color(GOLD,.5),2,true)

func speedo(c:Vector2,state:RefCounted)->void:
	section(Rect2(c.x-129,c.y-41,258,76),Color("10181ff2"),8)
	headline(c+Vector2(-109,14),"%03d"%roundi(absf(state.speed)*3.6),55)
	label(c+Vector2(-27,11),"KM/H",15,MUTED,true)
	var gear:="R" if state.speed<-.5 else str(state.gear)
	label(c+Vector2(94,8),gear,29,ACTIVE,true,true)
	draw_line(c+Vector2(69,-30),c+Vector2(69,13),Color("ffffff40"),1)
	for i in 9:
		var at:=c+Vector2(-25.+9.3*i,-20.)
		draw_rect(Rect2(at,Vector2(7,5)),(RED if i>6 else WHITE) if state.engine_rpm*9.>i else Color("39454b"))
	draw_rect(Rect2(c.x-110,c.y+21,220,4),Color("364249"))
	draw_rect(Rect2(c.x-110,c.y+21,220*state.nitro,4),BLUE)

func controls(scale_pad:float)->void:
	if OS.has_feature("web") and game.mode=="drive" and not DisplayServer.is_touchscreen_available():return
	disc("left",Vector2(margin+62,pad-62),55*scale_pad)
	disc("right",Vector2(margin+62+127*scale_pad,pad-62),55*scale_pad)
	for pedal in ["gas","brake"]:
		var fill:=GOLD if held(pedal) else Color(.05,.1,.15,.58*game.profile.data.opacity)
		var w:=78*scale_pad if pedal=="gas" else 110*scale_pad
		var h:=157*scale_pad if pedal=="gas" else 90*scale_pad
		var x:float=W-margin-w-(0 if pedal=="gas" else 106*scale_pad)
		var r:=Rect2(x,pad-h,w,h)
		r.position=control_at(pedal,r.get_center())-r.size*.5
		section(r.grow(1.5),Color(.72,.83,.91,game.profile.data.opacity*.38),14)
		section(r,fill,13)
		for i in 3:
			var q:=r.position+Vector2(w*(i+1)/4,12)
			draw_line(q,q+Vector2(0,h-41),Color(.8,.87,.89,.71*game.profile.data.opacity) if not held(pedal) else Color("2c3943"),3,true)
		label(Vector2(r.get_center().x,r.end.y-9.),"GAS" if pedal=="gas" else "BRAKE",14,Color("253342") if held(pedal) else WHITE,true,true,w-4.)
		targets[pedal]=r.grow(9)
	disc("drift",Vector2(W-margin-167*scale_pad,pad-162*scale_pad),47*scale_pad)
	disc("nitro",Vector2(W-margin-45*scale_pad,pad-226*scale_pad),46*scale_pad)

func stats()->void:
	if game.debug or game.benchmark:
		section(Rect2(margin,326,300,92))
		label(Vector2(margin+14,362),"%d FPS   %d MB"%[Engine.get_frames_per_second(),OS.get_static_memory_usage()/1048576],22)
		label(Vector2(margin+14,396),"%d calls   %d k tris"%[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000.0)],18)

func draw_map(center:Vector2,r:float,full:bool)->void:
	var route:Node3D=game.road
	var state:RefCounted=game.motor
	var path:=PackedVector2Array()
	draw_circle(center,r,Color("071d2ad8"))
	draw_arc(center,r,0,TAU,80,Color("ebf6f788"),2,true)
	if not full:
		var ticks:=PackedVector2Array()
		for i in 24:
			var v:=Vector2.RIGHT.rotated(TAU*i/24)
			ticks.append(center+v*(r-(9 if i%6==0 else 4)))
			ticks.append(center+v*(r-1))
		draw_multiline(ticks,Color("bcefff85"),2)
		for i in game.fleet.cars.size():
			var car:Node3D=game.fleet.cars[i]
			if not car.visible:continue
			var diff:Vector3=car.position-game.driver.position
			if diff.length()<142:draw_circle(center+Vector2(diff.x,diff.z).rotated(state.heading)*r/154,5,Color("ff8962"))
	for i in (181 if full else 45):
		var d:float=i*route.length/180 if full else state.along+(i-22)*6
		var pt:Vector3=route.at(d)
		var local:Vector2=Vector2(pt.x-380,pt.z+160)*r/680 if full else Vector2(pt.x-game.driver.position.x,pt.z-game.driver.position.z).rotated(state.heading)*r/154
		path.append(center+local)
	draw_polyline(path,Color("577f8e99"),20,true)
	draw_polyline(path,WHITE,4,true)
	if not full and absf(state.along-route.EXIT_D)<140.:
		var fork:Vector3=route.pos(route.EXIT_D,0.)-game.driver.position
		var end:Vector3=route.pos(route.EXIT_D,90.)-game.driver.position
		var tip:=Vector2(end.x,end.z).rotated(state.heading)*r/154
		street_segment(center,Vector2(fork.x,fork.z).rotated(state.heading)*r/154,tip,4.,GOLD)
		if tip.length()<r-6.:draw_circle(center+tip,5.,GOLD)
	for route_path in route.settings.bypasses:
		var pts:=PackedVector2Array()
		for i in 17:
			var dist:float=lerpf(route_path[0],route_path[1],i/16.0)*route.length
			var q:Vector3=route.pos(dist,route.bypass(dist))
			var point:Vector2=Vector2(q.x-380,q.z+160)*r/680 if full else Vector2(q.x-game.driver.position.x,q.z-game.driver.position.z).rotated(state.heading)*r/154
			if point.length()<r:pts.append(center+point)
		if pts.size()>1:draw_polyline(pts,BLUE,3,true)
	var pos:=center
	if full:
		pos+=Vector2(game.driver.position.x-380,game.driver.position.z+160)*r/680
		for i in 4:
			var pt:Vector3=route.at(game.run.jobs[i].start*route.length)
			var at:=center+Vector2(pt.x-380,pt.z+160)*r/680
			targets["pin"+str(i)]=Rect2(at-Vector2.ONE*23,Vector2.ONE*46)
			draw_circle(at,16,GOLD)
			label(at+Vector2(0,7),str(i+1),19,INK,true,true)
	if not full and game.run.index>=0:
		var dest:Vector3=route.pos(game.start_d+game.run.goal(),game.run.storm_lane())-game.driver.position
		var target:=center+(Vector2(dest.x,dest.z).rotated(state.heading)*r/154).limit_length(r-9)
		draw_circle(target,8,GOLD)
	if game.road.flooding or game.warning!="":
		label(center+Vector2(0,r-13),"!",22,GOLD,true,true)
	draw_colored_polygon([pos+Vector2(0,-15),pos+Vector2(11,12),pos+Vector2(0,7),pos+Vector2(-11,12)],BLUE)

const Region=preload("res://world/atlas.gd")
const Park=preload("res://world/stunts.gd")
const LAND:=Rect2(-Region.EDGE,-Region.EDGE-2400.,Region.EDGE*2.,Region.EDGE*2.+2400.)
const SEA:=Color("183842")

var coast_chart:=Region.Routes.new()
func atlas_chart(origin:Vector2,a:Region,pos:Vector2,id:int)->void:
	var land:=Rect2(origin+Vector2(43,21),Vector2(454,378))
	var scale_map:=land.size/LAND.size
	var zero:=land.position-LAND.position*scale_map
	section(Rect2(origin,Vector2(540,420)),SEA,15)
	for i in [15.,8.]:
		draw_rect(land.grow(i),Color("5fd5d530"),false,1.)
	draw_rect(land.grow(3.),Color("7fc6bc"))
	draw_rect(land,Color("24453e"))
	# Elevation bands on the northern escarpment.
	for z in range(-6600,-3600,120):
		var rise:=Region.height(z)/130.
		draw_rect(Rect2(Vector2(land.position.x,zero.y+z*scale_map.y),Vector2(land.size.x,120.*scale_map.y+.5)),Color("24453e").lerp(Color("485660"),rise))
	for z in [-6000,-5640,-5400,-5100,-4440,-4080,-3840]:
		draw_line(zero+Vector2(-4200,z)*scale_map,zero+Vector2(4200,z)*scale_map,Color("bad8d52e"),1.)
	label(zero+Vector2(-2000.,-6050.)*scale_map,"N O R T H E R N   R I D G E",11,Color("c6d7d4"),true,true)
	var north:=origin+Vector2(21,42)
	label(north,"N",15,WHITE,true,true)
	draw_colored_polygon([north+Vector2(0,6),north+Vector2(6,23),north+Vector2(0,20),north+Vector2(-6,23)],WHITE)
	# The road grid, city footprints, driver and goals share one projection.
	for i in 12:
		var extent:=scale_map*Region.radius(i)
		var box:=Rect2(zero+Region.centre(i)*scale_map-extent,extent*2.)
		draw_rect(box,Color("425960"))
		draw_rect(box,Color("94b4b8"),false,1.)
		for street in range(-3,4):
			var axis:=float(street)*.25
			draw_line(box.get_center()+extent*Vector2(axis,-1.),box.get_center()+extent*Vector2(axis,1.),Color("b5d7db41"),1.)
			draw_line(box.get_center()+extent*Vector2(-1.,axis),box.get_center()+extent*Vector2(1.,axis),Color("b5d7db41"),1.)
	var network:=a.roads if a else coast_chart
	if network.paths.is_empty():network.build(Region)
	for mid:Vector2 in network.basins.values():
		var water:=zero+mid*scale_map
		draw_line(water-Vector2(0,7),water+Vector2(0,7),Color("4387bf"),7.,true)
	for k in network.paths.size():
		var points:=PackedVector2Array()
		if k<network.LINKS.size():points.append(zero+Region.Routes.hub(network.LINKS[k][0])*scale_map)
		for pos2:Vector2 in network.paths[k]:points.append(zero+pos2*scale_map)
		if k<network.LINKS.size():points.append(zero+Region.Routes.hub(network.LINKS[k][1])*scale_map)
		draw_polyline(points,Color("13282f"),4.5,true)
		draw_polyline(points,Color("c3ded7"),2.2,true)
	for mid:Vector2 in network.basins.values():
		var water:=zero+mid*scale_map
		draw_line(water-Vector2(4,0),water+Vector2(4,0),GOLD,3.,true)
	var bridge:=zero+Vector2(2580.,-4800.)*scale_map
	draw_line(bridge-Vector2(0,17),bridge+Vector2(0,17),Color("3194cd"),9.)
	draw_line(bridge-Vector2(8,0),bridge+Vector2(8,0),WHITE,3.)
	if a:
		var path:=a.roads.directions(a,pos,Region.Routes.hub(id))
		for j in path.size():path[j]=zero+path[j]*scale_map
		if path.size()>1:draw_polyline(path,GOLD,3.,true)
	for pair in [["bridge_route","Bridge",bridge+Vector2(19,18)],["coast_route","Coast",zero+Region.COAST_EXIT*scale_map+Vector2(14,18)]]:
		var spot:Vector2=pair[2]
		targets[pair[0]]=Rect2(spot-Vector2(32,12),Vector2(64,24))
		section(targets[pair[0]],INK,5)
		label(spot+Vector2(0,5),pair[1],14,GOLD,true,true)
	for i in 12:
		var at:=zero+Region.centre(i)*scale_map
		var tab:=Rect2(at-Vector2(54,38),Vector2(108,27))
		targets["city_"+str(i)]=tab.grow_individual(3.,4.,3.,17.)
		section(tab,GOLD if i==id else Color("0a202cf0"),7)
		label(at+Vector2(0,-19),Region.NAMES[i],17,INK if i==id else WHITE,true,true,111.)
		draw_circle(at,7.,INK)
		draw_circle(at,4.,GOLD if i==id else WHITE)
	for j in 60:
		draw_line(zero+Region.Trips.route(-3000.-j*20.)*scale_map,zero+Region.Trips.route(-3020.-j*20.)*scale_map,GOLD,1.6,true)
	draw_line(zero+Vector2(-3300.,-520.)*scale_map,zero+Vector2(-3300.,520.)*scale_map,GOLD,4.)
	label(zero+Vector2(-3300.,940.)*scale_map,"Airfield",13,GOLD,true,true)
	label(zero+Vector2(3290.,-3420.)*scale_map,"Pass",13,GOLD,true,true)
	var park:=zero+Park.CENTER*scale_map
	targets["park_symbol"]=Rect2(park-Vector2(14,17),Vector2(80,25))
	section(Rect2(park-Vector2(12,11),Vector2(75,22)),Color("12212e"),6)
	draw_arc(park,6.,0.,TAU,20,GOLD,2.,true)
	label(park+Vector2(11,5),"Stunts",14,GOLD,true)
	if a and a.marker.visible:
		var goal:=zero+a.goal*scale_map
		draw_arc(goal,10.,0.,TAU,24,GOLD,3.,true)
	var you:=zero+pos*scale_map
	draw_circle(you,8.,INK)
	draw_circle(you,5.,BLUE)
	var facing:=Vector2.UP.rotated(-game.motor.heading)
	draw_colored_polygon([you+facing*16.,you+facing*7.+facing.orthogonal()*4.,you+facing*7.-facing.orthogonal()*4.],BLUE)

func atlas_menu(x:float,y:float)->void:
	var a:Region=game.atlas
	var left:=x-526.
	var pos:=Region.flat(game.driver.position) if a else Region.COAST_EXIT
	var id:int=game.city
	section(Rect2(left-24,y+28,1100,658),Color("0d151bf9"),24)
	headline(Vector2(left,y+98),"OPEN WORLD",50)
	action("back","RESUME",x+332,y+54,192,55)
	action("ridge_run","CLOUD PASS",x-222,y+54,167,55)
	action("airstrip","AIRFIELD",x-45,y+54,142,55)
	action("stunt_park","STUNT PARK",x+107,y+54,203,55,true)
	atlas_chart(Vector2(left,y+125),a,pos,id)
	draw_circle(Vector2(left+8,y+570),5.,BLUE)
	label(Vector2(left+21,y+577),"You  /  "+("Coastal Highway" if not a else ("Stunt Park" if a.stunts.contains(pos) else Region.NAMES[Region.nearest(pos)])),17,BLUE,true,false,193.)
	if a and a.marker.visible:
		draw_arc(Vector2(left+234,y+570),6.,0.,TAU,16,GOLD,2.,true)
		label(Vector2(left+246,y+577),"Goal",17,GOLD,true)
	label(Vector2(left+440,y+577),"%d / 12 visited"%game.profile.data.visited.size(),17,MUTED,false,true,194.)
	action("coastal_jobs","COASTAL JOBS",left,y+598,257,55)
	action("coast","RETURN TO COAST",left+268,y+598,270,55)
	var r:=x+57.
	label(Vector2(r,y+180),Region.PLACES[id],32,GOLD,true)
	label(Vector2(r,y+220),"%.1f km away     /     %s Fuel"%[pos.distance_to(Region.Routes.hub(id))*.001,Region.FUELS[id]],20,WHITE)
	action("route","SET WAYPOINT",r,y+247,229,58,true)
	action("travel","FAST TRAVEL",r+241,y+247,228,58)
	label(Vector2(r,y+352),"Jobs in "+Region.NAMES[id],23,BLUE,true)
	for j in 10:
		var text:String=["Parking","Drift yard","Time trial","Delivery","Reverse ramp","Drag race","Street circuit","VIP ride","Shuttle","Speed traps"][j]
		action("contract_"+str(j),text+"  +"+str(Region.PAY[j])+" HM",r+(j%2)*239,y+367+(j/2)*57,231,50)
	action("garage","Garage • %d HM"%game.profile.data.coins,r+285,y+309,182,48,true)

func street_segment(center:Vector2,start:Vector2,end:Vector2,width:float,tint:=Color("859da0"))->void:
	var delta:=end-start
	var dir:=delta.normalized()
	var foot:=start-dir*start.dot(dir)
	if foot.length_squared()>=6724.:return
	var span:=sqrt(6724.-foot.length_squared())
	var lo:=maxf(-span,start.dot(dir))
	var hi:=minf(span,end.dot(dir))
	if hi>lo:draw_line(center+foot+dir*lo,center+foot+dir*hi,tint,width,true)

func coast_mask(center:Vector2,p:Vector2,zoom:float)->void:
	# Mask the road grid with a circular segment at each visible coast.
	for axis:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge:=LAND.end if axis.x+axis.y>0. else LAND.position
		var distance:float=(edge-p).dot(axis)*zoom
		if distance>84.9:continue
		var angle:float=axis.angle()+game.motor.heading
		var span:=acos(clampf(distance/85.,-1.,1.))
		var arc:=PackedVector2Array()
		for j in 25:arc.append(center+Vector2.from_angle(angle+span*(j/12.-1.))*85.)
		draw_colored_polygon(arc,SEA)
		draw_line(arc[0],arc[-1],Color("75bebe"),1.4,true)

func atlas_hud(center:Vector2)->void:
	var a:Region=game.atlas
	var p:=Region.flat(game.driver.position)
	draw_circle(center,89,Color("081116ec"))
	draw_circle(center,85,Color("203739f5"))
	draw_arc(center,86,0.,TAU,72,Color("a2c4cb"),1.6,true)
	var district:=Region.centre(Region.nearest(p))
	var local:=(p-district).abs()
	var step:=120. if maxf(local.x,local.y)<Region.radius(Region.nearest(p)) else 600.
	var zoom:=lerpf(.50,.35,smoothstep(9.,39.,absf(game.motor.speed))) if step<200. else .165
	if a.stunts.contains(p):zoom=.46
	var town:=Region.nearest(p)
	var market:=Region.Lanes.origin(a,town)-p
	var in_view:=step<200. and absf(market.x)<200. and market.y> -190. and market.y<430.
	var orientation:=Transform2D(game.motor.heading,Vector2.ZERO).scaled(Vector2.ONE*zoom)
	# Project nearby building footprints from streamed collision data.
	if step<200.:
		var corners:=PackedVector2Array()
		var triangles:=PackedInt32Array()
		var cell:=Region.tile(p)
		for dx in range(-2,3):
			for dz in range(-2,3):
				for box:Rect2 in a.obstacles.get(cell+Vector2i(dx,dz),[]):
					if box.get_area()<38.:continue
					var at:=orientation*(box.get_center()-p)
					if at.length()+box.size.length()*zoom*.5>83.:continue
					var u:=orientation.x*box.size.x*.5
					var v:=orientation.y*box.size.y*.5
					var first:=corners.size()
					corners.append_array(PackedVector2Array([center+at-u-v,center+at+u-v,center+at+u+v,center+at-u+v]))
					triangles.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
		if not corners.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,corners,PackedColorArray([Color("415557")]))
	var reserve:=Region.Trips.kind(p)
	if reserve>0:
		var base:=Region.Trips.RIDGE if reserve==1 else Region.Trips.FIELD
		var start:=maxf(-600.,p.y-base.y-544.)
		for j in 136:
			var z:=start+8.*j
			if z>=600.:break
			var site:=Region.Trips.route(z+base.y) if reserve==1 else base+Vector2(0,z)
			var end_site:=Region.Trips.route(minf(z+8.,600.)+base.y) if reserve==1 else base+Vector2(0,minf(z+8.,600.))
			street_segment(center,orientation*(site-p),orientation*(end_site-p),3.8)
		for side in [-1.,1.]:
			street_segment(center,orientation*(base-p+Vector2(side*300.,600.)),orientation*(base-p+Vector2(side*300.,-600.)),3.)
			street_segment(center,orientation*(base-p+Vector2(300.,side*600.)),orientation*(base-p+Vector2(-300.,side*600.)),3.)
		if reserve==2:street_segment(center,orientation*(base-p+Vector2(-300,0)),orientation*(base-p+Vector2(300,0)),3.)
	if step==600. and reserve==0:
		for i in range(-2,3):
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var key:=snappedf(p.dot(axis),240.)+i*240.
				var shift:float=(key-p.dot(axis))*zoom
				if absf(shift)>82. or is_equal_approx(key,snappedf(key,600.)):continue
				var normal:Vector2=axis.rotated(game.motor.heading)
				var across:=normal.orthogonal()*sqrt(82.*82.-shift*shift)
				draw_line(center+normal*shift-across,center+normal*shift+across,Color("425b65"),2.,true)
	for i in range(-2,3):
		if reserve>0:break
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var offset:float=(snappedf(p.dot(axis),step)+i*step-p.dot(axis))*zoom
			if absf(offset)>80.:continue
			var v:Vector2=axis.rotated(game.motor.heading)
			var h:=v.orthogonal()*sqrt(85.*85.-offset*offset)
			if in_view and axis==Vector2.RIGHT and absf(offset-market.x*zoom)<.01:
				var north:=orientation*(market-Vector2(0,240))
				var south:=orientation*market
				street_segment(center,north-Vector2.DOWN.rotated(game.motor.heading)*200.,north,6.)
				street_segment(center,south,south+Vector2.DOWN.rotated(game.motor.heading)*200.,6.)
			else:
				draw_line(center+offset*v-h,center+offset*v+h,Color("172427"),8,true)
				draw_line(center+offset*v-h,center+offset*v+h,Color("9babaa"),5.5,true)
	var extent:=ceili(85./(zoom*120.))+1
	var origin_cell:=Region.tile(p)
	for dx in range(-extent,extent+1):
		for dy in range(-extent,extent+1):
			var cell:=origin_cell+Vector2i(dx,dy)
			for seg:Vector2i in a.roads.cells.get(cell,[]):
				var highway:=a.roads.paths[seg.x]
				street_segment(center,orientation*(highway[seg.y]-p),orientation*(highway[seg.y+1]-p),4.5,Color("c5ddda"))
	if in_view:
		for side in [-66.,66.]:
			street_segment(center,orientation*(market+Vector2(side,0)),orientation*(market+Vector2(side,-240)),2.3)
		for d in [60.,180.]:
			street_segment(center,orientation*(market+Vector2(Region.Lanes.bend(town,d),-d)),orientation*(market+Vector2(Region.Lanes.branch(town,d)*120.,-d)),2.6)
		var prev:=orientation*market
		for k in 24:
			var depth:float=(k+1)*10.
			var end:=orientation*(market+Vector2(Region.Lanes.bend(town,depth),-depth))
			street_segment(center,prev,end,4.)
			prev=end
	var hub:Vector2=(Region.CLOCK-p).rotated(game.motor.heading)*zoom
	if hub.length()<260. and step<200.:
		var dir:=Vector2(1.,-1.).normalized().rotated(game.motor.heading)
		var foot:=hub-dir*hub.dot(dir)
		if foot.length()<82.:
			var span:=sqrt(85.*85.-foot.length_squared())
			var reach:=339.4*zoom
			var lo:=maxf(-span,hub.dot(dir)-reach)
			var hi:=minf(span,hub.dot(dir)+reach)
			if hi>lo:draw_line(center+foot+dir*lo,center+foot+dir*hi,Color("799297"),5,true)
		if hub.length()<78.:draw_arc(center+hub,5,0.,TAU,16,GOLD,2.,true)
	coast_mask(center,p,zoom)
	var yard:=orientation*(Park.CENTER-p)
	if yard.length()<82.+110.*zoom:
		var half_size:=Vector2(90.,62.)
		var last:=yard+orientation*half_size
		for turn:Vector2 in [Vector2(-90,62),-half_size,Vector2(90,-62),half_size]:
			var corner:=yard+orientation*turn
			street_segment(center,last,corner,2.6)
			last=corner
		var loop:=yard+orientation*Region.flat(Park.Data.LOOP)
		if loop.length()<77.:draw_arc(center+loop,4.,0.,TAU,16,GOLD,2.,true)
	for vehicle:Node3D in game.fleet.street_pool:
		if not vehicle.visible:continue
		var delta:=orientation*(Region.flat(vehicle.position)-p)
		if delta.length()<79.:
			draw_circle(center+delta,3.4,Color("142026"))
			draw_circle(center+delta,2.25,Color("ff9868"))
	var north_pin:=center+orientation.y.normalized()*-75.
	draw_circle(north_pin,9.,Color("10191e"))
	label(north_pin+Vector2(0,5),"N",13,WHITE,true,true,18.)
	draw_circle(center,12.,Color("163c50"))
	draw_colored_polygon([center+Vector2(0,-11),center+Vector2(-8,8),center+Vector2(0,5),center+Vector2(8,8)],BLUE)
	if a.marker.visible:
		var target:Vector2=(a.goal-p).rotated(game.motor.heading)*zoom
		var pin:=target.limit_length(78.)
		var path:=a.navigation(p)
		for j in range(1,mini(56,path.size())):
			street_segment(center,orientation*(path[j-1]-p),orientation*(path[j]-p),3.2,GOLD)
		draw_circle(center+pin,6,GOLD)
	if a.task<0:
		if reserve==0 and not a.marker.visible and not a.stunts.contains(p):
			section(Rect2(W*.5-124,24,248,44),Color("10171ded"),14)
			label(Vector2(W*.5,53),Region.NAMES[town]+"   /   M",19,WHITE,true,true,226)
		if reserve>0 and not a.marker.visible:
			section(Rect2(W*.5-194,24,388,51),Color("10171ded"),14)
			var caption:String="Cloud Pass" if reserve==1 else "Raven Field"
			if a.sprint.active:caption=a.sprint.status()
			label(Vector2(W*.5,57),caption,21,WHITE,true,true,368)
		if a.marker.visible:
			section(Rect2(W*.5-160,24,320,51),Color("10171ded"),14)
			label(Vector2(W*.5,57),a.summary(p),21,WHITE,true,true,294)
		return
	var origin:=Vector2(W*.5-232,24)
	section(Rect2(origin,Vector2(464,86)),Color("11191fc2"))
	var title:String=Region.TASKS[a.task] if a.task>=0 else Region.NAMES[Region.nearest(p)]
	if a.task==3 and a.stage>0:title+="   %ds   %d hits left"%[ceili(a.clock),3-game.motor.hits+a.damage]
	label(origin+Vector2(232,35),title,24,GOLD,true,true,434)
	label(origin+Vector2(232,66),a.summary(p),19,WHITE,false,true,438)

func menu()->void:
	var x:=W*.5
	var y:float=(H-720)*.5
	var l:=x-492
	var data:Dictionary=game.profile.data
	var run:RefCounted=game.run
	var mode:String=game.mode
	draw_rect(Rect2(0,0,W,H),Color("0d121919") if mode in ["garage","home"] else Color("080d13d7"))
	if mode=="atlas":
		atlas_menu(x,y)
		return
	if mode=="garage":
		var c:=StyleBoxFlat.new()
		c.bg_color=PANEL
		c.set_corner_radius_all(8)
		c.border_color=Color("ffffff24")
		c.set_border_width_all(1)
		draw_style_box(c,Rect2(l-26,y+128,330,300))
		var spec:Dictionary=game.profile.tuned(game.specs[data.car])
		label(Vector2(l,y+178),str(spec.name),31,GOLD,true,false,287)
		label(Vector2(l,y+222),str(int(spec.top))+" KM/H",24,BLUE,true)
		label(Vector2(l,y+260),str(spec.drive_type)+"  /  6 SPEED",19,WHITE)
		label(Vector2(l,y+296),"GRIP  /  %d%%"%int(float(spec.grip)*100),19,WHITE)
		label(Vector2(l,y+332),"MASS  /  %d kg"%int(spec.mass),19,WHITE)
		label(Vector2(l,y+376),str(int(data.coins))+"  "+tr("COINS"),20,GOLD,true)
		label(Vector2(l,y+406),"BOOST  /  %.1f s"%(float(spec.tank)/.3),18,BLUE)
		var start:=x+202.
		section(Rect2(start-14,y+136,314,330),PANEL)
		for part in 3:
			var n:int=game.profile.level(part)
			var cost:String="MAX" if n==3 else str(game.profile.PRICES[n])+" HM"
			var txt:String=game.profile.PARTS[part]+" "+str(n)+"/3   •   "+cost
			action("fit_"+str(part),txt,start,y+150+part*98,286,52,n<3 and data.coins>=game.profile.PRICES[n])
			label(Vector2(start+6,y+227+part*98),game.profile.GAINS[part],17,WHITE,false,false,273)
		label(Vector2(start+5,y+452),game.garage_note if game.garage_note!="" else "Tap a car twice to buy",17,GOLD,true,false,277)
	if mode=="home":
		draw_rect(Rect2(0,0,l+425,H),Color("091118f0"))
		stripe_mark(Vector2(l,y+91),ACTIVE)
		label(Vector2(l+57,y+90),"DRIVER  /  %s"%str(game.specs[data.car].name),19,WHITE,true,false,312)
		headline(Vector2(l-3,y+203),"ECHO",118)
		headline(Vector2(l-3,y+298),"ROADS",118,ACTIVE)
		action("resume","Continue drive",l,y+337,370,72,true)
		action("map","Missions",l,y+423,178)
		action("explore","World map",l+192,y+423,178)
		action("garage","Garage",l,y+495,178)
		action("stunt_park","Stunt park",l+192,y+495,178)
		action("settings",tr("SETTINGS"),l,y+588,178,48)
		action("credits",tr("CREDITS"),l+192,y+588,178,48)
		return
	if mode=="garage":draw_rect(Rect2(0,y+20,W,103),Color("0d131bf2"))
	stripe_mark(Vector2(l,y+90),GOLD)
	headline(Vector2(l+55,96+y),tr(mode.to_upper()).to_upper(),50)
	if mode!="garage":draw_line(Vector2(l,y+120),Vector2(x+490,y+120),Color("ffffff32"),1.)
	var back:="resume" if mode=="pause" else "back"
	action(back,tr("RESUME" if mode=="pause" else "BACK"),x+301,48+y,190)
	match mode:
		"pause":
			var items:=[["map",tr("JOBS")],["garage",tr("GARAGE")],["restart",tr("RESTART")],["rewind",tr("REWIND")],["checkpoint",tr("CHECKPOINT")],["settings",tr("SETTINGS")],["benchmark",tr("BENCHMARK")],["home",tr("HOME")]]
			if game.atlas:
				items[0]=["map","WORLD MAP"]
				items[2]=["restart","RETRY JOB"]
				items[3]=["coast","RETURN TO COAST"]
				items[6]=["benchmark",tr("CITY_BENCH")]
			for i in items.size():
				action(items[i][0],items[i][1],l+(i%2)*501,158+y+105*(i/2),484,83,i==0)
			label(Vector2(l,616+y),game.help_text(),20,MUTED,false,false,975)
		"map":
			draw_map(Vector2(l+235,y+377),237,true)
			action("explore","OPEN WORLD",l+72,y+623,319,54,true)
			for i in 5:
				var job:Dictionary=run.jobs[i]
				var rating:int=data.stars.get(job.id,0)
				action("job"+str(i),str(i+1)+"    "+tr(job.id.to_upper())+"    "+_stars(rating),x+12,145+y+i*73,480,60,i==0)
			action("coast",tr("COAST"),x+12,y+544,232)
			action("bazaar",tr("BAZAAR"),x+256,y+544,236)
		"brief":
			var key:String=run.jobs[game.selected].id.to_upper()
			label(Vector2(l,y+220),tr(key),58,WHITE,true)
			label(Vector2(l,y+311),tr(key+"_INFO"),28,WHITE,false,false,976)
			label(Vector2(l,y+403),game.goal_copy(key),26,BLUE,true,false,976)
			action("launch",tr("LAUNCH"),l,y+521,390,81,true)
		"garage":
			for i in 4:
				var id:String=game.CATALOG[game.garage_page*4+i]
				var at_card:=Vector2(l+i*248,y+567)
				var selected:bool=data.car==id
				var owned:bool=data.owned.has(id)
				var box:=Rect2(at_card,Vector2(236,92))
				targets[id]=box
				section(box,PANEL,6)
				if selected:draw_rect(Rect2(at_card,Vector2(236,4)),ACTIVE)
				label(at_card+Vector2(17,37),game.specs[id].name,23,WHITE,true,false,206)
				var cost:String="Equipped" if selected else ("Owned" if owned else "%d HM"%game.profile.COST[id])
				if game.confirm_car==id:cost="Buy  •  "+cost
				label(at_card+Vector2(17,69),cost,19,ACTIVE if selected or not owned else MUTED,true)
			if game.profile.condition_loss()>0:
				action("repair","Repair  •  %d HM"%(game.profile.condition_loss()*2),l+310,y+420,214,49)
			action("prev_class","‹",l+540,y+482,79,54)
			label(Vector2(l+750,y+518),"CARS  %02d–%02d  /  12"%[game.garage_page*4+1,game.garage_page*4+4],20,WHITE,true,true)
			action("next_class","›",l+887,y+482,79,54)
			for i in 6:
				var at:=Vector2(l+26+i*70,y+510)
				draw_circle(at,26,WHITE if data.paint==game.colors[i] else INK)
				draw_circle(at,21,Color(game.colors[i]))
				targets["color"+str(i)]=Rect2(at-Vector2.ONE*27,Vector2.ONE*54)
		"settings":
			for j in 5:
				var key:String=["layout","opacity","frame_cap","steering","fov_gain"][j]
				var title:String=[tr("LAYOUT"),"Opacity","FPS","Steer","FOV"][j]
				action(key,title+("  "+game.preference(key) if j>0 else ""),l+j*198,623+y,188,58)
			var keys:=[["quality",tr("QUALITY")],["camera",tr("CAMERA")],["assist",tr("ASSIST")],["tilt",tr("TILT")],["auto",tr("AUTO")],["size",tr("SIZE")],["audio",tr("AUDIO")],["vibrate",tr("VIBRATE")],["shake",tr("SHAKE")],["large",tr("LARGE")],["difficulty",tr("DIFFICULTY")],["debug",tr("DEBUG")]]
			for i in keys.size():
				var k:String=keys[i][0]
				preference_row(k,keys[i][1],Vector2(l+(i%2)*510,y+158+(i/2)*73))
		"result":
			headline(Vector2(l,218+y),tr(("STORM_WIN" if run.storm else "WIN") if run.solved else run.reason).to_upper(),62)
			label(Vector2(l,277+y),"%.2f s    ·    +%d "%[run.elapsed,run.cash]+tr("COINS"),33,BLUE,true)
			var st:String=""
			for i in 3:st+="★" if i<run.stars else "☆"
			for i in 3:
				var base:=Vector2(l+i*59,368+y)
				draw_colored_polygon([base,base+Vector2(42,0),base+Vector2(54,-29),base+Vector2(12,-29)],GOLD if i<run.stars else Color("ffffff33"))
			label(Vector2(l+210,372+y),str(run.stars)+"/3",30,GOLD,true)
			label(Vector2(l,420+y),game.result_note,22,WHITE,false,false,975)
			if run.can_rematch():
				action("storm",tr("STORM_RACE"),l,462+y,422,77,true)
				action("restart",tr("RESTART"),l+457,562+y,426)
			else:action("restart",tr("RESTART"),l,462+y,422,77,true)
			action("map",tr("JOBS"),l+457,462+y,426,77)
			action("coast",tr("CRUISE"),l,562+y,422)
		"credits":
			for i in 7:label(Vector2(l,y+170+i*61),tr("CREDIT"+str(i)),25,WHITE,false,false,985)
			label(Vector2(l,y+596),"German Shepherd & Casual People • vinish.dev • CC BY 4.0 • simplified",20,WHITE)
			label(Vector2(l,y+635),"creativecommons.org/licenses/by/4.0/ • Houses by Mint • Trees by Poly Haven",18,WHITE)
		"report":
			for i in game.report.size():label(Vector2(l,y+182+i*54),game.report[i],26,WHITE)
			action("copy",tr("COPY"),l,561+y,370,72,true)

func _stars(n:int)->String:
	return str(n)+"/3"
