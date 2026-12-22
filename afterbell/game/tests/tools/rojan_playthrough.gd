extends Node
## A scripted player on the Rojan map (tools/rojan_playthrough.sh): walks
## the real routes with the real controls and reports whether each was
## reached, how long the player was stuck or in the air, and the longest
## frame. One part a process, so the parts run side by side:
##   trail   from the village wood along the footpath to the village square
##   square  from the hillside through the lanes to the square
##   meadow  a sprint across the meadow into the big wood
##   moves   how soon a jump, a run and a stop answer
##   mission the first mission: talk, fight with the rifle, save half way,
##           load, finish and report back
## Exits 1 when a route is not reached. Frame times are the machine's own.

const ROUTE_NEAR := 5.0        ## metres from a way point that count as there
const STUCK_LIMIT := 3.0       ## seconds of bumping the footpath may cost (it is meant to be clear)

var rj: Rojan
var failed := false


func _wait(n: int) -> void:
	for f in n:
		await get_tree().process_frame


func _ready() -> void:
	Settings.set_value("graphics/preset", "medium")
	Campaign.new_campaign()
	Campaign.world.hour = 10.0
	await _open()
	var v: Vector2 = RojanTerrain.PLACES.old_village.at
	var part: String = OS.get_cmdline_user_args()[-1] if not OS.get_cmdline_user_args().is_empty() else "trail"
	match part:
		"trail":
			# from the path's far side, in the wood, home by the meadow
			var line: PackedVector2Array = RojanTrails.lines()[0]
			var route := PackedVector2Array()
			for i in range(_nearest(line, Vector2(-1414, -590)), line.size(), 3):
				route.append(line[i])
			route.append_array([line[-1], v + Vector2(-9, 7)])
			await _walk("wood to square", route, true)
		"square":
			await _walk("hillside to square", [v + Vector2(-150, -90), v + Vector2(-9, 7)], false)
		"meadow":
			await _walk("meadow to wood", [Vector2(-1350, 350), Vector2(-1445, 365)], true)
		"moves":
			await _moves()
		"mission":
			await _mission()
	get_tree().quit(1 if failed else 0)


func _open() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await _wait(20)


static func _nearest(line: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in line.size():
		if line[i].distance_to(p) < line[best].distance_to(p):
			best = i
	return best


func _here() -> Vector2:
	return Vector2(rj.player.global_position.x, rj.player.global_position.z)


func _walk(title: String, route: PackedVector2Array, sprint: bool) -> void:
	var g := rj.terrain.ground(route[0])
	rj.chunks.build_all_now(g)
	rj.scatter.build_all_now(g)
	rj.trees.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.3)
	rj.rig.snap()
	await _wait(30)
	var long := 0.0
	for i in route.size() - 1:
		long += route[i].distance_to(route[i + 1])
	var limit := int((long / 2.5 + 20.0) * 60.0)   # slower than any walk
	var stuck := 0
	var air := 0
	var used := 0
	var worst := 0.0
	var next := 1
	var last := _here()
	var walls := []           # what was bumped into, and stepped round
	var held := 0             # frames against something
	var aside := 0            # frames left of stepping round it
	var side := 1.0
	Input.action_press(InputActions.MOVE_FORWARD)
	rj.player.sprint_toggled = sprint
	while used < limit:
		if _here().distance_to(route[next]) < ROUTE_NEAR:
			next += 1
			if next >= route.size():
				break
		var d := (route[next] - _here()).normalized()
		if aside > 0:
			d = d.rotated(side * 1.35)
			aside -= 1
		rj.rig.yaw = atan2(-d.x, -d.y)
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		used += 1
		if _here().distance_to(last) < 0.01:
			stuck += 1
			held += 1
			if held == 12:   # as a person would: step round, the other way next time
				held = 0
				aside = 50 + 25 * walls.size()
				side = -side
				walls.append(Vector2i(_here()))
		else:
			held = 0
		if not rj.player.is_on_floor():
			air += 1
		last = _here()
	Input.action_release(InputActions.MOVE_FORWARD)
	rj.player.sprint_toggled = false
	var reached := next >= route.size()
	failed = failed or not reached or (title.begins_with("wood") and stuck / 60.0 > STUCK_LIMIT)
	print("PLAY %s: reached=%s, %.0f m in %.0f s, stuck %.1f s at %s, in the air %.1f s, longest frame %.0f ms" % [
		title, reached, long, used / 60.0, stuck / 60.0, walls, air / 60.0, worst])


func _moves() -> void:
	var p := rj.player
	var y0 := p.global_position.y
	p.request_jump()
	var f := 0
	while p.global_position.y < y0 + 0.05 and f < 60:
		f += 1
		await get_tree().process_frame
	print("PLAY jump lifts after %d frames" % f)
	failed = failed or f >= 10
	await _wait(90)
	Input.action_press(InputActions.MOVE_FORWARD)
	f = 0
	while Vector2(p.velocity.x, p.velocity.z).length() < 4.0 and f < 120:
		f += 1
		await get_tree().process_frame
	print("PLAY running at 4 m/s after %d frames" % f)
	failed = failed or f >= 30
	await _wait(30)
	Input.action_release(InputActions.MOVE_FORWARD)
	f = 0
	while Vector2(p.velocity.x, p.velocity.z).length() > 0.2 and f < 120:
		f += 1
		await get_tree().process_frame
	print("PLAY stopped after %d frames" % f)
	failed = failed or f >= 30


