class_name TouchJoystick
extends TouchControl
## On-screen analogue stick.
##
## "floating" mode: touching anywhere in the activation zone (left part of
## the screen) places the stick under the thumb, which avoids missed touches
## on phones of every size. "fixed" mode: the stick stays where the layout
## puts it. The output is written into the move_* InputMap actions with
## analogue strength, so the player code reads it exactly like a gamepad.

signal vector_changed(v: Vector2)

var zone := Rect2()          # activation area for floating mode
var output := Vector2.ZERO
var _finger := -1
var _origin := Vector2.ZERO  # stick centre while touched (local to parent)


func _touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1 and _accepts(t.position):
			_finger = t.index
			_origin = t.position if Settings.get_value("controls/joystick_mode") == "floating" else get_global_rect().get_center()
			_update(t.position)
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _finger:
			release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		if dr.index == _finger:
			_update(dr.position)
			get_viewport().set_input_as_handled()


func _accepts(p: Vector2) -> bool:
	if Settings.get_value("controls/joystick_mode") == "floating":
		return zone.has_point(p) or hit(p)
	return hit(p)


func _update(p: Vector2) -> void:
	var v := (p - _origin) / radius
	set_output(v.limit_length(1.0))
	queue_redraw()


## Writes a stick vector into the move actions (also used by tests).
func set_output(v: Vector2) -> void:
	output = v
	_press(InputActions.MOVE_LEFT, maxf(0.0, -v.x))
	_press(InputActions.MOVE_RIGHT, maxf(0.0, v.x))
	_press(InputActions.MOVE_FORWARD, maxf(0.0, -v.y))
	_press(InputActions.MOVE_BACK, maxf(0.0, v.y))
	Input.set_meta("virtual_stick_active", v.length() > 0.0)
	vector_changed.emit(v)


func _press(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func release() -> void:
	_finger = -1
	set_output(Vector2.ZERO)
	queue_redraw()


func is_active() -> bool:
	return _finger != -1


func _on_editing_changed() -> void:
	release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


func _draw() -> void:
	var c := size / 2.0
	if _finger != -1:
		c = _origin - global_position
	var base_alpha := 0.55 if _finger != -1 else 0.32
	var shape := DiscBatch.new()
	shape.disc(c, radius, Color(HudStyle.CHARCOAL, base_alpha)).ring(c, radius, 3.0, Color(1, 1, 1, 0.35))
	var knob := c + output * radius * 0.62
	shape.disc(knob, radius * 0.42, Color(HudStyle.SOFT, 0.85 if _finger != -1 else 0.55))
	shape.ring(knob, radius * 0.42, 2.0, Color(HudStyle.CHARCOAL, 0.6)).flush(self)
	_draw_edit_frame()
