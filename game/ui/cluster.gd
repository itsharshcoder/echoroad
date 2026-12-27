extends Control
const WHITE:=Color("fff9ed")
const INK:=Color("081520dc")
const GOLD:=Color("ffbf39")
const BLUE:=Color("54e8f4")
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

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font
	bold=FontVariation.new()
	bold.base_font=font
	bold.variation_embolden=1.08
	bold.variation_transform=Transform2D(Vector2(1,.09),Vector2.UP*-1,Vector2.ZERO)

func label(pos:Vector2,s:String,px:int,tint:Color=WHITE,heavy:bool=false,center:bool=false,limit:float=1000)->void:
	var f:Font=bold if heavy else font
	var scale_text:float=1.12 if game.profile.data.large else 1.0
	var pt:=int(px*scale_text)
	var length:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if length>limit:
		pt=maxi(10,int(pt*limit/length))
		length=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if center:pos.x-=length*.5
	draw_string(f,pos+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("03111c99"))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func section(r:Rect2,c:Color=INK)->void:
	var box:=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(12)
	draw_style_box(box,r)

func action(id:String,txt:String,x:float,y:float,w:float,h:float=59,hot:bool=false)->void:
	var r:=Rect2(x,y,w,h)
	targets[id]=r
	section(r,GOLD if hot else Color("193140ee"))
	label(r.get_center()+Vector2(0,8),txt,23,Color("10222c") if hot else WHITE,true,true,w-24)

func held(id:String)->bool:
	return pointers.values().has(id)

func control_at(id:String,pos:Vector2)->Vector2:
	if game.profile.data.layout.has(id):
		var pt:Array=game.profile.data.layout[id]
		return Vector2(clampf(pt[0]*W,margin+61,W-margin-61),clampf(pt[1]*H,215,H-104))
	return pos

func disc(id:String,p:Vector2,r:float,txt:String="")->void:
	p=control_at(id,p)
	targets[id]=Rect2(p-Vector2.ONE*(r+5),Vector2.ONE*(2*r+10))
	var c:=GOLD if held(id) else WHITE
	draw_circle(p,r,Color("041321aa"))
	draw_arc(p,r,0,TAU,46,Color(c,.7),2,true)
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
	else:menu()

func hud()->void:
	var state:RefCounted=game.motor
	var run:RefCounted=game.run
	var speed:=roundi(absf(state.speed)*3.6)
	var c:=Vector2(W*.5,H-60)
	var scale_pad:float=game.profile.data.size
	if game.rain>.35:
		var time:float=game.world_time
		for i in 115:
			var q:=Vector2(fposmod(i*487-time*160,W),fposmod(i*101+time*857,H))
			draw_line(q,q+Vector2(-3,15),Color(1,1,1,.16),1.4)
	if state.boosting:
		for i in 24:
			var d:=Vector2(cos(i*2.4)*W,sin(i*2.4)*H)
			var t:=fposmod(game.world_time+i*.67,.27)+.31
			draw_line(Vector2(W,H)*.5+d*t,Vector2(W,H)*.5+d*(t+.09),Color("d9ffff80"),1.7)
	var map_p:=Vector2(margin+79,118)
	draw_map(map_p,87,false)
	targets["map"]=Rect2(map_p-Vector2.ONE*89,Vector2.ONE*178)
	if run.index<0 and not game.debug and not game.benchmark:action("jobs",tr("JOBS"),map_p.x-86,218,172,50,true)
	disc("pause",Vector2(W-margin-31,62),30)
	disc("camera",Vector2(W-margin-106,62),30)
	disc("reset",Vector2(W-margin-181,62),30)
	if game.benchmark:
		section(Rect2(W*.5-230,28,460,60))
		label(Vector2(W*.5,68),tr("BENCH")+"    "+str(ceili(60-run.elapsed))+" s",26,WHITE,true,true)
	elif run.index>=0:
		var p:=Vector2(W*.5,28)
		section(Rect2(p.x-227,p.y,454,80))
		label(p+Vector2(-202,33),game.objective(),26,WHITE,true,false,288)
		label(p+Vector2(112,33),str(roundi(maxf(0,run.goal()-run.distance)))+" m",24,GOLD,true)
		label(p+Vector2(-201,63),game.status_text(),18,BLUE,false,false,394)
		draw_line(p+Vector2(-212,76),p+Vector2(-212+424*clampf(run.distance/run.job.gates.back(),0,1),76),GOLD,4)
	else:
		section(Rect2(W*.5-139,28,278,48))
		label(Vector2(W*.5,60),tr("BAZAAR" if state.along/game.road.length>.32 and state.along/game.road.length<.71 else "COAST"),20,WHITE,true,true)
	if game.notice_time>0 or state.wrong_way or game.warning!="":
		var words:String=tr("WRONG") if state.wrong_way else (game.warning if game.warning!="" else game.notice)
		section(Rect2(W*.5-218,120,436,45))
		label(Vector2(W*.5,150),words,20,GOLD,true,true,406)
	section(Rect2(c.x-113,c.y-37,226,75),Color("061522ce"))
	label(c+Vector2(-52,10),str(speed),42,WHITE,true,true,89)
	label(c+Vector2(18,7),"KM/H",16,WHITE,true,true)
	label(c+Vector2(75,9),"R" if state.speed<-.5 else str(state.gear),26,GOLD,true,true)
	draw_line(c+Vector2(50,-24),c+Vector2(50,11),Color("ffffff55"),2)
	for i in 16:draw_rect(Rect2(c.x-95+i*12,c.y+21,10,5),BLUE if state.nitro*16>i else MUTED.darkened(.55))
	if state.drift or state.boosting:label(c+Vector2(0,-46),tr("SLIDE") if state.drift else "NITRO",20,BLUE,true,true)
	controls(scale_pad)
	if game.debug or game.benchmark:stats()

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
		section(r.grow(5),Color("08111ad7"))
		section(r,fill)
		for i in 5:
			var q:=r.position+Vector2(w*(i+1)/6,14)
			draw_line(q,q+Vector2(0,h-28),Color("2c3943"),4,true)
		targets[pedal]=r.grow(9)
	disc("drift",Vector2(W-margin-167*scale_pad,pad-162*scale_pad),47*scale_pad,"DRIFT")
	disc("nitro",Vector2(W-margin-45*scale_pad,pad-226*scale_pad),46*scale_pad,tr("POWER"))

