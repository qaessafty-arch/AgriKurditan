extends Node
## Every screen of the interface, photographed and measured, for the
## before and after of UI work:
##   tests/tools/ui_tour.tscn -- --out=DIR --touch=on|off [--part=menus|rojan|loadout] [--lang=ckb]
## Beside each picture it prints what a ruler says: buttons that lie over
## each other or over words, anything outside the safe area, targets under
## the size a thumb needs (MIN_TARGET), and letters under MIN_TEXT.

const MIN_TARGET := 48.0
const MIN_TEXT := 16

var out := "user://"
var only := ""
var _n := 0


func _ready() -> void:
	RojanSave.on = false
	Campaign.autosave_enabled = false
	Campaign.save_path = "user://ui_tour_campaign.json"
	Campaign.new_campaign()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--part="):
			only = a.trim_prefix("--part=")
		elif a.begins_with("--touch="):
			Settings.set_value("ui/touch_controls", a.trim_prefix("--touch="), false)
		elif a.begins_with("--lang="):
			Settings.set_value("ui/language", a.trim_prefix("--lang="), false)
			Settings.apply()
	Settings.set_value("graphics/quality", "medium", false)
	get_viewport().scaling_3d_scale = 0.6
	for part: String in ["menus", "loadout", "rojan", "map", "pack"]:
		if only == "" or only == part:
			await call("_" + part)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ticks(n: int) -> void:
	Engine.max_physics_steps_per_frame = 8
	for i in n:
		await get_tree().physics_frame


func _shot(id: String, root: Node) -> void:
	await _wait(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, _n, id])
	_n += 1
	_measure(id, root)


func _measure(id: String, root: Node) -> void:
	var safe := Screen.safe_rect()
	var words: Array = []
	var discs: Array[TouchControl] = []
	var small := 0
	var tiny := 0
	for n: Node in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.05 or c.self_modulate.a < 0.05:
			continue
		if c is TouchControl:
			discs.append(c)
			if c is TouchButton and (c as TouchButton).radius * 2.0 < MIN_TARGET:
				print("UI %s: small target %s %.0f" % [id, (c as TouchControl).layout_id, (c as TouchControl).radius * 2.0])
		elif c is Label and (c as Label).text != "":
			var l := c as Label
			words.append([l, l.get_global_rect()])
			if l.get_theme_font_size(&"font_size") < MIN_TEXT:
				tiny += 1
			if l.get_visible_line_count() < l.get_line_count() or (l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.clip_text):
				print("UI %s: cut words '%s'" % [id, l.text.left(30)])
		elif c is BaseButton:
			var s := c.get_global_rect().size
			if s.y < MIN_TARGET or s.x < MIN_TARGET:
				small += 1
			if not get_viewport().get_visible_rect().grow(1).encloses(c.get_global_rect()) and not _scrolled(c):
				print("UI %s: off the screen '%s'" % [id, str(c.get("text"))])
	for i in discs.size():
		var a := discs[i]
		var ar := Rect2(a.center() - Vector2.ONE * a.radius, Vector2.ONE * a.radius * 2.0)
		if not safe.encloses(ar):
			print("UI %s: outside the safe area %s" % [id, a.layout_id])
		for k in range(i + 1, discs.size()):
			var gap := a.center().distance_to(discs[k].center()) - a.radius - discs[k].radius
			if gap < 0.0:
				print("UI %s: %s over %s by %.0f" % [id, a.layout_id, discs[k].layout_id, -gap])
		for w: Array in words:
			if (w[1] as Rect2).intersects(ar.grow(-a.radius * 0.25)):
				print("UI %s: words over %s: '%s'" % [id, a.layout_id, (w[0] as Label).text.left(24).c_escape()])
	print("UI %s: %d touch, %d labels, %d small targets, %d tiny labels" % [id, discs.size(), words.size(), small, tiny])


func _scrolled(c: Control) -> bool:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _menus() -> void:
	var t: Node = (load(TitleScreen.SCENE_PATH) as PackedScene).instantiate()
	add_child(t)
	await _wait(60)
	await _shot("title", t)
	t._card.visible = false
	for i in SettingsPanel.sections().size():
		t._menu.get_parent().get_parent().visible = false
		t._settings.visible = true
		t._settings._select_tab(i)
		await _shot("settings_" + str(SettingsPanel.sections()[i][0]).to_lower(), t._settings)
	t._settings.visible = false
	t._coop.visible = true
	await _shot("coop", t._coop)
	t._coop.visible = false
	t._credits.visible = true
	await _shot("credits", t._credits)
	t._credits.visible = false
	t._rojan_ask.visible = true
	await _shot("ask", t._rojan_ask)
	t.queue_free()
	await _wait(5)


