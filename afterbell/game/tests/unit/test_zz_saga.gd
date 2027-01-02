extends TestCase
## The story played on the map (RojanSaga), step by step as a player does it:
## every chapter, side story and legend from its beginning to its end.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false
	SagaSave.on = true
	SagaSave.keeps = false
	SagaSave.begin = {}


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	SagaSave.on = false
	SagaSave.keeps = false
	SagaSave.begin = {}
	await frames(3)


func _open(state: Dictionary) -> void:
	SagaSave.begin = state
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)


func _after(chapters: int) -> Dictionary:
	var st := SagaRules.fresh()
	for i in chapters:
		st.done.append(SagaRules.chapters()[i].id)
	return st


## Reads what is being said, taking option `pick` of every question.
func _read(pick := 0) -> void:
	for i in 400:
		var box := rj.hud.dialogue
		if box.is_open():
			if box.has_choices():
				var opts: Array = box.lines[box.index].choices
				var right := opts.find_custom(func(o: Dictionary) -> bool: return o.get("right", false))
				var stay := opts.find_custom(func(o: Dictionary) -> bool: return o.id == "stay")
				box.pick(stay if stay >= 0 else (right if right >= 0 else mini(pick, opts.size() - 1)))
			else:
				box.advance()
				box._cooldown = 0.0
		elif not rj.saga.busy:
			return
		await frames(1)
	fail("the talk does not end: %s %d" % [rj.saga.state.tale, rj.saga.state.beat])


func _stand(at: Vector2) -> void:
	await rj.build_round(rj.terrain.ground(at))
	rj.player.teleport_to(rj.terrain.ground(at) + Vector3.UP * 0.1)
	await physics_frames(3)


## Does the step now, as its words ask. False when nothing came of it.
func _do_step(pick := 0) -> bool:
	var s := rj.saga
	var was := [s.state.tale, s.state.beat]
	var b := s.beat()
	var to := s.target()
	assert_true(to != Vector2.INF, "%s step %d shows where" % was)
	assert_true(s.objective() != "", "%s step %d says what" % was)
	match str(b["do"]):
		"talk", "puzzle", "ending":
			s._talked(b.who)
			await _read(pick)
		"look":
			s._used(b.id)
			await _read(pick)
		"gather":
			for m: Dictionary in b.marks:
				if m.has("who"):
					s._talked(m.who)
				else:
					s._used(m.id)
				await _read(pick)
		"radio":
			s._used("radio")
			await frames(2)
			assert_true(s.tuner != null, "%s step %d: the radio is in hand" % was)
			for st: Dictionary in b.stations:
				s.tuner.dial.value = st.on
				s.tuner._process(2.0)
			s.tuner._close()
			await frames(2)
			await _read(pick)
		_:
			await _stand(s.stage.clear_ground(to))
			for w: SagaPerson in s.stage.watchers:
				w.round_of = []
				w.model.rotation.y = atan2(w.position.x - rj.player.position.x, w.position.z - rj.player.position.z)
			for who: Variant in (b.who if b.get("who") is Array else []):
				s.stage.people[who].global_position = rj.player.global_position + Vector3(2, 0, 0)
			s._t = 0.0
			await physics_frames(3)
	return [s.state.tale, s.state.beat] != was


func _play(id: String, pick := 0) -> void:
	var s := rj.saga
	await _go()
	var n: int = (SagaRules.tale(id).beats as Array).size()
	for i in n + 1:
		if s.state.tale != id:
			break
		var at: int = s.state.beat
		if not await _do_step(pick):
			fail("%s stops at step %d (%s)" % [id, at, s.objective()])
			s.state.tale = ""
			return
	await _wait()
	assert_true(s.state.done.has(id), "%s is told" % id)


## Goes to where the tale begins: nobody is carried there.
func _go() -> void:
	var s := rj.saga
	if not s.state.going:
		return
	assert_eq(s.target(), SagaRules.start(s.state.tale), "%s: the way is shown" % s.state.tale)
	assert_true(s.objective() != "")
	await _stand(s.stage.clear_ground(SagaRules.start(s.state.tale)))
	s._t = 0.0
	await physics_frames(3)
	assert_false(s.state.going, "%s begins there" % s.state.tale)
	await _wait()


