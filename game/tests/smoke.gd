extends SceneTree
var failed:=false

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		print("FAIL ",what)

func _initialize()->void:
	verify.call_deferred()

func verify()->void:
	var game=load("res://drive.tscn").instantiate()
	game.review=true
	root.add_child(game)
	await physics_frame
	await physics_frame
	var m=game.motor
	var road=game.road
	var data=game.profile.data
	var run=game.run
	print("Track ",road.length)
	for model in ["hatch","rally","sport"]:
		game.command(model)
		game.start(-1)
		game.hud.pointers[0]="gas"
		for i in 150:game.step_game(1.0/60)
		check(m.speed>8 and m.contact>=2,model+" drive and wheel contact")
		game.hud.pointers[1]="nitro"
		game.hud.pointers[2]="right"
		for i in 12:game.step_game(1.0/60)
		check(m.nitro<1 and m.steer>.1,"simultaneous steering + boost")
		game.hud.pointers.clear()
		game.hud.pointers[1]="brake"
		var initial:float=m.speed
		for i in 38:game.step_game(1.0/60)
		check(m.speed<initial,"brake")
		game.command("pause")
		check(game.hud.pointers.is_empty(),"pause releases controls")
		game.command("rewind")
		check(run.rewind_used and run.distance<10,"rewind")
	check(run.daily("2026-04-05")==run.daily("2026-04-05"),"daily")
	for idx in 5:
		game.start(idx)
		for leg in (2 if idx==3 else 1):
			var f:=0
			while game.mode=="drive" and run.role==leg and f<5400:
				var target:float=clampf(12.0+run.elapsed,12,18 if idx==2 else 21)
				var d:float=m.along+clampf(m.speed*.64,6,15)
				var lane:float=road.bypass(d)-1.4 if idx==2 and road.flooding else -1.6
				var vector:Vector3=road.pos(d,lane)-game.driver.position
				var angle:float=(-game.driver.basis.z).signed_angle_to(vector,Vector3.UP)
				game.hud.pointers[1]="gas" if m.speed<target else ""
				game.hud.pointers[2]=("left" if angle>0 else "right") if absf(angle)>.045 else ""
				game.step_game(1.0/60)
				f+=1
			print("Mission ",idx," leg ",leg," ",run.reason," time ",run.elapsed," hits ",m.hits," distance ",run.distance)
		check(run.solved,"mission "+str(idx))
		if run.solved:
			game.start(idx)
			check(run.rival.count_frames()>80,"tape read")
			run.rival.playback(1.1,game.fleet.rival)
			check(game.fleet.rival.position.distance_to(road.at(game.start_d))<24,"echo playback")
	game.start(1)
	m.hits=6
	check(run.tick(.02,m,data)=="FAIL" and run.reason=="SPILLED","spill")
	game.start(2)
	road.flooding=true
	m.place(road.length*.9)
	m.tick(.016,Vector3.ZERO,false,false)
	check(run.tick(.02,m,data)=="FAIL" and run.reason=="FLOODED","flood")
	game.start(3,true)
	check(run.tick(8,m,data)=="FAIL","caught")
	var path:="user://check.json"
	data.coins=234
	game.profile.save(path)
	data.coins=766
	game.profile.save(path)
	data.coins=0
	game.profile.load_profile(path)
	check(game.profile.data.coins==766,"save reload")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	game.profile.load_profile(path)
	check(game.profile.data.coins==234,"backup recovery")
	print("RESULT ", "FAIL" if failed else "PASS")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
