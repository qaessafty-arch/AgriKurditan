extends TestCase
## The owner's panel on the Rojan map: what each button does, that every use
## is logged, and that it is not there in co-op or in a build for players.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false
	if FileAccess.file_exists(RojanOwner.LOG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RojanOwner.LOG))


func after_each() -> void:
	Cheats.set_toggle("god", false)
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> RojanOwner:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)
	return RojanOwner.new(rj)


func _logged() -> String:
	return FileAccess.get_file_as_string(RojanOwner.LOG)


func test_summoned_things_are_there_and_not_counted() -> void:
	var o := await _load()
	var foes := rj.forces.alive("militia")
	for id: String in RojanOwner.SUMMON:
		assert_true(o.use("summon", id) != "", "%s summoned" % id)
	assert_eq(rj.forces.alive("militia"), foes, "the map's own count stays")
	assert_eq(get_tree().get_nodes_in_group(&"owner_made").size(), 15, "three soldiers and two groups of six")
	assert_eq(o.use("summon", "tank"), "", "nothing it does not know")
	assert_eq(o.use("summon", 7), "")
	assert_false(RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj)))).is_empty(), "the save is still good")
	assert_eq(_logged().strip_edges().split("\n").size(), RojanOwner.SUMMON.size(), "one line for each that was done")


func test_heal_ammo_god_weather_and_time() -> void:
	var o := await _load()
	var s := rj.player.stats
	s.health = 5.0
	rj.player.firearm.gun.ammo = 0
	rj.grenades.left = 0
	assert_true(o.use("heal") != "" and s.health == s.max_health)
	assert_true(o.use("ammo") != "")
	assert_eq(rj.player.firearm.gun.ammo, rj.player.firearm.gun.magazine())
	assert_eq(rj.grenades.left, RojanGrenades.CARRIED)
	assert_true(o.use("god") != "" and Cheats.get_toggle("god"))
	assert_true(o.use("god") != "" and not Cheats.get_toggle("god"))
	assert_true(o.use("weather", "storm") != "")
	assert_eq(rj.weather_override, "storm")
	assert_eq(o.use("weather", "lava"), "")
	assert_true(o.use("time", "Night") != "")
	assert_between(float(Campaign.world.hour), 22.9, 23.2)


func test_bring_remove_and_collect() -> void:
	var o := await _load()
	o.use("summon", "hare")
	var hare: RojanAnimal = rj.wildlife.animals[-1]
	assert_true(o.near().has(hare))
	hare.global_position += Vector3(60, 0, 0)
	assert_true(o.use("bring", hare) != "")
	assert_true(hare.global_position.distance_to(rj.player.global_position) < 12.0)
	assert_true(o.use("remove", hare) != "")
	assert_false(hare.is_alive())
	var log_was := rj.commander.rep.log.size()
	await physics_frames(10)
	assert_eq(rj.commander.rep.log.size(), log_was, "nobody blames you for the panel")
	assert_eq(o.use("collect"), "1 taken")
	assert_eq(int(rj.wildlife.carried.get("hare", 0)), 1)
	assert_eq(o.use("remove", null), "")
	assert_eq(o.use("remove", rj.car), "", "not everything can be removed")


func test_go_to_and_call() -> void:
	var o := await _load()
	assert_true(o.use("go", Vector2(-300, 420)) != "")
	await physics_frames(3)
	assert_true(Vector2(rj.player.global_position.x, rj.player.global_position.z).distance_to(Vector2(-300, 420)) < 4.0)
	assert_eq(o.use("go", Vector2(99999, 0)), "", "not off the map")
	assert_eq(o.use("go", Vector2(NAN, 0)), "")
	assert_eq(o.use("call", "squad"), "", "nobody follows yet")
	rj.commander.roster.join("hawre", 60)
	assert_true(o.use("call", "squad") != "")
	assert_true(o.use("call", "car") != "")
	assert_true(rj.car.global_position.distance_to(rj.player.global_position) < 12.0)


func test_the_panel_and_who_gets_it() -> void:
	await _load()
	var page := RojanOwnerPanel.new().setup(rj)
	page.size = Vector2(1280, 720)
	add_child(page)
	await frames(2)
	assert_eq(page._buttons.size(), RojanOwnerPanel.BUTTONS.size())
	page._press("weather")
	await frames(2)
	var rain: Button = page.choices.get_children().filter(func(b: Node) -> bool: return b is Button and (b as Button).text == "Rain")[0]
	rain.pressed.emit()
	assert_eq(rj.weather_override, "rain")
	page._press("go")
	await frames(2)
	assert_true(page.map != null)
	page.map.look_at_point(Vector2(-300, 420), 6.0)      # near enough that no sign is under the finger
	page.map.tap(page.map.to_map(Vector2(-300, 420)))
	assert_true(rj.player.global_position.distance_to(rj.terrain.ground(Vector2(-300, 420))) < 40.0, page.said.text)
	page.queue_free()
	assert_true(RojanOwner.allowed(), "here: a debug build, alone")
	var menu := PauseMenu.new()
	menu.rojan = rj
	add_child(menu)
	await frames(1)
	var words := menu.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	assert_true(words.has("Owner"), "in the pause menu")
	menu.queue_free()
