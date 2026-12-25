extends TestCase
## Tracking on the Rojan map: the wind and whom it warns, what may be hunted,
## reading a sign, trails that lead to their animal, noticing, the tracking
## view on a key and on the touch button, and what a careless hunt costs.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	Input.action_release(InputActions.TRACK)
	Settings.set_value("ui/touch_controls", "auto", false)
	RojanAnimal.wind = Vector2.ZERO
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


func _stand(p: Vector2) -> void:
	rj.chunks.build_all_now(rj.terrain.ground(p))
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.1)
	rj.rig.snap()


# --- the rules ---------------------------------------------------------------

func test_the_wind_turns_slowly_and_is_the_same_for_everyone() -> void:
	var turned := false
	for d in range(1, 6):
		for q in 96:
			var h := q * 0.25
			var w := Hunting.wind(d, h)
			assert_eq(w, Hunting.wind(d, h), "the same hour, the same wind")
			assert_between(w.length(), Hunting.CALM - 0.001, 1.0)
			var next := Hunting.wind(d, h + 0.05)
			assert_true(absf(w.angle_to(next)) < 0.35, "it does not jump at day %d, %.2f" % [d, h])
			turned = turned or absf(w.angle_to(Hunting.wind(1, 0.0))) > 1.0
	assert_true(turned, "it does turn in the end")
	assert_true(Hunting.wind(2, 9.0, "storm").length() > Hunting.wind(2, 9.0, "clear").length(), "a storm blows harder")


func test_an_animal_smells_only_who_stands_upwind() -> void:
	var east := Vector2(0.6, 0.0)      # it blows to the east
	assert_true(Hunting.smells(Vector2(60, 0), Vector2.ZERO, east), "the scent is carried to it")
	assert_false(Hunting.smells(Vector2(-60, 0), Vector2.ZERO, east), "from downwind it knows nothing")
	assert_false(Hunting.smells(Vector2(0, 60), Vector2.ZERO, east), "nor from the side")
	assert_false(Hunting.smells(Vector2(300, 0), Vector2.ZERO, east), "nor far off")
	assert_true(Hunting.smells(Vector2(-5, 0), Vector2.ZERO, east), "but very near it always does")
	assert_false(Hunting.smells(Vector2(5, 0), Vector2.ZERO, Vector2.ZERO), "no wind is kept in co-op")


func test_words_for_ways_and_ages() -> void:
	assert_eq(Hunting.heading(Vector2(0, -1)), "north")
	assert_eq(Hunting.heading(Vector2(1, 0)), "east")
	assert_eq(Hunting.heading(Vector2(-1, 1)), "south-west")
	assert_eq(Hunting.wind_words(Vector2(0.2, 0)), "Light wind from the west")
	assert_eq(Hunting.age_words(0.1), "only minutes old")
	assert_eq(Hunting.age_words(5.2), "about 5 hours old")
	var lines := Hunting.read({"species": "doe", "kind": "deer", "born": 10.0, "way": Vector2(0, 1)}, 13.0, "spring")
	assert_eq(lines[0], "Doe tracks, light, about 3 hours old")
	assert_eq(lines[1], "Heading south")
	assert_true(lines[2].contains("spring"), "and the rule for her")
	assert_eq(Hunting.read({"species": "stag", "kind": "dung", "born": 10.0, "way": Vector2.UP}, 13.0, "autumn").size(), 1, "droppings point nowhere")


func test_what_may_be_hunted() -> void:
	assert_eq(Hunting.wrong("stag", "spring", false), "")
	assert_eq(Hunting.wrong("doe", "spring", false), "doe")
	assert_eq(Hunting.wrong("doe", "autumn", false), "")
	assert_eq(Hunting.wrong("wolf", "winter", false), "wolf")
	assert_eq(Hunting.wrong("wolf", "winter", true), "", "a wolf that came for you is another matter")
	for id: String in ["doe", "wolf", "left"]:
		assert_true(int(Reputation.DEEDS[id].moves.honor) < 0, "%s costs honor" % id)


# --- on the map ----------------------------------------------------------------

