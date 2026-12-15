class_name TouchControl
extends Control
## Base for on-screen touch controls.
##
## Touches are handled in _input() with explicit finger-index tracking rather
## than through the GUI focus system, so several controls can be held at
## once (move with the left thumb while holding RUN with the right).
##
## Each control has a layout id; in layout-edit mode a drag moves it and the
## offset is stored in Settings, which is how players reposition controls.

signal layout_moved

@export var layout_id: String = ""
var editing := false
var default_center := Vector2.ZERO   # set by the HUD from anchors + safe area
var radius := 60.0
var _edit_finger := -1
var _edit_grab := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Positions the control around default_center + the saved offset.
func place(center: Vector2, r: float) -> void:
	default_center = center
	radius = r
	_apply_layout()


func _apply_layout() -> void:
	var c := default_center + Settings.get_layout_offset(layout_id)
	size = Vector2(radius, radius) * 2.0
	position = c - Vector2(radius, radius)
	apply_opacity()
	queue_redraw()


## Settings > Controls > Button opacity. self_modulate, so the HUD's own
## modulate fades (Titan form) still multiply on top. Full while editing.
func apply_opacity() -> void:
	self_modulate.a = 1.0 if editing else float(Settings.get_value("ui/hud_opacity"))


func center() -> Vector2:
	return position + size / 2.0


func hit(p: Vector2) -> bool:
	return p.distance_to(get_global_rect().get_center()) <= radius * 1.15


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if editing:
		_edit_input(event)
		return
	_touch_input(event)


## Override in subclasses.
func _touch_input(_event: InputEvent) -> void:
	pass


func _edit_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _edit_finger == -1 and hit(t.position):
			_edit_finger = t.index
			_edit_grab = t.position - get_global_rect().get_center()
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _edit_finger:
			_edit_finger = -1
			var offset := (get_global_rect().get_center() - default_center)
			Settings.set_layout_offset(layout_id, offset.round())
			layout_moved.emit()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _edit_finger:
		var vp := get_viewport_rect().size
		var c := ((event as InputEventScreenDrag).position - _edit_grab).clamp(Vector2(radius, radius), vp - Vector2(radius, radius))
		position = c - size / 2.0
		queue_redraw()
		get_viewport().set_input_as_handled()


func set_editing(value: bool) -> void:
	editing = value
	_edit_finger = -1
	apply_opacity()
	_on_editing_changed()
	queue_redraw()


func _on_editing_changed() -> void:
	pass


func _draw_edit_frame() -> void:
	if editing:
		draw_arc(size / 2.0, radius + 6, 0, TAU, 48, UITheme.MUSTARD, 3.0, true)