func _loadout() -> void:
	Campaign.add_xp(Campaign.xp_to_reach(14))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 14:
		Campaign.loot(ItemDB.roll(rng, 3 + i % 8, i % 4 == 0))
	var layer := CanvasLayer.new()
	add_child(layer)
	var p := LoadoutPanel.new()
	p.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 30)
	layer.add_child(p)
	await _wait(5)
	for i in p._tabs.get_tab_count():
		p._tabs.current_tab = i
		await _shot("loadout_" + p._tabs.get_tab_title(i).to_lower().validate_node_name().replace(" ", "_"), p)
	layer.queue_free()
	await _wait(5)
	Campaign.new_campaign()


## The backpack: on the back, its button, its page full, light and by kind,
## what lies on the ground, treating a wound, and the owner's long list.
func _pack() -> void:
	Campaign.world.hour = 10.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building or rj.hud == null:
		await _wait(1)
	var k := rj.pack
	k.pack.level = 2
	k.changed.emit()
	rj.player.firearm.pouch = k.pack
	await _ticks(60)
	rj.hud.toast("", 0.0)
	rj.hud.toast_label.modulate.a = 0.0
	await _ticks(20)
	await _shot("pack_hud", rj.hud)
	k.pack.add("painkillers", 4)
	k.pack.add("rounds_rifle", 95)
	k.pack.set_keep(3, true)
	rj.wildlife.carried = {"doe": 1, "hare": 2}
	if rj.market:
		rj.market.purse.dinars = 640
	k._lay({"rounds_rifle": 14, "dressing": 1}, rj.player.global_position + rj.player.facing * 1.4)
	rj.player.stats.health = rj.player.stats.max_health * 0.4
	await _ticks(10)
	await _shot("pack_ground", rj.hud)
	var p := BackpackPanel.open(rj)
	await _wait(40)
	await _shot("pack_page", p)
	p.choose(p.rows[p.rows.size() - 4])
	p.show_kind("heal")
	await _shot("pack_heal", p)
	p.show_kind("")
	p.close()
	await _wait(30)
	k.use("first_aid")
	await _ticks(120)
	await _shot("pack_using", rj.hud)
	k.give_up()
	rj._toggle_pause()
	rj.pause_menu._open_page(RojanOwnerPanel.new().setup(rj))
	await _wait(10)
	await _shot("owner", rj.pause_menu)
	rj._toggle_pause()
	rj.queue_free()
	await _wait(5)


