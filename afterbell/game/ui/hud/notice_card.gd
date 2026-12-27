class_name NoticeCard
extends Control
## What a mission has to say, in turn: a small gold heading and a line under
## it, high in the middle, for a few seconds each. Passing messages stay with
## the HUD's toast; these are the ones not to be missed, so they wait for each
## other and for whoever is speaking.

const WIDE := 520.0
const TALL := 64.0
const FOR := 3.6
const MOST := 4              ## waiting ones; the oldest gives way

var heading := ""
var text := ""
var _waiting: Array = []
var _tween: Tween
var _held := false


func _init() -> void:
	name = "NoticeCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDE, TALL)
	modulate.a = 0.0


func say(head: String, line: String) -> void:
	if line == "" or (line == text and is_up()) or _waiting.any(func(w: Array) -> bool: return w[1] == line):
		return
	_waiting.append([head, line])
	if _waiting.size() > MOST:
		_waiting.pop_front()
	_next()


func is_up() -> bool:
	return _tween != null and _tween.is_valid()


func waiting() -> int:
	return _waiting.size()


## Held back while someone is speaking.
func hold(on: bool) -> void:
	_held = on
	_next()


func _next() -> void:
	if _held or is_up() or _waiting.is_empty() or not is_inside_tree():
		return
	var n: Array = _waiting.pop_front()
	heading = n[0]
	text = n[1]
	queue_redraw()
	var quick: bool = Settings.get_value("ui/reduced_motion")
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.0 if quick else 0.16)
	_tween.tween_interval(FOR)
	_tween.tween_property(self, "modulate:a", 0.0, 0.0 if quick else 0.35)
	_tween.finished.connect(func() -> void:
		_tween = null
		_next())


func _draw() -> void:
	if text == "":
		return
	var font := get_theme_default_font()
	var head := Lang.figures(heading)
	var line := Lang.figures(text)
	var fs := int(21 * float(Settings.get_value("ui/text_scale")))
	while fs > 13 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 32.0:
		fs -= 1
	var w := maxf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 40.0
	w = minf(w, size.x)
	draw_style_box(HudStyle.plate(0.62), Rect2((size.x - w) * 0.5, 0, w, size.y))
	draw_rect(Rect2(size.x * 0.5 - 18, 0, 36, 2), HudStyle.GOLD)
	draw_string(UITheme.DISPLAY, Vector2(0, 23), head, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, HudStyle.GOLD)
	draw_string(font, Vector2(0, 50), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, HudStyle.SOFT)
