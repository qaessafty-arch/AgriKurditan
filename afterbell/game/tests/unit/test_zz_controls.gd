extends TestCase
## The player's own keys (KeyBinds, KeyList), the scope's own sensitivity,
## the left hand's fire button and the rifle layout.


func after_each() -> void:
	Settings.set_value("controls/bindings", {})   # saved: the keys page saves what it is given
	Settings.set_value("controls/scope_sensitivity", 1.0, false)
	Settings.set_value("ui/left_fire", false, false)
	Settings.set_value("ui/touch_controls", "auto", false)
	Screen.force("")


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.pressed = true
	return e


func test_a_new_key_works_and_the_old_one_stops() -> void:
	Settings.set_value("controls/bindings", KeyBinds.assign({}, &"reload", "key", KEY_O), false)
	assert_true(_key(KEY_O).is_action(&"reload"), "O reloads")
	assert_false(_key(KEY_R).is_action(&"reload"), "R no longer does")
	assert_eq(KeyBinds.word(&"reload"), "O", "and the words follow")
	Settings.set_value("controls/bindings", {}, false)
	assert_true(_key(KEY_R).is_action(&"reload"), "the usual keys come back")


func test_no_action_is_ever_left_without_its_key() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var binds := {}
	var acts: Array = KeyBinds.NAMES.keys()
	for i in 300:
		var a: StringName = acts[rng.randi() % acts.size()]
		binds = KeyBinds.assign(binds, a, "key", KEY_A + rng.randi() % 26)
		binds = KeyBinds.assign(binds, a, "pad", rng.randi() % 15)
	for a: StringName in acts:
		assert_false(KeyBinds.codes(a, "key", binds).is_empty(), "%s has a key" % a)
	assert_eq(KeyBinds.clean(binds), binds, "what is stored reads back the same")


func test_a_taken_key_is_exchanged() -> void:
	var b := KeyBinds.assign({}, &"whistle", "key", KEY_M)
	assert_eq(KeyBinds.codes(&"whistle", "key", b), [KEY_M], "M calls the ride")
	assert_eq(KeyBinds.codes(&"map", "key", b), [KEY_U], "and U opens the map")


func test_a_gamepad_button_can_be_taken_for_reloading() -> void:
	var b := KeyBinds.assign({}, &"reload", "pad", JOY_BUTTON_B)
	assert_eq(KeyBinds.codes(&"reload", "pad", b), [int(JOY_BUTTON_B)], "B reloads")
	assert_eq(KeyBinds.codes(&"dodge", "pad", b), [int(JOY_BUTTON_LEFT_SHOULDER)], "dodge gets the button given up")
	assert_eq(KeyBinds.clean(b), b, "and is stored so")
	assert_eq(KeyBinds.assign({}, &"shoot", "pad", JOY_BUTTON_B), {}, "the trigger stays the trigger")


func test_leaving_a_menu_cannot_be_given_away() -> void:
	assert_eq(KeyBinds.assign({}, &"jump", "key", KEY_ESCAPE), {}, "Escape stays")
	var b := KeyBinds.assign({}, &"jump", "key", KEY_P)
	Settings.set_value("controls/bindings", b, false)
	assert_false(_key(KEY_P).is_action(InputActions.PAUSE), "P jumps and does not pause too")
	assert_true(_key(KEY_ESCAPE).is_action(InputActions.PAUSE), "Escape still pauses")


func test_a_spoilt_settings_file_is_cleaned() -> void:
	var bad := {"jump": {"key": -4}, "fly_away": {"key": KEY_J}, 5: {"key": KEY_J}, "map": "x",
		"dodge": {"key": KEY_ESCAPE, "pad": 999}, "crouch": {"key": KEY_J, "axe": 1}}
	assert_eq(KeyBinds.clean(bad), {"crouch": {"key": KEY_J}}, "only what makes sense stays")


func test_the_keys_page_takes_a_press() -> void:
	var l := KeyList.new()
	add_child(l)
	await frames(1)
	l.ask(&"map", "key")
	l._input(_key(KEY_O))
	assert_eq(KeyBinds.word(&"map"), "O", "the press is kept")
	assert_eq((l._rows[[&"map", "key"]] as UIButton).text, "O", "and shown")
	l.ask(&"map", "key")
	l._input(_key(KEY_ESCAPE))
	assert_eq(KeyBinds.word(&"map"), "O", "Escape changes nothing")
	assert_true(l._asking.is_empty(), "and stops asking")
	l.queue_free()


