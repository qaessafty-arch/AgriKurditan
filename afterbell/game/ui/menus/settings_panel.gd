class_name SettingsPanel
extends PanelContainer
## Settings screen built from a declarative row list. Every row edits one key
## of the Settings autoload, which validates and persists the value, so the
## panel itself holds no state. Used by the title screen and the pause menu.

signal closed
signal edit_layout_requested

const ROWS := [
	["Audio"],
	["audio/master", "Master volume", "slider"],
	["audio/music", "Ambience", "slider"],
	["audio/sfx", "Effects", "slider"],
	["Graphics"],
	["graphics/quality", "Quality", "choice", ["low", "medium", "high"]],
	["graphics/resolution_scale", "Render scale", "slider"],
	["graphics/fps_cap", "Frame rate", "choice", [30, 60]],
	["Camera"],
	["controls/camera_sensitivity", "Camera sensitivity", "slider"],
	["controls/invert_y", "Invert vertical look", "toggle"],
	["controls/camera_distance", "Camera distance", "slider"],
	["Controls"],
	["ui/touch_controls", "Touch controls", "choice", ["auto", "on", "off"]],
	["ui/button_scale", "Button size", "slider"],
	["ui/left_handed", "Left-handed layout", "toggle"],
	["controls/joystick_mode", "Joystick", "choice", ["floating", "fixed"]],
	["controls/joystick_deadzone", "Stick dead zone", "slider"],
	["controls/haptics", "Vibration", "toggle"],
	["Accessibility"],
	["ui/reduced_motion", "Reduced motion", "toggle"],
	["gameplay/camera_shake", "Camera shake", "slider"],
	["ui/high_contrast", "High-contrast panels", "toggle"],
	["gameplay/aim_assist", "Aim assist strength", "slider"],
	["Interface"],
	["ui/text_scale", "Text size", "slider"],
]

var allow_layout_edit := false
var _list: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.96), 20))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := UITheme.label("Settings", UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(150, 64)
	back.pressed.connect(func(): closed.emit())
	header.add_child(back)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	_build_rows()

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	outer.add_child(footer)
	if allow_layout_edit:
		var edit := Button.new()
		edit.text = "Move buttons"
		edit.custom_minimum_size = Vector2(0, 64)
		edit.pressed.connect(func(): edit_layout_requested.emit())
		footer.add_child(edit)
	var reset := Button.new()
	reset.text = "Reset all"
	reset.custom_minimum_size = Vector2(0, 64)
	reset.pressed.connect(func():
		Settings.reset_to_defaults()
		Settings.save_settings()
		_rebuild())
	footer.add_child(reset)


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_build_rows()


func _build_rows() -> void:
	for row: Array in ROWS:
		if row.size() == 1:
			var h := UITheme.label(str(row[0]), UITheme.FONT_SMALL, UITheme.MUTED)
			_list.add_child(h)
			continue
		var key: String = row[0]
		var hb := HBoxContainer.new()
		hb.custom_minimum_size = Vector2(0, 60)
		hb.add_theme_constant_override("separation", 16)
		var name_label := UITheme.label(str(row[1]))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(name_label)
		hb.add_child(_editor(key, row))
		_list.add_child(hb)


func _editor(key: String, row: Array) -> Control:
	var current: Variant = Settings.get_value(key)
	match str(row[2]):
		"slider":
			var spec: Array = Settings.SCHEMA[key]
			var s := HSlider.new()
			s.min_value = spec[1]
			s.max_value = spec[2]
			s.step = 0.05
			s.value = current
			s.custom_minimum_size = Vector2(300, 48)
			s.value_changed.connect(func(v: float): Settings.set_value(key, v))
			return s
		"toggle":
			var b := CheckButton.new()
			b.button_pressed = current
			b.custom_minimum_size = Vector2(120, 56)
			b.toggled.connect(func(v: bool): Settings.set_value(key, v))
			return b
		"choice":
			var o := OptionButton.new()
			o.custom_minimum_size = Vector2(300, 56)
			var options: Array = row[3]
			for i in options.size():
				o.add_item(str(options[i]).capitalize() if typeof(options[i]) == TYPE_STRING else "%d FPS" % options[i], i)
			o.selected = options.find(current)
			o.item_selected.connect(func(i: int):
				Settings.set_value(key, options[i]))
			return o
	return Control.new()
