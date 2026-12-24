class_name ClanForm
extends BoxContainer
## Founding a clan, or changing one: name, tag, words, emblem, colours and
## whether anyone may join. The server checks it all again (ClanBook).

signal sent(fields: Dictionary)

var _name: LineEdit
var _tag: LineEdit
var _about: LineEdit
var _open: CheckButton
var _emblem: ClanEmblem
var _pick := {"emblem": "peak", "primary": ClanRules.COLORS[0], "secondary": "d9dde2"}
var _emblems := {}
var _swatches := {"primary": {}, "secondary": {}}


## A square of one colour to choose; the chosen one has a white edge.
class Swatch extends Button:
	var color: Color
	func _init(c: Color) -> void:
		color = c
		custom_minimum_size = Vector2(52, 52)
		toggle_mode = true
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-8.0), color)
		if button_pressed:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-3.0), UITheme.TEXT, false, 3.0)


func setup(was: Dictionary, button: String) -> ClanForm:
	add_theme_constant_override("separation", 28)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k: String in _pick:
		_pick[k] = was.get(k, _pick[k])
	var words := _column()
	words.add_child(UITheme.heading("NAME"))
	_name = _field(words, was.get("name", ""), ClanRules.NAME_MAX)
	words.add_child(UITheme.heading("TAG, 2 TO 5 LETTERS"))
	_tag = _field(words, was.get("tag", ""), ClanRules.TAG_MAX)
	words.add_child(UITheme.heading("ABOUT THE CLAN"))
	_about = _field(words, was.get("about", ""), ClanRules.ABOUT_MAX)
	_open = CheckButton.new()
	_open.text = "Anyone may join without asking"
	_open.button_pressed = was.get("open", false)
	_open.custom_minimum_size.y = 58
	words.add_child(_open)
	var send := UIButton.new(button, UIButton.Variant.PRIMARY)
	send.pressed.connect(func() -> void: sent.emit(fields()))
	words.add_child(send)

	var side := _column()
	_emblem = ClanEmblem.new(_pick, 132)
	side.add_child(_emblem)
	side.add_child(UITheme.heading("EMBLEM"))
	var row := _flow(side)
	for id: String in ClanRules.EMBLEMS:
		var b := UIButton.new("")
		b.custom_minimum_size = Vector2(64, 64)
		b.tooltip_text = id.capitalize()
		var e := ClanEmblem.new({"emblem": id, "primary": "4c5563", "secondary": "d9dde2"}, 0)
		e.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		b.add_child(e)
		b.pressed.connect(_choose.bind("emblem", id))
		row.add_child(b)
		_emblems[id] = b
	for part: Array in [["primary", "GROUND"], ["secondary", "EMBLEM'S COLOUR"]]:
		side.add_child(UITheme.heading(part[1]))
		row = _flow(side)
		for c: String in ClanRules.COLORS:
			var s := Swatch.new(Color(c))
			s.pressed.connect(_choose.bind(part[0], c))
			row.add_child(s)
			_swatches[part[0]][c] = s
	_choose("emblem", _pick.emblem)
	resized.connect(_turn)
	return self


func fields() -> Dictionary:
	return {"name": _name.text, "tag": _tag.text, "about": _about.text, "open": _open.button_pressed}.merged(_pick)


func _choose(part: String, v: String) -> void:
	_pick[part] = v
	for id: String in _emblems:
		(_emblems[id] as UIButton).set_chosen(id == _pick.emblem)
	for p: String in _swatches:
		for c: String in _swatches[p]:
			(_swatches[p][c] as Button).set_pressed_no_signal(c == _pick[p])
			(_swatches[p][c] as Button).queue_redraw()
	_emblem.show_look(_pick)


func _turn() -> void:
	vertical = size.x < 900.0


func _column() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 10)
	add_child(c)
	return c


func _flow(to: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	to.add_child(f)
	return f


func _field(to: Control, text: String, most: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.max_length = most
	e.custom_minimum_size = Vector2(0, 60)
	to.add_child(e)
	return e
