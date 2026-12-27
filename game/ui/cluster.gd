extends Control
# HUD and menu screens drawn immediately: arc speedometer with needle and
# gear, NOS arc, minimap, objective banner, radio subtitles, drift combo,
# countdown/delta, touch controls, garage, mission map, settings and results.
const WHITE:=Color("fff9ed")
const INK:=Color("081520dc")
const GOLD:=Color("ffbf39")
const BLUE:=Color("54e8f4")
const RED:=Color("ff5a3c")
const MUTED:=Color("abbed1")
var game:Node
var font:Font
var bold:FontVariation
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
var speed_shown:float=0.0
var dial_angle:float=0.0

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font
	bold=FontVariation.new()
	bold.base_font=font
	bold.variation_embolden=1.08
	bold.variation_transform=Transform2D(Vector2(1,.09),Vector2.UP*-1,Vector2.ZERO)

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
	draw_string(f,pos+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("03111c99"))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func width(s:String,px:int,heavy:bool=false)->float:
	return (bold if heavy else font).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func section(r:Rect2,c:Color=INK,rad:int=14)->void:
	var box:=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(rad)
	box.border_color=Color("ffffff1f")
	box.set_border_width_all(1)
	draw_style_box(box,r)

func action(id:String,txt:String,x:float,y:float,w:float,h:float=59,hot:bool=false)->void:
	var r:=Rect2(x,y,w,h)
	targets[id]=r
	section(r,GOLD if hot else Color("17303fe8"),18)
	if not hot:draw_rect(Rect2(x+18,y+h-3,w-36,3),Color(GOLD,.75))
	label(r.get_center()+Vector2(0,h*.3),txt,23,Color("10222c") if hot else WHITE,true,true,w-24)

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
	draw_circle(p,r+3,Color("03132199"))
	draw_circle(p,r,Color(1,1,1,.09))
	draw_arc(p,r,0,TAU,48,Color(c,.8),2.4,true)
	if txt!="":label(p+Vector2(0,6),txt,19,c,true,true,r*1.62)
	match id:
		"left","right":
			var sign_x:=1 if id=="right" else -1
			for x in [-10,10]:
				draw_polyline(PackedVector2Array([p+Vector2(x-8*sign_x,-18),p+Vector2(x+8*sign_x,0),p+Vector2(x-8*sign_x,18)]),c,6,true)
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
				game.command("job"+key.right(1) if key.begins_with("pin") else key)
			return
	if moving and game.mode!="layout":pointers[id]=""

func _process(dt:float)->void:
	if subtitle_time>0:subtitle_time-=dt
	if popup_time>0:popup_time-=dt
	if game and game.hud_visible():
		queue_redraw()

func _draw()->void:
	if not game or size.x==0:return
	ratio=minf(size.y/720.0,size.x/1210.0)
	W=size.x/ratio;H=size.y/ratio
	margin=maxf(33,W*.044)
	pad=H-42
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*ratio)
	targets.clear()
	if game.mode=="layout":
		draw_rect(Rect2(0,0,W,H),INK)
		label(Vector2(W*.5,78),tr("DRAG"),25,WHITE,true,true,W-570)
		action("defaults",tr("DEFAULTS"),margin,38,216)
		action("back",tr("BACK"),W-margin-200,38,193,59,true)
		controls(game.profile.data.size)
	elif game.mode=="drive":hud()
	elif game.mode=="photo":pass
	else:menu()

