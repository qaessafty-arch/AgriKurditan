extends Node3D
## Pictures of the guide to the places (F119), the school board (F118) and
## the wild eagle (F117), each as the game itself shows it.
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/guide_shots.tscn -- --out=DIR --only=board,chalk,card,tour,eagle,feed [--place=ID] [--quality=high] [--lang=ckb]

var rj: Rojan
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	if args.has("phone"):
		Settings.set_value("ui/touch_controls", "on", false)
	Lang.use(str(args.get("lang", "en")))
	RojanSave.on = false
	RojanFilm.on = false
	var only := str(args.get("only", "card")).split(",")
	SagaSave.on = only[0] in ["board", "chalk"]
	SagaSave.keeps = false
	SagaSave.begin = {}
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	await _run(20)
	if rj.film and rj.film.playing:
		rj.film.skip()
	Campaign.world.hour = 10.0
	for what: String in only:
		match what:
			"board": await _board()
			"chalk": await _film([SagaRules.shots(SagaRules.chapters()[1].closing).filter(func(s: Dictionary) -> bool: return s.has("board"))[0]], "chalk", [0.2, 0.55, 0.7, 0.93])
			"card": await _card()
			"tour":
				var id := str(args.get("place", "hunting_lodge"))
				var i := 0
				for s: Dictionary in PlaceGuide.shots(id, rj.terrain, rj.guide.held(id), false):
					i += 1
					await _film([s], "tour_%s_%d" % [id, i], [0.5])
			"eagle", "feed": await _eagle(what)
	print("DONE")
	get_tree().quit()


func _run(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(called: String) -> void:
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, called])
	print("SHOT ", called)


## A film played as it is, with pictures at these shares of its length.
func _film(shots: Array, called: String, at: Array) -> void:
	rj.film.play(shots)
	while not rj.film._cam.camera.current or rj.film._black.modulate.a > 0.02:
		await get_tree().process_frame
	var t := 0.0
	var i := 0
	while rj.film.playing and i < at.size():
		if t >= float(shots[0].time) * float(at[i]) - RojanFilm.FADE:
			i += 1
			rj.chunks.build_all_now(rj.film._cam.camera.global_position)
			await get_tree().process_frame
			_snap("%s_%d" % [called, i])
		await get_tree().process_frame
		t += 1.0 / 30.0
	rj.film.skip()
	while rj.film.playing:
		await get_tree().process_frame


func _board() -> void:
	var b := SagaThings.make("board")
	rj.add_child(b)
	var p := SagaRules.spot(["bedeng", -14, -8])
	b.global_position = rj.terrain.ground(p)
	var cam := Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	cam.global_position = b.global_position + Vector3(-0.7, 1.6, 2.7)
	cam.look_at(b.global_position + Vector3.UP * 1.25)
	rj.chunks.build_all_now(cam.global_position)
	rj.hud.visible = false
	cam.make_current()
	rj._shot_camera = cam
	await _run(20)
	cam.make_current()
	_snap("board")
	cam.queue_free()


func _card() -> void:
	var id := str(args.get("place", "hunting_lodge"))
	var c := PlaceGuide.centre(id) + Vector2(5, 14)
	rj.player.teleport_to(rj.terrain.ground(c) + Vector3.UP * 0.1)
	rj.rig.yaw = 0.0
	rj.chunks.build_all_now(rj.player.global_position)
	await _run(75)
	_snap("card")


func _eagle(what: String) -> void:
	rj.hud.visible = false
	var e := rj.rides.eagle
	rj.wildlife.carried["doe"] = 1
	var at := e.global_position + Vector3(0, 0, 19.0)
	rj.player.teleport_to(rj.terrain.ground(Vector2(at.x, at.z)) + Vector3.UP * 0.1)
	rj.player.crouching = true
	rj.rig.yaw = 0.0
	rj.chunks.build_all_now(rj.player.global_position)
	await _run(50)
	if what == "feed":
		rj.rides.wild.lay_down()
		for i in 1200:
			if rj.rides.wild.state == "eat" and rj.rides.wild._state_t > 0.9:
				break
			await get_tree().process_frame
		var m := e.global_position
		var cam := Camera3D.new()
		cam.fov = 50.0
		add_child(cam)
		cam.global_position = m + Vector3(6.0, 1.7, 3.5)
		cam.look_at(m + Vector3.UP * 1.2)
		rj._shot_camera = cam
		cam.make_current()
		await _run(3)
		cam.make_current()
	else:
		var cam := Camera3D.new()
		cam.fov = 34.0
		add_child(cam)
		var p := rj.player.global_position
		cam.global_position = p + Vector3(3.4, 1.7, 5.4)
		cam.look_at(e.global_position.lerp(p, 0.45) + Vector3.UP * 1.0)
		rj._shot_camera = cam
		await _run(3)
		cam.make_current()
		_snap(what)
		cam.queue_free()
		return
	_snap(what)
