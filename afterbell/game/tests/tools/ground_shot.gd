extends Node3D
## The ground's shader alone, a computer's on the left and a phone's on the
## right, without the map (seconds, not minutes):
##   xvfb-run godot --path game res://tests/tools/ground_shot.tscn -- --out=FILE [--left=OTHER.gdshader]
## Prints how long 40 pictures of each take, one at a time.

func _ready() -> void:
	var out := "ground.png"
	var left := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--left="):
			left = a.trim_prefix("--left=")
	var t := RojanTerrain.new()
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-40, 30, 0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	add_child(env)
	var both: Array[MeshInstance3D] = []
	for n in 2:
		Settings.as_phone = n == 1
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(120, 300)
		mi.mesh = pm
		mi.material_override = Rojan.terrain_material(t)
		if n == 0 and left != "":
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(left)
			(mi.material_override as ShaderMaterial).shader = sh
		add_child(mi)
		both.append(mi)
		mi.position = Vector3(-930.0 + (n * 2 - 1) * 60.5, 70.0, 700.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(-930.0, 79.0, 850.0)
	cam.look_at(Vector3(-930.0, 70.0, 815.0))
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for n in 2:
		both[n].visible = true
		both[1 - n].visible = false
		both[n].position.x = -930.0
		for i in 5:
			await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		for i in 40:
			await RenderingServer.frame_post_draw
		print("GROUND %s: %.1f ms a picture" % [["left", "right (phone)"][n], (Time.get_ticks_usec() - t0) / 40000.0])
	get_tree().quit()
