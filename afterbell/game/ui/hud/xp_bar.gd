class_name XPBar
extends Control
## Level and progress to the next level, under the vitals.

var level := 1
var fraction := 0.0
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = get_theme_default_font()


func set_xp(_xp: int, p_level: int, into: int, span: int) -> void:
	level = p_level
	fraction = clampf(float(into) / maxf(1.0, float(span)), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var lw := 46.0
	if _font:
		draw_string(_font, Vector2(0, size.y + 1), "LV %d" % level, HORIZONTAL_ALIGNMENT_LEFT, lw, 13, UITheme.MUSTARD)
	var r := Rect2(lw, 2, size.x - lw, size.y - 4)
	draw_rect(r.grow(1.5), Color(0, 0, 0, 0.45))
	draw_rect(r, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(r.position, Vector2(r.size.x * fraction, r.size.y)), UITheme.MUSTARD)
