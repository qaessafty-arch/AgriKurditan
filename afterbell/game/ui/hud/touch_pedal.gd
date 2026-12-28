class_name TouchPedal
extends TouchControl
## A pedal under the right thumb (F107): further up it is pressed harder. It
## gives the action a strength, as a trigger does.

const LEAST := 0.40            ## at its foot
const FULL_AT := 0.62          ## how far up it is down to the floor

var action: StringName
var icon_name := "gas"
var tall := 1.7                ## its height, in widths
var strength := 0.0
var _finger := -1


func _init(p_action: StringName, p_icon: String, p_tall: float) -> void:
	super._init()
	action = p_action
	icon_name = p_icon
	tall = p_tall


## Half its size for a radius (half its width).
static func half(r: float, p_tall: float) -> Vector2:
	return Vector2(r, r * p_tall)


## How hard a finger presses, by how far up the pedal it lies (0 foot .. 1).
static func press(up: float) -> float:
	return lerpf(LEAST, 1.0, clampf(up / FULL_AT, 0.0, 1.0))


func _apply_layout() -> void:
	size = half(radius, tall) * 2.0
	position = default_center - size * 0.5
	apply_opacity()
	queue_redraw()


func hit(p: Vector2) -> bool:
	return get_global_rect().grow_individual(4.0, 10.0, 4.0, 14.0).has_point(p)


func _touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1 and hit(t.position):
			_finger = t.index
			Events.haptic_requested.emit("light")
			_set_to(t.position)
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _finger:
			release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _finger != -1 and (event as InputEventScreenDrag).index == _finger:
		_set_to((event as InputEventScreenDrag).position)
		get_viewport().set_input_as_handled()


func _set_to(p: Vector2) -> void:
	var box := get_global_rect()
	strength = press((box.end.y - p.y) / maxf(box.size.y, 1.0))
	Input.action_press(action, strength)
	queue_redraw()


func release() -> void:
	if _finger != -1 or strength > 0.0:
		Input.action_release(action)
	_finger = -1
	strength = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()) or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


func _draw() -> void:
	var on := strength > 0.0
	var sink := 3.0 if on else 0.0
	var box := Rect2(Vector2(sink, sink), size - Vector2(sink, sink) * 2.0)
	var sb := HudStyle.plate(0.86 if on else 0.62)
	sb.set_corner_radius_all(12)
	sb.border_color = Color(HudStyle.SOFT, 0.75 if on else 0.4)
	sb.set_border_width_all(2)
	draw_style_box(sb, box)
	# the treads, lit as far as it is pressed
	var n := int(tall * 4.0)
	var room := box.size.y - 26.0
	for i in n:
		var up := (i + 0.5) / n
		var y := box.end.y - 13.0 - room * up
		var lit := on and up <= (strength - LEAST) / (1.0 - LEAST) + 0.02
		if absf(y - box.get_center().y) < radius * 0.44:
			continue
		draw_line(Vector2(box.position.x + 14.0, y), Vector2(box.end.x - 14.0, y), Color(HudStyle.GOLD if lit else HudStyle.SOFT, 0.95 if lit else 0.30), 4.0)
	var k := radius * 0.78
	draw_texture_rect(Icons.tex(icon_name, int(k * 1.4)), Rect2(box.get_center() - Vector2(k, k) * 0.5, Vector2(k, k)), false, Color(HudStyle.SOFT, 1.0 if on else 0.85))
