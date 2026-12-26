extends TestCase
## Rojan's full map and mission page: places where they are, zooming about a
## finger, the player's own mark, and missions told as they really stand.


func _map() -> RojanMap:
	var m := RojanMap.new()
	m.size = Vector2(500, 400)
	add_child(m)
	return m


func test_world_and_map_agree_at_any_zoom() -> void:
	var m := _map()
	for z in [1.0, 2.5, 8.0]:
		m.look_at_point(Vector2(300, -200), z)
		for p: Vector2 in [Vector2.ZERO, Vector2(-1120, -560), Vector2(1260, -1060)]:
			assert_near(m.to_world(m.to_map(p)).distance_to(p), 0.0, 0.5, "there and back at zoom %.1f" % z)
	m.queue_free()


func test_zoom_keeps_the_point_under_the_finger() -> void:
	var m := _map()
	m.look_at_point(Vector2.ZERO, 3.0)
	var at := Vector2(320, 150)
	var p := m.to_world(at)
	m.zoom_by(1.5, at)
	assert_near(m.to_world(at).distance_to(p), 0.0, 1.0, "the same place under the finger")
	m.zoom_by(0.001)
	assert_near(m.zoom, 1.0, 0.001, "never smaller than the whole map")
	assert_near(m.centre.y, 0.0, 0.5, "and the whole map is in the frame")
	m.queue_free()


func test_a_tap_marks_and_a_second_tap_clears() -> void:
	var m := _map()
	var told: Array = []
	m.marked.connect(func(at: Vector2) -> void: told.append(at))
	var spot := m.to_map(Vector2(700, 300))
	m.tap(spot)
	assert_near(m.mark.distance_to(Vector2(700, 300)), 0.0, 1.0, "the mark is where it was tapped")
	m.tap(spot + Vector2(5, 0))
	assert_true(m.mark == Vector2.INF and told.size() == 2 and told[1] == Vector2.INF, "tapped again, it is gone")
	m.tap(Vector2(2, 200))
	assert_true(m.mark == Vector2.INF, "no mark beside the map")
	m.queue_free()


func test_a_drag_moves_the_map_and_sets_no_mark() -> void:
	var m := _map()
	m.look_at_point(Vector2.ZERO, 4.0)
	var down := InputEventScreenTouch.new()
	down.pressed = true
	down.position = Vector2(200, 200)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(260, 200)
	drag.relative = Vector2(60, 0)
	var up := InputEventScreenTouch.new()
	up.position = Vector2(260, 200)
	for e: InputEvent in [down, drag, up]:
		m._gui_input(e)
	assert_true(m.centre.x < -50.0, "the land follows the finger")
	assert_true(m.mark == Vector2.INF, "a drag is not a tap")
	m.queue_free()


func test_a_mission_is_told_as_it_stands() -> void:
	var m := RojanMission.new()
	m.rojan = null
	var road := QuestsRojan.ROAD
	assert_eq(RojanMapPanel.state_of(m, road), "open", "the first waits to be asked for")
	assert_eq(RojanMapPanel.state_of(m, QuestsRojan.FORT), "later", "the last comes later")
	m.quests.start(road)
	assert_eq(RojanMapPanel.state_of(m, road), "now", "taken on")
	for s: Dictionary in QuestDB.quest(road).steps:
		m.quests.notify(s.type, s.target)
	assert_eq(RojanMapPanel.state_of(m, road), "done", "and done")
	assert_eq(RojanMapPanel.state_of(m, QuestsRojan.MEDICINE), "open", "the next one waits")
	for id: String in QuestsRojan.ORDER:
		for r: String in QuestDB.quest(id).rewards:
			assert_true(RojanMapPanel.REWARDS.has(r), "the reward %s has words" % r)
	m.free()


