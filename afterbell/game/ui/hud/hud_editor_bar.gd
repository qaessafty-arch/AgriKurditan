class_name HudEditorBar
extends PanelContainer
## The HUD editor's toolbar (P4). Shown while the HUD is in edit mode:
## drag any control to move it (it snaps to a grid and to other controls,
## with guide lines), tap one to select it, then size, opacity and hide
## here. Also the minimap size, the text panels' scale, the five presets,
## reset and done. Every change is saved at once (Settings).

signal done

var hud: HUD
var selected := ""
var _title: Label
var _size_l: Label
var _alpha_l: Label
var _hide_b: Button
var _map_l: Label
var _panels_l: Label
var _presets := {}
var _ctrl_row: HBoxContainer


func _init(p_hud: HUD) -> void:
	hud = p_hud


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.06, 0.055, 0.09, 0.92), 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	_title = UITheme.label("Drag a control to move it. Tap one to change it.", UITheme.FONT_SMALL, UITheme.CREAM)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)

	_ctrl_row = _row(box)
	_size_l = _stepper(_ctrl_row, "Size", func(d: int) -> void:
		if selected != "":
			HudLayout.change_size(selected, 0.1 * d)
			_changed())
	_alpha_l = _stepper(_ctrl_row, "Opacity", func(d: int) -> void:
		if selected != "":
			HudLayout.change_alpha(selected, 0.1 * d)
			_changed())
	_hide_b = _button(_ctrl_row, "Hide", func() -> void:
		if selected != "":
			HudLayout.toggle_hidden(selected)
			_changed())

	var r2 := _row(box)
	_map_l = _stepper(r2, "Map", func(d: int) -> void:
		HudLayout.change_map(0.1 * d)
		_changed())
	_panels_l = _stepper(r2, "Panels", func(d: int) -> void:
		HudLayout.change_panels(0.05 * d)
		_changed())

	var r3 := _row(box)
	for p: String in ["default", "minimal", "combat", "exploration"]:
		_presets[p] = _button(r3, str(HudLayout.PRESET_NAMES[p]), func() -> void:
			HudLayout.apply_preset(p)
			_changed())
	_presets["custom"] = _button(r3, "Custom", func() -> void: pass)
	(_presets["custom"] as Button).disabled = true

	var r4 := r2
	_button(r4, "Reset", func() -> void:
		HudLayout.reset()
		_changed())
	var d := _button(r4, "Done", func() -> void: done.emit())
	d.add_theme_color_override("font_color", UITheme.MUSTARD)
	refresh()


func _row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 6)
	parent.add_child(r)
	return r


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(maxf(76.0, 15.0 * text.length() + 24.0), 48)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## "Name  − value +"; returns the value label.
func _stepper(parent: Control, name: String, cb: Callable) -> Label:
	var l := UITheme.label(name, UITheme.FONT_SMALL, UITheme.MUTED)
	parent.add_child(l)
	_button(parent, "−", cb.bind(-1)).custom_minimum_size = Vector2(48, 48)
	var v := UITheme.label("", UITheme.FONT_SMALL, UITheme.CREAM)
	v.custom_minimum_size = Vector2(56, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(v)
	_button(parent, "+", cb.bind(1)).custom_minimum_size = Vector2(48, 48)
	return v


func select(id: String) -> void:
	selected = id
	refresh()


func _changed() -> void:
	hud._layout()
	refresh()


func refresh() -> void:
	if _title == null:
		return
	var has := selected != ""
	_ctrl_row.modulate.a = 1.0 if has else 0.4
	if has:
		_title.text = str(HudLayout.NAMES.get(selected, selected))
		_size_l.text = "%d%%" % roundi(HudLayout.size_of(selected) * 100.0)
		_alpha_l.text = "%d%%" % roundi(HudLayout.alpha_of(selected) * 100.0)
		var optional := HudLayout.OPTIONAL.has(selected)
		_hide_b.disabled = not optional
		_hide_b.text = ("Show" if HudLayout.is_hidden(selected) else "Hide") if optional else "Always on"
	else:
		_title.text = "Drag a control to move it. Tap one to change it."
		_size_l.text = "—"
		_alpha_l.text = "—"
		_hide_b.text = "Hide"
		_hide_b.disabled = true
	_map_l.text = "%d%%" % roundi(HudLayout.map_scale() * 100.0)
	_panels_l.text = "%d%%" % roundi(HudLayout.panel_scale() * 100.0)
	var cur := HudLayout.preset()
	for p: String in _presets:
		var b: Button = _presets[p]
		b.add_theme_color_override("font_color", UITheme.CYAN if p == cur else UITheme.CREAM)
