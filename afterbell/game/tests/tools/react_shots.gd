extends Node
## Pictures of how the world answers: someone runs through the grass, a
## vehicle drives over it, a grenade goes off, rounds strike a wall, wood,
## a vehicle and water. Uses nothing newer than the game's own calls, so the
## same file runs on an older copy for the picture before:
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/react_shots.tscn -- --out=DIR [--quality=high] [--only=walk,drive,blast,wall,car,water,yard]
var rj: Rojan
var cam: Camera3D
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.world.hour = 10.0
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 4000.0
	add_child(cam)
	for k: String in str(args.get("only", "walk,drive,blast,wall,car,water,yard")).split(","):
		rj.shot_setup({"at": args.get("at", "-930,850"), "yaw": "20", "weather": "clear", "day": "11", "hour": "10"})
		await _frames(12)
		rj.hud.visible = false
		cam.current = true
		await call("_" + k)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Time going by faster than it is drawn.
func _pass(seconds: float) -> void:
	Engine.time_scale = 6.0
	await _frames(ceili(seconds * 5.0))
	Engine.time_scale = 1.0


func _ground(p: Vector2, up := 0.0) -> Vector3:
	return rj.terrain.ground(p) + Vector3.UP * up


func _shot(id: String, warm := 40) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(warm)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.get("out", "."), id], 0.92)
	print("REACT %s at %d s, draws %d" % [id, Time.get_ticks_msec() / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	RenderingServer.render_loop_enabled = false


func _here() -> Vector2:
	return Vector2(rj.player.global_position.x, rj.player.global_position.z)


func _walk() -> void:
	var from := _here()
	rj.player.move_override = Vector2(0, -1)
	await _frames(75)
	rj.player.move_override = Vector2.ZERO
	var to := _here()
	var way := (to - from).normalized()
	cam.global_position = _ground(from - way * 0.5 + way.orthogonal() * 0.4, 3.0)
	cam.look_at(_ground(to.lerp(from, 0.5), 0.0))
	await _shot("walk", 6)
	rj.player.move_override = Vector2.INF


func _drive() -> void:
	var c: Offroader = rj.car
	for o in rj.rides.cars:
		if o.kind == "pickup":
			c = o
	var from := _here()
	rj.rides._park(c, rj.player.global_position, deg_to_rad(20.0))
	await _frames(4)
	rj.player.global_position = c.global_position
	rj.player.enter_vehicle(c)
	for i in 100:
		rj.player.move_override = Vector2(0, -1)
		await get_tree().process_frame
	var to := _here()
	var way := (to - from).normalized()
	# along the tracks, once the dust has gone
	rj.player.move_override = Vector2(0, 1)
	await _frames(40)
	c.linear_velocity = Vector3.ZERO
	rj.player.move_override = Vector2.ZERO
	cam.global_position = _ground(to - way * 11.0 + way.orthogonal() * 1.2, 3.4)
	cam.look_at(_ground(to - way * 4.0, 0.0))
	for p in rj.find_children("*", "GPUParticles3D", true, false):    # (dust stands still while nothing is drawn)
		(p as Node3D).visible = false
	await _shot("drive", 4)
	for p in rj.find_children("*", "GPUParticles3D", true, false):
		(p as Node3D).visible = true
	rj.player.move_override = Vector2.INF
	rj.player.exit_vehicle()


func _blast() -> void:
	var at := _here() + Vector2(6, -8)
	cam.global_position = _ground(at + Vector2(3, 8), 3.0)
	cam.look_at(_ground(at))
	RenderingServer.render_loop_enabled = true
	await _frames(20)
	Blast.show(rj, _ground(at, 0.1))
	await _pass(6.0)
	await _shot("blast", 2)


func _rounds(from: Vector3, to: Vector3, wide: float, n: int) -> void:
	seed(5)
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in n:
		var aim := to + side * randf_range(-wide, wide) + Vector3.UP * randf_range(-wide, wide) * 0.6
		var way := (aim - from).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + way * 80.0, 1)
		var hit := rj.get_world_3d().direct_space_state.intersect_ray(q)
		GunImpact.land(rj, from, hit.position if not hit.is_empty() else aim)
		await _frames(3)


func _wall() -> void:
	var b: Vector2 = RojanTerrain.PLACES["pasture_hamlet"].at
	var house: Node3D = null
	for h: Node3D in rj.settlements.buildings:
		if house == null or Vector2(h.global_position.x, h.global_position.z).distance_to(b) < Vector2(house.global_position.x, house.global_position.z).distance_to(b):
			house = h
	var door: Vector3 = house.get_meta("door", Vector3(0, 0, 3))
	var on := house.global_transform * (door + Vector3(-1.9 if door.x > 0.0 else 1.9, 1.5, 0.0))
	var out := house.global_basis.z.normalized()
	rj.shot_setup({"at": "%f,%f" % [on.x + out.x * 6.0, on.z + out.z * 6.0]})
	await _frames(12)
	cam.global_position = on + out * 3.4 + Vector3.UP * 0.1
	cam.look_at(on)
	await _rounds(cam.global_position, on, 0.8, 22)
	await _shot("wall", 6)


func _car() -> void:
	var c: Offroader = rj.rides.cars[0]
	rj.rides._park(c, _ground(_here() + Vector2(4, -4)), 0.6)
	await _frames(30)
	var mid := c.global_position + Vector3.UP * 0.1
	cam.global_position = mid + c.global_basis.x * 4.2 + Vector3.UP * 0.5 - c.global_basis.z * 1.8
	cam.look_at(mid)
	await _rounds(cam.global_position, mid, 1.0, 22)
	await _shot("car", 6)
	# after a hard drive: worn, struck ahead and on the side
	c.health = Offroader.HULL * 0.22
	c.drive.running = true
	cam.global_position = mid - c.global_basis.z * 5.2 + c.global_basis.x * 2.4 + Vector3.UP * 0.7
	cam.look_at(mid)
	if &"hurt" in c:
		var h: Node = c.get(&"hurt")
		seed(9)
		h.call(&"dent", Vector3(-0.2, 0, -1), 0.24)
		h.call(&"dent", Vector3(0.5, 0, -0.9), 0.20)
		h.call(&"dent", Vector3(1, 0, 0.1), 0.16)
	RenderingServer.render_loop_enabled = true
	for i in 45:
		c.drive.running = true
		await get_tree().process_frame
	await _shot("wreck", 1)


func _water() -> void:
	var lake := rj.terrain.lake_at
	var at := lake + Vector2(RojanTerrain.LAKE_RADIUS * 0.8, 0)
	rj.shot_setup({"at": "%f,%f" % [at.x + 14.0, at.y]})
	await _frames(12)
	var top := rj.terrain.water_level(at, 8.0)
	var eye := Vector3(at.x + 9.0, top + 2.6, at.y)
	cam.global_position = eye
	cam.look_at(Vector3(at.x, top, at.y))
	RenderingServer.render_loop_enabled = true
	await _frames(20)
	for i in 6:
		var p := at + Vector2(randf_range(-2, 2), randf_range(-2.5, 2.5))
		GunImpact.land(rj, eye, Vector3(p.x, rj.terrain.height(p.x, p.y), p.y))
		await _frames(2)
	await _shot("water", 1)


## A yard on the player's own land, made of whatever this build can put up.
func _yard() -> void:
	var land: Homestead = rj.land
	var mid := HomesteadRules.AT + Vector2(-6, 2)
	rj.shot_setup({"at": "%f,%f" % [mid.x, mid.y + 14.0]})
	await _frames(12)
	land.claimed = true
	var rows := [["house", 0, -9, 0.0], ["woodpile", 5.3, -9.5, PI * 0.5], ["gate", 0, 6, 0.0], ["bench", -2.6, -5.1, 0.0], ["lamp", 1.7, 4.4, PI], ["lamp", 2.2, -5.4, 0.0],
		["table", -4.6, 0.6, 0.35], ["fire", 4.4, 0.4, 0.0], ["path", 0, 4.5, 0.0], ["path", 0, 1.5, 0.0], ["path", 0, -1.5, 0.0], ["path", 0, -4.5, 0.0]]
	for i in 2:
		rows.append(["wall", 4 + i * 4, 6, 0.0])
		rows.append(["wall", -4 - i * 4, 6, 0.0])
	for i in 4:
		rows.append(["fence", 10, 4 - i * 4, PI * 0.5])
		rows.append(["fence", -10, 4 - i * 4, PI * 0.5])
	var n := 0
	for r: Array in rows:
		n += 1
		if HomesteadRules.BUILDS.has(r[0]):
			land.put_down(r[0], mid + Vector2(r[1], r[2]), r[3], 100 + n)
			land.things[-1].done = int(HomesteadRules.BUILDS[r[0]].work)
			land.show_thing(land.things.size() - 1)
	await _frames(4)
	cam.global_position = _ground(mid + Vector2(5.5, 14.5), 3.6)
	cam.look_at(_ground(mid + Vector2(-0.4, -3.0), 0.7))
	await _shot("yard", 20)
	rj.shot_setup({"at": "%f,%f" % [mid.x, mid.y + 14.0], "weather": "clear", "day": "11", "hour": "19.6"})
	cam.current = true
	cam.look_at(_ground(mid + Vector2(-0.4, -3.0), 0.7))
	await _shot("yard_dusk", 20)
