extends Node3D
## Upright film of real play, a numbered picture a frame, for a short video.
## 60 a second, one physics step each: any other rate makes moving things
## jerk. The film's camera is current only while its picture is drawn:
## the player aims where the current camera looks, and would chase it.
##   xvfb-run godot --fixed-fps 60 --resolution 720x1280 --path game res://tests/tools/film_shots.tscn -- --out=DIR --shot=snow [--quality=high] [--secs=5] [--every=1]
## shots: snow, dust (the pickup), horse, tea, valley, village, rifle

const WHERE := {"snow": ["25", "rain", "-930,850", "10"], "dust": ["11", "clear", "-930,850", "16.9"], "horse": ["4", "clear", "-930,850", "9"],
	"tea": ["4", "clear", "-1120,-560", "11"], "valley": ["4", "clear", "-1180,-470", "9.6"], "fields": ["3", "clear", "-1180,-470", "10.4"], "village": ["4", "clear", "-1120,-560", "8"], "rifle": ["11", "clear", "-930,850", "16.5"]}
var rj: Rojan
var cam: Camera3D
var args := {}
var frame := 0
var every := 1          # preview: draw one picture in so many
var step := 0
var page: CanvasLayer      # a page of the game that belongs in the picture


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var shot := str(args.get("shot", "snow"))
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	RojanSave.on = false
	RojanFilm.on = false
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.far = 4000.0
	add_child(cam)
	var w: Array = _where(shot)
	rj.shot_setup({"at": args.get("at", w[2]), "yaw": "20", "weather": w[1], "day": w[0], "hour": w[3]})
	rj.snow.lying = 1.0 if shot == "snow" else 0.0
	rj.hud.visible = false
	every = int(args.get("every", "1"))
	await _run(20)
	match shot:
		"snow", "dust": await _drive()
		"horse": await _ride()
		"tea": await _tea()
		"rifle": await _rifle()
		"valley", "village", "fields": await _pan(shot)
		_: await _more(shot)
	print("FILM %s %d frames" % [shot, frame])
	get_tree().quit()


func _where(shot: String) -> Array:
	return WHERE[shot]


## Other films (film_life.gd).
func _more(_shot: String) -> void:
	pass


func _run(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Shows this frame and keeps it.
func _keep(at: Vector3, to: Vector3) -> void:
	step += 1
	if step % every != 0:
		RenderingServer.render_loop_enabled = false
		return
	var play := get_viewport().get_camera_3d()
	cam.current = true
	for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		l.visible = l == page
	RenderingServer.render_loop_enabled = true
	at.y = maxf(at.y, rj.terrain.height(at.x, at.z) + 0.5)
	cam.global_position = at
	cam.look_at(to)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [args.get("out", "."), frame], 0.93)
	frame += 1
	play.current = true


## Pictures in this shot.
func _n(secs: float) -> int:
	return int(float(args.get("secs", secs)) * 60.0)


func _clear_way() -> float:
	var best := 0.0
	var most := 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	(q.shape as SphereShape3D).radius = 1.7
	q.exclude = [rj.player.get_rid()]
	for i in 36:
		var yaw := TAU * i / 36.0
		var p := rj.player.global_position
		var h := rj.terrain.height(p.x, p.z)
		var far := 0.0
		while far < 120.0:
			p += Vector3(-sin(yaw), 0, -cos(yaw)) * 2.5
			var g := rj.terrain.height(p.x, p.z)
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, g + 2.2, p.z))
			if absf(g - h) > 0.55 or not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				break
			h = g
			far += 2.5
		if far > most:
			most = far
			best = yaw
	print("FILM way %d m" % most)
	return best


func _drive() -> void:
	var yaw := _clear_way()
	var c: Offroader = rj.car
	for o in rj.rides.cars:
		if o.kind == str(args.get("ride", "pickup")):
			c = o
	rj.rides._park(c, rj.player.global_position, yaw)
	await _run(2)
	rj.player.global_position = c.global_position
	rj.player.enter_vehicle(c)
	var n := _n(4.0)
	var side := yaw
	for i in 200 + n:
		rj.player.move_override = Vector2(0.0 if i < 200 + n / 2 else 0.25, -1.0)
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = i > 170 and every == 1
		if i < 200:
			side = c.global_basis.get_euler().y
			continue
		var t := smoothstep(0.0, 1.0, (i - 200) / float(n))
		side = lerp_angle(side, c.global_basis.get_euler().y, 0.05)      # an arm that swings after the car, not a stiff one
		var flat := Basis(Vector3.UP, side)
		await _keep(c.global_position + flat * Vector3(lerpf(-5.0, 3.4, t), lerpf(1.3, 2.4, t), lerpf(4.4, 8.4, t)), c.global_position + flat * Vector3(0, 0.6, 0))


