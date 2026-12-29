extends Node3D
## A vehicle on level ground from fixed places, for before and after:
##   godot --path game res://tests/tools/car_sheet.tscn -- --out=DIR [--car=wagon] [--only=front,back] [--lamps] [--paint=rrggbb]
const VIEWS := {"front": [Vector3(-4.6, 1.7, -5.6), 30.0], "back": [Vector3(4.6, 1.9, 6.0), 30.0], "side": [Vector3(-9.0, 1.3, 0.2), 30.0],
	"nose": [Vector3(0.0, 1.0, -6.5), 26.0], "tail": [Vector3(0.0, 1.2, 6.9), 26.0], "over": [Vector3(-4.0, 5.5, -5.0), 30.0],
	"seats": [Vector3(-3.0, 1.75, -0.6), 40.0]}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", "high", false)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	we.environment.sky = sky
	we.environment.background_mode = Environment.BG_SKY
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -140, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.33, 0.28)
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	var c := Car.make(str(args.get("car", "wagon")), str(args.get("paint", ""))) as Offroader
	add_child(c)
	c.global_position = Vector3(0, 0.8, 0)
	for i in 90:
		await get_tree().physics_frame
	if args.has("lamps"):
		c.set_lamps(true)
	var tris := 0
	var draws := 0
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			tris += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
			draws += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for v: String in str(args.get("only", ",".join(VIEWS.keys()))).split(","):
		cam.fov = VIEWS[v][1]
		cam.look_at_from_position(c.global_position * Vector3(1, 0, 1) + VIEWS[v][0], c.global_position + Vector3(0, 0.35 if v != "seats" else 0.5, 0.15))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [args.get("out", "."), c.kind, v], 0.92)
	print("CAR %s: %d triangles, %d surfaces, rides at %.3f (made for %.2f)" % [c.kind, tris, draws, c.global_position.y, c.ride])
	get_tree().quit()
