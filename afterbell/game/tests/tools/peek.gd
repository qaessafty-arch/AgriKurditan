extends Node
## Looks over the scripted player's shoulder: the playthrough with the HUD and
## the player's own camera, one picture every so many frames.
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/peek.tscn -- --out=DIR [--every=75] [--most=40] [--quality=medium] mission

var _out := "."
var _every := 75
var _most := 40
var _n := 0
var _taken := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--every="):
			_every = int(a.get_slice("=", 1))
		elif a.begins_with("--most="):
			_most = int(a.get_slice("=", 1))
		elif a.begins_with("--quality="):
			Settings.set_value("graphics/quality", a.trim_prefix("--quality="), false)
	DirAccess.make_dir_recursive_absolute(_out)
	RenderingServer.render_loop_enabled = false
	add_child(preload("res://tests/tools/rojan_playthrough.tscn").instantiate())


func _process(_d: float) -> void:
	_n += 1
	var k := _n % _every
	# a few frames, so that what fades has settled; and now and then one, or what
	# is built piles up in memory unsent
	RenderingServer.render_loop_enabled = k >= _every - 3 or _n % 15 == 0
	if k == 0:
		_take()


func _take() -> void:
	_taken += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [_out, _taken], 0.85)
	if _taken >= _most:
		get_tree().quit()