func test_the_next_chapter_waits_where_it_begins() -> void:
	await _open(_after(3))
	await _wait()
	var s := rj.saga
	var id := SagaRules.next_chapter(s.state)
	s.stage.clear()
	s.state.tale = ""
	await _stand(SagaRules.start(id) + Vector2(-400, 0))
	var was := rj.player.global_position
	s.begin(id)
	await physics_frames(30)
	assert_true(s.state.going and not s.busy)
	assert_true(rj.player.global_position.distance_to(was) < 3.0, "nobody is carried there")
	assert_true(SagaRules.parse(JSON.parse_string(JSON.stringify(s.state))).going, "and the save knows it")
	assert_false(SagaRules.parse({"tale": "", "beat": 0, "got": [], "chose": {}, "found": [], "done": [], "endings": []}).going, "an older save is read")
	await _go()
	assert_eq(s.state.tale, id)


func test_seen_from_afar_one_can_still_get_away() -> void:
	await _open(_after(12))
	await _wait()
	var s := rj.saga
	for t: Dictionary in SagaRules.chapters() + SagaRules.sides():
		for i in (t.beats as Array).size():
			if t.beats[i]["do"] != "sneak":
				continue
			s.stage.clear()
			s.state.tale = t.id
			s.state.beat = i
			s.state.going = false
			await rj.build_round(rj.terrain.ground(SagaRules.spot(t.beats[i].at)))
			s.stage.people_for(s.state)
			s._enter()
			var w: SagaPerson = s.stage.watchers[0]
			w.round_of = []
			var at := Vector3.INF
			for far: float in [9.0, 8.0, 10.0, 12.0]:
				for turn in 12:
					w.model.rotation.y = turn * TAU / 12.0
					var p := w.global_position + Vector3(sin(w.model.rotation.y), 0, cos(w.model.rotation.y)) * far
					rj.player.teleport_to(rj.terrain.ground(Vector2(p.x, p.z)) + Vector3.UP * 0.1)
					await physics_frames(2)
					if s.stage.sees(w):
						at = rj.player.global_position
						break
				if at != Vector3.INF:
					break
			if at == Vector3.INF:
				continue
			s._t = 0.0
			await physics_frames(20)
			assert_eq(s.caught, 0, "%s: seen, not caught" % t.id)
			assert_true(s._alarm > 0.0)
			assert_true(rj.player.global_position.distance_to(at) < 2.0, "and still there")
			return
	fail("no watcher could see")


## Lets a scene of the story come to rest.
func _wait() -> void:
	for i in 300:
		if rj.hud.dialogue.is_open():
			rj.hud.dialogue.pick(1)   # "Stay a while" after a chapter
		if not rj.saga.busy:
			return
		await frames(1)


func test_the_story_begins_and_nobody_is_at_war() -> void:
	await _open(SagaRules.fresh())
	await _wait()
	assert_eq(rj.saga.state.tale, SagaRules.chapters()[0].id)
	assert_true(rj.player.peaceful)
	assert_false(rj.player.firearm.granted, "no gun")
	assert_true(rj.hosts == null, "no war")
	assert_eq(rj.forces.soldiers.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.side == "militia").size(), 0, "no militia")
	assert_true(rj.hud.objective_label.text != "", "rj.hud.objective_label.text != ''")
	for b: Control in [rj.hud.btn_attack, rj.hud.btn_shoot, rj.hud.btn_grenade]:
		assert_false(b.visible)


func test_every_chapter_can_be_played_to_its_end() -> void:
	for half: Array in [[0, 7], [7, 8], [8, 12]]:      # Chapter 8 is Sherko's: its own scene
		var st := _after(half[0])
		st.tale = SagaRules.chapters()[half[0]].id
		await _open(st)
		await _wait()
		for i in range(half[0], half[1]):
			var id: String = SagaRules.chapters()[i].id
			if rj.saga.state.tale != id:
				rj.saga.begin(id)
				await _wait()
				await _go()
			assert_eq(rj.player.outfit, "peshmerga" if i == 7 else "villager")
			if i == 7:
				# played up to its last step: the scene is loaded anew after it
				while rj.saga.state.beat < SagaRules.tale(id).beats.size() - 1:
					if not await _do_step():
						fail("stops at %d" % rj.saga.state.beat)
						break
			else:
				await _play(id)
		if half[1] == 12:
			assert_eq(rj.saga.state.endings.size(), 1, "an ending was seen")
		rj.queue_free()
		await frames(4)


