class_name TitanBar
extends Control
## Two thin bars under the vitals while a Titan stands: time left (amber)
## and Stability (stone). Hidden otherwise.

var title := ""
var time_frac := 0.0
var stab_frac := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func set_values(p_title: String, t: float, s: float) -> void:
	title = p_title
	time_frac = clampf(t, 0.0, 1.0)
	stab_frac = clampf(s, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	draw_string(font, Vector2(0, 18), title, HORIZONTAL_ALIGNMENT_LEFT, w, 18, UITheme.CREAM)
	_bar(Vector2(0, 26), w, time_frac, Color("f2a24a"), "TIME")
	_bar(Vector2(0, 46), w, stab_frac, Color("c9bba3") if stab_frac > 0.3 else Color("e0583c"), "STABILITY")


func _bar(at: Vector2, w: float, f: float, col: Color, label: String) -> void:
	var font := get_theme_default_font()
	var bw := w - 96.0
	draw_rect(Rect2(at + Vector2(96, 2), Vector2(bw, 10)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at + Vector2(96, 2), Vector2(bw * f, 10)), col)
	draw_string(font, at + Vector2(0, 12), label, HORIZONTAL_ALIGNMENT_LEFT, 92, 13, Color(1, 1, 1, 0.75))
