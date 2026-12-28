extends TestCase
## The touch screen's wheel, arrows, tilt and pedals (F107), and B43: with
## the horn on the reload button the HUD took a driver for a shooter, so
## BRAKE and HANDBRAKE were taps that pressed nothing, and a driver without
## a gun had no GO.

const SCREENS := [[false, Vector2(1280, 720)], [false, Vector2(1600, 720)], [false, Vector2(960, 720)], [true, Vector2(720, 1280)], [true, Vector2(720, 1600)]]
var hud: HUD
var c: Offroader


func before_each() -> void:
	Settings.reset_to_defaults(false)
	Settings.set_value("ui/touch_controls", "on", false)
	hud = HUD.new()
	add_child(hud)
	c = Car.make("offroader") as Offroader
	c.freeze = true
	add_child(c)
	await frames(2)


func after_each() -> void:
	hud.drive_pad.release()
	for a: StringName in [InputActions.SHOOT, InputActions.ATTACK, InputActions.JUMP, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT]:
		Input.action_release(a)
	Settings.reset_to_defaults(false)
	hud.queue_free()
	c.queue_free()
	await frames(2)


func _in_the_car() -> void:
	hud.set_ride(c.hud_state(0.0))
	await frames(2)


func _touch(at: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	return e


func _drag(from: Vector2, to: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.position = to
	e.relative = to - from
	return e


func test_brake_and_handbrake_are_held() -> void:
	Settings.set_value("controls/drive_steer", "stick", false)
	for armed: bool in [false, true]:
		hud.set_armed(armed, false)
		await _in_the_car()
		assert_eq(hud.btn_attack.mode, "hold", "BRAKE is held (armed %s)" % armed)
		assert_eq(hud.btn_jump.mode, "hold", "HANDBRAKE is held")
		assert_eq(hud.btn_shoot.mode, "hold", "GO is held")
		assert_true(hud.btn_shoot.visible, "GO is there")
		assert_true(hud.joystick.visible, "the stick steers")
		assert_false(hud.drive_pad.wheel.visible)
		hud.set_ride({})
	assert_true(hud._gun_shown(), "on foot the gun is back")


func test_a_horse_keeps_its_gun() -> void:
	hud.set_armed(true, false)
	hud.set_ride({"words": {"jump": "LEAP", "shoot": "SHOOT", "reload": "RELOAD"}})
	assert_false(hud.pedals())
	assert_false(hud.drive_pad.gas.visible)


func test_the_wheel_turns_with_the_finger_and_runs_back() -> void:
	await _in_the_car()
	var w := hud.drive_pad.wheel
	assert_true(w.visible and hud.drive_pad.gas.visible and hud.drive_pad.brake.visible)
	assert_false(hud.joystick.visible or hud.btn_shoot.visible or hud.btn_attack.visible, "in place of the old ones")
	var mid := w.get_global_rect().get_center()
	var r := w.radius * 0.8
	w._touch_input(_touch(mid + Vector2(0, -r), true))
	var was := mid + Vector2(0, -r)
	for i in range(1, 13):
		var to := mid + Vector2.from_angle(-PI * 0.5 + i * 0.1) * r
		w._touch_input(_drag(was, to))
		was = to
	assert_near(w.turn, 1.2, 0.03, "as far as the finger went round")
	assert_near(Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT), 1.2 / TouchWheel.TURN, 0.03, "and the car is told so")
	for i in range(13, 40):
		var to := mid + Vector2.from_angle(-PI * 0.5 + i * 0.1) * r
		w._touch_input(_drag(was, to))
		was = to
	assert_near(w.output, 1.0, 0.001, "no further than its lock")
	w._touch_input(_touch(was, false))
	assert_eq(Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT), 0.0, "let go")
	await get_tree().create_timer(0.7).timeout
	assert_near(w.turn, 0.0, 0.02, "and it runs back")
	Settings.set_value("controls/steer_sensitivity", 2.0, false)
	assert_near(w.full(), TouchWheel.TURN * 0.5, 0.001, "more sensitive: half the turning")


func test_a_finger_across_the_middle_does_not_spin_it() -> void:
	var a := TouchWheel.turned(Vector2(1, 0), Vector2(0, 5), 120.0)
	assert_true(absf(a) < 0.01, "%.3f" % a)
	assert_near(TouchWheel.turned(Vector2(0, -100), Vector2(10, 0), 120.0), 0.1, 0.001, "over the top to the right")
	assert_true(TouchWheel.turned(Vector2(0, 100), Vector2(10, 0), 120.0) < 0.0, "under it the other way")