func _ride() -> void:
	var yaw := _clear_way()
	var h: RideMount = rj.rides.horse
	h.global_position = rj.player.global_position + Vector3.UP * 0.2
	h.rotation.y = yaw
	await _run(10)
	rj.player.teleport_to(h.beside(1) + Vector3.UP * 0.2)
	await _run(5)
	print("FILM on %s" % rj.player.saddle.get_on(h))
	await _run(150)
	print("FILM riding %s" % rj.player.saddle.riding())
	var n := _n(4.0)
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := f.cross(Vector3.UP)
	var eye := h.global_position
	for i in 200 + n:
		rj.rig.yaw = yaw
		rj.player.move_override = Vector2(0, -1)
		await get_tree().process_frame
		eye = eye.lerp(h.global_position, 0.25) if i > 5 else h.global_position
		if i < 200:
			continue
		var t := smoothstep(0.0, 1.0, (i - 200) / float(n))
		await _keep(h.global_position * Vector3(1, 0, 1) + Vector3.UP * (eye.y + 1.5) + f * lerpf(3.4, 0.4, t) + side * lerpf(3.2, 4.4, t), h.global_position * Vector3(1, 0, 1) + f * lerpf(0.0, 0.5, t) + Vector3.UP * (eye.y + 1.35))


func _tea() -> void:
	var h: Node3D = rj.settlements.buildings.filter(func(b: Node3D) -> bool: return b.has_meta("rug"))[int(args.get("house", 3))]
	rj.player.global_position = h.to_global(h.get_meta("rug")) + Vector3.UP * 0.1
	await _run(40)
	rj.indoors.sit_down()
	await _run(100)
	var at := h.to_global(h.get_meta("rug"))
	var to := ((h.to_global(h.get_meta("door")) - at) * Vector3(1, 0, 1)).normalized()
	var n := _n(4.0)
	for i in n:
		var t := i / float(n)
		await get_tree().process_frame
		var p := at + to * lerpf(2.4, 1.7, t) + to.cross(Vector3.UP) * lerpf(0.9, 0.3, t) + Vector3.UP * 1.25
		await _keep(p, at + Vector3.UP * 0.55)


func _rifle() -> void:
	var yaw := _clear_way()
	rj.rig.yaw = yaw
	rj.player.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	var n := _n(5.5)
	var f := rj.player.facing
	var side := f.cross(Vector3.UP)
	for i in 90 + n:
		rj.rig.yaw = yaw
		rj.rig.pitch = -4.0
		rj.player.firearm._shown = 2.0      # the rifle stays up between shots
		await get_tree().process_frame
		if i >= 90 and (i - 90) % 130 == 60:
			rj.player.firearm.shoot()
			print("FILM shot at %.2f s" % ((i - 90) / 60.0))
		if i < 90:
			continue
		var t := smoothstep(0.0, 1.0, (i - 90) / float(n))
		await _keep(rj.player.global_position + f * lerpf(1.7, 0.7, t) + side * lerpf(1.6, 2.1, t) + Vector3.UP * 1.5, rj.player.global_position + f * 0.42 + Vector3.UP * 1.3)


## A slow flight towards the Old Village, the mountains behind it.
func _pan(shot: String) -> void:
	rj.player.visible = false
	var c: Vector2 = RojanTerrain.PLACES.old_village.at
	var from := Vector2(-1222, -418) if shot == "valley" else Vector2(-1060, -500)
	var to := from.lerp(c, 0.32)
	if shot == "fields":      # low over the standing corn, the village and the snow peaks beyond
		for i in _n(5.0):
			var k := i / float(_n(5.0))
			var q := Vector2(-1190, -455).lerp(Vector2(-1174, -478), k)
			await get_tree().process_frame
			await _keep(Vector3(q.x, rj.terrain.height(q.x, q.y) + lerpf(2.0, 3.0, k), q.y), rj.terrain.ground(Vector2(-1110, -560)) + Vector3.UP * lerpf(20.0, 16.0, k))
		return
	for i in _n(5.0):
		var t := i / float(_n(5.0))
		var p := from.lerp(to, t)
		await get_tree().process_frame
		await _keep(Vector3(p.x, rj.terrain.height(p.x, p.y) + lerpf(11.0, 7.0, t), p.y), rj.terrain.ground(c) + Vector3.UP * lerpf(16.0, 9.0, t))
