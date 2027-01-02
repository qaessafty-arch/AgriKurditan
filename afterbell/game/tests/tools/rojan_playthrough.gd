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
##   rides   horse, eagle and off-roader, by touches on the screen alone
## Exits 1 when a route is not reached. Frame times are the machine's own.

const ROUTE_NEAR := 5.0        ## metres from a way point that count as there
const STUCK_LIMIT := 3.0       ## seconds of bumping the footpath may cost (it is meant to be clear)

var rj: Rojan
var failed := false


func _wait(n: int) -> void:
	for f in n:
		await get_tree().process_frame


func _ready() -> void:
	Settings.set_value("graphics/quality", "medium", false)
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
			route.append(line[-1])
			route.append_array(_between_houses(line[-1], v + Vector2(-9, 7)))
			await _walk("wood to square", route, true)
		"square":
			await _walk("hillside to square", [v + Vector2(-150, -90), v + Vector2(-9, 7)], false)
		"meadow":
			await _walk("meadow to wood", [Vector2(-1350, 350), Vector2(-1445, 365)], true)
		"moves":
			await _moves()
		"mission":
			await _mission()
		"medicine":
			await _medicine()
		"fort":
			await _fort()
		"climb":
			await _climb()
		"rides":
			var by_touch := preload("res://tests/tools/rojan_rides_by_touch.gd").new(rj, self)
			await by_touch.play()
			failed = by_touch.bad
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


## The way from `a` to `b` between the houses, as somebody who sees them goes
## (B38: straight at the square scrapes along three walls).
func _between_houses(a: Vector2, b: Vector2) -> PackedVector2Array:
	const STEP := 1.5
	var grid := AStarGrid2D.new()
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(24.0)
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(box.size / STEP))
	grid.cell_size = Vector2.ONE * STEP
	grid.offset = box.position
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var q := PhysicsShapeQueryParameters3D.new()
	var body := SphereShape3D.new()
	body.radius = 0.9
	q.shape = body
	q.exclude = [rj.player.get_rid()]
	var space := rj.player.get_world_3d().direct_space_state
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var c := Vector2i(x, y)
			q.transform.origin = rj.terrain.ground(grid.get_point_position(c)) + Vector3.UP * 1.3
			grid.set_point_solid(c, not space.intersect_shape(q, 1).is_empty())
	var from := Vector2i((a - box.position) / STEP)
	var to := Vector2i((b - box.position) / STEP)
	grid.set_point_solid(from, false)
	grid.set_point_solid(to, false)
	var out := PackedVector2Array()
	var way := grid.get_point_path(from, to)
	for i in range(2, way.size(), 3):
		out.append(way[i])
	out.append(b)
	return out


func _here() -> Vector2:
	return Vector2(rj.player.global_position.x, rj.player.global_position.z)


func _walk(title: String, route: PackedVector2Array, sprint: bool, low := false) -> void:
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
	var limit := int((long / (1.2 if low else 2.5) + 20.0) * 60.0)   # slower than any walk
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
	rj.player.set_crouch(low)
	while used < limit:
		var near := ROUTE_NEAR if next == route.size() - 1 else minf(ROUTE_NEAR, route[next].distance_to(route[next + 1]) * 0.5)
		if _here().distance_to(route[next]) < near:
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
	await _fight("militia_outpost", 3)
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
	await _fight("militia_outpost", 0)
	await _talk("elder")
	print("PLAY mission done=%s, tries lost %d" % [rj.mission.quests.is_done(QuestsRojan.ROAD), rj.mission.tries])
	failed = failed or not rj.mission.quests.is_done(QuestsRojan.ROAD)
	RojanSave.remove()


## The missions before `id` are behind us.
func _after(id: String) -> void:
	for o in QuestsRojan.ORDER:
		if o == id:
			break
		rj.mission.quests.states[o] = {"step": (QuestDB.quest(o).steps as Array).size(), "count": 0, "done": true}
	rj.mission.changed.emit()