func _rojan() -> void:
	Campaign.world.hour = 10.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building or rj.hud == null:
		await _wait(1)
	await _ticks(30)
	await _shot("rojan_start_tip", rj.hud)
	rj.hud.toast("", 0.0)
	rj.hud.toast_label.modulate.a = 0.0
	await _ticks(20)
	await _shot("rojan_on_foot", rj.hud)
	rj.player.firearm.set_scoped(true)
	await _ticks(20)
	await _shot("rojan_scope", rj)
	rj.player.firearm.set_scoped(false)
	_act(InputActions.VIEW)
	await _ticks(60)
	await _shot("rojan_first", rj.hud)
	_act(InputActions.VIEW)
	await _ticks(20)
	var id := "commander"
	if rj.mission and rj.mission.people.has(id):
		var who: Node3D = rj.mission.people[id]
		rj.player.teleport_to(who.global_position + who.global_basis.z * 1.6 + Vector3.UP * 0.2)
		await _ticks(60)
		await _shot("rojan_prompt", rj.hud)
		rj.mission.say([["Commander", "Good. You are here. Sit, and listen to what the road has told us."]])
		await _wait(60)
		await _shot("rojan_talk", rj.hud)
		rj.hud.dialogue.finished.emit()
		rj.hud.dialogue.visible = false
		await _ticks(10)
	for m: RideMount in [rj.rides.horse, rj.rides.eagle]:
		rj.player.teleport_to(m.beside(1) + Vector3.UP * 0.2)
		await _ticks(40)
		_act(InputActions.INTERACT)
		await _ticks(160)
		if m == rj.rides.eagle:
			_act(InputActions.JUMP)
			await _ticks(420)
		await _shot("rojan_" + m.kind, rj.hud)
		if m == rj.rides.horse:
			_act(InputActions.VIEW)
			rj.player.firearm.shoot()
			await _ticks(60)
			await _shot("rojan_horse_first", rj.hud)
			_act(InputActions.VIEW)
		if m == rj.rides.horse:
			_act(InputActions.INTERACT)
			await _ticks(120)
	rj.queue_free()
	await _wait(10)
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building or rj.hud == null:
		await _wait(1)
	await _ticks(30)
	rj.hud.toast_label.modulate.a = 0.0
	rj.player.teleport_to(rj.car.global_position + -rj.car.global_basis.x * 1.9 + Vector3.UP * 0.4)
	await _ticks(40)
	_act(InputActions.INTERACT)
	await _ticks(60)
	await _shot("rojan_car", rj.hud)
	_act(InputActions.VIEW)
	await _ticks(30)
	await _shot("rojan_car_first", rj.hud)
	_act(InputActions.VIEW)
	_act(InputActions.INTERACT)
	await _ticks(60)
	rj._toggle_pause()
	await _wait(6)
	await _shot("pause", rj.pause_menu)
	rj.pause_menu._open_satchel()
	await _shot("satchel", rj.pause_menu)
	rj.pause_menu.satchel.closed.emit()
	rj.pause_menu._open_bestiary()
	await _shot("bestiary", rj.pause_menu)
	rj.pause_menu.bestiary.closed.emit()
	rj._toggle_pause()
	rj.hud.set_editing(true)
	await _shot("edit_hud", rj.hud)
	rj.queue_free()
	await _wait(5)


func _act(a: StringName) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	get_viewport().push_input(e)
	e = e.duplicate()
	e.pressed = false
	get_viewport().push_input(e)


## The whole map and the missions, as M or a tap on the corner map opens it.
func _map() -> void:
	Campaign.world.hour = 10.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building or rj.hud == null:
		await _wait(1)
	await _ticks(20)
	rj.mission.quests.start(QuestsRojan.ROAD)
	rj.mission.changed.emit()
	for id: String in ["market_town", "lake_landing", "old_village", "spring_hamlet", "mill_hamlet", "riverside_hamlet", "south_hamlet", "hill_citadel", "river_crossing", "militia_outpost", "hunting_lodge"]:
		rj.atlas.seen.places[id] = true
		rj.atlas.seen.reveal(RojanTerrain.PLACES[id].at, 420.0)
	for id: String in ["long_lake", "island_ruin", "wood_middle", "well_1", "camp_1", "stones_1"]:
		if rj.atlas.marks.all.has(id):
			rj.atlas.seen.places[id] = true
	rj.open_map()
	await _wait(8)
	await _shot("map", rj.pause_menu)
	var page := rj.pause_menu.map
	page.map.set_mark(Vector2(900, 1010))
	page._show("market_town")
	await get_tree().create_timer(0.7, true).timeout
	await _wait(4)
	await _shot("map_near", rj.pause_menu)
	page._pick("")
	page.map.look_at_point(Vector2.ZERO, 1.0)
	page.map.relief = 0.0
	Settings.set_value("ui/map_grid", true)
	Settings.set_value("ui/map_control", true)
	page._shade()
	await _wait(4)
	await _shot("map_flat", rj.pause_menu)
	Settings.set_value("ui/map_style", "heights")
	Settings.set_value("ui/map_control", false)
	page.map.relief = 1.0
	page._shade()
	await _wait(4)
	await _shot("map_heights", rj.pause_menu)
	Settings.set_value("ui/map_style", "land")
	Settings.set_value("ui/map_grid", false)
	rj.pause_menu.hub.asked.emit("missions")
	await _wait(4)
	await _shot("missions", rj.pause_menu)
	rj.pause_menu._sub.emit_signal(&"closed")
	await _shot("pause", rj.pause_menu)
	rj.pause_menu.open_gear()
	await _wait(6)
	await _shot("gear", rj.pause_menu)
	rj.pause_menu.gear.show_gun("shotgun")
	await _shot("gear_shotgun", rj.pause_menu)
	rj._toggle_pause()
	rj.hud.toast_label.modulate.a = 0.0
	await _ticks(20)
	await _shot("map_corner", rj.hud)
