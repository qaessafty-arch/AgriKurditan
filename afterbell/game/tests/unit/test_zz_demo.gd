extends TestCase
## The demo (Demo, DemoGuard): what is in it, that nobody gets out of its
## land, and that the full game is untouched by it.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false
	SagaSave.on = false
	Demo.forced = 1


func after_each() -> void:
	Demo.forced = -1
	SagaSave.on = false
	SagaSave.begin = {}
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	await physics_frames(20)


func test_the_full_game_is_as_it_was() -> void:
	Demo.forced = -1
	assert_false(Demo.on(), "no package here is a demo")
	assert_true(TitleScreen.menu_items().has("coop"))
	assert_eq(MissionBook.order(), QuestsRojan.ORDER)
	assert_true(Demo.has_place("hills_town") and Demo.has_history("kobane") and Demo.has_tale("empty_village"))


func test_what_is_in_it() -> void:
	assert_eq(TitleScreen.menu_items(), Demo.MENU)
	assert_eq(MissionBook.order(), [QuestsRojan.ROAD] as Array[String])
	for id: String in ["peshmerga_base", "old_village", "valley_checkpoint", "militia_outpost", "river_crossing"]:
		assert_true(Demo.has_place(id), id)
	for id: String in ["militia_stronghold", "market_town", "hills_town", "snow_camp"]:
		assert_false(Demo.has_place(id), id)
	assert_true(HistoryBook.chapter(Demo.HISTORY) != null, "its chapter of history is built")
	assert_false(Demo.has_history("kobane"))


func test_the_way_of_the_first_mission_stays_inside() -> void:
	var route := MapRoute.new()
	var stops := ["peshmerga_base", "valley_checkpoint", "militia_outpost", "old_village"]
	for i in stops.size() - 1:
		for p: Vector2 in route.find(RojanTerrain.PLACES[stops[i]].at, RojanTerrain.PLACES[stops[i + 1]].at):
			assert_true(Demo.depth(p) > DemoGuard.NEAR, "%s on the way to %s: %.0f m" % [p, stops[i + 1], Demo.depth(p)])
	assert_true(Demo.depth(RojanMission.TRIES[QuestsRojan.ROAD].rally) > DemoGuard.NEAR, "where the attack is tried again")


func test_the_story_is_its_first_chapter() -> void:
	var s := {"done": [], "tale": ""}
	assert_eq(SagaRules.next_chapter(s), Demo.CHAPTER)
	s.done = [Demo.CHAPTER]
	assert_eq(SagaRules.next_chapter(s), "", "nothing waits after it")
	assert_true(SagaRules.is_open(Demo.CHAPTER, s), "it can be told again")
	for t: Dictionary in SagaRules.chapters() + SagaRules.sides() + SagaRules.legends():
		if t.id != Demo.CHAPTER:
			assert_false(SagaRules.is_open(t.id, s), t.id)
	for b: Dictionary in SagaRules.tale(Demo.CHAPTER).beats:
		if b.has("at"):
			assert_true(Demo.depth(SagaRules.spot(b.at)) > DemoGuard.NEAR, str(b.get("text", "")))


func test_nobody_has_the_owners_powers() -> void:
	assert_false(OwnerCode.on())
	assert_false(PauseMenu.perf_allowed())
	assert_false(RojanOwner.allowed())


func test_the_archive_opens_one_chapter() -> void:
	for r: Array in HistoryBook.ORDER:
		var p := HistoryPlate.new().setup(r[0], {})
		add_child(p)
		var says := p.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
		assert_eq(says.has("Go there"), r[0] == Demo.HISTORY, r[0])
		p.queue_free()
	await frames(2)


func test_the_edge_turns_one_round_on_foot_and_in_a_car() -> void:
	await _load()
	var g: DemoGuard = rj.get_node("DemoGuard")
	assert_eq(rj.atlas.refusal("hills_town"), Demo.FULL)
	var side: Rect2 = Demo.LAND[0]
	var z := 900.0
	var near := rj.terrain.ground(Vector2(side.position.x + 45.0, z)) + Vector3.UP * 0.3
	await rj.build_round(near)
	rj.player.teleport_to(near)
	await physics_frames(40)
	assert_eq(g.turned, 0, "inside one is left alone")
	rj.player.teleport_to(rj.terrain.ground(Vector2(side.position.x - 14.0, z)) + Vector3.UP * 0.3)
	await physics_frames(60)
	assert_eq(g.turned, 1)
	assert_true(Demo.depth(Vector2(rj.player.global_position.x, rj.player.global_position.z)) > 20.0, "back inside on foot")
	# and with the car
	var at := rj.terrain.ground(Vector2(side.position.x + 48.0, z + 6.0))
	rj.car.global_transform = Transform3D(Basis(Vector3.UP, 0.0), at + Vector3.UP * 1.0)
	await physics_frames(40)
	rj.player.teleport_to(rj.car.global_position + Vector3(2.5, 0.0, 0.0))
	await physics_frames(5)
	rj.player.enter_vehicle(rj.car)
	await physics_frames(90)
	assert_true(rj.player.vehicle == rj.car, "in the car")
	rj.car.global_position = rj.terrain.ground(Vector2(side.position.x - 14.0, z)) + Vector3.UP * 1.0
	rj.car.linear_velocity = Vector3(-15, 0, 0)
	await physics_frames(60)
	assert_eq(g.turned, 2)
	assert_true(rj.player.vehicle == rj.car, "still in the car")
	assert_true(Demo.depth(Vector2(rj.car.global_position.x, rj.car.global_position.z)) > 20.0, "the car is back inside")
	await physics_frames(120)
	assert_true(rj.car.global_basis.y.y > 0.8, "on its wheels")


func test_the_first_mission_ends_with_a_goodbye() -> void:
	await _load()
	rj.mission.finished.emit(QuestsRojan.ROAD)
	await physics_frames(40)
	assert_true(rj.mission.talking, "it is said")
	rj.hud.dialogue.finished.emit()
	await physics_frames(40)
	assert_false(rj.mission.talking, "once")


func test_the_storys_first_chapter_ends_with_a_goodbye() -> void:
	SagaSave.on = true
	SagaSave.keeps = false
	await _load()
	while rj.saga.busy:
		await get_tree().process_frame
	assert_eq(rj.saga.state.tale, Demo.CHAPTER, "it begins with the first chapter")
	rj.saga._finish()
	await physics_frames(40)
	assert_true(rj.saga.state.done.has(Demo.CHAPTER))
	assert_true(rj.mission.talking, "goodbye is said, and no next chapter is offered")
	rj.hud.dialogue.finished.emit()
	await physics_frames(40)
	assert_false(rj.mission.talking or rj.saga.busy, "one can walk on")
	assert_eq(rj.saga.objective(), "")
	var page := SagaPanel.new().setup(rj)
	add_child(page)
	var said := page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(said.any(func(t: String) -> bool: return t.contains("in the full game")), "its page says where the rest is")
	page.queue_free()
