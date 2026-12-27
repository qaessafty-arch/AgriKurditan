extends Node3D
## Close pictures of both hands on every gun, raised (or --ready):
##   xvfb-run godot --resolution 480x480 --path game res://tests/tools/grip_sheet.tscn -- --out=FILE.jpg [--guns=rifle,sidearm] [--ready] [--look=0]

const VIEWS := {"trigger hand, right": ["r", Vector3(-1.0, 0.1, 0.1)], "trigger hand, left": ["r", Vector3(0.95, 0.12, -0.1)],
	"other hand, left": ["l", Vector3(1.0, 0.0, 0.35)], "other hand, under": ["l", Vector3(-0.85, -0.55, 0.5)], "all": ["", Vector3(-0.8, 0.1, 1.0)]}
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", "high", false)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.42, 0.45, 0.48)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 20, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var guns := str(args.get("guns", ",".join(GunModels.ORDER))).split(",")
	var tile := 400
	var sheet := Image.create(tile * VIEWS.size(), tile * guns.size(), false, Image.FORMAT_RGB8)
	var m := CharacterModel.new()
	m.outfit = str(args.get("outfit", "peshmerga"))
	m.outfit_variant = str(args.get("look", "0"))
	add_child(m)
	m.anim_player.play(&"Idle")
	RojanKit.rifle_attachment(m, guns[0])
	var h := RojanKit.hold_of(m)
	h.aim_dir = m.global_basis.z
	h.raised = not args.has("ready")
	if args.has("alone"):      # the trigger hand's far side, without the other arm in the way
		h.style = "one_hand"
	h.reloading = float(args.get("reload", "0"))
	for g in guns.size():
		h.take(guns[g])
		for i in 30:
			await get_tree().process_frame
		var x := 0
		for v: String in VIEWS:
			var side: String = VIEWS[v][0]
			var at := h._rifle.global_transform * h._centre
			if side != "":
				at = h._rifle.global_transform * (h._centre + (h._grip if side == "r" or h.short else h._fore))
			cam.fov = 14.0 if side != "" else 34.0
			cam.look_at_from_position(at + (VIEWS[v][1] as Vector3).normalized() * 1.25, at)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(tile, tile, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, tile, tile), Vector2i(x * tile, g * tile))
			x += 1
	sheet.save_jpg(str(args.get("out", "grip.jpg")), 0.92)
	if args.has("say"):
		var sk := m.skeleton
		for s in ["r", "l"]:
			var hand := sk.get_bone_global_rest(sk.find_bone("hand_" + s)).affine_inverse()
			for f in ["thumb", "index", "middle", "ring", "pinky"]:
				for k in ["01", "02", "03", "04_leaf"]:
					var i := sk.find_bone("%s_%s_%s" % [f, k, s])
					if i >= 0:
						var r := hand * sk.get_bone_global_rest(i)
						print("HAND %s_%s_%s at %s x %s y %s z %s" % [f, k, s, r.origin, r.basis.x, r.basis.y, r.basis.z])
	get_tree().quit()
