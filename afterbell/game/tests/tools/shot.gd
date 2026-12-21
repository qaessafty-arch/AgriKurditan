extends Node
## Screenshot runner (used with xvfb-run, see tools/screenshot.sh).
##   -- --scene=res://... --out=/path.png --frames=N [--portrait] [--call=method]
## The target scene may define `shot_setup(args: Dictionary)` and is given
## the parsed args before frames are counted.

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("portrait"):
		Screen.force("portrait")
	elif args.has("landscape"):
		Screen.force("landscape")
	get_tree().create_timer(float(args.get("timeout", "240"))).timeout.connect(func():
		push_error("shot timed out"); get_tree().quit(2))
	if args.has("region"):
		Region.region_override = str(args.region)
	# low / medium / high / ultra, not saved; medium unless asked, so a
	# first run's device profile (DeviceProfile) never changes a screenshot
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	var path: String = args.get("scene", "res://scenes/main/main.tscn")
	var scene: Node
	if path.ends_with(".gd"):
		scene = (load(path) as GDScript).new()
	else:
		scene = (load(path) as PackedScene).instantiate()
	add_child(scene)
	if scene.has_method("shot_setup"):
		await scene.shot_setup(args)
	for i in int(args.get("frames", "30")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if args.has("perf"):
		# Scene cost as rendered here. The renderer in CI is a software
		# Vulkan device, so the counts (draw calls, primitives, memory) are
		# meaningful; timings are not and are not printed.
		var enemies := get_tree().get_nodes_in_group(PlayerCombat.COMBATANT_GROUP).filter(func(n: Node) -> bool: return n is Enemy).size()
		var creatures := get_tree().get_nodes_in_group(Creature.GROUP).size()
		print("PERF quality=%s creatures=%d" % [Settings.get_value("graphics/quality"), creatures])
		print("PERF draw_calls=%d primitives=%d objects=%d nodes=%d static_mb=%.1f video_mb=%.1f enemies=%d" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			enemies])
		if "load_ms" in scene:
			var steps: Dictionary = scene.get("load_ms")
			var total := 0.0
			for k: String in steps:
				total += float(steps[k])
			print("PERF load_ms total=%.0f %s" % [total, JSON.stringify(steps)])
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.get("out", "/tmp/shot.png"))
	print("saved ", args.get("out"), " ", img.get_size())
	get_tree().quit()
