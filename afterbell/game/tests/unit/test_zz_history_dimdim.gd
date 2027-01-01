extends HistoryCase
## Dimdim, played from its first step to its last on its own land: everyone
## stands on ground, every goal can be stood at, and the story gets through.

func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through(["clothes"])


func test_the_stair_leads_up_to_the_walls_walk() -> void:
	await _open()
	era.film.skip()
	await frames(6)
	era.put_player(Vector3(85.4, 122.0, 27.9), 0.0)
	var top := era.stage.place.spot("wall_top")
	for i in 900:
		var to := top - era.player.global_position
		if Vector2(to.x, to.z).length() < 1.2:
			break
		era.rig.yaw = atan2(-to.x, -to.z)
		era.player.move_override = Vector2(0, -1)
		await get_tree().physics_frame
	assert_true(era.player.global_position.distance_to(top) < 2.0, "walked up the stair to %s, not %s" % [top, era.player.global_position])
	await _shut()


func test_the_water_run_can_fail_and_be_run_again() -> void:
	await _open()
	var i := era.chapter.beats.find_custom(func(b: Dictionary) -> bool: return b.get("danger", false))
	era.film.skip()
	era.story.state.beat = i
	await frames(4)
	era.story.busy = false
	era.story.go_on()
	era.stage.use.take.use(era.player)
	assert_true(era.story.state.holding)
	assert_true(era.stage.shells.hunting)
	assert_true(is_instance_valid(era.story._load), "the skin is on the back")
	era.stage.shells.land_at(Vector2(era.player.global_position.x + 40.0, era.player.global_position.z))
	assert_true(era.story.state.holding, "far off does nothing")
	era.stage.shells.land_at(Vector2(era.player.global_position.x + 1.0, era.player.global_position.z))
	assert_false(era.story.state.holding, "near by the skin is torn")
	assert_true(era.stage.use.has("take"), "and can be filled again")
	assert_false(era.player.dead)
	await _shut()


func test_smoke_takes_the_breath_and_low_keeps_it() -> void:
	var s := EraSmoke.new().setup(Vector3.ZERO, 6.0, 6.0)
	add_child(s)
	s.set_on(true)
	var choked := [0]
	s.choked.connect(func() -> void: choked[0] += 1)
	for i in 10:
		s.breathe(Vector3(0, 1, 0), false, 1.0)
	var standing := s.breath
	s.breath = 1.0
	for i in 10:
		s.breathe(Vector3(0, 1, 0), true, 1.0)
	assert_true(s.breath > standing + 0.3)
	assert_eq(choked[0], 0)
	for i in 60:
		s.breathe(Vector3(0, 1, 0), false, 1.0)
	assert_true(choked[0] >= 1)
	for i in 4:
		s.breathe(Vector3(30, 1, 0), false, 1.0)
	assert_near(s.breath, 1.0, 0.01, "outside it comes back")
	s.queue_free()


func test_the_speed_test_goes_through_every_state_and_saves_nothing() -> void:
	await _open()
	era.film.skip()
	var was := HistorySave.path
	HistorySave.path = "user://test_history.json"
	HistorySave.keeps = true
	var t := HistoryPerfTest.new().setup(era)
	t.seconds = 0.15
	t.settle = 0.05
	era.add_child(t)
	assert_false(era.save(), "nothing is saved while it runs")
	var until := Time.get_ticks_msec() + 60000
	while t.report == "" and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	HistorySave.keeps = false
	HistorySave.path = was
	assert_eq(t.results.size(), era.chapter.states.size())
	for id: String in era.chapter.states:
		assert_true(t.report.contains(id.capitalize() + ": "), id + " is in the report")
	assert_true(t.report.contains("Loaded in"), "how long it took to load")
	await _shut()
