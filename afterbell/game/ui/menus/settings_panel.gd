class_name SettingsPanel
extends PanelContainer
## Settings screen built from a declarative row list. Every row edits one key
## of the Settings autoload, which validates and persists the value, so the
## panel itself holds no state. Used by the title screen and the pause menu.

signal closed
signal edit_layout_requested

const ROWS := [
	["Play"],
	["ui/language", "Language (Kurdish and Arabic are drafts)", "choice", ["en", "ckb", "kmr", "ar"]],
	["gameplay/difficulty", "Difficulty", "choice", ["easy", "normal", "hard"]],
	["gameplay/aim_assist", "Aim assist strength", "slider"],
	["gameplay/damage_numbers", "Damage numbers", "toggle"],
	["owner/code", "Owner code", "code"],
	["Camera"],
	["controls/camera_sensitivity", "Camera sensitivity", "slider"],
	["controls/scope_sensitivity", "Sensitivity through a scope", "slider"],
	["controls/invert_y", "Invert vertical look", "toggle"],
	["gameplay/first_person", "First person", "toggle"],
	["gameplay/quick_travel", "History chapters: allow going straight to the next step", "toggle"],
	["controls/camera_distance", "Camera distance", "slider"],
	["gameplay/camera_shake", "Camera shake", "slider"],
	["Touch"],
	["ui/touch_controls", "Touch controls", "choice", ["auto", "on", "off"]],
	["ui/button_scale", "Button size", "slider"],
	["ui/hud_opacity", "Button opacity", "slider"],
	["ui/left_handed", "Left-handed layout", "toggle"],
	["ui/action_names", "Action names on buttons", "toggle"],
	["ui/left_fire", "Second fire button, left hand", "toggle"],
	["controls/joystick_mode", "Joystick", "choice", ["floating", "fixed"]],
	["controls/joystick_deadzone", "Stick dead zone", "slider"],
	["controls/haptics", "Vibration", "toggle"],
	["Driving"],
	["controls/drive_steer", "Steering on the touch screen", "choice", ["wheel", "arrows", "tilt", "stick"]],
	["controls/steer_sensitivity", "Steering sensitivity", "slider"],
	["controls/drive_help", "Driving help", "toggle"],
	["HUD"],
	["ui/hud_mode", "What the HUD shows", "choice", ["auto", "exploration", "combat", "stealth", "driving", "horseback", "cinematic", "multiplayer", "custom"]],
	["ui/compass", "Compass", "toggle"],
	["ui/way_marker", "The goal's sign in the world", "toggle"],
	["ui/hud_custom", "Your own preset", "hud"],
	["Keys"],
	["controls/bindings", "Keys and gamepad", "keys"],
	["Graphics"],
	["graphics/profile", "Graphics profile", "choice", ["auto", "ultra", "high", "medium", "low", "mobile", "own"]],
	["graphics/quality", "Quality", "choice", ["low", "medium", "high", "ultra"]],
	["graphics/window", "Screen", "choice", ["window", "full"]],
	["graphics/mode", "Graphics mode (after a restart)", "choice", ["advanced", "standard"]],
	["graphics/resolution_scale", "Render scale", "slider"],
	["graphics/fps_cap", "Frame rate", "choice", [30, 60, 120]],
	["graphics/brightness", "Brightness", "slider"],
	["graphics/colour", "Colour strength", "slider"],
	["graphics/grading", "Colours of each place", "toggle"],
	["graphics/glow", "Glow of lamps at night", "choice", ["auto", "off", "soft", "strong"]],
	["graphics/water", "Puddles and reflections", "choice", ["auto", "low", "balanced", "high"]],
	["graphics/motion_blur", "Motion blur", "choice", ["auto", "off", "on"]],
	["graphics/sun_rays", "Sun rays", "choice", ["auto", "off", "on"]],
	["graphics/keep_cool", "Keep the phone cool", "toggle"],
	["graphics/clear_air", "Clear air at midday", "toggle"],
	["Sound"],
	["audio/master", "Master volume", "slider"],
	["audio/music", "Ambience", "slider"],
	["audio/sfx", "Effects", "slider"],
	["Accessibility"],
	["ui/text_scale", "Text size", "slider"],
	["ui/high_contrast", "High-contrast panels", "toggle"],
	["ui/reduced_motion", "Reduced motion", "toggle"],
]
## What a stored value is called where its own word will not do.
const WORDS := {"auto": "Automatic", "mobile": "Mobile optimized", "own": "Your own", "window": "In a window", "full": "Full screen", "wheel": "Wheel", "arrows": "Arrows", "tilt": "Tilt the phone", "stick": "Stick"}

