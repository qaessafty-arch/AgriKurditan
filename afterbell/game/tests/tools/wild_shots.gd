extends Node
## Pictures of the wild as the player meets it, on the real map with the HUD:
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/wild_shots.tscn -- --out=DIR [--only=stag,bear,glasses,tracks,journal] [--hour=8] [--weather=clear] [--day=11]
var rj: Rojan
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.as_phone = args.has("phone")
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	RojanSave.on = false
	RojanFilm.on = false
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	print("WILD map %d s" % [Time.get_ticks_msec() / 1000])
	await get_tree().process_frame
	for what: String in str(args.get("only", "stag,billy,ram,boar,fox,bear,wolf,glasses,tracks,journal")).split(","):
		await _shoot(what)
	print("WILD done")
	get_tree().quit()


func _shoot(what: String) -> void:
	var sp: String = {"glasses": "billy", "tracks": "boar", "journal": "doe"}.get(what, what)
	var a: RojanAnimal = rj.wildlife.animals.filter(func(x: RojanAnimal) -> bool: return x.species == sp and not x.young and x.is_alive())[int(args.get("n", "0"))]
	var at := Vector2(a.home.x, a.home.z)
	var off := 110.0 if what == "glasses" else 9.0
	var from := at + Vector2(off, 0.0).rotated(float(args.get("round", "0.9")))
	rj.shot_setup({"at": "%d,%d" % [from.x, from.y], "yaw": "0", "weather": str(args.get("weather", "clear")), "day": str(args.get("day", "11")), "hour": str(args.get("hour", "8"))})
	for c in rj.get_children():
		if c is Camera3D:
			(c as Camera3D).current = false
	rj.rig.camera.current = true
	rj.hud.visible = true
	var p := rj.player
	p.set_crouch(true)
	for x in rj.wildlife.animals:
		if x.herd == a.herd and (x == a or a.herd != ""):
			x.set_physics_process(false)          # it stays for its picture
	for i in 40:
		await get_tree().process_frame
	a.body.mood = HerdBody.Mood.GRAZE if what in ["stag", "ram"] else HerdBody.Mood.LOOK
	a.facing = Vector3(-(from - at).y, 0.0, (from - at).x).normalized()
	a.body.rotation.y = atan2(a.facing.x, a.facing.z)
	for i in 50:
		a.body.step(1.0 / 30.0, 0.0, 0.0, rj.terrain.height)
	var to := a.global_position - p.global_position
	rj.rig.yaw = atan2(-to.x, -to.z)
	rj.rig.pitch = -10.0
	p.facing = Vector3(to.x, 0, to.z).normalized()
	rj.rig.snap()
	if what == "glasses":
		rj.glasses.raise(true)
	if what == "tracks":
		rj.wildlife.journal.xp = 50.0
		rj.tracks.lay_trail(a, RojanTracks.now_hours())
		for i in 4:
			rj.tracks.put(RojanTracks._flat(p.global_position) + Vector2(to.x, to.z).normalized() * (1.5 + i * 1.3), ["boar", "boar", "dug", "boar"][i], "boar", Vector2(to.x, to.z).normalized(), RojanTracks.now_hours() - 1.0, a.herd)
		rj.rig.pitch = -38.0
		rj.tracks.toggled = true
	var page: Control
	if what == "journal":
		var j := rj.wildlife.journal
		for i in 7:
			j.read_sign("doe", "deer")
			j.read_sign("boar", "boar")
		for d: String in ["feed", "drink", "rest", "run"]:
			j.watched("doe", 12.0, d)
		j.watched("bear", 14.0, "warn")
		j.watched("bear", 4.0, "feed")
		page = JournalPanel.new().setup(rj)
		var layer := CanvasLayer.new()
		layer.layer = 30
		add_child(layer)
		page.theme = UITheme.build(1.0)
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(page)
	for i in 45:
		if what == "glasses":
			var d := (a.aim_point() - rj.rig.camera.global_position)
			rj.rig.yaw = atan2(-d.x, -d.z)
			rj.rig.pitch = rad_to_deg(asin(d.normalized().y))
		RenderingServer.render_loop_enabled = i > 43
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.get("out", "."), what])
	print("WILD %s %s at %d s" % [what, a.global_position.round(), Time.get_ticks_msec() / 1000])
	RenderingServer.render_loop_enabled = false
	rj.glasses.raise(false)
	rj.tracks.toggled = false
