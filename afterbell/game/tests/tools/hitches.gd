extends Node
## Finds what the frames were busy with that the device test calls hitches:
## goes to its stops, walks and looks about, and tells the frames in which the
## renderer had to make pipelines (a phone stands still for that) or that took
## longer than --over ms, and what joined the scene since the last picture.
##   godot --fixed-fps 60 --path game --resolution 320x180 --rendering-method mobile res://tests/tools/hitches.tscn -- [--quality=high] [--phone=1] [--over=60] [--seconds=20] [--draw=10] [--sight=0]

const PIPES := {"canvas": Performance.PIPELINE_COMPILATIONS_CANVAS, "mesh": Performance.PIPELINE_COMPILATIONS_MESH,
	"surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}

var _added := {}


func _ready() -> void:
	var a := {"quality": "high", "over": "60", "seconds": "20"}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(a.quality), false)
	Settings.as_phone = a.has("phone")
	Campaign.world.day = 1
	RojanSave.on = false
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	RojanFirstSight.on = a.get("sight", "1") == "1"
	LoadPacer.begin()                        # as SceneLoader does: behind the loading screen
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	LoadPacer.end()
	for i in 120:
		await get_tree().process_frame
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is GeometryInstance3D:
			var top := n as Node
			while top.get_parent() and top.get_parent() != rj and top.get_parent() != get_tree().root:
				top = top.get_parent()
			var k := "%s/%s/%s" % [top.name, n.get_parent().name, str(n.name).rstrip("0123456789@")]
			_added[k] = int(_added.get(k, 0)) + 1)
	# its own clock is the wall's; here a frame is a sixtieth, however long it took
	var test := RojanPerfTest.new().setup(rj)
	rj.add_child(test)
	test.set_process(false)
	var every := int(a.get("draw", "1"))     # a picture only every so many frames: a machine without a graphics card
	var pipes := _pipes()
	var i := 0
	var stood := 0                           # pictures that had to wait for a pipeline
	for stop in RojanPerfTest.PLACES.size():
		if stop > 0:
			test._next()
		for f in int((float(a.seconds) + 5.0) * 60.0):
			i += 1
			# a walk with turns, the camera going round
			rj.player.move_override = Vector2(sin(i * 0.011), -1.0).normalized()
			rj.rig.yaw += 0.006
			RenderingServer.render_loop_enabled = i % every == 0
			var t0 := Time.get_ticks_usec()
			await get_tree().process_frame
			var t := (Time.get_ticks_usec() - t0) * 0.001
			if i % every != 0 and t < float(a.over):
				continue
			var p := _pipes()
			var made := {}
			for k: String in p:
				if p[k] != pipes[k]:
					made[k] = p[k] - pipes[k]
			pipes = p
			if (every == 1 and t > float(a.over)) or made.keys().any(func(k: String) -> bool: return k != "special"):
				print("HITCH stop %d at %5.1f s, %4.0f ms, pipelines %s, new %s" % [stop + 1, f / 60.0 - 5.0, t, made, _added])
			stood += int(made.has("draw") or made.has("surface"))
			_added.clear()
	print("HITCH in all %d pictures waited for a pipeline" % stood)
	get_tree().quit()


func _pipes() -> Dictionary:
	var out := {}
	for k: String in PIPES:
		out[k] = int(Performance.get_monitor(PIPES[k]))
	return out

