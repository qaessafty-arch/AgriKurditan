extends Node3D
## Close pictures of every gun in daylight, for judging its detail:
##   xvfb-run godot --path game res://tests/tools/gun_sheet.tscn -- --out=DIR [--near]
## `--near`: the receiver only, as it is seen in first person.

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 1.4
	add_child(sun)
	var mi := MeshInstance3D.new()
	add_child(mi)
	var cam := Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	for id: String in GunModels.ORDER:
		mi.mesh = GunModels.mesh(id)
		var box := mi.mesh.get_aabb()
		var c := box.get_center()
		var span := box.size.x
		if args.has("near"):
			c = Vector3(c.x * 0.4, c.y, c.z)
			span *= 0.42
		cam.position = c + Vector3(-0.35, 0.32, 1.0).normalized() * span * 1.42
		cam.look_at(c)
		for i in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.get("out", "."), id])
		var tris := 0
		for s in mi.mesh.get_surface_count():
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
		print("GUN %s %d triangles, %.2f m" % [id, tris, box.size.x])
	get_tree().quit()