func hud()->void:
	var state:RefCounted=game.motor
	var run:RefCounted=game.run
	var kmh:=roundi(absf(state.speed)*3.6)
	speed_shown=lerpf(speed_shown,float(kmh),.25)
	var scale_pad:float=game.profile.data.size
	if game.rain>.35:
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
	draw_map(map_p,87,false)
	targets["map"]=Rect2(map_p-Vector2.ONE*89,Vector2.ONE*178)
	# Clock / district chip under the minimap.
	var phase:=fposmod(game.world_time,720.0)
	var weather_name:="CLEAR"
	if game.rain>.35:weather_name="RAIN"
	elif phase>=190 and phase<330:weather_name="GOLDEN"
	elif phase>=540 and phase<680:weather_name="NIGHT"
	section(Rect2(map_p.x-86,214,172,42),Color("071d2ad0"),21)
	label(Vector2(map_p.x,243),weather_name,17,GOLD if weather_name!="CLEAR" else WHITE,true,true,160)
	if run.index<0 and not game.debug and not game.benchmark:
		action("jobs",tr("JOBS"),map_p.x-86,266,172,48,true)
	# Top right buttons.
	disc("pause",Vector2(W-margin-31,62),30)
	disc("camera",Vector2(W-margin-106,62),30)
	disc("reset",Vector2(W-margin-181,62),30)
	# Top centre banner.
	if game.benchmark:
		section(Rect2(W*.5-230,28,460,60))
		label(Vector2(W*.5,68),tr("BENCH")+"    "+str(ceili(60-run.elapsed))+" s",26,WHITE,true,true)
	elif run.index>=0:
		var p:=Vector2(W*.5,24)
		section(Rect2(p.x-237,p.y,474,86),Color("071826e6"),16)
		label(p+Vector2(-212,34),game.objective(),26,WHITE,true,false,300)
		draw_string(bold,p+Vector2(227-width(str(roundi(maxf(0,run.goal()-run.distance)))+" m",25,true)+2,34),str(roundi(maxf(0,run.goal()-run.distance)))+" m",HORIZONTAL_ALIGNMENT_LEFT,-1,25,GOLD)
		label(p+Vector2(-211,66),game.status_text(),18,BLUE,false,false,444)
		draw_rect(Rect2(p.x-214,p.y+75,428,5),Color("ffffff22"))
		draw_rect(Rect2(p.x-214,p.y+75,428*clampf(run.distance/maxf(1.0,float(run.job.gates.back())),0,1),5),GOLD)
	else:
		section(Rect2(W*.5-150,28,300,46),Color("071826d8"),23)
		label(Vector2(W*.5,59),tr("BAZAAR" if state.along/game.road.length>.32 and state.along/game.road.length<.71 else "COAST"),19,WHITE,true,true)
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
	speedo(Vector2(W*.5,H-100),74,state)
	# Drift combo popup, beside the car so it never covers it.
	if popup_time>0:
		var a:=clampf(popup_time/.4,0,1)
		_popup(Vector2(W*.5+250,H-250-(1.9-popup_time)*14),popup_text,a)
	# Radio subtitle above the steering pad, in two lines.
	if subtitle_time>0 and subtitle!="":
		var a2:=clampf(subtitle_time/.5,0,1)
		var bx:float=margin
		var bw:float=minf(548.0,W-620)
		var by:float=H-238
		section(Rect2(bx,by,bw,92),Color("04121ee6"),14)
		draw_rect(Rect2(bx+14,by+14,4,64),Color(GOLD))
		label(Vector2(bx+28,by+27),subtitle_who+"   /   RADIO",13,GOLD,true,false,bw-44)
		var cut:=subtitle.length()
		if cut>60:
			cut=subtitle.find(" ",58)
			if cut<0:cut=subtitle.length()
		label(Vector2(bx+28,by+54),subtitle.substr(0,cut),16,Color(WHITE,a2),false,false,bw-44)
		if cut<subtitle.length():label(Vector2(bx+28,by+78),subtitle.substr(cut+1),16,Color(WHITE,a2),false,false,bw-44)
	controls(scale_pad)
	if game.debug or game.benchmark:stats()

func _popup(p:Vector2,text:String,a:float)->void:
	label(p,text,27,Color(GOLD,a),true,true,460)

func arrow(run:RefCounted,state:RefCounted)->void:
	var dest:Vector3=game.road.at(game.start_d+run.goal())-game.driver.position
	var local:=Vector2(dest.x,dest.z).rotated(state.heading)
	var dir:=Vector2(-local.x,local.y)
	if dir.length()<12:return
	var d:=dir.normalized()
	var c:=Vector2(W*.5,H*.5)
	var edge:=Vector2(W*.5-140,H*.5-90)
	var t:float=minf(edge.x/maxf(absf(d.x),.001),edge.y/maxf(absf(d.y),.001))
	var at:=c+d*t
	var side:=Vector2(-d.y,d.x)
	draw_colored_polygon([at+d*20,at-d*8+side*12,at-d*8-side*12],GOLD)
	draw_arc(at-d*4,24,0,TAU,24,Color(GOLD,.5),2,true)

