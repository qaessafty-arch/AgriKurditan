class_name TouchLookArea
extends Control
## Camera control: any touch that no other control claimed, dragged
## anywhere on the screen, orbits the camera. Sits first in the HUD so
## buttons and the joystick get first refusal (they mark their touches as
## handled). Tracks exactly one finger at a time.

signal look_drag(delta: Vector2)

var _finger := -1
var _last := Vector2.ZERO
var blocked_until := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1 and Time.get_ticks_msec() >= blocked_until:
			if get_viewport().is_input_handled():
				return
			_finger = t.index
			_last = t.position
		elif not t.pressed and t.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _finger:
			look_drag.emit(d.position - _last)
			_last = d.position
			get_viewport().set_input_as_handled()


func release() -> void:
	_finger = -1


func is_active() -> bool:
	return _finger != -1
