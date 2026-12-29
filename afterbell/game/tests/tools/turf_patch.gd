extends Node3D
## Patches of turf side by side, as a runner sees them, without the map:
##   xvfb-run godot --path game res://tests/tools/turf_patch.tscn -- --out=FILE.png
## Left the mound, right the sod, at the same number of triangles and plants.

func _ready() -> void:
	var out := "turf.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.70, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 60, 0)
	sun.light_energy = 2.4
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.118, 0.115, 0.056).linear_to_srgb()
	gm.roughness = 1.0
	ground.material_override = gm
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	for half in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = RojanGrass.mound_mesh(6, 1) if half == 0 else RojanGrass.sod_mesh(6, 1)
		var many := 1700
		mm.instance_count = many
		rng.seed = 5
		for i in many:
			var x := rng.randf() * 18.0
			var s := rng.randf_range(0.75, 1.3)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x + 0.3 if half else -x - 0.3, 0, 4.0 - rng.randf() * 42.0)))
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := RojanGrass.tuft_material(45.0)
		m.set_shader_parameter("mound", 1.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for i in 26:
		var t := MeshInstance3D.new()
		var straw := i % 4 == 0
		t.mesh = RojanTussock.grown("straw" if straw else "tussock", i % 2)
		t.material_override = RojanTussock.material("straw" if straw else "tussock")
		t.position = Vector3(rng.randf_range(-6.0, 6.0), 0, 1.6 - i * 0.7)
		t.rotation.y = rng.randf() * TAU
		t.scale = Vector3.ONE * rng.randf_range(0.7, 1.7)
		add_child(t)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.3, 4.5)
	cam.rotation_degrees.x = -14.0
	cam.fov = 62.0
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("TURF done")
	get_tree().quit()
