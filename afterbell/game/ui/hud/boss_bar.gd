class_name BossBar
extends Control
## A boss's name, title and health across the top of the screen, with a
## trailing loss segment and a notch at the phase-two threshold.

var boss_name := ""
var title := ""
var fraction := 1.0
var _trail := 1.0
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_font = get_theme_default_font()


func show_boss(p_name: String, p_title: String, p_fraction: float, p_visible: bool) -> void:
	if p_name != boss_name:
		_trail = 1.0
	boss_name = p_name
	title = p_title
	fraction = clampf(p_fraction, 0.0, 1.0)
	visible = p_visible and p_name != ""
	queue_redraw()


func _process(delta: float) -> void:
	if visible and _trail > fraction:
		_trail = maxf(fraction, _trail - 0.35 * delta)
		queue_redraw()


func _draw() -> void:
	if _font == null:
		return
	var w := size.x
	draw_string(_font, Vector2(0, 20), boss_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, w, 22, UITheme.CREAM)
	draw_string(_font, Vector2(0, 38), title, HORIZONTAL_ALIGNMENT_CENTER, w, 14, UITheme.MUTED)
	var r := Rect2(0, 44, w, 10)
	draw_rect(r.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(r, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(0, 44, w * _trail, 10), Color(1, 1, 1, 0.5))
	draw_rect(Rect2(0, 44, w * fraction, 10), UITheme.RED.lerp(UITheme.MUSTARD, 0.15))
	draw_line(Vector2(w * 0.5, 42), Vector2(w * 0.5, 56), UITheme.CREAM, 2.0)
