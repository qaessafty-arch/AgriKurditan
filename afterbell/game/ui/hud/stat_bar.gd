class_name StatBar
extends Control
## A rounded value bar with a trailing "recent change" segment, so a drop in
## health or stamina reads at a glance.

@export var fill_color := Color("d45a4a")
var value := 1.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var warning := false:
	set(v):
		warning = v
		queue_redraw()
var _trail := 1.0


func _process(delta: float) -> void:
	if not is_equal_approx(_trail, value):
		_trail = move_toward(_trail, value, delta * (0.6 if _trail > value else 4.0))
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var rad := size.y / 2.0
	_draw_round(r, Color(0, 0, 0, 0.45), rad)
	var inner := r.grow(-2.0)
	if _trail > value:
		_draw_round(Rect2(inner.position, Vector2(inner.size.x * _trail, inner.size.y)), Color(1, 1, 1, 0.35), rad - 2)
	var c := fill_color
	if warning:
		c = c.lerp(Color.WHITE, 0.35 + 0.35 * sin(Time.get_ticks_msec() / 120.0))
		queue_redraw()
	if value > 0.0:
		_draw_round(Rect2(inner.position, Vector2(maxf(inner.size.y, inner.size.x * value), inner.size.y)), c, rad - 2)


func _draw_round(rect: Rect2, color: Color, rad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, rect)
