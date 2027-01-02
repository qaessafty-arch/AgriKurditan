extends Node3D
## The bare land of a history chapter, before anything is built on it:
##   --scene=res://tests/tools/land_view.gd --land=rawanduz --dir=/path
##   --views=name,x,height,z,look x,look height,look z[,fov];...
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	var land: EraLand = (load("res://world/history/%s_land.gd" % args.get("land", "dimdim")) as GDScript).new()
	add_child(land)
	var t := Time.get_ticks_msec()
	land.survey()
	print("SURVEY ", Time.get_ticks_msec() - t)
	await land.build()
	land.call("water")
	land.set_season({"dryness": 0.45})
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 700.0
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.70, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.68, 0.76)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var cam := Camera3D.new()
	cam.far = 9000.0
	add_child(cam)
	cam.make_current()
	for w: String in str(args.views).split(";", false):
		var p := w.split(",")
		cam.fov = float(p[7]) if p.size() > 7 else 60.0
		var at := Vector3(float(p[1]), float(p[2]), float(p[3]))
		if at.y < 0.0:                    # so far over the ground
			at.y = land.height(at.x, at.z) - at.y
		cam.position = at
		cam.look_at(Vector3(float(p[4]), float(p[5]), float(p[6])), Vector3.UP if absf(at.x - float(p[4])) + absf(at.z - float(p[6])) > 1.0 else Vector3.FORWARD)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.dir, p[0]], 0.9)
	building = false
