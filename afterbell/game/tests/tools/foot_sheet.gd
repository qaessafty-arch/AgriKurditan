extends Node3D
## The boots close up, standing and walking on the flat and on slopes:
##   xvfb-run godot --resolution 480x300 --fixed-fps 60 --path game res://tests/tools/foot_sheet.tscn -- --out=FILE.jpg
## Also prints how far each sole is from the ground while it carries weight.

## name: [slope along the way walked, slope across it (degrees), speed]
const ROWS := {"stand, flat": [0.0, 0.0, 0.0], "stand, uphill": [20.0, 0.0, 0.0], "stand, across": [0.0, 20.0, 0.0],
	"walk, flat": [0.0, 0.0, 1.35], "walk, uphill": [16.0, 0.0, 1.35], "walk, downhill": [-16.0, 0.0, 1.35]}
const COLS := 8
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", "high", false)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.near = 0.02
	cam.fov = 20.0
	add_child(cam)
	cam.current = true
	var tile := Vector2i(240, 150)
	var sheet := Image.create(tile.x * COLS, tile.y * ROWS.size(), false, Image.FORMAT_RGB8)
	var y := 0
	for row: String in ROWS:
		var r: Array = ROWS[row]
		var floor_body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(20, 1, 40)
		col.shape = box
		floor_body.add_child(col)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box.size
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.45, 0.36)
		mi.material_override = mat
		floor_body.add_child(mi)
		add_child(floor_body)
		floor_body.basis = Basis(Vector3.RIGHT, -deg_to_rad(r[0])) * Basis(Vector3.BACK, deg_to_rad(r[1]))
		floor_body.position = -floor_body.basis.y * 0.5
		var m := CharacterModel.new()
		m.outfit = "peshmerga"
		m.outfit_variant = "0"
		add_child(m)
		var an := PlayerAnimator.new()
		add_child(an)
		an.setup(m)
		var speed: float = r[2]
		var way := Vector3(0, tan(deg_to_rad(r[0])), 1.0)
		var gaps: Array[float] = []
		var x := 0
		var up := floor_body.basis.y
		var balls := [0.0, 0.0]
		# as drawn: read outside of this signal the bones are the clip's own again
		m.skeleton.skeleton_updated.connect(func() -> void:
			for k in 2:
				balls[k] = (m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone(["ball_l", "ball_r"][k])).origin).dot(up))
		m.position = -way * speed * 1.5
		for i in 90 + COLS * 6:
			m.position += way * speed / 60.0
			an.plant_feet = true
			an.update_locomotion(speed, true, 0.0)
			await get_tree().process_frame
			if i < 90:
				continue
			gaps.append(minf(balls[0], balls[1]))
			if (i - 90) % 6 == 0:
				var c := m.position + Vector3(0, 0.13, 0.05)
				cam.look_at_from_position(c + Vector3(-2.0, 0.35, 0.9), c)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, tile), Vector2i(x * tile.x, y * tile.y))
				x += 1
		print("FEET %-16s lower ball above the ground: %.3f to %.3f m" % [row, gaps.min(), gaps.max()])
		an.queue_free()
		m.queue_free()
		floor_body.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		y += 1
	sheet.save_jpg(str(args.get("out", "feet.jpg")), 0.92)
	get_tree().quit()
