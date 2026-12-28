extends Node3D
## The driving controls over a plain hillside colour, without the map:
##   xvfb-run godot --path game --resolution 1280x720 res://tests/tools/pad_shots.tscn -- --out=DIR [--lang=ckb]
## One picture for each way of steering and the settings page.

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("ui/touch_controls", "on", false)
	Settings.set_value("ui/language", str(args.get("lang", "en")), false)
	Lang.use(str(args.get("lang", "en")))
	RenderingServer.set_default_clear_color(Color(0.42, 0.42, 0.28))
	var cam := Camera3D.new()
	add_child(cam)
	var hud := HUD.new()
	add_child(hud)
	var c := Car.make("offroader") as Offroader
	c.freeze = true
	c.visible = false
	add_child(c)
	c.drive.running = true
	c.feel.share = -0.6
	var tag := "%dx%d_%s" % [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y, args.get("lang", "en")]
	for way: String in ["wheel", "arrows", "tilt", "stick"]:
		Settings.set_value("controls/drive_steer", way, false)
		hud.set_ride({})
		var s := c.hud_state(14.0)
		s.mode = "Road"
		Events.ride_changed.emit(s)
		await _shot("%s/%s_%s.png" % [args.get("out", "."), way, tag])
	hud.visible = false
	SettingsPanel.last_tab = SettingsPanel.sections().map(func(x: Array) -> String: return x[0]).find("Driving")
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := SettingsPanel.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 30)
	await _shot("%s/settings_%s.png" % [args.get("out", "."), tag])
	get_tree().quit()


func _shot(path: String) -> void:
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