func test_the_scope_has_its_own_sensitivity() -> void:
	var rig := CameraRig.new()
	add_child(rig)
	Settings.set_value("controls/scope_sensitivity", 0.5, false)
	assert_near(rig.scope_slow(), 1.0, 0.001, "without a scope nothing changes")
	rig._scope_blend = 4.0
	assert_near(rig.scope_slow(), 0.125, 0.001, "a quarter for four times, and half of that")
	rig.queue_free()


func test_the_left_fire_button_fits_and_shows_only_when_wanted() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	for way: String in ["landscape", "portrait"]:
		Screen.force(way)
		for left: bool in [false, true]:
			var up := way == "portrait"
			var sr := Rect2(0, 40, 720, 1400) if up else Rect2(60, 0, 1360, 720)
			for s: float in [0.75, 1.0, 1.4]:
				var L := HudPlaces.compute(up, sr, s, left)
				var before := HudPlaces.fits(L, up, sr)
				L["fire2"] = HudPlaces.left_fire(up, sr, L["fit_scale"], left)
				assert_eq(HudPlaces.fits(L, up, sr), before, "it crowds nothing: %s, left-handed %s, size %.2f" % [way, left, s])
	Screen.force("landscape")
	var hud := HUD.new()
	add_child(hud)
	hud.set_armed(true, true)
	assert_false(hud.btn_fire2.visible, "away until asked for")
	Settings.set_value("ui/left_fire", true, false)
	assert_true(hud.btn_fire2.visible, "there when asked for")
	hud.set_armed(false, false)
	assert_false(hud.btn_fire2.visible, "the story has none")
	hud.queue_free()


func test_every_preset_keeps_the_buttons_apart() -> void:
	for up: bool in [false, true]:
		var sr := Rect2(0, 40, 720, 1400) if up else Rect2(60, 0, 1360, 720)
		for name: String in HudLayout.PRESETS:
			var L := HudPlaces.compute(up, sr, 1.0, false)
			var ids: Array = L.keys().filter(func(k: String) -> bool: return L[k] is Array)
			for i in ids.size():
				for k in range(i + 1, ids.size()):
					var a := float(L[ids[i]][1]) * float(HudLayout.entry(ids[i], HudLayout.PRESETS[name]).s)
					var b := float(L[ids[k]][1]) * float(HudLayout.entry(ids[k], HudLayout.PRESETS[name]).s)
					var gap := (L[ids[i]][0] as Vector2).distance_to(L[ids[k]][0]) - a - b
					assert_true(gap >= 0.0, "%s: %s and %s, %.0f" % [name, ids[i], ids[k], gap])


func test_idle_overlays_rest() -> void:
	var o := CombatOverlay.new()
	add_child(o)
	assert_false(o.busy(), "nothing near: nothing drawn")
	o.flash_hurt()
	assert_true(o.busy(), "a hit is")
	o.queue_free()
	var c := DamageCounter.new()
	assert_false(c.busy(), "no hits, no figures")
	c.note(10.0, Vector3.ZERO, false, false, 5.0)
	assert_true(c.busy())


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


## A gamepad could not reload, change gun, call the horse or look through
## the player's eyes without setting it up first.
func test_everything_rojan_needs_is_on_a_gamepad() -> void:
	for pair: Array in [[JOY_BUTTON_RIGHT_SHOULDER, &"swap_gun"], [JOY_BUTTON_LEFT_SHOULDER, &"reload"],
			[JOY_BUTTON_DPAD_LEFT, &"whistle"], [JOY_BUTTON_DPAD_UP, &"view"]]:
		assert_true(_pad(pair[0]).is_action(pair[1]), "%s has a button" % pair[1])
	for a: StringName in KeyBinds.NAMES:
		if a != &"map":   # in the pause menu
			assert_true(KeyBinds.FIXED_PAD.has(a) or not KeyBinds.codes(a, "pad", {}).is_empty(), "%s can be done on a gamepad" % a)


func test_a_shared_button_does_rojans_part_with_a_gun() -> void:
	var p := Player.new()
	add_child(p)
	await physics_frames(3)
	p.firearm.gun_first = true
	p._unhandled_input(_pad(JOY_BUTTON_DPAD_UP))
	assert_true(p.titan._hold < 0.0, "the view's button starts no giant")
	p.firearm.gun_first = false
	p._unhandled_input(_pad(JOY_BUTTON_DPAD_UP))
	assert_true(p.titan._hold >= 0.0, "in the story it still does")
	p.queue_free()
	await frames(2)
