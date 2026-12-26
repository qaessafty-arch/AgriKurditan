extends Node
## Pictures of everything the player can build on their land, whole and half
## done, in one row on the real map's ground (tools/screenshot style):
##   xvfb-run … godot --path game res://tests/tools/homestead_tour.tscn -- --out=DIR [--quality=high] [--only=house,stable]

func _ready() -> void:
	var a := {"out": "/tmp", "quality": "high", "only": "", "hour": "10"}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(a.quality), false)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Rojan.make_sky()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.7, 0.0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.27, 0.29, 0.16)
	ground.material_override = gm
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.make_current()
	var flat := func(_x: float, _z: float) -> float: return 0.0
	for kind: String in HomesteadRules.ORDER:
		if a.only != "" and not kind in str(a.only).split(","):
			continue
		var work := int(HomesteadRules.BUILDS[kind].work)
		for done: int in [work] if work == 1 else [work - 1, work]:
			var n := HomesteadThings.make({"kind": kind, "at": Vector2.ZERO, "turn": 0.0, "done": done, "seed": 11}, flat)
			add_child(n)
			if n is HomesteadField:
				(n as HomesteadField).grow("wheat", 1.0)
			var r: float = (HomesteadRules.BUILDS[kind].size as Vector2).length() * 0.5
			cam.position = Vector3(r * 0.85, 1.7 + r * 0.32, r * 1.75 + 1.0)
			cam.look_at(Vector3(0, minf(1.1, r * 0.3), 0))
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a.out, kind, done], 0.9)
			print("SHOT %s %d tris %d draws %d" % [kind, done, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
			n.queue_free()
			await get_tree().process_frame
	get_tree().quit()
