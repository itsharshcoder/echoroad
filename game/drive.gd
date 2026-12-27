extends Node3D
const Road=preload("res://world/road.gd")
const Car=preload("res://vehicle/car.gd")
var road:=Road.new()
var driver:=Car.new()
var camera:=Camera3D.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var review:=OS.get_cmdline_user_args().has("--review")

func _ready()->void:
	TranslationServer.set_locale("en")
	lighting()
	add_child(road)
	road.build()
	add_child(driver)
	driver.build(JSON.parse_string(FileAccess.get_file_as_string("res://data/sport.json")),"df0622")
	driver.animate(0,0,false,0)
	add_child(camera)
	camera.current=true
	camera.near=.08
	camera.far=1750
	camera.fov=58
	pose(0)
	if review:shots.call_deferred()

func pose(d:float)->void:
	driver.position=road.pos(d,-1.78,.024)
	driver.basis=road.orient(d)
	camera.position=driver.position+driver.basis*Vector3(0,2.33,5.62)
	camera.look_at(driver.position+Vector3.UP*1.16-driver.basis.z*2.1)
	driver.reset_physics_interpolation()
	camera.reset_physics_interpolation()

func lighting()->void:
	var w:=WorldEnvironment.new()
	add_child(w)
	w.environment=env
	var sky:=Sky.new()
	var pano:=PanoramaSkyMaterial.new()
	pano.panorama=load("res://assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr")
	sky.sky_material=pano
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.28
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.58
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("b3d2e4")
	env.fog_density=.0016
	env.fog_sky_affect=.03
	add_child(sun)
	sun.rotation_degrees=Vector3(-36,-52,0)
	sun.light_color=Color("ffe0bc")
	sun.light_energy=1.84
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=105
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func shots()->void:
	await take("coast")
	pose(road.length*.55)
	await take("market")
	get_tree().quit()

func take(id:String)->void:
	for j in 4:await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("res://../out/"+id+".png"))