func speedo(c:Vector2,r:float,state:RefCounted)->void:
	var a0:=PI*.72
	var a1:=PI*2.28
	var maxv:=280.0
	draw_circle(c,r+9,Color("041220dd"))
	draw_arc(c,r+9,0,TAU,64,Color("ffffff26"),2,true)
	draw_arc(c,r-22,a0,a1,48,Color("ffffff1c"),7,true)
	var kmh:=speed_shown
	var frac:=clampf(kmh/maxv,0,1)
	for i in 29:
		var t:=float(i)/28.0
		var a:=lerpf(a0,a1,t)
		var dir:=Vector2(cos(a),sin(a))
		var major:=i%4==0
		var col:=RED if t>.82 else Color("d6dfea")
		draw_line(c+dir*(r-2),c+dir*(r-(13 if major else 7)),Color(col,.9),3.2 if major else 2,true)
		if major:_tick_label(c+dir*(r-27.0),str(int(t*maxv/20)*20),col)
	draw_arc(c,r-22,a0,lerpf(a0,a1,frac),48,GOLD if frac<.82 else RED,7,true)
	# NOS arc.
	var nitro:=clampf(state.nitro,0,1)
	draw_arc(c,r-36,a0,a1,44,Color("54e8f425"),5,true)
	draw_arc(c,r-36,a0,lerpf(a0,a1,nitro),44,BLUE,5,true)
	# Needle.
	dial_angle=lerpf(a0,a1,frac)
	var nd:=Vector2(cos(dial_angle),sin(dial_angle))
	draw_line(c+nd*10,c+nd*(r-30),RED,3.4,true)
	draw_circle(c,6,Color("e8eef5"))
	label(c+Vector2(0,26),str(roundi(absf(state.speed)*3.6)),38,WHITE,true,true,120)
	label(c+Vector2(0,48),"KM/H",13,MUTED,true,true,90)
	# Gear pill.
	section(Rect2(c.x-22,c.y-r-16,44,30),Color("071826ee"),10)
	label(c+Vector2(0,-r+6),"R" if state.speed<-.5 else str(state.gear),20,GOLD,true,true,40)
	# Drift / nitro status.
	if state.drift or state.boosting:
		var txt:=tr("SLIDE") if state.drift else "NOS"
		var col:=RED if state.drift else BLUE
		section(Rect2(c.x-52,c.y-r-58,104,32),Color("071826e0"),16)
		label(c+Vector2(0,-r-35),txt,18,col,true,true,98)

func _tick_label(p:Vector2,t:String,col:Color)->void:
	if int(t)==0 or int(t)%40!=0:return
	draw_string(font,p+Vector2(-13,5),t,HORIZONTAL_ALIGNMENT_LEFT,-1,11,col)

