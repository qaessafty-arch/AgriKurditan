class_name UseLine
extends PanelContainer
## A short plate over the game while something is being used: its name and
## how far it is. Gone as soon as it is done or given up.

var _name: Label
var _bar: ProgressBar


func _init() -> void:
	name = "UseLine"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HudStyle.card(0.7))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_name = UITheme.label("", UITheme.FONT_SMALL, HudStyle.SOFT)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_name)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.custom_minimum_size = Vector2(210, 6)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b: Array in [["background", Color(HudStyle.SOFT, 0.2)], ["fill", HudStyle.GOLD]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = b[1]
		_bar.add_theme_stylebox_override(b[0], sb)
	v.add_child(_bar)


func show_work(id: String, part: float) -> void:
	visible = id != ""
	if not visible:
		return
	_name.text = PackItems.get_name_of(id)
	_bar.value = part
	reset_size()
	var sr := Screen.safe_rect()
	position = Vector2(sr.get_center().x - size.x * 0.5, sr.position.y + sr.size.y * 0.62)