func test_every_side_story_can_be_played_to_its_end() -> void:
	await _open(_after(12))
	await _wait()
	for t: Dictionary in SagaRules.sides():
		assert_true(rj.saga.stage.people.has(t.id), "%s waits" % t.giver)
		rj.saga._talked(t.id)
		await _read()
		await _play(t.id)
		await _wait()


func test_every_legend_can_be_played_to_its_end() -> void:
	await _open(_after(12))
	await _wait()
	for t: Dictionary in SagaRules.legends():
		rj.saga.begin(t.id)
		await _wait()
		await _play(t.id)
		await _wait()
	assert_true(rj.saga.stage.things.is_empty(), "nothing of them is left standing")


func test_people_and_things_stand_free_on_the_ground() -> void:
	await _open(_after(12))
	await _wait()
	var here := Vector2.INF
	for t: Dictionary in SagaRules.chapters() + SagaRules.sides() + SagaRules.legends():
		var all := SagaRules.cast(t.id, 99).values()
		for b: Dictionary in t.beats:
			for m: Dictionary in [b] + b.get("marks", []):
				if m.has("at"):
					all.append(m.at)
		for at: Array in all:
			var want := SagaRules.spot(at)
			if want.distance_to(here) > 60.0:      # solid land and houses are round us already
				await rj.build_round(rj.terrain.ground(want))
				await physics_frames(2)
				here = want
			rj.saga.stage.spots.clear()
			var got := rj.saga.stage.clear_ground(want)
			assert_true(rj.saga.stage.spots.has(want), "%s: free ground near %s" % [t.id, at])
			assert_true(rj.terrain.normal(got.x, got.y).y > 0.7, "%s: %s is not on a cliff" % [t.id, at])


func test_a_watcher_sends_you_back() -> void:
	await _open(_after(12))
	await _wait()
	for t: Dictionary in SagaRules.chapters() + SagaRules.sides():
		for i in (t.beats as Array).size():
			if t.beats[i]["do"] != "sneak":
				continue
			var s := rj.saga
			s.stage.clear()
			s.state.tale = t.id
			s.state.beat = i
			await rj.build_round(rj.terrain.ground(SagaRules.spot(t.beats[i].at)))
			s.stage.people_for(s.state)
			s._enter()
			var w: SagaPerson = s.stage.watchers[0]
			w.round_of = []
			var ahead := w.global_position + Vector3(sin(w.model.rotation.y), 0, cos(w.model.rotation.y)) * 1.4
			rj.player.teleport_to(ahead + Vector3.UP * 0.2)
			s._t = 0.0
			await physics_frames(4)
			await _wait()
			assert_eq(s.caught, 1, t.id)
			assert_true(Vector2(rj.player.position.x, rj.player.position.z).distance_to(SagaRules.spot(t.beats[i].back)) < 14.0, "Vector2(rj.player.position.x, rj.player.position.z).distance_to(SagaRules.spot(t.beats[i].back)) < 14.0")
			assert_eq(s.state.beat, i, "still that step")
			return


func test_the_storys_page_shows_where_it_stands() -> void:
	var st := _after(3)
	st.found = [SagaThree.EVIDENCE.keys()[0]]
	st.endings = ["banner"]
	await _open(st)
	await _wait()
	var menu := PauseMenu.new()
	menu.rojan = rj
	rj.add_child(menu)
	menu.open_missions()
	await frames(3)
	var page: SagaPanel = menu._sub
	var words := page.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.has("Chapter 4: %s" % SagaRules.chapters()[3].title), "words.has('Chapter 4: s'  SagaRules.chapters()[3].title)")
	assert_true(words.has(SagaThree.EVIDENCE.values()[0][0]), "words.has(SagaThree.EVIDENCE.values()[0][0])")
	assert_eq(SagaPanel.state_of(st, SagaRules.chapters()[3].id), "open")
	assert_eq(SagaPanel.state_of(st, SagaRules.chapters()[4].id), "later")
	menu._sub.emit_signal(&"closed")
