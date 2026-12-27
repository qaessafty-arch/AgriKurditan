extends Node3D
## The spray and tracks of a vehicle on a bare plate, in seconds, for tuning
## (drive_shots.gd shows them on the real map):
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/dust_sheet.tscn -- --out=DIR [--ride=pickup] [--on=dust,mud,snow,road]
const LAND := {"dust": Color(0.45, 0.39, 0.27), "road": Color(0.43, 0.36, 0.27), "mud": Color(0.22, 0.17, 0.12), "snow": Color(0.86, 0.89, 0.94)}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.70, 0.80)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.70, 0.82)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	mi.material_override = m
	body.add_child(mi)
	add_child(body)
	var cam := Camera3D.new()
	cam.fov = 48.0
	add_child(cam)
	cam.current = true
	for on: String in str(args.get("on", "dust,mud,snow")).split(","):
		m.albedo_color = LAND[on]
		Weather.set_wetness(1.0 if on == "mud" else 0.0)
		var c := Car.make(str(args.get("ride", "pickup"))) as Offroader
		c.bench_ground = StringName(on)
		add_child(c)
		c.global_position = Vector3(0, c.ride + 0.1, 0)
		c.driver = Player.new()
		c.drive.running = true
		c._starting = 0.0
		c.mud = 0.0
		for i in 170:
			RenderingServer.render_loop_enabled = i > 90
			c.drive_input(1.0, 0.0 if i < 130 else 0.5, false)
			var flat := Basis(Vector3.UP, c.global_basis.get_euler().y)
			cam.global_position = c.global_position + flat * (Vector3(-7.0, 1.6, 8.0) if i < 168 else Vector3(2.5, 3.0, 13.0))
			cam.look_at(c.global_position + flat * Vector3(0, 0.3, 3.0))
			await get_tree().process_frame
			if i in [165, 169]:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args.get("out", "."), on, "side" if i == 165 else "behind"])
		print("SHEET %s %.0f km/h dust %.2f clods %.2f tracks %d" % [on, c.forward_speed() * 3.6, c.spray.amount, c.spray.flying, TyreTracks.of(self).laid])
		c.driver.free()
		c.free()
		TyreTracks.of(self).free()
	get_tree().quit()
