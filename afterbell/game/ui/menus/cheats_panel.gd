class_name CheatsPanel
extends Control
## Pause > Cheats: type a code or tap one, and equip any power into a slot
## to try it. Toggles show ON while active.

signal closed

var player: Player
var _entry: LineEdit
var _status: Label
var _code_buttons := {}    # code -> Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.97), 20))
	add_child(bg)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	bg.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := UITheme.label("Cheats", UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := UIButton.new("Back", UIButton.Variant.SECONDARY)
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_entry = LineEdit.new()
	_entry.placeholder_text = "Type a code, e.g. TESTER"
	_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry.custom_minimum_size = Vector2(0, 56)
	_entry.text_submitted.connect(func(_t: String) -> void: _submit())
	row.add_child(_entry)
	var go := UIButton.new("Enter", UIButton.Variant.PRIMARY)
	go.pressed.connect(_submit)
	row.add_child(go)
	_status = UITheme.label("Tap a code below or type it.", UITheme.FONT_SMALL, UITheme.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	list.add_child(UITheme.label("Codes", UITheme.FONT_BODY, UITheme.MUSTARD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	for code: String in Cheats.CODES:
		var b := UIButton.new("", UIButton.Variant.SECONDARY)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = Cheats.CODES[code][1]
		b.pressed.connect(_run.bind(code))
		grid.add_child(b)
		_code_buttons[code] = b

	list.add_child(UITheme.label("Try a power (equips it, unlocking if needed)", UITheme.FONT_BODY, UITheme.MUSTARD))
	for id: String in Arsenal.POWERS:
		var p := Arsenal.power(id)
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 6)
		list.add_child(prow)
		var name_l := UITheme.label(String(p.get("name", id)), UITheme.FONT_BODY, Arsenal.power_color(id))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_child(name_l)
		var slots: Array = ["ult"] if Arsenal.is_ultimate(id) else ["a", "b"]
		for slot: String in slots:
			var sb := UIButton.new("Ultimate" if slot == "ult" else "Slot " + slot.to_upper(), UIButton.Variant.SECONDARY)
			sb.pressed.connect(_equip.bind(id, slot))
			prow.add_child(sb)
	_refresh()
	_entry.grab_focus.call_deferred()


func _submit() -> void:
	var t := _entry.text
	_entry.text = ""
	var msg := Cheats.enter(t, player)
	_say(msg if msg != "" else "Unknown code: %s" % t.strip_edges())


func _run(code: String) -> void:
	_say(Cheats.enter(code, player))


func _equip(id: String, slot: String) -> void:
	var name := String(Arsenal.power(id).get("name", id))
	if Cheats.try_power(id, slot):
		_say("%s equipped (%s). Resume to use it." % [name, "ultimate" if slot == "ult" else "slot " + slot.to_upper()])
	else:
		_say("Could not equip %s." % name)


func _say(msg: String) -> void:
	_status.text = msg
	_refresh()


func _refresh() -> void:
	for code: String in _code_buttons:
		var b: Button = _code_buttons[code]
		var label: String = Cheats.CODES[code][0]
		if Cheats.TOGGLES.has(code):
			label += "  ·  " + ("ON" if Cheats.is_on(code) else "off")
		b.text = "%s  (%s)" % [label, code]

