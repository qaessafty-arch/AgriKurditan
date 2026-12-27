extends TestCase
## The backpack's page and keys on Rojan (BackpackPanel), and that the old
## superpowers cannot be used there.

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


func test_the_key_and_the_gamepad_open_it_and_do_nothing_else() -> void:
	var ammo := rj.player.firearm.gun.ammo
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_BACK
	pad.pressed = true
	get_viewport().push_input(pad)
	assert_true(_page() != null, "Back on a gamepad")
	assert_eq(rj.player.firearm.gun.ammo, ammo, "and no shot goes off")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.pressed = true
	get_viewport().push_input(key)
	assert_false(get_tree().paused, "Tab closes it")
	await _seconds(0.4)
	key = key.duplicate()
	get_viewport().push_input(key)
	assert_true(_page() != null, "and opens it")
	_page().close()
