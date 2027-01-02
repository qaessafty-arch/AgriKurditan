extends TestCase
## The wild on the Rojan map: who lives there, what they do left alone, how
## they hunt and stand up for themselves, the glasses and the journal.

var rj: Rojan


func after_each() -> void:
	if rj:
		rj.queue_free()
	rj = null
	WildAir.hour = 10.0
	WildAir.weather = "clear"
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)


func _stand(p: Vector2) -> Vector3:
	var g := rj.terrain.ground(p)
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(5)
	return rj.player.global_position


func _put(sp: String, at: Vector2, herd := "", young := false) -> RojanAnimal:
	var a := RojanAnimal.new().setup(sp, rj.terrain.ground(at), 500 + rj.wildlife.animals.size(), herd, young)
	a.wildlife = rj.wildlife
	rj.wildlife.add_child(a)
	a.set_meta(&"index", -1)
	rj.wildlife.animals.append(a)
	return a


func _clear_land() -> void:
	for a in rj.wildlife.animals.duplicate():
		rj.wildlife.animals.erase(a)
		a.queue_free()


func test_who_lives_here_and_an_old_save_keeps_its_places() -> void:
	await _load()
	var w := rj.wildlife
	for g: Array in WildKinds.MORE:
		for sp: String in g[2]:
			assert_true(w.alive(sp) >= int(g[1]), "%s live here" % sp)
	var first := RojanWildlife.HERDS * 4 + RojanWildlife.HARES + RojanWildlife.PACKS * 3 + RojanWildlife.BEYOND[0] * 4 + RojanWildlife.BEYOND[1] + RojanWildlife.BEYOND[2] * 3
	for a in w.animals:
		var index := int(a.get_meta(&"index"))
		if index < first:
			assert_true(a.species in ["stag", "doe", "hare", "wolf"] and not a.young, "the first %d are who they were" % first)
		if a.young:
			assert_true(is_instance_valid(a.mother) and a.mother.herd == a.herd, "a young one has its mother")
	assert_eq(RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj)))).hunt.journal.xp, 0.0, "the journal is in the save")


func test_left_alone_they_feed_drink_and_rest() -> void:
	await _load()
	var p := await _stand(Vector2(50, 350))
	rj.player.crouching = true
	RojanAnimal.wind = Vector2.ZERO
	var did := {}
	var a := _put("doe", Vector2(p.x + 200.0, p.z))
	a.did.connect(func(_a: RojanAnimal, what: String) -> void: did[what] = true)
	WildAir.hour = 7.0
	a.mind.thirst = 1.0
	a.home = a.global_position
	var left := 0.0
	while left < 240.0 and did.size() < 3:
		a._physics_process(0.1)
		left += 0.1
		if int(left * 10) % 400 == 0:
			await frames(1)
	assert_true(did.has("drink"), "thirsty, it goes to the water (%s)" % str(did.keys()))
	assert_true(did.has("feed") or did.has("watch"), "and feeds")
	WildAir.hour = 13.0
	did.clear()
	a._graze_to = Vector3.INF
	for i in 900:
		a._physics_process(0.1)
	assert_true(did.has("rest"), "at noon it lies up (%s)" % str(did.keys()))


func test_a_bear_warns_and_lets_you_go_or_charges() -> void:
	await _load()
	_clear_land()
	var p := await _stand(Vector2(50, 350))
	var b := _put("bear", Vector2(p.x, p.z - 20.0))
	await physics_frames(20)
	assert_eq(b.state, RojanAnimal.State.GUARD, "too near: it stands and warns")
	rj.player.teleport_to(rj.terrain.ground(Vector2(p.x, p.z + 45.0)) + Vector3.UP * 0.2)
	await seconds(1.5)
	assert_true(b.state != RojanAnimal.State.GUARD and b.state != RojanAnimal.State.CHASE, "you step back and it goes its way")
	assert_false(b.attacked)
	b.global_position = rj.terrain.ground(Vector2(p.x, p.z + 30.0))
	b.state = RojanAnimal.State.GRAZE
	await seconds(RojanAnimal.WARNING + 1.5)
	assert_true(b.attacked, "stay, and it comes")


