extends TestCase
## P4: the HUD editor. Drags, snapping, size, opacity, hiding, presets,
## persistence and reset, driven the way a finger would.

var hud: HUD


func before_each() -> void:
	HudLayout.reset()
	hud = HUD.new()
	add_child(hud)
	await frames(2)
	hud.set_editing(true)
	await frames(1)


func after_each() -> void:
	hud.set_editing(false)
	HudLayout.reset()
	hud.queue_free()


func _touch(pos: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = pos
	t.pressed = pressed
	get_viewport().push_input(t, true)


func _drag(pos: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = pos
	get_viewport().push_input(d, true)


func test_drag_moves_snaps_and_saves() -> void:
	var b := hud.btn_jump
	var start := b.center()
	_touch(start, true)
	await frames(1)
	assert_true(b.is_selected, "touching a control selects it")
	assert_eq(hud.editor_bar.selected, "jump", "the toolbar follows the selection")
	_drag(start + Vector2(-123, -61))
	await frames(1)
	_touch(start + Vector2(-123, -61), false)
	await frames(2)
	var off := HudLayout.offset("jump")
	assert_true(off.length() > 40.0, "moved and saved (%s)" % off)
	var c := b.center()
	var on_grid := is_equal_approx(fmod(c.x, HudLayout.GRID), 0.0) or is_equal_approx(fmod(c.y, HudLayout.GRID), 0.0)
	var aligned := false
	for o in [hud.btn_attack, hud.btn_dodge, hud.btn_blink, hud.joystick, hud.btn_guard]:
		if absf(o.center().x - c.x) < 0.5 or absf(o.center().y - c.y) < 0.5:
			aligned = true
	assert_true(on_grid or aligned, "snapped to the grid or another control (%s)" % c)
	assert_eq(HudLayout.preset(), "custom", "a moved layout is Custom")


func test_snap_rule() -> void:
	var s: Array = HudLayout.snap(Vector2(203, 397), [Vector2(210, 100)])
	assert_eq(s[0], Vector2(210, 400), "x onto the other control, y onto the grid")
	assert_eq(float(s[1]), 210.0, "a guide where it snapped")
	assert_true(is_nan(float(s[2])), "no y guide")


func test_size_and_opacity_change_the_control() -> void:
	var r0 := hud.btn_attack.radius
	hud.editor_bar.select("attack")
	HudLayout.change_size("attack", 0.3)
	HudLayout.change_alpha("attack", -0.5)
	hud._layout()
	assert_near(hud.btn_attack.radius, r0 * 1.3, 0.5, "bigger")
	hud.set_editing(false)
	assert_near(hud.btn_attack.self_modulate.a, float(Settings.get_value("ui/hud_opacity")) * 0.5, 0.02, "fainter in play")
	assert_near(HudLayout.size_of("attack"), 1.3, 0.001, "clamped within range")
	HudLayout.change_size("attack", 5.0)
	assert_near(HudLayout.size_of("attack"), HudLayout.SIZE_MAX, 0.001, "never past the maximum")


func test_hide_only_optional_controls() -> void:
	assert_true(HudLayout.toggle_hidden("lock"), "lock can be hidden")
	assert_false(HudLayout.toggle_hidden("attack"), "strike always stays")
	hud._layout()
	assert_true(hud.btn_lock.visible, "still shown while editing, to be shown again")
	hud.set_editing(false)
	assert_false(hud.btn_lock.visible, "hidden in play")
	assert_true(hud.btn_attack.visible or not Settings.touch_controls_visible(), "strike stays")


func test_presets_and_reset() -> void:
	HudLayout.apply_preset("exploration")
	hud._layout()
	assert_eq(HudLayout.preset(), "exploration", "preset recorded")
	assert_near(HudLayout.map_scale(), 1.4, 0.001, "bigger map")
	assert_true(HudLayout.is_hidden("guard"), "combat extras hidden")
	assert_true(hud.minimap.size.x > 150.0 or Screen.is_portrait(), "the map grew on screen")
	HudLayout.apply_preset("combat")
	assert_false(HudLayout.is_hidden("guard"), "a preset replaces the last one")
	assert_near(HudLayout.size_of("attack"), 1.2, 0.001, "combat strike is bigger")
	HudLayout.reset()
	assert_eq(HudLayout.preset(), "default", "reset goes back to default")
	assert_eq(HudLayout.offset("jump"), Vector2.ZERO, "positions back")


func test_layout_survives_a_restart() -> void:
	HudLayout.set_offset("dodge", Vector2(-40, 16))
	HudLayout.change_size("dodge", 0.2)
	HudLayout.toggle_hidden("item")
	Settings.save_settings()
	Settings.set_value(HudLayout._key(), {}, false)   # forget in memory only
	Settings.load_settings()
	assert_eq(HudLayout.offset("dodge"), Vector2(-40, 16), "offset reloaded")
	assert_near(HudLayout.size_of("dodge"), 1.2, 0.001, "size reloaded")
	assert_true(HudLayout.is_hidden("item"), "hidden reloaded")


func test_old_offsets_still_load() -> void:
	Settings.set_value(HudLayout._key(), {"jump": [12.0, -8.0]})
	assert_eq(HudLayout.offset("jump"), Vector2(12, -8), "pre-editor saves keep working")
	assert_near(HudLayout.size_of("jump"), 1.0, 0.001, "default size")