## The medicine, without a shot: low along the road to the car, with the
## marksmen awake, the box, away again, and up to the hamlet.
func _medicine() -> void:
	_after(QuestsRojan.MEDICINE)
	await _talk("nurse")
	var box: Vector2 = RojanMission.THINGS.medicine.at
	var from: Vector2 = RojanMission.TRIES[QuestsRojan.MEDICINE].rally
	rj.player.set_crouch(true)
	await _walk("low to the car", _way(from, box + Vector2(1.0, 0.9)), false, true)
	await _step_to(box, 1.1)
	print("PLAY at the car: health %.0f, prompt %s" % [rj.player.stats.health, rj.player.interaction.current])
	var ok := rj.player.interaction.interact()
	await _walk("low away again", _way(box + Vector2(1.0, 0.9), from), false, true)
	var fighting := rj.forces.soldiers.filter(func(s: RojanSoldier) -> bool:
		return is_instance_valid(s) and s.place == "sniper_ridge" and s.target != null).size()
	print("PLAY took the box: %s, health %.0f, %d on the ridge saw us" % [ok, rj.player.stats.health, fighting])
	rj.player.set_crouch(false)
	await _talk("carer")
	await _talk("nurse")
	var done := rj.mission.quests.is_done(QuestsRojan.MEDICINE)
	print("PLAY medicine done=%s" % done)
	failed = failed or not ok or not done


## The fort: up to the rise, the fight, the teacher, and back to tell.
func _fort() -> void:
	_after(QuestsRojan.FORT)
	await _talk("commander")
	await _go_look()
	await _fight("militia_stronghold", 0)
	await _talk("teacher")
	await _talk("commander")
	print("PLAY fort done=%s, tries lost %d" % [rj.mission.done(), rj.mission.tries])
	failed = failed or not rj.mission.done()


func _go_look() -> void:
	await _walk("road to the bend", _way(RojanMission.TRIES[QuestsRojan.FORT].rally, RojanMission.SPOTS.lookout.at), false)
	await _wait(60)
	print("PLAY from the bend: %s" % rj.mission.objective())
	failed = failed or not rj.mission.attacking()


## The whole road up to the fort's gate, past the bend, on foot. A patrol walks
## it: who strolls through them is shot, so they are fought first.
func _climb() -> void:
	await _fight("beat_ridge_road", 0)
	failed = failed or rj.forces.alive("militia", "beat_ridge_road") > 0
	var gate: Vector2 = RojanTerrain.PLACES.militia_stronghold.at + Vector2(-55, 60)
	await _walk("bend to the gate", _way(RojanMission.SPOTS.lookout.at, gate), true)


## Walks straight up to `at`.
func _step_to(at: Vector2, near: float) -> void:
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in 400:
		var d := (at - _here()).normalized()
		rj.rig.yaw = atan2(-d.x, -d.y)
		await get_tree().process_frame
		if _here().distance_to(at) < near:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	await _wait(12)


## The way by road from the bend nearest `from` to the one nearest `to`, and
## off it at the ends.
func _way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	for chain: Array in RojanTerrain.ROADS:
		var pts := PackedVector2Array()
		for p: Variant in chain:
			pts.append(RojanTerrain.PLACES[p].at if p is String else p)
		var fine := PackedVector2Array()
		for i in pts.size() - 1:
			var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 8.0))
			for k in n:
				fine.append(pts[i].lerp(pts[i + 1], float(k) / n))
		if line.is_empty() or _off(fine, from) + _off(fine, to) < _off(line, from) + _off(line, to):
			line = fine
	var a := _nearest(line, from)
	var b := _nearest(line, to)
	var out := PackedVector2Array([from])
	for i in range(a, b, 1 if b >= a else -1):
		out.append(line[i])
	out.append(to)
	return out


static func _off(line: PackedVector2Array, p: Vector2) -> float:
	return line[_nearest(line, p)].distance_to(p)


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


## A spot with a clear line to one of those left at `place`.
func _beside(place: String, otherwise: Vector2) -> Vector2:
	for s in rj.forces.soldiers:
		if not is_instance_valid(s) or not s.is_alive() or s.place != place:
			continue
		for r: float in [40.0, 25.0, 14.0, 7.0]:
			for k in 16:
				var p := Vector2(s.global_position.x, s.global_position.z) + Vector2.from_angle(k * TAU / 16.0) * r
				var eye := rj.terrain.ground(p) + Vector3.UP * 1.5
				var to := s.aim_point() - eye
				if RojanSoldier.clear_terrain(eye, s.aim_point()) and rj.player.firearm._wall_distance(eye, to.normalized(), to.length()) >= to.length() - 1.0:
					return p
	return otherwise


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


