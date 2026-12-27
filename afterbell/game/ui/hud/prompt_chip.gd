class_name PromptChip
extends Control
## What can be done here, with the key or gamepad button for it drawn as a
## cap. For keyboard and gamepad; a touch screen has its own button.

const TALL := 44.0

var key := ""
var text := ""


func _init() -> void:
	name = "Prompt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(p_key: String, words: String) -> void:
	if p_key != key or words != text:
		key = p_key
		text = words
		queue_redraw()


func _draw() -> void:
	if text == "":
		return
	var font := get_theme_default_font()
	var line := Lang.figures(text)
	var fs := int(20 * float(Settings.get_value("ui/text_scale")))
	var words := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var cap := maxf(30.0, UITheme.STRONG.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0)
	var wide := cap + words + 34.0
	var x := (size.x - wide) * 0.5
	draw_style_box(HudStyle.plate(0.55), Rect2(x, 0, wide, TALL))
	var sb := StyleBoxFlat.new()
	sb.bg_color = HudStyle.SOFT
	sb.set_corner_radius_all(HudStyle.RADIUS)
	draw_style_box(sb, Rect2(x + 7.0, 7.0, cap, 30.0))
	draw_string(UITheme.STRONG, Vector2(x + 7.0, 28.0), key, HORIZONTAL_ALIGNMENT_CENTER, cap, 17, HudStyle.CHARCOAL)
	draw_string(font, Vector2(x + cap + 19.0, TALL * 0.5 + fs * 0.36), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HudStyle.SOFT)
