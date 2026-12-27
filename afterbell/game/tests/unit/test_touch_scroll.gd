extends TestCase
## A list can be pushed with a finger that comes down on one of its buttons
## (owner, 2026-12-27: "the owner panel can't scroll the lists"), and a tap
## still presses.

var _list: ScrollContainer
var _pressed := 0


func before_each() -> void:
	_pressed = 0
	_list = ScrollContainer.new()
	_list.position = Vector2(100, 100)
	_list.size = Vector2(300, 200)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	_list.add_child(v)
	for i in 20:
		var b := UIButton.new("Row %d" % i)
		b.custom_minimum_size = Vector2(280, 60)
		b.pressed.connect(func() -> void: _pressed += 1)
		v.add_child(b)
	add_child(_list)
	await frames(3)


func after_each() -> void:
	_list.queue_free()
	await frames(1)


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)
	var m := InputEventMouseButton.new()
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.button_index = MOUSE_BUTTON_LEFT
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	m.position = at
	m.global_position = at
	m.pressed = down
	get_viewport().push_input(m, true)


func _slide(at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	e.relative = by
	get_viewport().push_input(e, true)
	var m := InputEventMouseMotion.new()
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.position = at
	m.global_position = at
	m.relative = by
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(m, true)


func test_a_finger_on_a_button_pushes_the_list() -> void:
	var at := Vector2(240, 270)
	_finger(at, true)
	for i in 12:
		at.y -= 12.0
		_slide(at, Vector2(0, -12))
		await frames(1)
	assert_true(_list.scroll_vertical > 60, "it moved: %d" % _list.scroll_vertical)
	_finger(at, false)
	await frames(1)
	assert_eq(_pressed, 0, "and nothing was pressed on the way")


func test_a_tap_still_presses() -> void:
	_finger(Vector2(240, 130), true)
	await frames(1)
	_finger(Vector2(240, 130), false)
	await frames(1)
	assert_eq(_pressed, 1)
	assert_eq(_list.scroll_vertical, 0)
