extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(file_name: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		return false
	return image.save_png(ProjectSettings.globalize_path("res://../out/" + file_name)) == OK

func run() -> void:
	var screenshots := OS.get_cmdline_user_args().has("--capture")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	if scene == null:
		quit(1)
		return
	var screen: Node = scene.instantiate()
	root.add_child(screen)
	await process_frame
	if screen.get("passed") != false or screen.tr("TEST_TAP") != "Tap to check touch":
		printerr("Launch or English translation failed")
		quit(1)
		return
	if screenshots:
		if not await capture("launch.png"):
			quit(1)
			return
	var tap := InputEventScreenTouch.new()
	tap.position = Vector2(240, 520)
	tap.pressed = true
	Input.parse_input_event(tap)
	await process_frame
	await process_frame
	if screen.get("passed") != true:
		printerr("Touch event was not received")
		quit(1)
		return
	if screenshots:
		if not await capture("touch.png"):
			quit(1)
			return
	print("PASS launch, translation and synthetic touch")
	quit(0)