## The nearest ground to `at`, round the outpost at `c`, that a person can
## stand on and see one of its militia from: on a steep hillside the player
## slides, and is never still enough to shoot.
func _stand(c: Vector2, at: Vector2) -> Vector2:
	var best := at
	var near := INF
	for r in range(50, 131, 8):
		for k in 90:
			var q := c + Vector2.from_angle(k * TAU / 90.0) * r
			var d := q.distance_to(at)
			if d >= near or not _level(q):
				continue
			var eye := rj.terrain.ground(q) + Vector3.UP * 1.2
			for s in rj.forces.soldiers:
				if is_instance_valid(s) and s.is_alive() and s.place == "militia_outpost" and _sees(eye, s):
					best = q
					near = d
					break
	return best


func _level(q: Vector2) -> bool:
	var h := rj.terrain.height(q.x, q.y)
	for a in 8:
		var o := q + Vector2.from_angle(a * TAU / 8.0) * 1.5
		if absf(rj.terrain.height(o.x, o.y) - h) > 0.8:
			return false
	return true


func _sees(eye: Vector3, s: RojanSoldier) -> bool:
	var d := s.global_position.distance_to(eye)
	return RojanSoldier.clear_terrain(eye, s.aim_point()) \
			and rj.player.firearm._wall_distance(eye, (s.aim_point() - eye).normalized(), d) >= d - 1.0


## Fights the outpost with the rifle's own scope, spread, reload and the
## player's own health, until `leave` of the squad are left: shoots from the
## southern edge, goes below the western bank when hurt, and comes back when
## whole, as a careful player would. Where it falls, it tries again.
func _fight(place: String, leave: int) -> void:
	var c: Vector2 = RojanForces.place_of(place).at
	var post := c + Vector2(0, 90)
	var cover := c + Vector2(-60, 5)
	var ring := 90.0
	if place == "militia_stronghold":   # from outside the walls, through the gate and over them
		post = c + Vector2(-62, 62)
		cover = c + Vector2(-130, 190)
		ring = 80.0
	if place == "militia_outpost":
		post = _stand(c, post)
	var p := rj.player
	var gun := p.firearm
	var t := 0
	var fired := gun.shots
	var lost := rj.mission.tries
	var hiding := false
	_go(post)
	while rj.forces.alive("militia", place) > leave and t < 60 * 240:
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
			if not is_instance_valid(s) or not s.is_alive() or s.place != place:
				continue
			var d := s.global_position.distance_to(p.global_position)
			var eye := p.global_position + Vector3.UP * 1.5
			if d < near and RojanSoldier.clear_terrain(eye, s.aim_point()) \
					and gun._wall_distance(eye, (s.aim_point() - eye).normalized(), d) >= d - 1.0:
				best = s
				near = d
		if best == null:
			if t % 120 == 0:   # nobody in view from here: walk the edge
				if place == "militia_stronghold" and t % 60 == 0:   # go in after whoever is left
					post = _beside(place, post)
					_go(post)
					continue
				if place == "militia_outpost":
					post = _stand(c, post)
				else:
					post = c + Vector2.from_angle(t / 300.0) * ring
				_go(post)
			continue
		gun.set_scoped(true)
		var cam := get_viewport().get_camera_3d()
		# as a player does: ahead of a runner, and over for the fall
		var way := best.aim_point() - cam.global_position
		var speed := Bullets.speed_of(gun.gun.id)
		var to := way + Vector3(best.velocity.x, 0.0, best.velocity.z) * way.length() / speed
		to += Vector3.UP * way.length() * tan(RojanScope.fall_angle(way.length(), speed))
		rj.rig.yaw = atan2(-to.x, -to.z)
		rj.rig.pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		if gun.gun.can_fire() and (-cam.global_basis.z).angle_to(to) < 0.004:
			gun.shoot()
	gun.set_scoped(false)
	p.set_crouch(false)
	for s in rj.forces.soldiers:
		if is_instance_valid(s) and s.is_alive() and s.place == place and leave == 0:
			print("PLAY still up: %s at %s of the middle, %.1f m above it, health %.0f" % [s.role, Vector2(s.global_position.x, s.global_position.z) - c,
				s.global_position.y - rj.terrain.height(c.x, c.y), s.health])
	print("PLAY fight: %d left after %.0f s, %d rounds, health %.0f, fell %d times" % [rj.forces.alive("militia", place),
		t / 60.0, gun.shots - fired, p.stats.health, rj.mission.tries - lost])
	failed = failed or rj.forces.alive("militia", place) > leave