func test_a_trail_leads_to_its_animal_and_is_read_on_the_way() -> void:
	await _load()
	var t := rj.tracks
	var stag: RojanAnimal = rj.wildlife.animals.filter(func(a: RojanAnimal) -> bool: return a.species == "stag")[0]
	for s: Dictionary in t.signs.duplicate():
		t._drop(s)
	assert_true(t.signs.is_empty() and t.near(Vector2.ZERO, 3000.0).is_empty())
	var end := Vector2(stag.global_position.x, stag.global_position.z)
	_stand(end + Vector2(150, 0))
	t.lay_trail(stag, RojanTracks.now_hours())
	assert_true(t.signs.size() > 20, "a trail to follow: %d signs" % t.signs.size())
	var near_end := RojanTracks._flat(t.signs[0].at)
	assert_true(near_end.distance_to(end) < 8.0, "it ends where the animal is")
	var far: Dictionary = t.signs[-1]
	assert_true(RojanTracks._flat(far.at).distance_to(end) > 60.0, "and starts well off")
	assert_true(float(far.born) < float(t.signs[0].born) - 4.0, "older the further back")
	# each print points on to the next: followed blind, it brings you there
	var right := 0
	for i in range(1, t.signs.size()):
		var on := RojanTracks._flat(t.signs[i - 1].at) - RojanTracks._flat(t.signs[i].at)
		if on.normalized().dot(t.signs[i].way) > 0.5:
			right += 1
	assert_true(right > t.signs.size() * 0.85, "the prints point the way they went")
	for s: Dictionary in t.signs:
		assert_near(s.at.y, rj.terrain.height(s.at.x, s.at.z), 0.01, "on the ground")
	# noticed only from near, further off when crouched
	assert_false(far.seen)
	var way: Vector2 = Vector2(-(far.way as Vector2).y, (far.way as Vector2).x)
	_stand(RojanTracks._flat(far.at) + way * 8.5)
	await physics_frames(20)
	assert_false(far.seen, "8.5 m off, standing: not noticed")
	assert_eq(t.reach_now(), RojanTracks.SEE)
	_stand(RojanTracks._flat(far.at) + way * 3.0)
	await physics_frames(20)
	assert_true(far.seen, "from three metres it is")


func test_the_view_is_held_on_q_and_a_short_press_is_still_blink() -> void:
	await _load()
	var t := rj.tracks
	var p := RojanTracks._flat(rj.player.global_position) + Vector2(2, 0)
	t.put(p, "deer", "stag", Vector2(0, -1), RojanTracks.now_hours() - 2.0)
	await physics_frames(15)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_Q
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(2)
	assert_false(t.view, "not at once: it could be a short press")
	rj.player._track_ms -= 400
	await frames(20)
	assert_true(t.view, "held: the ground is read")
	var card := rj.find_children("*", "TrackCard", true, false)[0] as TrackCard
	assert_true(card.visible)
	assert_true(card.words().contains("Stag tracks, heavy, about 2 hours old"), card.words())
	assert_true(card.words().contains("Heading north"), card.words())
	assert_true(card.words().contains("wind from the"), "and the wind")
	assert_eq(t._marks.multimesh.visible_instance_count, 1, "one sign noticed, one ring")
	var up := InputEventKey.new()
	up.physical_keycode = KEY_Q
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await frames(3)
	assert_false(t.view or card.visible, "let go: gone")
	# the short press
	# tried is enough: whether there is room to land is Blink's own matter
	var blinks := [0]
	rj.player.blink.blinked.connect(func(_f: Vector3, _t: Vector3) -> void: blinks[0] += 1)
	rj.player.blink.failed.connect(func(_why: String) -> void: blinks[0] += 1)
	var a := InputEventKey.new()
	a.physical_keycode = KEY_Q
	a.pressed = true
	rj.player._unhandled_input(a)
	var b := InputEventKey.new()
	b.physical_keycode = KEY_Q
	rj.player._unhandled_input(b)
	assert_eq(blinks[0], 1, "a tap of Q is the Blink it was")