func test_the_arrows_and_the_pedals() -> void:
	Settings.set_value("controls/drive_steer", "arrows", false)
	await _in_the_car()
	var w := hud.drive_pad.wheel
	var mid := w.get_global_rect().get_center()
	w._touch_input(_touch(mid - Vector2(50, 0), true))
	assert_near(Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT), -1.0, 0.001)
	w._touch_input(_drag(mid - Vector2(50, 0), mid + Vector2(50, 0)))
	assert_near(Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT), 1.0, 0.001, "slid over to the other")
	w._touch_input(_touch(mid, false))
	var g := hud.drive_pad.gas
	var box := g.get_global_rect()
	g._touch_input(_touch(Vector2(box.get_center().x, box.end.y - 2), true))
	assert_near(Input.get_action_strength(InputActions.SHOOT), TouchPedal.LEAST, 0.03, "its foot: a little")
	g._touch_input(_drag(Vector2.ZERO, Vector2(box.get_center().x, box.position.y + 10)))
	assert_near(Input.get_action_strength(InputActions.SHOOT), 1.0, 0.001, "its head: all of it")
	hud.set_ride({})
	assert_eq(Input.get_action_strength(InputActions.SHOOT), 0.0, "out of the car nothing stays pressed")


func test_leaning_the_phone() -> void:
	assert_eq(DrivePad.leant(Vector3.ZERO, 1.0), 0.0, "no sensor, no steering")
	assert_eq(DrivePad.leant(Vector3(0.1, -9.8, 0), 1.0), 0.0, "a hand that shakes")
	var g := func(deg: float) -> Vector3: return Vector3(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)) * 0.7, -cos(deg_to_rad(deg)) * 0.71) * 9.8
	assert_between(DrivePad.leant(g.call(15.0), 1.0), 0.4, 0.6, "half over to the right")
	assert_near(DrivePad.leant(g.call(-40.0), 1.0), -1.0, 0.001)
	assert_true(DrivePad.leant(g.call(10.0), 2.0) > DrivePad.leant(g.call(10.0), 1.0))


func test_nothing_lies_over_anything_on_any_screen() -> void:
	for sc: Array in SCREENS:
		for s: float in [0.8, 1.0, 1.4]:
			for left: bool in [false, true]:
				var sr := Rect2(Vector2(24, 0) if not sc[0] else Vector2(0, 24), sc[1] - (Vector2(24, 0) if not sc[0] else Vector2(0, 24)))
				var L := DrivePad.places(sc[0], sr, s, left)
				assert_true(DrivePad.fits(L, sc[0], sr), "%s size %.1f left %s" % [sc[1], s, left])
				assert_true(L.wheel[1].x >= 76.0 and L.gas[1].x >= 34.0 and L.dodge[1].x >= 24.0, "big enough on %s at %.1f (%.0f %.0f)" % [sc[1], s, L.wheel[1].x, L.dodge[1].x])
				assert_true((L.wheel[0].x < sr.get_center().x) != left, "the wheel under the other thumb")


func test_a_wrong_way_of_steering_is_not_kept() -> void:
	assert_false(Settings.set_value("controls/drive_steer", "feet", false))
	assert_eq(DrivePad.way(), "wheel")
	assert_eq(Settings.validate("controls/steer_sensitivity", 99.0), 2.0)


func test_the_middle_of_the_wheel_is_the_horn() -> void:
	await _in_the_car()
	assert_false(hud.btn_reload.visible, "so its button is not there twice")
	var w := hud.drive_pad.wheel
	var mid := w.get_global_rect().get_center()
	var heard := {"n": 0}
	var ear := _Ear.new()
	ear.heard = heard
	add_child(ear)
	w._touch_input(_touch(mid, true))
	w._touch_input(_touch(mid, false))
	await frames(2)
	assert_eq(heard.n, 1, "a tap on it")
	w._touch_input(_touch(mid, true))
	w._touch_input(_drag(mid, mid + Vector2(w.radius * 0.8, 0)))
	w._touch_input(_touch(mid + Vector2(w.radius * 0.8, 0), false))
	await frames(2)
	assert_eq(heard.n, 1, "a turn that began there is no horn")
	ear.queue_free()
	Settings.set_value("controls/drive_steer", "arrows", false)
	hud._layout()
	assert_true(hud.btn_reload.visible)
	assert_eq(hud.btn_reload.icon_name, "horn")


class _Ear extends Node:
	var heard := {}
	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed(InputActions.RELOAD):
			heard.n += 1


func test_after_a_drive_the_gun_s_buttons_say_what_they_said() -> void:
	hud.set_armed(true, false)
	hud.set_firearm(5, 5, 0.0)
	assert_eq(hud.btn_shoot.badge, "5")
	await _in_the_car()
	assert_eq(hud.btn_shoot.badge, "", "a pedal has no rounds")
	assert_false(hud.btn_reload.dimmed, "nor is a horn empty")
	hud.set_ride({})
	assert_eq(hud.btn_shoot.badge, "5", "and back on foot")
	assert_true(hud.btn_reload.dimmed, "a full magazine")


func test_the_gun_s_card_leaves_the_feet_free() -> void:
	for wide: float in [1280.0, 1600.0]:
		var sr := Rect2(0, 0, wide, 720)
		var L := HudPlaces.compute(false, sr, 1.0, false)
		var taken: Array[Rect2] = []
		for id: String in L:
			if L[id] is Array:
				taken.append(Rect2(L[id][0] - Vector2.ONE * L[id][1], Vector2.ONE * L[id][1] * 2.0))
		assert_true(WeaponCard.spot(false, sr, true, taken).x > sr.get_center().x + 20.0, "on %.0f" % wide)
