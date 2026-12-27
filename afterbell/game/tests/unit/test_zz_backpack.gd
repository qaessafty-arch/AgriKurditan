extends TestCase
## The backpack in the world (RojanPack, BackpackPanel): its button and key,
## using and giving up, leaving and taking, the market, the save, and that
## the old superpowers cannot be used on Rojan.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)


func after_each() -> void:
	get_tree().paused = false
	rj.queue_free()
	await frames(2)


func _press(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	get_viewport().push_input(e)
	Input.parse_input_event(e)
	await physics_frames(3)
	var up := InputEventAction.new()
	up.action = action
	Input.parse_input_event(up)
	await frames(2)


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _page() -> BackpackPanel:
	return rj.get_node_or_null("BackpackPage") as BackpackPanel


func test_the_old_superpowers_do_nothing_here() -> void:
	var p := rj.player
	assert_false(p.powers, "off on Rojan")
	assert_false(rj.hud.old_powers)
	var at := p.global_position
	var energy := p.stats.energy
	for a: StringName in [InputActions.BLINK, InputActions.POWER, InputActions.ULT, InputActions.TITAN]:
		await _press(a)
	assert_near(Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length(), 0.0, 0.3, "nobody blinks away")
	assert_true(p.stats.energy >= energy, "and no energy is spent")
	assert_true(p.titan.state == TitanController.State.HUMAN, "nor becomes a giant")


func test_the_key_opens_and_closes_the_page_and_a_page_leads_on() -> void:
	rj.open_pack()
	assert_true(_page() != null and get_tree().paused, "open, and alone the game waits")
	var made := _page().cells.size()
	assert_true(made >= 15)
	assert_eq(BackpackPanel.open(rj), _page(), "never two")
	_page().close()
	assert_false(get_tree().paused)
	assert_true(rj.hud.visible)
	await _seconds(0.4)
	assert_true(_page() == null, "gone")
	rj.open_pack()
	_page().go("map")
	assert_true(rj.pause_menu != null and rj.pause_menu.map != null, "the map from the backpack")
	rj._toggle_pause()


func test_opening_and_closing_often_leaves_nothing_behind() -> void:
	rj.open_pack()
	_page().close()
	await _seconds(0.4)
	var had := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i in 12:
		rj.open_pack()
		await frames(2)
		_page().close()
		await _seconds(0.25)
	assert_true(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= had + 1, "no nodes left over")
	assert_true(rj.player.input_enabled and not get_tree().paused)


func test_the_page_fills_its_places_again_instead_of_making_new() -> void:
	rj.open_pack()
	var first := _page().cells[0]
	_page().show_kind("heal")
	assert_true(_page().rows.size() >= 3 and _page().rows.all(func(r: Dictionary) -> bool: return r.kind == "heal"))
	_page().show_kind("")
	assert_eq(_page().cells[0], first)
	_page().close()


func test_treating_a_wound_takes_its_time_and_one_dressing() -> void:
	var s := rj.player.stats
	assert_eq(rj.pack.why_not("dressing"), "You are not hurt")
	s.health = 50.0
	var had := rj.pack.pack.count("dressing")
	assert_true(rj.pack.use("dressing"))
	assert_false(rj.pack.use("tea"), "one thing at a time")
	await physics_frames(30)
	assert_eq(rj.pack.pack.count("dressing"), had, "not yet")
	await physics_frames(170)
	assert_eq(rj.pack.pack.count("dressing"), had - 1)
	assert_true(s.health >= 69.0, "better: %f" % s.health)


func test_a_shot_gives_the_treatment_up_and_costs_nothing() -> void:
	rj.player.stats.health = 50.0
	rj.pack.use("dressing")
	await physics_frames(10)
	rj.player.firearm.shots += 1
	await physics_frames(3)
	assert_eq(rj.pack.using, "")
	assert_eq(rj.pack.pack.count("dressing"), int(PackItems.START.dressing))


func test_leaving_and_taking_lose_nothing() -> void:
	var b := rj.pack.pack
	var had := b.count("rounds_rifle")
	assert_true(rj.pack.drop(0, 40))
	assert_eq(b.count("rounds_rifle"), had - 40)
	assert_eq(rj.pack.near().size(), 1, "it lies there")
	var d: PackDrop = rj.pack.near()[0][0]
	assert_eq(rj.pack.take_up(d), 40)
	assert_eq(rj.pack.take_up(d), 0, "once only, however often it is asked")
	assert_eq(b.count("rounds_rifle"), had)
	b.set_keep(0, true)
	assert_false(rj.pack.drop(0, 1), "what is kept is not left by mistake")


func test_a_full_pack_leaves_the_rest_lying() -> void:
	var b := rj.pack.pack
	b.places.clear()
	b.add("first_aid", 9)
	b.add("dressing", 4)
	var d := rj.pack._lay({"dressing": 9}, rj.player.global_position)
	assert_eq(rj.pack.take_up(d), 1)
	assert_eq(int(d.holds.dressing), 8)
	assert_true(b.weight() <= b.room())


func test_only_so_many_things_lie_about() -> void:
	for i in RojanPack.MOST_DROPS + 6:
		rj.pack._lay({"tea": 1}, rj.player.global_position + Vector3(i * 0.3, 0, 2))
	assert_true(rj.pack.drops.size() <= RojanPack.MOST_DROPS)


func test_the_gun_empties_the_pack_and_the_crate_fills_it() -> void:
	var f := rj.player.firearm
	f.pouch = rj.pack.pack
	assert_eq(f.gun.id, "rifle")
	f.gun.ammo = 0
	f.gun.start_reload()
	await physics_frames(300)
	assert_eq(f.gun.ammo, f.gun.magazine())
	assert_eq(rj.pack.pack.count("rounds_rifle"), 60 - f.gun.magazine())
	assert_eq(rj.hud.weapon_card.reserve, 60 - f.gun.magazine(), "the card counts what is left")
	assert_true(rj.pack.restock() > 0)
	assert_eq(rj.pack.pack.count("rounds_rifle"), 60)
	assert_eq(rj.pack.restock(), 0, "no more than that")


func test_the_torch_and_the_look() -> void:
	assert_true(rj.pack.use("torch"))
	assert_true(rj.pack.torch_on())
	rj.pack.use("torch")
	assert_false(rj.pack.torch_on())
	for i in PackItems.PACKS.size():
		var m := PackModel.mesh(i)
		assert_eq(m.get_surface_count(), 1, "one draw")
		assert_between(m.get_faces().size() / 3, 500, 9000)
	assert_true(rj.player.model.skeleton.get_node_or_null("Backpack") != null, "on the back")


func test_the_save_brings_it_back() -> void:
	rj.pack.pack.level = 1
	rj.pack.pack.take("dressing", 2)
	var d := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_false(d.is_empty(), "it reads its own save")
	rj.pack.pack = Backpack.fresh()
	RojanSave.apply(rj, d)
	assert_eq([rj.pack.pack.level, rj.pack.pack.count("dressing")], [1, 1])
	var old := JSON.parse_string(JSON.stringify(RojanSave.capture(rj))) as Dictionary
	old.erase("pack")
	assert_false(RojanSave.parse(JSON.parse_string(JSON.stringify(old))).is_empty(), "a save from before still opens")
	old["pack"] = {"level": 9, "places": []}
	assert_true(RojanSave.parse(JSON.parse_string(JSON.stringify(old))).is_empty(), "a broken one does not")


func test_the_owner_gives_and_takes_what_is_in_it() -> void:
	RojanOwnerGifts.use(rj, "give", "largest_pack")
	assert_eq(rj.pack.pack.level, 3)
	RojanOwnerGifts.use(rj, "give", "pack:first_aid")
	assert_eq(rj.pack.pack.count("first_aid"), 4)
	RojanOwnerGifts.use(rj, "take", "pack:first_aid")
	assert_eq(rj.pack.pack.count("first_aid"), 0)
	rj.pack.pack.add("first_aid", 20)
	RojanOwnerGifts.use(rj, "take", "largest_pack")
	assert_true(rj.pack.pack.weight() <= rj.pack.pack.room(), "what no longer fits lies on the ground")