func stats()->void:
	if game.debug or game.benchmark:
		section(Rect2(margin,226,285,88))
		label(Vector2(margin+13,260),"%d FPS   %d MB"%[Engine.get_frames_per_second(),OS.get_static_memory_usage()/1048576],22)
		label(Vector2(margin+13,292),"%d calls   %d tris"%[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)],18)

func draw_map(center:Vector2,r:float,full:bool)->void:
	var route:Node3D=game.road
	var state:RefCounted=game.motor
	var path:=PackedVector2Array()
	draw_circle(center,r,Color("071d2ada"))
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
	draw_rect(Rect2(0,0,W,H),Color("0413210a") if mode=="garage" else Color("041321d1"))
	if mode=="home":
		label(Vector2(l,162+y),"ECHO",107,WHITE,true)
		label(Vector2(l,250+y),"ROADS",107,GOLD,true)
		action("resume",tr("CRUISE"),l,318+y,404,78,true)
		action("map",tr("JOBS"),l,414+y,404)
		action("garage",tr("GARAGE"),l,488+y,194)
		action("settings",tr("SETTINGS"),l+210,488+y,194)
		action("credits",tr("CREDITS"),l,561+y,404)
		return
	if mode=="garage":section(Rect2(l-16,y+42,252,179),Color("071522aa"))
	label(Vector2(l,96+y),tr(mode.to_upper()),45,GOLD,true)
	var back:="resume" if mode=="pause" else "back"
	action(back,tr("RESUME" if mode=="pause" else "BACK"),x+301,48+y,190)
	match mode:
		"pause":
			var items:=["map","garage","restart","rewind","checkpoint","settings","benchmark","home"]
			for i in items.size():
				var k:String=items[i]
				action(k,tr(k.to_upper()),l+(i%2)*501,158+y+105*(i/2),484,83)
			label(Vector2(l,616+y),game.help_text(),20,MUTED,false,false,975)
		"map":
			draw_map(Vector2(l+235,y+377),237,true)
			for i in 5:
				var job:Dictionary=run.jobs[i]
				var rating:int=data.stars.get(job.id,0)
				action("job"+str(i),str(i+1)+"    "+tr(job.id.to_upper())+"    "+str(rating)+"/3",x+12,145+y+i*73,480,60,i==0)
			action("coast",tr("COAST"),x+12,y+544,232)
			action("bazaar",tr("BAZAAR"),x+256,y+544,236)
		"brief":
			var key:String=run.jobs[game.selected].id.to_upper()
			label(Vector2(l,220+y),tr(key),58,WHITE,true)
			label(Vector2(l,311+y),tr(key+"_INFO"),28,WHITE,false,false,976)
			label(Vector2(l,403+y),game.goal_copy(key),26,BLUE,true,false,976)
			action("launch",tr("LAUNCH"),l,y+521,390,81,true)
		"garage":
			label(Vector2(l,153+y),str(int(data.coins))+"   "+tr("COINS"),24,WHITE,true)
			for i in 3:
				var id:String=["sport","hatch","rally"][i]
				action(id,game.specs[id].name,l+i*334,y+570,310,68,data.car==id)
			for i in 6:
				var at:=Vector2(l+26+i*70,y+509)
				draw_circle(at,25,WHITE if data.paint==game.colors[i] else INK)
				draw_circle(at,21,Color(game.colors[i]))
				targets["color"+str(i)]=Rect2(at-Vector2.ONE*27,Vector2.ONE*54)
			label(Vector2(l,198+y),str(int(game.motor.spec.top))+" KM/H",23,BLUE,true)
		"settings":
			action("layout",tr("LAYOUT"),l,627+y,982,52)
			var keys:=["quality","camera","assist","tilt","auto","size","audio","vibrate","shake","large","difficulty","debug"]
			for i in keys.size():
				var k:String=keys[i]
				action(k,tr(k.to_upper())+"    "+game.preference(k),l+(i%2)*500,y+143+(i/2)*82,481,67)
		"result":
			label(Vector2(l,198+y),tr("WIN" if run.solved else run.reason),45,WHITE,true)
			label(Vector2(l,277+y),"%d / 3    ·    %.2f s    ·    +%d "%[run.stars,run.elapsed,run.cash]+tr("COINS"),33,BLUE,true)
			label(Vector2(l,347+y),game.result_note,24,WHITE,false,false,975)
			action("restart",tr("RESTART"),l,452+y,422,77,true)
			action("map",tr("JOBS"),l+457,452+y,426,77)
			action("coast",tr("CRUISE"),l,557+y,422)
		"credits":
			for i in 5:label(Vector2(l,y+200+i*73),tr("CREDIT"+str(i)),25,WHITE,false,false,985)
		"report":
			for i in game.report.size():label(Vector2(l,y+182+i*54),game.report[i],26,WHITE)
			action("copy",tr("COPY"),l,561+y,370,72,true)