var allow_layout_edit := false

## The tab the player last looked at. Kept across openings, so reopening
## Settings returns to the same place.
static var last_tab := 0

var _list: VBoxContainer
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _tab_scroll: ScrollContainer


## ROWS grouped by their section headers: [[name, [rows...]], ...]
static func sections() -> Array:
	var out: Array = []
	for row: Array in ROWS:
		if row.size() == 1:
			out.append([str(row[0]), []])
		elif not out.is_empty():
			(out[-1][1] as Array).append(row)
	return out


## Readout for a slider value: fractions as percentages, larger ranges as
## a multiplier.
static func format_value(key: String, v: float) -> String:
	var spec: Array = Settings.SCHEMA[key]
	if float(spec[2]) <= 1.0:
		return "%d%%" % roundi(v * 100.0)
	return "%.2f×" % v


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	add_child(outer)
	var header := PanelHeader.new("Settings", func(): closed.emit())
	outer.add_child(header)

	# Tabs scroll sideways if the screen is too narrow (portrait phones).
	var tab_scroll := ScrollContainer.new()
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tab_scroll.custom_minimum_size = Vector2(0, 62)
	outer.add_child(tab_scroll)
	_tab_scroll = tab_scroll
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	tab_scroll.add_child(tab_row)
	var group := ButtonGroup.new()
	var secs := sections()
	last_tab = clampi(last_tab, 0, secs.size() - 1)
	for i in secs.size():
		var b := Button.new()
		b.text = secs[i][0]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(0, 58)
		b.button_pressed = i == last_tab
		b.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(b)
		_tabs.append(b)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_build_rows()
	_reveal_tab.call_deferred()
	# Gamepad and keyboard: focus the open section's tab whenever the panel
	# is shown, so the D-pad has a starting point.
	visibility_changed.connect(_focus_tab)
	_focus_tab()

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	outer.add_child(footer)
	if allow_layout_edit:
		var edit := UIButton.new("Edit HUD")
		edit.custom_minimum_size = Vector2(220, 64)
		edit.pressed.connect(func(): edit_layout_requested.emit())
		footer.add_child(edit)
	var reset := UIButton.new("Reset all")
	reset.custom_minimum_size = Vector2(220, 64)
	reset.pressed.connect(func():
		Settings.reset_to_defaults()
		Settings.save_settings()
		_rebuild())
	footer.add_child(reset)


func _focus_tab() -> void:
	if is_visible_in_tree() and not _tabs.is_empty():
		_tabs[clampi(last_tab, 0, _tabs.size() - 1)].grab_focus.call_deferred()
		await get_tree().process_frame   # the row has its width only then
		_reveal_tab()


func current_tab() -> int:
	return last_tab


func _select_tab(i: int) -> void:
	last_tab = i
	for j in _tabs.size():
		_tabs[j].set_pressed_no_signal(j == i)
	_rebuild()
	_scroll.scroll_vertical = 0
	_reveal_tab()


## Keeps the selected tab on screen when the tab row scrolls (portrait).
func _reveal_tab() -> void:
	if last_tab < _tabs.size() and _tab_scroll.is_inside_tree():
		_tab_scroll.ensure_control_visible(_tabs[last_tab])


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_build_rows()


