extends TestCase
## Dimdim, played from its first step to its last on its own land: everyone
## stands on ground, every goal can be stood at, and the story gets through.

var era: EraScene


func _open(beat := 0) -> void:
	HistorySave.keeps = false
	HistorySave.enter = "dimdim"
	era = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"beat": beat, "chapter": "dimdim"}
	add_child(era)
	while era.building:
		await get_tree().process_frame


func _shut() -> void:
	era.queue_free()
	era = null
	await frames(3)
	get_tree().paused = false


## Solid ground within a step of the feet at `p`, and room to stand.
func _stands(p: Vector3, who: String) -> void:
	var space := era.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.5, 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		fail("%s has no ground at %s" % [who, p])
		return
	assert_near((hit.position as Vector3).y, p.y, 0.45, "%s stands on it, not in or over it (%s)" % [who, p])
	var ball := SphereShape3D.new()
	ball.radius = 0.22
	var s := PhysicsShapeQueryParameters3D.new()
	s.shape = ball
	s.collision_mask = 1
	s.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.15)
	for h: Dictionary in space.intersect_shape(s, 4):
		if not (h.collider as Node).get_parent() is RojanPerson:
			fail("%s is inside a wall at %s" % [who, p])


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await _open()
	era.film.skip()
	var c := era.chapter
	for id: String in c.states:
		era.stage.put(id)
		await physics_frames(3)
		for who: String in era.stage.people:
			_stands(era.stage.people[who].global_position, "%s in %s" % [who, id])
		for p: EraPerson in era.stage.folk:
			_stands(p.global_position, "folk %d in %s" % [era.stage.folk.find(p), id])
		_stands(era.story._entry(id)[0], "the player entering " + id)
	for i in c.beats.size():
		var b: Dictionary = c.beats[i]
		era.stage.put(HistoryRules.state_at(c, i))
		await physics_frames(2)
		var bounds: Variant = c.states[HistoryRules.state_at(c, i)].get("bounds")
		for key: String in ["at", "to"]:
			if b.has(key):
				var p := era.stage.place.spot(b[key])
				if key == "to" or b["do"] in ["reach", "talk", "fight"]:
					_stands(era.stage.settled(p), "goal %s of step %d" % [key, i])
				assert_true(bounds == null or (bounds as Rect2).has_point(Vector2(p.x, p.z)), "step %d can be reached" % i)
	await _shut()


## Does what a step asks, at the place it asks for it.
func _do_step() -> void:
	var st := era.story
	var b := st.beat()
	match b["do"]:
		"film":
			era.film.skip()
		"talk":
			var who: EraPerson = era.stage.people[b.who]
			if era.player.global_position.distance_to(who.global_position) > 6.0:
				era.put_player(who.global_position + Vector3(1.2, 0, 0.6), 0.0)
			who.talk.use(era.player)
		"use":
			era.stage.use.take.use(era.player)
		"fetch":
			(era.stage.use.give if st.state.holding else era.stage.use.take).use(era.player)
		"gather", "drop":
			if not era.stage.use.is_empty():
				(era.stage.use.values()[0] as Interactable).use(era.player)
		"fight":
			# (test_zz_history_fight fights them)
			if st.fight == null:
				era.put_player(era.stage.settled(era.stage.place.spot(b.at)), 0.0)
			else:
				for m: Dictionary in b.get("burn", []):
					if era.stage.use.has(m.id):
						(era.stage.use[m.id] as Interactable).use(era.player)
				st.fight._win()
		"reach", "lead":
			var to := era.stage.place.spot(b.get("to", b.get("at")))
			era.put_player(to, 0.0)
			if b["do"] == "lead":
				for w: String in b.who:
					era.stage.people[w].global_position = to + Vector3(1, 0, 1)


func test_the_whole_chapter_can_be_played() -> void:
	await _open()
	var left := 4000
	var seen := {}
	while not era.story.state.told and left > 0:
		left -= 1
		seen[era.story.state.beat] = true
		if era.hud.dialogue.visible:
			if era.hud.dialogue.has_choices():
				era.hud.dialogue.pick(1)
			era.hud.dialogue._cooldown = 0.0
			era.hud.dialogue._text.visible_characters = -1
			era.hud.dialogue.advance()
		elif era.film.playing:
			era.film.skip()
		elif not era.story.busy:
			_do_step()
		await get_tree().process_frame
	assert_true(era.story.state.told, "told to the end (stopped at step %d: %s)" % [era.story.state.beat, era.story.beat()])
	assert_eq(seen.size(), era.chapter.beats.size(), "no step was passed over")
	assert_eq(era.stage.state, era.chapter.states.later)
	assert_eq(era.player.outfit_look, "0", "the hero has grown old")
	assert_true(era.ask != null, "leaving is a question")
	assert_true(get_tree().paused)
	if era.ask == null:
		await _shut()
		return
	era.ask.cancel()
	assert_false(get_tree().paused)
	assert_true(era.is_inside_tree(), "and staying is an answer")
	var most := era.chapter.codex.keys().filter(func(p: String) -> bool: return not era.story.state.pages.has(p))
	assert_eq(most, ["clothes"], "every page but the one for the archive is met on the way")
	await _shut()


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
