class_name SettingsPanel
extends PanelContainer
## Settings screen built from a declarative row list. Every row edits one key
## of the Settings autoload, which validates and persists the value, so the
## panel itself holds no state. Used by the title screen and the pause menu.

signal closed
signal edit_layout_requested

const ROWS := [
	["SET_SECTION_AUDIO"],
	["audio/master", "SET_MASTER", "slider"],
	["audio/music", "SET_MUSIC", "slider"],
	["audio/sfx", "SET_SFX", "slider"],
	["SET_SECTION_DISPLAY"],
	["ui/text_scale", "SET_TEXT_SIZE", "slider"],
	["ui/subtitles", "SET_SUBTITLES", "toggle"],
	["graphics/quality", "SET_QUALITY", "choice", ["low", "medium", "high"]],
	["graphics/resolution_scale", "SET_RES_SCALE", "slider"],
	["SET_SECTION_CONTROLS"],
	["ui/touch_controls", "SET_TOUCH", "choice", ["auto", "on", "off"]],
	["ui/button_scale", "SET_BUTTON_SIZE", "slider"],
	["controls/joystick_mode", "SET_JOYSTICK", "choice", ["floating", "fixed"]],
	["controls/joystick_deadzone", "SET_DEADZONE", "slider"],
	["controls/sensitivity", "SET_SENSITIVITY", "slider"],
	["controls/auto_run", "SET_AUTO_RUN", "toggle"],
	["controls/haptics", "SET_HAPTICS", "toggle"],
	["SET_SECTION_GAME"],
	["game/language", "SET_LANGUAGE", "choice", ["en", "es"]],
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
	var title := UITheme.label(tr("MENU_SETTINGS"), UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = tr("BTN_BACK")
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
		edit.text = tr("SET_EDIT_LAYOUT")
		edit.custom_minimum_size = Vector2(0, 64)
		edit.pressed.connect(func(): edit_layout_requested.emit())
		footer.add_child(edit)
	var reset := Button.new()
	reset.text = tr("SET_RESET_ALL")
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
			var h := UITheme.label(tr(row[0]), UITheme.FONT_SMALL, UITheme.MUTED)
			_list.add_child(h)
			continue
		var key: String = row[0]
		var hb := HBoxContainer.new()
		hb.custom_minimum_size = Vector2(0, 60)
		hb.add_theme_constant_override("separation", 16)
		var name_label := UITheme.label(tr(row[1]))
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
				o.add_item(tr("OPT_" + str(options[i]).to_upper()), i)
			o.selected = options.find(current)
			o.item_selected.connect(func(i: int):
				Settings.set_value(key, options[i])
				if key == "game/language":
					_rebuild())
			return o
	return Control.new()