func _build_rows() -> void:
	var rows: Array = sections()[last_tab][1]
	for row: Array in rows:
		var key: String = row[0]
		if key == "graphics/mode" and not AdvancedGraphics.can_choose():
			continue   # only Windows has two modes
		if key == "graphics/window" and not Settings.can_window():
			continue
		if str(row[2]) == "keys":
			_list.add_child(KeyList.new())
			continue
		if str(row[2]) == "hud":
			_list.add_child(HudOwnList.new())
			continue
		if str(row[2]) == "code":
			if Demo.on():
				continue
			_list.add_child(_code_row(str(row[1])))
			continue
		var hb := HBoxContainer.new()
		hb.custom_minimum_size = Vector2(0, 64)
		hb.add_theme_constant_override("separation", 16)
		var name_label := UITheme.label(str(row[1]))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hb.add_child(name_label)
		hb.add_child(_editor(key, row))
		_list.add_child(hb)


## The owner's code (OwnerCode): typed here once, it opens the Owner page in
## Rojan's pause menu.
func _code_row(title: String) -> Control:
	var hb := HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0, 64)
	hb.add_theme_constant_override("separation", 16)
	var l := UITheme.label(title)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(l)
	var said := UITheme.label("On: see Owner in the Open World's pause menu" if OwnerCode.on() else "", UITheme.FONT_SMALL, UITheme.GOLD)
	hb.add_child(said)
	var e := LineEdit.new()
	e.name = "OwnerCode"
	e.secret = true
	e.max_length = 32
	e.placeholder_text = "Code"
	e.custom_minimum_size = Vector2(180, 56)
	hb.add_child(e)
	var go := UIButton.new("Enter")
	go.custom_minimum_size = Vector2(120, 56)
	hb.add_child(go)
	var submit := func() -> void:
		said.text = "On: see Owner in the Open World's pause menu" if OwnerCode.enter(e.text) else "Not the code"
		e.text = ""
	go.pressed.connect(submit)
	e.text_submitted.connect(func(_t: String) -> void: submit.call())
	return hb


func _editor(key: String, row: Array) -> Control:
	var current: Variant = Settings.get_value(key)
	match str(row[2]):
		"slider":
			var spec: Array = Settings.SCHEMA[key]
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 12)
			var s := HSlider.new()
			s.min_value = spec[1]
			s.max_value = spec[2]
			s.step = 0.05
			s.value = current
			s.custom_minimum_size = Vector2(260, 48)
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var readout := UITheme.label(format_value(key, current), UITheme.FONT_BODY, UITheme.MUTED)
			readout.custom_minimum_size = Vector2(76, 0)
			readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			s.value_changed.connect(func(v: float):
				Settings.set_value(key, v)
				readout.text = format_value(key, Settings.get_value(key)))
			box.add_child(s)
			box.add_child(readout)
			return box
		"toggle":
			var b := CheckButton.new()
			b.button_pressed = current
			b.custom_minimum_size = Vector2(96, 56)
			b.toggled.connect(func(v: bool): Settings.set_value(key, v))
			return b
		"choice":
			var o := OptionButton.new()
			o.custom_minimum_size = Vector2(300, 56)
			var options: Array = row[3]
			if key == "ui/language":
				current = Lang.now   # "auto" too is one of them
				o.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # each by its own name
			for i in options.size():
				o.add_item(str(Lang.ALL[options[i]][0] if key == "ui/language" else WORDS.get(options[i], str(options[i]).capitalize())) if typeof(options[i]) == TYPE_STRING else "%d FPS" % options[i], i)
			o.selected = options.find(current)
			o.item_selected.connect(func(i: int):
				Settings.set_value(key, options[i])
				if key == "graphics/profile":
					_rebuild.call_deferred())        # the rows below show what it set
			return o
	return Control.new()