## The whole mission as a person would: talk, fight the outpost with the
## rifle, save half way, load, finish, report back. Only the long roads
## between places are skipped.
func _mission() -> void:
	RojanSave.path = "user://playthrough_rojan.json"
	RojanSave.remove()
	rj.queue_free()
	await _wait(5)
	RojanSave.on = true
	await _open()
	await _talk("elder")
	await _talk("commander")
	print("PLAY mission: %s" % rj.mission.objective())
	var c: Vector2 = RojanTerrain.PLACES.militia_outpost.at
	await _fight(c, 3)
	var left := rj.forces.alive("militia", "militia_outpost")
	rj.saver.save()
	print("PLAY car stands %.0f m from the ground it was left on" % absf(rj.car.global_position.y - rj.terrain.height(rj.car.global_position.x, rj.car.global_position.z)))
	rj.queue_free()
	await _wait(5)
	RojanSave.resume = true
	await _open()
	var after := rj.forces.alive("militia", "militia_outpost")
	print("PLAY saved with %d militia left, loaded with %d, %s" % [left, after, "attacking" if rj.mission.attacking() else "NOT attacking"])
	failed = failed or after != left or not rj.mission.attacking()
	await _fight(c, 0)
	await _talk("elder")
	print("PLAY mission done=%s, tries lost %d" % [rj.mission.done(), rj.mission.tries])
	failed = failed or not rj.mission.done()
	RojanSave.remove()


func _go(at: Vector2) -> void:
	var g := rj.terrain.ground(at)
	rj.chunks.build_all_now(g)
	rj.scatter.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	rj.rig.snap()


## Walks the last metres up to `id` and presses the action button.
func _talk(id: String) -> void:
	var p: RojanPerson = rj.mission.people[id]
	var at := Vector2(p.position.x, p.position.z)
	var front := Vector2(sin(p._home_yaw), cos(p._home_yaw))
	_go(at + front * 9.0)
	await _wait(40)
	rj.rig.yaw = atan2(front.x, front.y)
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in 300:
		await get_tree().process_frame
		if _here().distance_to(at) < 1.6:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	await _wait(10)
	var ok := rj.player.interaction.interact()
	await _read()
	print("PLAY talked to the %s: %s" % [id, ok])
	failed = failed or not ok


func _read() -> void:
	var box := rj.hud.dialogue
	for i in 400:
		if not box.is_open():
			break
		box._cooldown = 0.0
		if box.has_choices():
			box.pick(0)
		else:
			box.advance()
		await get_tree().process_frame


## Fights the outpost with the rifle's own scope, spread, reload and the
## player's own health, until `leave` of the squad are left: shoots from the
## southern edge, goes below the western bank when hurt, and comes back when
## whole, as a careful player would. Where it falls, it tries again.
func _fight(c: Vector2, leave: int) -> void:
	var post := c + Vector2(0, 90)
	var cover := c + Vector2(-60, 5)
	var p := rj.player
	var gun := p.firearm
	var t := 0
	var fired := gun.shots
	var lost := rj.mission.tries
	var hiding := false
	_go(post)
	while rj.forces.alive("militia", "militia_outpost") > leave and t < 60 * 240:
		await get_tree().physics_frame
		t += 1
		if rj.hud.dialogue.is_open():
			await _read()
			await _wait(4)
			_go(post)
			continue
		if rj.is_down():
			continue
		if hiding:
			if p.stats.health >= p.stats.max_health - 1.0:
				hiding = false
				_go(post)
			continue
		if p.stats.health < 45.0:
			hiding = true
			_go(cover)
			continue
		if p.velocity.length() < 0.2:
			p.set_crouch(true)
		if _here().distance_to(post) > 25.0:
			_go(post)
		var best: RojanSoldier = null
		var near := INF
		for s in rj.forces.soldiers:
			if not is_instance_valid(s) or not s.is_alive() or s.place != "militia_outpost":
				continue
			var d := s.global_position.distance_to(p.global_position)
			var eye := p.global_position + Vector3.UP * 1.5
			if d < near and RojanSoldier.clear_terrain(eye, s.aim_point()) \
					and gun._wall_distance(eye, (s.aim_point() - eye).normalized(), d) >= d - 1.0:
				best = s
				near = d
		if best == null:
			if t % 120 == 0:   # nobody in view from here: walk the edge
				post = c + Vector2.from_angle(lerpf(0.9, 2.0, fposmod(t / 600.0, 1.0))) * 90.0
				_go(post)
			continue
		gun.set_scoped(true)
		var cam := get_viewport().get_camera_3d()
		var to := best.aim_point() - cam.global_position
		rj.rig.yaw = atan2(-to.x, -to.z)
		rj.rig.pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		if gun.gun.can_fire() and (-cam.global_basis.z).angle_to(to) < 0.006:
			gun.shoot()
	gun.set_scoped(false)
	p.set_crouch(false)
	print("PLAY fight: %d left after %.0f s, %d rounds, health %.0f, fell %d times" % [rj.forces.alive("militia", "militia_outpost"),
		t / 60.0, gun.shots - fired, p.stats.health, rj.mission.tries - lost])
	failed = failed or rj.forces.alive("militia", "militia_outpost") > leave
