extends Node
## Many walkers on two region servers in other processes (tools/world_smoke.sh):
## half of them cross the border and back while one cheats; then the east is
## killed and started again, and everyone goes on.

var land := RojanTerrain.new()
var walkers: Array = []                  ## [trip, pos, target, lost]
var args := {}
var fails := 0
var cheat_from := Vector3.INF
var most_seen := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Engine.max_fps = 60
	await get_tree().process_frame
	var n := int(args.get("players", 80))
	var done := [0, 0]
	for i in n:
		_enter(i, done)
	while done[0] < n:
		await get_tree().process_frame
	check(done[1] == n, "%d of %d in the world" % [done[1], n])
	await _walk(26.0)
	var over := walkers.filter(func(w: Array) -> bool: return w[0].crossings > 0).size()
	check(over >= n / 3, "%d walked over the border" % over)
	check(walkers.all(func(w: Array) -> bool: return w[3] == ""), "nobody lost their line")
	check(most_seen > 5, "up to %d others seen at once" % most_seen)
	# walking back from there would take over a minute
	check(cheat_from.is_finite() and absf(walkers[0][1].x) < 150.0, "the one who jumped 500 m was put back")
	print("WORLD_KILL_ME")
	var t := 0.0
	var was_east := {}
	for i in n:
		if walkers[i][0].line and walkers[i][0].line.region == "rojan_east":
			was_east[i] = walkers[i][1]
	while t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var back := [0, 0, 0.0]
	for i: int in was_east:
		_return(i, was_east[i], back)
	while back[0] < was_east.size():
		await get_tree().process_frame
	check(was_east.size() > 0 and back[1] == was_east.size(), "%d of %d came back to the east after it was killed" % [back[1], was_east.size()])
	check(back[2] < WorldServer.FASTEST * (WorldServer.SAVE_EVERY + 3.0), "no more than %.0f m of walking lost" % back[2])
	print("WORLD_SMOKE fails=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("WORLD_%s %s" % ["OK" if ok else "FAIL", what])


func _trip(i: int) -> WorldTrip:
	var t := WorldTrip.new()
	t.name = "W%d_%d" % [i, Time.get_ticks_usec()]
	t.my_key = "user://world_keys/%d.key" % i
	add_child(t)
	return t


func _enter(i: int, done: Array) -> void:
	var t := _trip(i)
	var w: Array = [t, Vector3.ZERO, Vector2.ZERO, ""]
	walkers.append(w)
	t.put.connect(func(p: Vector3) -> void: w[1] = p)
	t.lost.connect(func(why: String) -> void: w[3] = why)
	var why := await t.begin("127.0.0.1", int(args.west), "Walker%d" % i)
	if why == "":
		done[1] += 1
	else:
		print("WORLD_WHY ", why)
	done[0] += 1


## The servers were started with --begin-by-border, as walking there from a
## village takes minutes. Half walk to and fro across it, half beside it.
func _walk(seconds: float) -> void:
	var t := 0.0
	var send := 0.0
	for i in walkers.size():
		var z := 200.0 + (i % 20) * 9.0
		walkers[i][2] = Vector2(70.0 if i % 2 == 0 else -60.0, z)
	while t < seconds:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		send += dt
		var tell := send >= 1.0 / 15.0
		if tell:
			send = 0.0
		for i in walkers.size():
			var w: Array = walkers[i]
			var at := Vector2(w[1].x, w[1].z)
			var to: Vector2 = w[2]
			if at.distance_to(to) < 3.0:
				w[2] = Vector2(-to.x if i % 2 == 0 else (-60.0 if to.x > -45.0 else -30.0), to.y)
			at = at.move_toward(to, 7.0 * dt)
			w[1] = Vector3(at.x, land.height(at.x, at.y), at.y)
			if i == 0 and t > 5.0 and not cheat_from.is_finite():
				cheat_from = w[1]
				w[1] += Vector3(-500, 0, 0)
			if tell:
				w[0].step(w[1], 0.0, 7.0)
				if w[0].line:
					most_seen = maxi(most_seen, w[0].line.others.size())


func _return(i: int, was: Vector3, back: Array) -> void:
	walkers[i][0].queue_free()
	var t := _trip(i)
	for go in 4:
		if await t.begin("127.0.0.1", int(args.east), "Walker%d" % i) == "":
			back[1] += 1
			back[2] = maxf(back[2], t.line.pos.distance_to(was))
			break
	back[0] += 1
