extends Node
## What each part of the Rojan map costs the processor in a frame, without a
## picture: the player stands in the three places of PRODUCTION_RULES part 6 and
## walks on the spot; then one part after another is put to sleep and the
## frame is measured again. The difference is that part's cost.
##   godot --headless --fixed-fps 60 --path game res://tests/tools/frame_cost.tscn -- [--quality=medium] [--place=old_village] [--frames=150]
## Numbers belong to the machine that made them and only compare with its own.

const STAND := {"old_village": Vector2(9.0, 11.0), "pasture_hamlet": Vector2(21.0, 19.0), "peshmerga_base": Vector2(9.0, 9.0)}


func _ready() -> void:
	var a := {"quality": "medium", "frames": "150", "place": ""}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(a.quality), false)
	Campaign.world.day = 1
	Campaign.world.hour = 11.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	rj.weather_override = "clear"
	var n := int(a.frames)
	for place: String in STAND:
		if a.place != "" and place != a.place:
			continue
		var c: Vector2 = RojanTerrain.PLACES[place].at + STAND[place]
		rj.player.global_position = rj.terrain.ground(c) + Vector3.UP * 0.3
		rj.chunks.build_all_now(rj.player.global_position)
		for i in 300:
			await get_tree().process_frame
		var parts: Array[Node] = []
		for kid in rj.get_children():
			if kid != rj.player and not (kid is Camera3D or kid is Light3D or kid is WorldEnvironment):
				parts.append(kid)
		print("COST %s whole frame %.2f ms, nodes %d" % [place, await _frame(n), get_tree().get_node_count()])
		var rows := []
		for kid in parts:
			# off, on, off, on: what drifts meanwhile falls out
			var gain := 0.0
			for turn in 2:
				var on := await _frame(int(n / 5.0))
				var was := kid.process_mode
				kid.process_mode = Node.PROCESS_MODE_DISABLED
				gain += on - await _frame(int(n / 5.0))
				kid.process_mode = was
			rows.append([gain * 0.5, kid.name])
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for r: Array in rows.slice(0, 9):
			print("COST %s   %-22s %.2f ms" % [place, r[1], r[0]])
	get_tree().quit()


## The middle frame's length, ms (run with --fixed-fps 60: one physics step a frame).
func _frame(n: int) -> float:
	var t := PackedFloat32Array()
	for i in 4:
		await get_tree().process_frame
	var last := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		t.append((now - last) * 0.001)
		last = now
	t.sort()
	return t[t.size() / 2]
