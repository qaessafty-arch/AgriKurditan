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
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.get("out", "/tmp/shot.png"))
	print("saved ", args.get("out"), " ", img.get_size())
	get_tree().quit()
