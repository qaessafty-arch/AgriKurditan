extends Node
## A scripted player on the Rojan map (tools/rojan_playthrough.sh): walks
## the real routes with the real controls and reports whether each was
## reached, how long the player was stuck or in the air, and the longest
## frame. One part a process, so the parts run side by side:
##   trail   from the village wood along the footpath to the village square
##   square  from the hillside through the lanes to the square
##   meadow  a sprint across the meadow into the big wood
##   moves   how soon a jump, a run and a stop answer
##   save    what a save and reload keep (known to lose Rojan's state until
##           it has its own save file: stage 4 of the plan)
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
		"save":
			await _save()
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


## Reports only: Rojan does not save yet (plan, stage 4).
func _save() -> void:
	rj.wildlife.carried["hare"] = 2
	rj.wildlife.hand_in()
	var before := rj.wildlife.delivered_count()
	Campaign.save_to_disk()
	rj.queue_free()
	await _wait(5)
	Campaign.load_from_disk()
	await _open()
	var after := rj.wildlife.delivered_count()
	print("PLAY save: game handed in %d before, %d after a reload%s" % [before, after, "" if after == before else " (KNOWN GAP, stage 4)"])
