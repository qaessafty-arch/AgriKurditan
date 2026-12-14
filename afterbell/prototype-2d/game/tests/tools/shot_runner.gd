extends Node
## Visual check helper: loads a scene, optionally drives the player, and
## saves screenshots. Used by tools/screenshot.sh; not part of the game.
##
##   godot res://tests/tools/shot_runner.tscn -- --scene=world --out=/tmp/a.png
##        [--frames=90] [--move=1,0] [--move_frames=60] [--touch=on] [--pause]

var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("touch"):
		Settings.set_value("ui/touch_controls", args["touch"], false)
	if args.has("lang"):
		Settings.set_value("game/language", args["lang"], false)
	var scene_path := "res://scenes/world/world.tscn" if args.get("scene", "world") == "world" else "res://scenes/title/title.tscn"
	var scene: Node = load(scene_path).instantiate()
	add_child(scene)
	var frames := int(args.get("frames", "90"))
	var player: Player = scene.get("player") if scene.get("player") != null else null
	if player and args.has("spawn"):
		var p: PackedStringArray = str(args["spawn"]).split(",")
		player.global_position = Vector2(float(p[0]), float(p[1])) * 64.0
		scene.camera.snap_to_target()
	if player and args.has("move"):
		var m: PackedStringArray = str(args["move"]).split(",")
		player.input_override = Vector2(float(m[0]), float(m[1]))
		for i in int(args.get("move_frames", "60")):
			await get_tree().physics_frame
		player.input_override = Vector2.ZERO
	if args.has("interact") and player:
		player.try_interact()
	for i in frames:
		await get_tree().process_frame
	if args.has("pause") and scene.has_method("open_pause"):
		scene.open_pause()
		for i in 10:
			await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.get("out", "user://shot.png"))
	print("saved ", args.get("out", ""), " ", img.get_size())
	get_tree().quit()
