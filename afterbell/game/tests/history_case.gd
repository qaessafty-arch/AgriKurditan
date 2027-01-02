class_name HistoryCase
extends TestCase
## What every chapter of the history anthology is held to on its own land:
## everyone stands on ground, every goal can be stood at, the story gets through.

var chapter_id := "dimdim"
var era: EraScene


func _open(beat := 0) -> void:
	HistorySave.keeps = false
	HistorySave.enter = chapter_id
	era = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"beat": beat, "chapter": chapter_id}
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


## Everybody and every goal, in every state.
func all_stand_on_ground() -> void:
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
		"shoot":
			if st.targets == null:
				era.put_player(era.stage.settled(era.stage.place.spot(b.at)), 0.0)
			else:
				for id: String in st.targets.up.keys():
					(st.targets.up[id] as RigidBody3D).apply_central_impulse(Vector3(0, 0.6, -1.6))
		"fight":
			# (test_zz_history_fight fights them)
			if st.fight == null:
				era.put_player(era.stage.settled(era.stage.place.spot(b.at)), 0.0)
			else:
				for m: Dictionary in b.get("burn", []):
					if era.stage.use.has(m.id):
						(era.stage.use[m.id] as Interactable).use(era.player)
				st.fight._win()
		"raft":
			# (test_zz_history_barzan takes it over)
			if st.raft == null:
				era.stage.use.take.use(era.player)
			else:
				st.raft._land()
		"reach", "lead":
			var to := era.stage.place.spot(b.get("to", b.get("at")))
			era.put_player(to, 0.0)
			if b["do"] == "lead":
				for w: String in b.who:
					era.stage.people[w].global_position = to + Vector3(1, 0, 1)


## From the first step to the last. `unmet`: pages that only the archive has.
func play_through(unmet: Array) -> void:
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
	if era.chapter.states.later.has("hero"):
		assert_eq(era.player.outfit_look, era.chapter.states.later.hero[1], "the hero is dressed for the time")
	assert_true(era.ask != null, "leaving is a question")
	assert_true(get_tree().paused)
	if era.ask == null:
		await _shut()
		return
	era.ask.cancel()
	assert_false(get_tree().paused)
	assert_true(era.is_inside_tree(), "and staying is an answer")
	var most := era.chapter.codex.keys().filter(func(p: String) -> bool: return not era.story.state.pages.has(p))
	assert_eq(most, unmet, "every other page is met on the way")
	await _shut()
