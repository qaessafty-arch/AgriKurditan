extends TestCase
## Virtual joystick and multitouch buttons through real InputEventScreen* events.

var joy: TouchJoystick
var run: TouchButton


func before_each() -> void:
	Settings.set_value("controls/joystick_mode", "floating", false)
	joy = TouchJoystick.new()
	joy.layout_id = "test_joy"
	add_child(joy)
	joy.zone = Rect2(0, 300, 500, 420)
	joy.place(Vector2(150, 570), 100)
	run = TouchButton.new()
	run.layout_id = "test_run"
	run.action = InputActions.RUN
	run.mode = "hold"
	add_child(run)
	run.place(Vector2(1100, 600), 50)
	await frames(1)


func after_each() -> void:
	joy.release()
	Input.action_release(InputActions.RUN)
	joy.queue_free()
	run.queue_free()


## push_input() takes window coordinates; the test window size differs from
## the viewport (headless uses a tiny window), so convert explicitly.
func _win(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = _win(pos)
	e.pressed = pressed
	get_viewport().push_input(e)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = _win(pos)
	get_viewport().push_input(e)


func test_floating_stick_drives_move_actions() -> void:
	_touch(0, Vector2(200, 500), true)
	assert_true(joy.is_active(), "stick grabbed inside zone")
	_drag(0, Vector2(300, 500))  # full right
	var v := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN)
	assert_true(v.x > 0.9 and absf(v.y) < 0.05, "right: %s" % v)
	_drag(0, Vector2(200, 450))  # half up
	v = Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN)
	assert_true(v.y < -0.2 and v.y > -0.6, "half up: %s" % v)
	_touch(0, Vector2(200, 450), false)
	v = Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN)
	assert_eq(v, Vector2.ZERO, "released")


func test_touch_outside_zone_ignored() -> void:
	_touch(0, Vector2(900, 100), true)
	assert_false(joy.is_active())
	_touch(0, Vector2(900, 100), false)


func test_multitouch_move_while_running() -> void:
	_touch(0, Vector2(150, 570), true)
	_drag(0, Vector2(150, 470))
	_touch(1, Vector2(1100, 600), true)
	assert_true(Input.is_action_pressed(InputActions.RUN), "run held by second finger")
	assert_true(Input.get_action_strength(InputActions.MOVE_UP) > 0.9, "still moving with first finger")
	_touch(0, Vector2(150, 470), false)
	assert_true(Input.is_action_pressed(InputActions.RUN), "run unaffected by lifting the other finger")
	_touch(1, Vector2(1100, 600), false)
	assert_false(Input.is_action_pressed(InputActions.RUN))


func test_layout_offset_moves_control() -> void:
	Settings.set_layout_offset("test_run", Vector2(-100, 0))
	run.place(Vector2(1100, 600), 50)
	assert_eq(run.get_global_rect().get_center(), Vector2(1000, 600))
	Settings.set_layout_offset("test_run", Vector2.ZERO)
	Settings.reset_layout()


func test_tap_button_triggers_action_event() -> void:
	var tap := TouchButton.new()
	tap.layout_id = "test_tap"
	tap.action = InputActions.SNEAK
	add_child(tap)
	tap.place(Vector2(1100, 300), 50)
	var player := Player.new()
	add_child(player)
	await physics_frames(2)
	_touch(2, Vector2(1100, 300), true)
	await frames(2)
	assert_true(player.sneak_toggled, "SNEAK button toggled sneak through the action event")
	_touch(2, Vector2(1100, 300), false)
	await frames(2)
	player.queue_free()
	tap.queue_free()