func test_wolves_take_a_hare_and_feed() -> void:
	await _load()
	_clear_land()
	var p := await _stand(Vector2(50, 350))
	var at := Vector2(p.x + 160.0, p.z)
	WildAir.hour = 21.0
	var w := _put("wolf", at, "pack_t")
	var h := _put("hare", at + Vector2(40, 0))
	rj.wildlife._kill_t = 0.0
	w.mind.hunger = 1.0
	h._puff = 0.0
	await seconds(1.0)
	var left := 0.0
	while left < 60.0 and h.is_alive():
		WildAir.hour = 21.0
		h._puff = 0.0             # it has been run before
		w.mind.hunger = maxf(w.mind.hunger, 0.9)
		await physics_frames(10)
		left += 0.17
	assert_false(h.is_alive(), "the hare is caught (wolf %s)" % RojanAnimal.State.keys()[w.state])
	assert_eq(w.state, RojanAnimal.State.EAT, "and the wolf feeds")
	assert_false(rj.wildlife.may_hunt(), "no second kill for a while")
	assert_eq(rj.wildlife.carried_count(), 0, "nothing of it is the player's")


func test_noise_makes_a_deer_listen() -> void:
	await _load()
	_clear_land()
	var p := await _stand(Vector2(50, 350))
	var d := _put("doe", Vector2(p.x + 40.0, p.z))
	RojanAnimal.wind = Vector2.ZERO
	d.set_physics_process(false)
	WildAir.weather = "fog"
	WildAir.hour = 0.0
	WildAir.made = 50.0
	d._look_around()
	assert_eq(d.state, RojanAnimal.State.LISTEN, "heard but not seen: it stands and listens")
	WildAir.made = 0.0
	for i in 4:
		d._look_around()
	assert_eq(d.state, RojanAnimal.State.GRAZE, "quiet again: it goes on")


func test_the_glasses_name_an_animal_and_fill_the_journal() -> void:
	await _load()
	_clear_land()
	var p := await _stand(Vector2(50, 350))
	var r := _put("ram", Vector2(p.x, p.z - 160.0))
	r.set_physics_process(false)
	r.activity = "feed"
	await seconds(0.8)
	assert_true(rj.glasses.raise(true), "they are in the pack")
	await frames(30)
	rj.rig.camera.look_at(r.aim_point())
	assert_eq(rj.glasses.looked_at(), r, "the ram in the middle of the view")
	rj.glasses._t = 0.0
	rj.glasses.target = r
	rj.wildlife.journal.watched("ram", 30.0, "feed")
	assert_eq(rj.wildlife.journal.level("ram"), 1)
	rj.glasses.raise(false)
	assert_eq(rj.rig.scope, 1.0, "and the view is as it was")
	if rj.pack.stores:
		rj.pack.pack.take("binoculars", 1)
		assert_false(rj.glasses.raise(true), "none, no view")


func test_every_track_kind_can_be_laid() -> void:
	await _load()
	await _stand(Vector2(50, 350))
	var t := rj.tracks
	for sp: String in WildKinds.ALL:
		for k: String in [RojanTracks.PRINT_OF[sp], "hair", "dug", "bed", "blood", "dung"]:
			var n := t.signs.size()
			t.put(Vector2(54, 356), k, sp, Vector2.RIGHT, RojanTracks.now_hours(), "x")
			assert_eq(t.signs.size(), n + 1, "%s of a %s" % [k, sp])
	var s: Dictionary = t.signs[-1]
	var now := RojanTracks.now_hours()
	var was := t.looks(s, now)
	t._worn += Vector2(5, 1)
	assert_true(t.looks(s, now) > was, "the weather makes it look older")


func seconds(s: float) -> void:
	await physics_frames(int(s * 60.0))


func test_a_gamepad_holds_the_view_button_for_the_glasses() -> void:
	await _load()
	await _stand(Vector2(50, 350))
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_DPAD_UP
	e.pressed = true
	var was: bool = Settings.get_value("gameplay/first_person")
	rj.glasses._input(e)
	rj.glasses._hold(RojanGlasses.HOLD + 0.05)
	assert_true(rj.glasses.up, "held: the glasses")
	var off: InputEventJoypadButton = e.duplicate()
	off.pressed = false
	rj.glasses._input(off)
	assert_eq(Settings.get_value("gameplay/first_person"), was, "and letting go changes nothing")
	rj.glasses.raise(false)
	rj.glasses._input(e)
	rj.glasses._input(off)
	assert_eq(Settings.get_value("gameplay/first_person"), not was, "a short press: first person")
	assert_false(rj.glasses.up)
	Settings.set_value("gameplay/first_person", was, false)
