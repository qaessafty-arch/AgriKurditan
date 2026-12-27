extends Node
## Where the map stutters while it is crossed: the player is carried along at a
## car's speed and every frame longer than --over ms is told, with what was
## added to the scene in it. --without=Trees,Grass puts parts to sleep, to
## find whose frame it is. Run alone on the machine for numbers to compare.
##   godot --headless --fixed-fps 60 --path game res://tests/tools/spikes.tscn -- [--quality=medium] [--over=25] [--seconds=60] [--without=…]

var _added := {}


func _ready() -> void:
	var a := {"quality": "medium", "over": "25", "seconds": "60", "without": "", "speed": "16"}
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
	for i in 300:
		await get_tree().process_frame
	for part: String in str(a.without).split(",", false):
		rj.get_node(part).process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().node_added.connect(func(n: Node) -> void:
		var top := n
		while top.get_parent() and top.get_parent() != rj:
			top = top.get_parent()
		_added[str(top.name)] = int(_added.get(str(top.name), 0)) + 1)
	var route: Array[Vector2] = []
	for id: String in ["peshmerga_base", "old_village", "north_hamlet", "militia_outpost", "south_hamlet"]:
		route.append(RojanTerrain.PLACES[id].at)
	var at := route[0]
	var leg := 1
	rj.player.set_physics_process(false)
	var ms := PackedFloat32Array()
	var bare := 0                 # frames with no solid ground under the car
	var waits := 0
	var longest := 0              # frames in a row the ground ahead was still being made
	var last := Time.get_ticks_usec()
	for i in int(a.seconds) * 60:
		at = at.move_toward(route[leg], float(a.speed) / 60.0)
		if at.distance_to(route[leg]) < 1.0:
			leg = (leg + 1) % route.size()
		rj.player.global_position = rj.terrain.ground(at) + Vector3.UP * 0.2
		_added.clear()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var t := (now - last) * 0.001
		last = now
		ms.append(t)
		bare += 0 if rj.chunks.is_solid(at.x, at.y) else 1
		waits = 0 if rj.chunks.settled() else waits + 1
		longest = maxi(longest, waits)
		if t > float(a.over):
			print("SPIKE %.0f ms at %d s (%d, %d) added %s" % [t, i / 60, at.x, at.y, _added])
	ms.sort()
	print("SPIKES without=%s middle %.1f ms, 99 of 100 within %.1f, longest %.0f, over 25 ms: %d, over 50 ms: %d of %d" % [a.without, ms[ms.size() / 2],
		ms[int(ms.size() * 0.99)], ms[-1], Array(ms).filter(func(x: float) -> bool: return x > 25.0).size(),
		Array(ms).filter(func(x: float) -> bool: return x > 50.0).size(), ms.size()])
	print("SPIKES at %s m/s: %d frames without solid ground, the ground ready %.1f s after a border at the latest" % [a.speed, bare, longest / 60.0])
	get_tree().quit()