func test_the_page_on_the_running_map() -> void:
	Campaign.new_campaign()
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	await physics_frames(10)
	rj._unhandled_input(_key(KEY_M))
	await frames(3)
	assert_true(rj.pause_menu != null and rj.pause_menu.map != null, "M opens the map")
	assert_true(get_tree().paused, "alone, the world waits")
	var page := rj.pause_menu.map
	var here := Vector2(rj.player.global_position.x, rj.player.global_position.z)
	assert_near(page.map.me.distance_to(here), 0.0, 1.0, "we are where we are")
	assert_eq(page.map.rides.size(), 5, "the car, the horse, the eagle, the player's land and the race")
	assert_true(page.map.mission != Vector2.INF, "the mission's point is on it")
	var words := ""
	for l: Node in page.find_children("*", "Label", true, false):
		words += (l as Label).text + "\n"
	for id: String in QuestsRojan.ORDER:
		assert_true(words.contains(QuestDB.quest(id).title), "lists %s" % id)
	assert_true(words.contains("Varn Militia left: %d" % rj.forces.alive("militia")), "the count is the real one")
	page.map.look_at_point(here, 3.0)
	page.map.tap(page.map.to_map(here + Vector2(100, 0)))
	assert_near(rj.minimap.own.distance_to(here + Vector2(100, 0)), 0.0, 1.0, "the mark is on the corner map too")
	rj.pause_menu._unhandled_input(_key(KEY_M))
	await frames(2)
	assert_eq(RojanMapRelief._task, -1, "no worker is left behind")
	assert_true(rj.pause_menu == null and not get_tree().paused, "M closes it and the world goes on")
	assert_true(rj.player.input_enabled, "with the controls back")
	rj.minimap.update_player(rj.minimap.own + Vector2(5, 0), Vector2.UP)
	assert_true(rj.minimap.own == Vector2.INF, "reached, the mark is gone")
	rj._toggle_pause()
	rj.pause_menu.open_gear()
	await frames(2)
	var gear := rj.pause_menu.gear
	assert_eq(gear.shown, rj.player.firearm.gun.id, "the gun in hand is shown first")
	assert_true(gear.take.disabled, "and need not be taken")
	rj.player.firearm.gun.ammo = 2
	gear.show_gun("carbine")
	assert_eq(rj.player.firearm.gun.id, "rifle", "looking takes nothing out")
	gear.take.pressed.emit()
	assert_eq(rj.player.firearm.gun.id, "carbine", "taking does")
	gear.show_gun("rifle")
	assert_true(gear._name.text.contains("2 of 5"), "each gun keeps its rounds")
	rj.player.vehicle = rj.car
	gear.show_gun("rifle")
	gear.take_out("rifle")
	assert_true(gear.take.disabled and rj.player.firearm.gun.id == "carbine", "not at the wheel")
	rj.player.vehicle = null
	rj._toggle_pause()
	Net.mode = Net.Mode.HOST
	rj._toggle_pause()
	assert_false(get_tree().paused, "with others the world goes on")
	assert_false(rj.player.input_enabled, "but our own controls are let go")
	assert_false(rj.hud.can_process(), "and the touch controls under the menu")
	rj._toggle_pause()
	assert_true(rj.player.input_enabled and rj.hud.can_process(), "until it closes")
	Net.mode = Net.Mode.OFFLINE
	rj.queue_free()
	get_tree().paused = false
	await frames(2)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func test_the_numbers_are_the_guns_own() -> void:
	assert_eq(RojanGearPanel.numbers("rifle")[0], float(Firearm.KINDS.rifle.damage))
	assert_near(RojanGearPanel.numbers("automatic")[3], 60.0 / 0.11, 0.1, "rounds a minute")
	assert_near(RojanMission.VEST_ARMOR, 0.2, 0.001, "the vest's words say a fifth")
	for id: String in GunModels.ORDER:
		assert_eq(RojanGearPanel.numbers(id).size(), RojanGearPanel.ROWS.size(), id)