func controls(scale_pad:float)->void:
	disc("left",Vector2(margin+62,pad-62),55*scale_pad)
	disc("right",Vector2(margin+62+127*scale_pad,pad-62),55*scale_pad)
	for pedal in ["gas","brake"]:
		var fill:=GOLD if held(pedal) else Color("eef1e7db")
		var w:=78*scale_pad if pedal=="gas" else 110*scale_pad
		var h:=157*scale_pad if pedal=="gas" else 90*scale_pad
		var x:float=W-margin-w-(0 if pedal=="gas" else 106*scale_pad)
		var r:=Rect2(x,pad-h,w,h)
		r.position=control_at(pedal,r.get_center())-r.size*.5
		section(r.grow(6),Color("08111ad7"),18)
		section(r,fill,13)
		for i in 5:
			var q:=r.position+Vector2(w*(i+1)/6,14)
			draw_line(q,q+Vector2(0,h-28),Color("2c3943"),4,true)
		targets[pedal]=r.grow(9)
	disc("drift",Vector2(W-margin-167*scale_pad,pad-162*scale_pad),47*scale_pad,"DRIFT")
	disc("nitro",Vector2(W-margin-45*scale_pad,pad-226*scale_pad),46*scale_pad,tr("POWER"))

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
		for i in 24:
			var v:=Vector2.RIGHT.rotated(TAU*i/24)
			draw_line(center+v*(r-(9 if i%6==0 else 4)),center+v*(r-1),Color("bcefff85"),2)
		for i in game.fleet.cars.size():
			var car:Node3D=game.fleet.cars[i]
			if not car.visible:continue
			var diff:Vector3=car.position-game.driver.position
			if diff.length()<142:draw_circle(center+Vector2(diff.x,diff.z).rotated(state.heading)*r/154,5,Color("ff8962"))
	for i in (181 if full else 45):
		var d:float=i*route.length/180 if full else state.along+(i-22)*6
		var pt:Vector3=route.at(d)
		var local:Vector2=Vector2(pt.x-320,pt.z+15)*r/530 if full else Vector2(pt.x-game.driver.position.x,pt.z-game.driver.position.z).rotated(state.heading)*r/154
		path.append(center+local)
	draw_polyline(path,Color("577f8e99"),20,true)
	draw_polyline(path,WHITE,4,true)
	for route_path in route.settings.bypasses:
		var pts:=PackedVector2Array()
		for i in 17:
			var dist:float=lerpf(route_path[0],route_path[1],i/16.0)*route.length
			var q:Vector3=route.pos(dist,route.bypass(dist))
			var point:Vector2=Vector2(q.x-320,q.z+15)*r/530 if full else Vector2(q.x-game.driver.position.x,q.z-game.driver.position.z).rotated(state.heading)*r/154
			if point.length()<r:pts.append(center+point)
		if pts.size()>1:draw_polyline(pts,BLUE,3,true)
	var pos:=center
	if full:
		pos+=Vector2(game.driver.position.x-320,game.driver.position.z+15)*r/530
		for i in 4:
			var pt:Vector3=route.at(game.run.jobs[i].start*route.length)
			var at:=center+Vector2(pt.x-320,pt.z+15)*r/530
			targets["pin"+str(i)]=Rect2(at-Vector2.ONE*23,Vector2.ONE*46)
			draw_circle(at,16,GOLD)
			label(at+Vector2(0,7),str(i+1),19,INK,true,true)
	if not full and game.run.index>=0:
		var dest:Vector3=route.at(game.start_d+game.run.goal())-game.driver.position
		var target:=center+(Vector2(dest.x,dest.z).rotated(state.heading)*r/154).limit_length(r-9)
		draw_circle(target,8,GOLD)
	if game.road.flooding or game.warning!="":
		label(center+Vector2(0,r-13),"!",22,GOLD,true,true)
	draw_colored_polygon([pos+Vector2(0,-15),pos+Vector2(11,12),pos+Vector2(0,7),pos+Vector2(-11,12)],BLUE)

