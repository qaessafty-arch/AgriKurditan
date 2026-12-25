class_name KeyList
extends VBoxContainer
## The Keys page of the settings: every action with its key and its gamepad
## button. Press one, then the new key; Escape or a tap elsewhere leaves it.

var _rows := {}            ## [action, kind] -> UIButton
var _asking: Array = []    ## [action, kind] waiting for a press
var _note: Label


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	_note = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)
	_say("")
	add_child(_row("", UITheme.label("Key", UITheme.FONT_SMALL, UITheme.MUTED), UITheme.label("Gamepad", UITheme.FONT_SMALL, UITheme.MUTED)))
	for a: StringName in KeyBinds.NAMES:
		var pad: Control = UITheme.label(KeyBinds.FIXED_PAD[a], UITheme.FONT_SMALL, UITheme.MUTED) if KeyBinds.FIXED_PAD.has(a) else _cell(a, "pad")
		add_child(_row(KeyBinds.NAMES[a], _cell(a, "key"), pad))
	var back := UIButton.new("Usual keys")
	back.pressed.connect(func() -> void:
		_stop()
		Settings.set_value("controls/bindings", {})
		_say("Every key is back where it was.")
		_refresh())
	add_child(back)
	visibility_changed.connect(_stop)
	_refresh()


func _row(text: String, key: Control, pad: Control) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var l := UITheme.label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	for c: Control in [key, pad]:
		c.custom_minimum_size.x = 150
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(c)
	return hb


func _cell(a: StringName, kind: String) -> UIButton:
	var b := UIButton.new("")
	b.custom_minimum_size.y = 56
	b.pressed.connect(ask.bind(a, kind))
	_rows[[a, kind]] = b
	return b


func ask(a: StringName, kind: String) -> void:
	_stop()
	_asking = [a, kind]
	(_rows[_asking] as UIButton).text = "Press"
	(_rows[_asking] as UIButton).set_chosen(true)
	_say("%s: press the new %s, or Escape to leave it." % [KeyBinds.NAMES[a], "key" if kind == "key" else "gamepad button"])


func _stop() -> void:
	if _asking.is_empty():
		return
	(_rows[_asking] as UIButton).set_chosen(false)
	_asking = []
	_say("")
	_refresh()


func _input(event: InputEvent) -> void:
	if _asking.is_empty() or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_stop()
		return
	var kind: String = _asking[1]
	var code := -1
	if event is InputEventKey:
		var k := event as InputEventKey
		code = k.physical_keycode if k.physical_keycode != 0 else k.keycode
	elif event is InputEventJoypadButton:
		code = (event as InputEventJoypadButton).button_index
	else:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and code == KEY_ESCAPE:
		_stop()
	elif (event is InputEventKey) == (kind == "key"):
		_give(_asking[0], kind, code)


func _give(a: StringName, kind: String, code: int) -> void:
	_stop()
	if not KeyBinds.allowed(kind, code):
		_say("%s keeps its own use." % KeyBinds.code_name(kind, code))
		return
	var was: Dictionary = Settings.get_value("controls/bindings")
	var now := KeyBinds.assign(was, a, kind, code)
	var moved: PackedStringArray = []
	for other: StringName in KeyBinds.NAMES:
		var had := KeyBinds.codes(other, kind, was)
		var has := KeyBinds.codes(other, kind, now)
		if other != a and not had.is_empty() and has.is_empty():
			moved.append("%s has no button now" % KeyBinds.NAMES[other])
		elif other != a and not had.is_empty() and has[0] != had[0]:
			moved.append("%s is now %s" % [KeyBinds.NAMES[other], KeyBinds.code_name(kind, has[0])])
	Settings.set_value("controls/bindings", now)
	_say(". ".join(moved) + "." if not moved.is_empty() else "")
	_refresh()


func _say(t: String) -> void:
	_note.text = t if t != "" else "The left mouse button fires, the right one aims and the wheel changes gun. On a gamepad the right trigger fires and the left one throws."


func _refresh() -> void:
	for at: Array in _rows:
		var w := KeyBinds.word(at[0], at[1])
		(_rows[at] as UIButton).text = w if w != "" else "None"
