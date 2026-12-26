extends TestCase
## The player's map in the running game (F78): places are discovered by
## going there, the goal is the same everywhere, a known place can be
## travelled back to, and all of it is in the save.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	Net.mode = Net.Mode.OFFLINE
	get_tree().paused = false
	await frames(2)


func test_discovering_going_and_coming_back() -> void:
	Campaign.new_campaign()
	Campaign.world.hour = 9.0
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	await physics_frames(20)
	var a := rj.atlas
	assert_true(a.seen.has_found("peshmerga_base") and a.seen.has_found("valley_checkpoint"), "their own side's ground is known")
	assert_false(a.seen.has_found("market_town"), "the town is not")
	assert_true(a.refusal("market_town") != "", "so there is no travelling there")
	assert_true(a.refusal("peshmerga_base") != "", "nor to where one stands")
	assert_true(a.refusal("nowhere") != "" and a.refusal("long_lake") != "")
	# walking in discovers it
	var c: Vector2 = RojanTerrain.PLACES.market_town.at
	rj.player.teleport_to(rj.terrain.ground(c + Vector2(0, 100)) + Vector3.UP * 0.3)
	await physics_frames(60)
	assert_true(a.seen.has_found("market_town"), "found by going there")
	assert_true(a.seen.is_seen(c), "and the mist is off it")
	# the sellers there tell of two more, heard of but not yet been to
	var told := RojanHosts.untold(a, c)
	assert_eq(told.size(), 2)
	for id: String in told:
		assert_true(str(a.marks.all[id].side) != "militia", "never a militia post")
		a.seen.hear(id)
		if RojanTerrain.PLACES.has(id):
			assert_true(a.refusal(id) != "", "hearing of %s is not having been there" % id)
	assert_false(RojanHosts.untold(a, c).any(func(id: String) -> bool: return id in told), "not told twice")
	assert_true(rj.settlements.find_child("TownTalk", true, false) != null)
	# one goal for the maps, the compass and the world
	rj.minimap.own = Vector2(RojanTerrain.PLACES.valley_checkpoint.at) + Vector2(0, 40)
	await physics_frames(40)
	assert_eq(a.goal(), rj.minimap.own)
	assert_true(a.way.size() > 5, "the way follows the road (%d)" % a.way.size())
	assert_true(rj.minimap.get_parent().get_node("WayMarker").visible, "and stands in the world")
	# travelling
	assert_eq(a.refusal("valley_checkpoint"), "")
	var hours := a.hours_to("valley_checkpoint")
	assert_true(hours > 0.05 and hours < 1.0, "it takes a while (%.2f h)" % hours)
	Net.mode = Net.Mode.HOST
	assert_true(a.refusal("valley_checkpoint") != "", "never away from friends")
	Net.mode = Net.Mode.OFFLINE
	var foe: RojanSoldier = rj.forces.soldiers.filter(func(s: RojanSoldier) -> bool: return s.side == "militia")[0]
	var was := foe.global_position
	foe.global_position = rj.player.global_position + Vector3(40, 0, 0)
	foe.state = RojanSoldier.State.FIGHT
	assert_true(a.refusal("valley_checkpoint") != "", "nor out of a fight")
	foe.state = RojanSoldier.State.IDLE
	foe.global_position = was
	assert_true(await a.travel("valley_checkpoint"), "gone")
	var p := rj.player.global_position
	assert_true(Vector2(p.x, p.z).distance_to(RojanTerrain.PLACES.valley_checkpoint.at) < 60.0, "there")
	assert_true(p.y > rj.terrain.height(p.x, p.z) - 0.5, "on the ground")
	assert_near(float(Campaign.world.hour), 9.0 + hours, 0.1, "and the time it takes has passed")
	assert_near(rj.rides.horse.global_position.distance_to(p), 5.0, 4.0, "with the horse")
	# kept
	var d := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_false(d.is_empty(), "the save reads back")
	assert_true("market_town" in d.atlas.places)
	a.seen.from_dict({})
	assert_false(a.seen.has_found("market_town"))
	a.take_up(d.atlas, {})
	assert_true(a.seen.has_found("market_town") and a.seen.is_seen(c), "and gives it back")
	a.seen.from_dict({})
	a.take_up({}, {"mill_hamlet": 1})
	assert_true(a.seen.has_found("mill_hamlet"), "an old save knows the villages one was a guest in")


func test_the_page_picks_searches_and_puts_layers_away() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	await physics_frames(10)
	Settings.set_value("ui/map_off", {}, false)
	rj.atlas.seen.places["long_lake"] = true
	rj.open_map()
	await frames(4)
	var page := rj.pause_menu.map
	page.map.relief = 1.0
	page.map.look_at_point(RojanLake.AT, 3.0)
	page.map._draw()
	page._show("long_lake")
	assert_true(page.card.visible and page.card.id == "long_lake", "its card is shown")
	assert_false(page.card._go.visible, "there is no travelling to a lake")
	page.card.goal_asked.emit(rj.atlas.marks.all.long_lake.at)
	assert_eq(rj.minimap.own, RojanLake.AT, "its button sets the goal")
	page.card.goal_asked.emit(Vector2.INF)
	assert_eq(rj.minimap.own, Vector2.INF, "and takes it away")
	page._search("lake")
	assert_true(page._results.visible and page._results.get_child_count() == 1, "found by its name")
	page._search("stronghold")
	assert_true(page._results.get_child(0) is Label, "the unknown is not given away")
	var nature := page.side.find_child("Layers", true, false).get_child(1) as UIButton
	nature.button_pressed = false
	assert_false("nature" in page.map.layers, "a layer is really put away")
	assert_false(rj.atlas.marks.shown(page.map.layers, rj.atlas.seen).any(func(m: Dictionary) -> bool: return m.id == "long_lake"))
	nature.button_pressed = true
	Lang.use("ckb")
	page._show("long_lake")
	assert_false(page.card._far.text.contains("away"), "the distance is told in the chosen language: %s" % page.card._far.text)
	Lang.use("en")
	for tab: String in ["gear", "commander", "settings", "missions", "map"]:
		if rj.pause_menu.hub.tabs.has(tab):
			rj.pause_menu.hub.asked.emit(tab)
			await frames(1)
			assert_true(rj.pause_menu._sub != null and rj.pause_menu.hub != null, "the %s tab opens" % tab)
	rj.pause_menu.hub.closed.emit()
	await frames(2)
	assert_true(rj.pause_menu.hub == null and rj.pause_menu._sub == null, "back at the pause menu")
	rj._toggle_pause()