func test_the_track_button_on_a_phone() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	await _load()
	var b := rj.hud.btn_track
	rj.hud._layout()
	assert_true(b.visible, "a button for it")
	var mine := Rect2(b.position, b.size)
	for c: TouchControl in rj.hud._touch_controls + [rj.hud.btn_view]:
		if c.visible and c != rj.hud.joystick:
			assert_false(mine.intersects(Rect2(c.position, c.size)), "clear of %s" % c.layout_id)
	b.pressed.emit()
	await frames(3)
	assert_true(rj.tracks.view, "on with a tap")
	b.pressed.emit()
	await frames(3)
	assert_false(rj.tracks.view, "and off with the next")


func test_a_deer_bolts_from_a_scent_it_cannot_see() -> void:
	await _load()
	var doe: RojanAnimal = rj.wildlife.animals.filter(func(a: RojanAnimal) -> bool: return a.species == "doe")[0]
	var at := RojanTracks._flat(doe.global_position)
	_stand(at + Vector2(-70, 0))
	rj.player.crouching = true
	doe.process_mode = Node.PROCESS_MODE_INHERIT
	for a in rj.wildlife.animals:
		if a.herd == doe.herd:
			a.state = RojanAnimal.State.GRAZE
			a._noticed = 0.0
	RojanAnimal.wind = Vector2(-0.6, 0)
	for i in 20:
		doe._look_around()
	assert_eq(doe.state, RojanAnimal.State.GRAZE, "low and downwind: it goes on grazing")
	RojanAnimal.wind = Vector2(0.6, 0)
	for i in 20:
		doe._look_around()
	assert_eq(doe.state, RojanAnimal.State.FLEE, "the wind turns, and it is gone")


func test_a_careless_hunt_costs_and_a_followed_one_pays() -> void:
	await _load()
	var rep := rj.commander.rep
	var of := func(sp: String) -> RojanAnimal:
		return rj.wildlife.animals.filter(func(a: RojanAnimal) -> bool: return a.species == sp and a.is_alive())[0]
	var shoot := func(a: RojanAnimal, amount: float) -> void:
		var h := Hit.make(amount, Hit.Kind.LIGHT, rj.player, Vector3.ZERO, 0.0)
		h.point = a.aim_point()
		a.take_hit(h)
	Campaign.world.day = 1
	var doe: RojanAnimal = of.call("doe")
	shoot.call(doe, 500.0)
	assert_eq(rep.of("honor"), Reputation.START.honor - 3, "a doe in spring")
	doe.take(rj.player)
	assert_eq(rep.of("honor"), Reputation.START.honor - 3, "taken where it stood: no praise for that")
	var wolf: RojanAnimal = of.call("wolf")
	shoot.call(wolf, 500.0)
	assert_eq(rep.of("honor"), Reputation.START.honor - 7, "a wolf that did nothing")
	var other: RojanAnimal = of.call("wolf")
	other.attacked = true
	shoot.call(other, 500.0)
	assert_eq(rep.of("honor"), Reputation.START.honor - 7, "one that attacked is your right")
	var stag: RojanAnimal = of.call("stag")
	shoot.call(stag, 40.0)
	stag.global_position += Vector3(60, 0, 0)
	shoot.call(stag, 500.0)
	stag.take(rj.player)
	assert_eq(rep.of("honor"), Reputation.START.honor - 6, "wounded, followed and found")
	var hare: RojanAnimal = of.call("hare")
	shoot.call(hare, 500.0)
	Campaign.world.day += 1
	rj.commander._look_t = 0.0
	await frames(3)
	assert_eq(rep.of("honor"), Reputation.START.honor - 8, "left to lie for a day")
	await frames(3)
	assert_eq(rep.of("honor"), Reputation.START.honor - 8, "told once")


func test_the_signs_stay_within_their_number() -> void:
	await _load()
	var t := rj.tracks
	for i in RojanTracks.MOST + 300:
		t.put(Vector2(i % 200, i / 200.0) * 0.7, "deer", "doe", Vector2.RIGHT, RojanTracks.now_hours())
	assert_true(t.signs.size() <= RojanTracks.MOST, "%d" % t.signs.size())
	assert_true(t._draw["deer"].multimesh.visible_instance_count <= RojanTracks.MOST)
	var held := 0
	for c: Vector2i in t._cells:
		held += (t._cells[c] as Array).size()
	assert_eq(held, t.signs.size(), "none is forgotten in a cell")
