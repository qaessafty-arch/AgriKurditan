extends Node3D
## The player lying on a house's bed, from the side and from above:
##   xvfb-run godot --path game res://tests/tools/bed_shot.tscn -- --out=DIR

func _ready() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var h := RojanHouse.build("stone", 7.0, 6.0, 2.6, 11 if "--other" in OS.get_cmdline_user_args() else 5)
	add_child(h)
	var at: Vector3 = h.get_meta("bed")
	var p := Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.global_position = h.get_meta("bed_side") + Vector3.UP * 0.1
	for i in 30:
		await get_tree().physics_frame
	print("BED takes: ", p.seat.take(at, float(h.get_meta("bed_yaw")), h.get_meta("bed_side"), "bed"))
	for n: String in ["pelvis", "spine_03", "neck_01", "Head", "foot_l", "hand_l"]:
		var b := BoneAttachment3D.new()
		b.name = n
		b.bone_name = n
		p.model.skeleton.add_child(b)
	for i in 110:
		await get_tree().physics_frame
	for c: Node in p.model.skeleton.get_children():
		if c is BoneAttachment3D and c.name in ["pelvis", "spine_03", "neck_01", "Head", "foot_l", "hand_l"]:
			print("BED %s %s" % [c.name, (c as Node3D).global_position - (h.get_meta("bed") as Vector3)])
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = at + Vector3(0.6, 1.4, 1.2)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45.0
	for v: Array in [["side", Vector3(0, 0.35, 2.1)], ["above", Vector3(0.0, 1.9, 0.7)]]:
		cam.position = h.get_meta("bed") + v[1]
		cam.look_at(h.get_meta("bed"), Vector3.UP)
		cam.make_current()
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/bed_%s.png" % [out, v[0]])
	get_tree().quit()