func menu()->void:
	var x:=W*.5
	var y:float=(H-720)*.5
	var l:=x-492
	var data:Dictionary=game.profile.data
	var run:RefCounted=game.run
	var mode:String=game.mode
	draw_rect(Rect2(0,0,W,H),Color("0413210a") if mode=="garage" else Color("041321b8"))
	if mode=="garage":
		var c:=StyleBoxFlat.new()
		c.bg_color=Color("061624c4")
		c.set_corner_radius_all(20)
		c.border_color=Color(GOLD,.5)
		c.set_border_width_all(1)
		draw_style_box(c,Rect2(l-26,y+128,330,300))
		var spec:Dictionary=game.specs[data.car]
		label(Vector2(l,y+178),str(spec.name),34,GOLD,true)
		label(Vector2(l,y+222),str(int(spec.top))+" KM/H",24,BLUE,true)
		label(Vector2(l,y+260),"0-100  /  %.1f s"%[minf(14.0,27.78/maxf(1.0,float(spec.drive)*.72/float(spec.mass)))],19,WHITE)
		label(Vector2(l,y+296),"GRIP  /  %d%%"%int(float(spec.grip)*100),19,WHITE)
		label(Vector2(l,y+332),"MASS  /  %d kg"%int(spec.mass),19,WHITE)
		label(Vector2(l,y+376),str(int(data.coins))+"  "+tr("COINS"),20,GOLD,true)
	if mode=="home":
		label(Vector2(l,y+172),"ECHO",112,WHITE,true)
		label(Vector2(l,y+266),"ROADS",112,GOLD,true)
		label(Vector2(l,y+300),"COASTAL CITY  /  OFFLINE",16,MUTED,true)
		action("resume",tr("CRUISE"),l,y+334,424,80,true)
		action("map",tr("JOBS"),l,y+432,424)
		action("garage",tr("GARAGE"),l,y+506,204)
		action("settings",tr("SETTINGS"),l+220,y+506,204)
		action("credits",tr("CREDITS"),l,y+580,424)
		return
	label(Vector2(l,96+y),tr(mode.to_upper()),46,GOLD,true)
	var back:="resume" if mode=="pause" else "back"
	action(back,tr("RESUME" if mode=="pause" else "BACK"),x+301,48+y,190)
	match mode:
		"pause":
			var items:=[["map",tr("JOBS")],["garage",tr("GARAGE")],["restart",tr("RESTART")],["rewind",tr("REWIND")],["checkpoint",tr("CHECKPOINT")],["settings",tr("SETTINGS")],["benchmark",tr("BENCHMARK")],["home",tr("HOME")]]
			for i in items.size():
				action(items[i][0],items[i][1],l+(i%2)*501,158+y+105*(i/2),484,83,i==0)
			label(Vector2(l,616+y),game.help_text(),20,MUTED,false,false,975)
		"map":
			draw_map(Vector2(l+235,y+377),237,true)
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
			for i in 3:
				var id:String=["sport","hatch","rally"][i]
				action(id,game.specs[id].name,l+i*334,y+570,310,68,data.car==id)
			for i in 6:
				var at:=Vector2(l+26+i*70,y+510)
				draw_circle(at,26,WHITE if data.paint==game.colors[i] else INK)
				draw_circle(at,21,Color(game.colors[i]))
				targets["color"+str(i)]=Rect2(at-Vector2.ONE*27,Vector2.ONE*54)
		"settings":
			action("layout",tr("LAYOUT"),l,627+y,982,52)
			var keys:=[["quality",tr("QUALITY")],["camera",tr("CAMERA")],["assist",tr("ASSIST")],["tilt",tr("TILT")],["auto",tr("AUTO")],["size",tr("SIZE")],["audio",tr("AUDIO")],["vibrate",tr("VIBRATE")],["shake",tr("SHAKE")],["large",tr("LARGE")],["difficulty",tr("DIFFICULTY")],["debug",tr("DEBUG")]]
			for i in keys.size():
				var k:String=keys[i][0]
				action(k,keys[i][1]+"    "+game.preference(k),l+(i%2)*500,y+143+(i/2)*82,481,67)
		"result":
			label(Vector2(l,198+y),tr("WIN" if run.solved else run.reason),45,WHITE,true)
			label(Vector2(l,277+y),"%.2f s    ·    +%d "%[run.elapsed,run.cash]+tr("COINS"),33,BLUE,true)
			var st:String=""
			for i in 3:st+="★" if i<run.stars else "☆"
			for i in 3:
				draw_circle(Vector2(l+26+i*62,358+y),22,GOLD if i<run.stars else Color("ffffff22"))
				draw_circle(Vector2(l+26+i*62,358+y),15,GOLD.lightened(.4) if i<run.stars else Color("071826"))
			label(Vector2(l+210,372+y),str(run.stars)+"/3",30,GOLD,true)
			label(Vector2(l,420+y),game.result_note,22,WHITE,false,false,975)
			action("restart",tr("RESTART"),l,462+y,422,77,true)
			action("map",tr("JOBS"),l+457,462+y,426,77)
			action("coast",tr("CRUISE"),l,562+y,422)
		"credits":
			for i in 5:label(Vector2(l,y+200+i*73),tr("CREDIT"+str(i)),25,WHITE,false,false,985)
		"report":
			for i in game.report.size():label(Vector2(l,y+182+i*54),game.report[i],26,WHITE)
			action("copy",tr("COPY"),l,561+y,370,72,true)

func _stars(n:int)->String:
	return str(n)+"/3"
