extends Node
## Pictures of the motor boat on the Long Lake, moored and under way:
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/boat_shots.tscn -- --out=DIR [--quality=high] [--only=wake,side]
var rj: Rojan
var cam: Camera3D
var out := ""
var b: Speedboat
var only := PackedStringArray()


func _ready() -> void:
	var quality := "high"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--quality="):
			quality = a.trim_prefix("--quality=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	Settings.set_value("graphics/quality", quality, false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.world.hour = 10.0
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	for c in rj.rides.cars:
		if c is Speedboat:
			b = c
	var at := b.global_position
	rj.shot_setup({"at": "%f,%f" % [at.x + 6.0, at.z], "yaw": "0", "weather": "clear", "day": "11", "hour": "10"})
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 4000.0
	add_child(cam)
	for i in 40:
		await get_tree().physics_frame
	await _shot("moored", Vector3(5.0, 2.0, -5.5), Vector3(0, 0.4, 0))
	rj.player.global_position = b.global_position + Vector3(0, 0.8, 0)
	rj.player.enter_vehicle(b)
	rj.player.move_override = Vector2.ZERO
	await _ticks(100)
	await _shot("seat", Vector3(2.6, 2.0, 1.6), Vector3(-0.3, 0.8, -0.1))
	rj.player.move_override = Vector2(0, -1)
	await _ticks(260)
	await _shot("side", Vector3(-7.5, 1.4, -1.5), Vector3(0, 0.3, 0.6))
	await _shot("wake", Vector3(2.5, 3.2, 10.0), Vector3(0, 0.3, -2))
	rj.player.move_override = Vector2(0.8, -1)
	await _ticks(35)
	await _shot("turn", Vector3(6.0, 2.2, -7.0), Vector3(0, 0.3, 0))
	cam.current = false
	rj.rig.camera.current = true
	await _save("play")
	get_tree().quit()


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(named: String, from: Vector3, to: Vector3) -> void:
	var flat := Transform3D(Basis(Vector3.UP, b.global_rotation.y), b.global_position)
	cam.current = true
	cam.global_position = flat * from
	cam.look_at(flat * to)
	await _save(named)


func _save(named: String) -> void:
	if not only.is_empty() and not named in only:
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, named])
	print("SHOT ", named)
	RenderingServer.render_loop_enabled = false