## The clan page inside the paused game: the server and the player's line go
## on while everything else stands still.
func test_clans_work_while_paused() -> void:
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	# this test's server makes a new certificate each time; one remembered from
	# an earlier test at the same address would rightly be refused
	ClanClient.key_path = "user://test_clans_paused/me.key"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_clans_paused/" + ServiceSeal.PINS))
	var s := ClanServer.new()
	s.name = "ClanServer"
	get_tree().root.add_child(s)
	assert_eq(s.start(ClanServer.PORT, ""), OK, "a clan server")
	ClanServer.here = s
	rj._toggle_pause()
	await frames(2)
	assert_true(get_tree().paused, "paused")
	var clan: Array = rj.pause_menu.find_children("*", "UIButton", true, false).filter(func(b: UIButton) -> bool: return b.text == "Clan")
	assert_eq(clan.size(), 1, "one way in")
	(clan[0] as UIButton).pressed.emit()
	await frames(1)
	var page := rj.pause_menu._sub as ClansPanel
	await page.keep_here()
	assert_true(page.client() != null and page.client().signed_in, "signed in: %s" % page._note.text)
	page.closed.emit()
	await frames(2)
	rj._toggle_pause()
	await frames(2)
	assert_true(not get_tree().paused and ClanClient.one.signed_in, "still signed in when the game goes on")
	ClanClient.one.free()
	s.free()
	ClanClient.key_path = ClanClient.KEY
	rj.queue_free()
	await frames(3)


func test_height_lines_follow_the_land() -> void:
	# a plain slope rising 1 m a metre to the east: straight lines, 25 m apart
	var n := 16
	var cell := RojanTerrain.SIZE / n
	var hs := PackedFloat32Array()
	for j in n:
		for i in n:
			hs.append(i * 10.0 + 1.0)
	var weak := PackedVector2Array()
	var strong := PackedVector2Array()
	RojanMapRelief.contours(hs, n, weak, strong)
	assert_true(weak.size() > 0 and strong.size() > 0, "weak and strong lines")
	for p in strong:
		assert_near((p.x + RojanTerrain.HALF) / cell - 0.5, 9.9, 0.01, "the 100 m line is where the land is 100 m high")


func test_the_grid_names_a_place() -> void:
	assert_eq(RojanMap.square_of(Vector2(-RojanTerrain.HALF + 1, -RojanTerrain.HALF + 1)), "A 1")
	assert_eq(RojanMap.square_of(Vector2(RojanTerrain.HALF, RojanTerrain.HALF)), "H 8", "the far corner too")
	assert_eq(RojanMap.ruler_for(0.2, 180.0), 500.0, "the longest length that fits")
	assert_eq(RojanMap.ruler_for(2.0, 180.0), 50.0)


func test_the_compass_points_the_right_way() -> void:
	assert_near(CompassStrip.bearing(Vector2.ZERO, Vector2(0, -10)), 0.0, 0.01, "north is -Z")
	assert_near(CompassStrip.bearing(Vector2.ZERO, Vector2(10, 0)), 90.0, 0.01, "east is +X")
	assert_near(CompassStrip.along(10.0, 350.0) * CompassStrip.VIEW * 0.5, 20.0, 0.01, "across north")
	assert_true(CompassStrip.along(180.0, 0.0) > 1.0 or CompassStrip.along(180.0, 0.0) < -1.0, "behind is out of view")


func test_the_compass_has_room_on_every_screen() -> void:
	for sr: Rect2 in [Rect2(0, 0, 1280, 720), Rect2(60, 0, 1500, 720), Rect2(0, 0, 960, 720), Rect2(0, 0, 720, 1280), Rect2(0, 40, 720, 1500)]:
		for scale: float in [0.8, 1.0, 1.4]:
			var tall := sr.size.y > sr.size.x
			var r := CompassStrip.room(tall, sr, scale)
			assert_true(sr.encloses(r) and r.size.x > 100.0, "on the screen %s x%.1f: %s" % [sr, scale, r])
			for card: Rect2 in HudPlaces.panels(tall, sr, scale, true).values():
				assert_false(card.intersects(r), "clear of the cards %s x%.1f" % [sr, scale])
