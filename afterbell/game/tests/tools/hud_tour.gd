extends Node
## The HUD in each of its presets, over the Rojan map:
##   tests/tools/hud_tour.tscn -- --out=/dir --touch=on|off [--lang=ckb] [--only=combat,...]
## The states are set through the game's own events, as in play; the values
## in the pictures are made up and say nothing about balance.

const ALL := ["start", "exploration", "combat", "low", "stealth", "driving", "horseback", "cinematic", "multiplayer", "notice", "settings"]

var rj: Rojan
var out := "/tmp"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	out = str(args.get("out", "/tmp"))
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	Settings.set_value("ui/touch_controls", str(args.get("touch", "off")), false)
	if args.has("lang"):
		LangTable.missed = {}
		Settings.set_value("ui/language", str(args.lang), false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.world.hour = 11.0
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await _wait(60)
	rj.hud.toast("", 0.01)
	await _wait(20)
	var only: PackedStringArray = str(args.only).split(",") if args.has("only") else PackedStringArray(ALL)
	for v in only:
		await _view(v)
	if LangTable.missed is Dictionary:
		print("MISSED ", JSON.stringify((LangTable.missed as Dictionary).keys()))
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## What was news is long past, and the fades are over.
func _rest() -> void:
	var d := rj.hud.director
	d._news.clear()
	d._fight_until = 0
	d.refresh()
	await get_tree().create_timer(0.6).timeout


func _view(v: String) -> void:
	var hud := rj.hud
	var d := hud.director
	Settings.set_value("ui/hud_mode", "auto", false)
	match v:
		"start":
			d.show_all()
		"exploration":
			await _rest()
		"combat":
			await _rest()
			Events.player_vitals_changed.emit(0.72, 0.6, 1.0)
			hud.set_firearm(3, 5, 0.0)
		"low":
			Events.player_vitals_changed.emit(0.22, 0.4, 1.0)
			hud.set_firearm(1, 5, 0.0)
		"stealth":
			Events.player_vitals_changed.emit(1.0, 1.0, 1.0)
			hud.set_firearm(5, 5, 0.0)
			Events.crouch_changed.emit(true)
			await _rest()
			Events.interaction_prompt_changed.emit("Take the medicine")
		"driving", "horseback":
			Events.interaction_prompt_changed.emit("")
			Events.crouch_changed.emit(false)
			if v == "driving":
				hud.set_ride({"words": {"shoot": "GO", "attack": "BRAKE"}})
				Events.ride_changed.emit({"title": "Pickup", "mode": "Road", "speed": 46.0, "top": 130.0, "rev": 0.56, "flat": [false, false, true, false], "health": 0.62, "gear": "3", "chips": [["Engine", true], ["Lights", true], ["Handbrake", false]], "words": {"shoot": "GO", "attack": "BRAKE"}})
			else:
				Events.ride_changed.emit({"title": "Horse", "mode": "Canter", "speed": 27.0, "top": 48.0, "health": 1.0, "stamina": 0.7, "chips": [["Walk", false], ["Trot", false], ["Canter", true], ["Gallop", false]], "words": {"jump": "LEAP", "sprint": "GAIT", "shoot": "SHOOT", "reload": "RELOAD"}})
			await _rest()
		"cinematic":
			Events.ride_changed.emit({})
			Settings.set_value("ui/hud_mode", "cinematic", false)
			await _rest()
		"multiplayer":
			Settings.set_value("ui/hud_mode", "multiplayer", false)
			await _rest()
		"notice":
			Events.ride_changed.emit({})
			await _rest()
			Events.mission_notice.emit("Mission", MissionBook.title_done(QuestsRojan.ROAD))
		"settings":
			var s := SettingsPanel.new()
			SettingsPanel.last_tab = SettingsPanel.sections().map(func(x: Array) -> String: return x[0]).find("HUD")
			s.theme = UITheme.build(1.0)
			s.custom_minimum_size = Vector2(900, 640)
			s.position = Vector2(190, 40)
			hud.add_child(s)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v])
	print("TOUR %s %s: %d drawn over the game" % [v, d.mode, get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	if v == "settings":
		hud.get_child(-1).queue_free()
