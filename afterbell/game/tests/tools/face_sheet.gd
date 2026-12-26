extends Node3D
## Pictures of the fitting room's faces, side by side, for judging them:
##   tools/face_sheet.sh OUT [--sex=man|woman] [--bare] [--view=front|turned|side] [--moves=blink,talk,look] [--faces=1,2] [--code=..,..] [--dist=2.4]

## `--thumbs`: the small pictures on the fitting room's tiles (assets/ui/faces_*.webp).
var TILE := Vector2i(300, 360)
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", "high", false)
	var thumbs := _args.has("thumbs")
	if thumbs:
		TILE = Vector2i(144, 144)
		_args.bare = "1"
	var sex := str(_args.get("sex", "man")) == "woman"
	var people: Array[PersonLook] = []
	if _args.has("code"):
		for c in str(_args.code).split(","):
			people.append(PersonLook.read(c))
	elif _args.has("each"):      # every choice of one field on one face
		var n: int = PersonLook.FIELDS[_args.each]
		for i in n:
			var p := PersonLook.new().take_face(sex, int(_args.get("faces", "1")))
			p.set(_args.each, i)
			if _args.has("bare"):
				p.bare = 1
			people.append(p.settled())
	elif _args.has("slider"):
		for k in PersonLook.SLIDERS.size():
			for v in [-6, 6]:
				var p := PersonLook.new().take_face(sex, int(_args.get("faces", "1")))
				p.beard = 0
				p.shaped[k] = v
				people.append(p)
	else:
		var want := str(_args.get("faces", "")).split(",", false)
		for i in range(1, FaceRecipes.count(sex) + 1):
			if want.is_empty() or str(i) in want:
				var p := PersonLook.new().take_face(sex, i)
				p.bare = int(_args.has("bare"))
				if _args.has("clean"):
					p.beard = 0
				people.append(p.settled())
	if _args.has("random"):
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_args.random)
		people.clear()
		for i in 20:
			var p := PersonLook.new()
			p.woman = int(sex)
			p.shuffle(rng)
			p.bare = i % 2
			people.append(p)
	_stage()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 9.6
	var turn: float = {"front": 0.12, "part": 0.36, "turned": 0.7, "side": PI / 2, "back": PI}.get(str(_args.get("view", "turned")), 0.7)
	var d := float(_args.get("dist", "2.6"))
	var y := float(_args.get("y", "1.655" if sex else "1.69"))
	cam.fov = float(_args.get("fov", "9.6"))
	cam.look_at_from_position(Vector3(sin(turn) * d, y + 0.03, cos(turn) * d), Vector3(0.0, y - 0.02, 0.0))
	var moves := str(_args.get("moves", "")).split(",", false)
	var cols := int(_args.get("cols", "7"))
	var each := maxi(1, moves.size())
	var sheet := Image.create(TILE.x * cols, TILE.y * ceili(people.size() * each / float(cols)), false, Image.FORMAT_RGB8)
	var n := 0
	var took := 0
	for p in people:
		var m := CharacterModel.new()
		m.outfit = str(_args.get("outfit", "peshmerga"))
		m.outfit_variant = str(_args.get("look", str(n % 4)))
		m.person = p
		var t := Time.get_ticks_msec()
		add_child(m)
		took += Time.get_ticks_msec() - t
		m.anim_player.play(&"Idle")
		m.anim_player.seek(0.0, true)
		m.anim_player.pause()
		for k in each:
			var f := PersonFace.of(m.skeleton)
			if f:
				f.set_process(false)
				f.come(true)
				f._put(float(moves[k] == "blink"), float(moves[k] == "talk"), float(moves[k] == "look")) if not moves.is_empty() else f._put(0, 0, 0)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if thumbs:
				img = img.get_region(Rect2i(45, 100 if sex else 85, 510, 510))
			img.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, TILE), Vector2i(n % cols, n / cols) * TILE)
			n += 1
		m.queue_free()
		await get_tree().process_frame
	if thumbs:
		sheet.save_webp(str(_args.out), true, 0.9)
	else:
		sheet.save_jpg(str(_args.out), 0.92)
	print("SHEET ", people.size(), " people, ", took / maxi(1, people.size()), " ms each to make")
	get_tree().quit()


func _stage() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.18, 0.20) if _args.has("thumbs") else Color(0.36, 0.38, 0.40)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.80, 0.86, 0.95)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	sun.rotation_degrees = Vector3(-32, 34, 0)
	add_child(sun)
