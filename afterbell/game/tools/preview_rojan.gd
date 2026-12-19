extends Node3D
## A contact sheet of the Rojan map's baked meshes (tools/screenshot.sh
## --scene=res://tools/preview_rojan.tscn), each scaled to fit a 2 m cell.

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var col := 0
	var row := 0
	for kind: String in ["rocks", "plants", "structures"]:
		var base := "res://assets/rojan/" + kind
		for asset in DirAccess.get_directories_at(base):
			var path := "%s/%s/%s_game.res" % [base, asset, asset]
			if not ResourceLoader.exists(path):
				continue
			var mesh: Mesh = load(path)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			var a := mesh.get_aabb()
			var s := 2.0 / maxf(a.size.x, maxf(a.size.y, a.size.z))
			mi.scale = Vector3.ONE * s
			mi.position = Vector3(col * 2.6, 0, row * 3.0) - (a.position + a.size * Vector3(0.5, 0, 0.5)) * s
			add_child(mi)
			var l := Label3D.new()
			l.text = asset
			l.font_size = 48
			l.pixel_size = 0.004
			l.position = Vector3(col * 2.6, -0.25, row * 3.0 + 1.2)
			l.rotation_degrees.x = -30
			add_child(l)
			col += 1
			if col == 5:
				col = 0
				row += 1
	var cam := Camera3D.new()
	cam.position = Vector3(5.2, 7.0, 13.0)
	cam.rotation_degrees = Vector3(-30, 0, 0)
	add_child(cam)
