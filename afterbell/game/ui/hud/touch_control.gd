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
signal selected(control: TouchControl)
## While editing: where the dragged control snapped to (NAN = no guide).
signal guides_changed(gx: float, gy: float)

@export var layout_id: String = ""
var editing := false
var default_center := Vector2.ZERO   # set by the HUD from anchors + safe area
var radius := 60.0
var _edit_finger := -1
var _edit_grab := Vector2.ZERO
var is_selected := false
## Set by the HUD: returns the centres of the other controls (snap targets).
var snap_targets: Callable


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"touch_controls")


## A button is shown here (or so close that a sign with a line of text
## under it would lie on one): a mark in the world is not drawn over it.
static func any_at(tree: SceneTree, at: Vector2) -> bool:
	for c: TouchControl in tree.get_nodes_in_group(&"touch_controls"):
		if c.is_visible_in_tree() and c.get_global_rect().grow(12.0).intersects(Rect2(at - Vector2(26, 9), Vector2(52, 40))):
			return true
	return false


## Positions the control around default_center + the saved offset.
func place(center: Vector2, r: float) -> void:
	default_center = center
	radius = r * HudLayout.size_of(layout_id)
	_apply_layout()


## Stands it exactly here, whatever the player moved: a ride's own places.
func stand(center: Vector2, r: float) -> void:
	default_center = center
	radius = r
	size = Vector2(r, r) * 2.0
	position = center - Vector2(r, r)
	apply_opacity()
	queue_redraw()


func _apply_layout() -> void:
	var c := default_center + HudLayout.offset(layout_id)
	size = Vector2(radius, radius) * 2.0
	position = c - Vector2(radius, radius)
	apply_opacity()
	queue_redraw()


## Settings > Controls > Button opacity. self_modulate, so the HUD's own
## modulate fades still multiply on top. Full while editing.
func apply_opacity() -> void:
	if editing:
		self_modulate.a = 0.35 if HudLayout.is_hidden(layout_id) else 1.0
	else:
		self_modulate.a = float(Settings.get_value("ui/hud_opacity")) * HudLayout.alpha_of(layout_id)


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
			selected.emit(self)
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _edit_finger:
			_edit_finger = -1
			guides_changed.emit(NAN, NAN)
			var offset := (get_global_rect().get_center() - default_center)
			HudLayout.set_offset(layout_id, offset.round())
			layout_moved.emit()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _edit_finger:
		var vp := get_viewport_rect().size
		var c := ((event as InputEventScreenDrag).position - _edit_grab).clamp(Vector2(radius, radius), vp - Vector2(radius, radius))
		if snap_targets.is_valid():
			var s: Array = HudLayout.snap(c, snap_targets.call(self))
			c = (s[0] as Vector2).clamp(Vector2(radius, radius), vp - Vector2(radius, radius))
			guides_changed.emit(float(s[1]), float(s[2]))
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
		var col := HudStyle.FRIEND if is_selected else HudStyle.GOLD
		draw_arc(size / 2.0, radius + 6, 0, TAU, 48, col, 5.0 if is_selected else 3.0, true)
		if HudLayout.is_hidden(layout_id):
			# hidden in play: crossed out, still here so it can be shown again
			var d := radius * 0.6
			draw_line(size / 2.0 - Vector2(d, d), size / 2.0 + Vector2(d, d), Color(1, 0.4, 0.35), 4.0)
