class_name SagaPanel
extends Control
## The story's page (the Missions tab while it is played): the chapters, the
## step now, the side stories and legends that are open, what was found, and
## the endings seen. It reads RojanSaga and asks it to begin a tale.

signal closed
signal show_place(at: Vector2)
signal wants(id: String)       ## begin this tale; "" sets the one now aside

const STATE_WORDS := {"done": "Told", "now": "Now", "open": "Waiting for you", "later": "Later"}

var rojan: Rojan
var _list: VBoxContainer
var _side: VBoxContainer
var _cols: BoxContainer


func setup(rj: Rojan) -> SagaPanel:
	rojan = rj
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	panel.add_child(all)
	all.add_child(PanelHeader.new("What Remains", func() -> void: closed.emit()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	_cols = BoxContainer.new()
	_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 28)
	scroll.add_child(_cols)
	_list = _column(1.6)
	_side = _column(1.0)
	resized.connect(func() -> void: _cols.vertical = size.y > size.x)
	_cols.vertical = size.y > size.x
	fill()


func _column(share: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = share
	v.add_theme_constant_override("separation", 10)
	_cols.add_child(v)
	return v


static func state_of(state: Dictionary, id: String) -> String:
	if state.tale == id:
		return "now"
	if state.done.has(id):
		return "done"
	return "open" if SagaRules.is_open(id, state) else "later"


func fill() -> void:
	for box: VBoxContainer in [_list, _side]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var st: Dictionary = rojan.saga.state
	_head(_list, "Chapters")
	for c: Dictionary in SagaRules.chapters():
		_card(c, "Chapter %d: %s" % [c.number, c.title])
	var open := func(t: Dictionary) -> bool: return state_of(st, t.id) != "later"
	var sides := SagaRules.sides().filter(open)
	if Demo.on():
		_line(_list, "The other chapters, the side stories and the endings are in the full game.", UITheme.ACCENT)
		return
	_head(_list, "Side stories")
	if sides.is_empty():
		_line(_list, "People will tell you theirs after the first chapter.", UITheme.MUTED)
	for t: Dictionary in sides:
		_card(t, t.title)
	_later(SagaRules.sides().size() - sides.size())
	var legends := SagaRules.legends().filter(open)
	_head(_list, "Legends and dreams")
	_line(_list, "Told by the fire, or dreamt. None of it is history.", UITheme.MUTED)
	for t: Dictionary in legends:
		_card(t, t.title)
	_later(SagaRules.legends().size() - legends.size())
	_head(_side, "Evidence")
	if st.found.is_empty():
		_line(_side, "Nothing yet.", UITheme.MUTED)
	for id: String in st.found:
		_line(_side, SagaThree.EVIDENCE[id][0])
		_line(_side, SagaThree.EVIDENCE[id][1], UITheme.MUTED)
	_head(_side, "Endings seen")
	_line(_side, "%d of %d" % [st.endings.size(), SagaRules.EVERY_ENDING.size()])
	for e: String in st.endings:
		_line(_side, SagaThree.ENDINGS[e].title, UITheme.GOLD)
	if st.endings.size() > 0 and not st.endings.has("light"):
		_line(_side, "The Light asks for: the signature told, no name printed without leave, and every page checked. You can play any chapter again and decide anew.", UITheme.MUTED)


func _head(to: VBoxContainer, text: String) -> void:
	to.add_child(UITheme.label(text, UITheme.FONT_BODY, UITheme.ACCENT))


func _later(n: int) -> void:
	if n > 0:
		_line(_list, "%d more later" % n, UITheme.MUTED)


func _card(t: Dictionary, title: String) -> void:
	var saga := rojan.saga
	var kind := SagaRules.kind_of(t.id)
	var state := state_of(saga.state, t.id)
	if state == "later" and int(t.number) > SagaRules.chapters_done(saga.state) + 2:
		return                              # their names are told in their time
	var card := PanelContainer.new()
	var box := UITheme.panel_box(UITheme.PANEL_LIGHT if state in ["now", "open"] else UITheme.PANEL)
	if state in ["now", "open"]:
		box.border_color = UITheme.ACCENT
		box.border_width_left = 3
	card.add_theme_stylebox_override("panel", box)
	_list.add_child(card)
	var v := VBoxContainer.new()
	card.add_child(v)
	var row := HBoxContainer.new()
	v.add_child(row)
	var l := UITheme.label(title, UITheme.FONT_BODY, UITheme.TEXT if state in ["now", "open"] else UITheme.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	row.add_child(UITheme.label(STATE_WORDS[state], UITheme.FONT_SMALL, UITheme.ACCENT if state in ["now", "open"] else UITheme.MUTED))
	if state in ["now", "open"]:
		_line(v, t.summary if t.has("summary") else t.about, UITheme.MUTED)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	var free: bool = saga.state.tale == ""
	if state == "now":
		_line(v, saga.objective())
		if saga.target() != Vector2.INF:
			_button(row2, "Show on the map", func() -> void: show_place.emit(saga.target()))
		if kind != "chapter":
			_button(row2, "Set it aside", func() -> void: wants.emit(""))
	elif kind == "side" and state == "open" and free:
		_button(row2, "Show on the map", func() -> void: show_place.emit(SagaRules.spot(t.at)))
	elif kind != "side" and free and state in ["open", "done"]:
		_button(row2, "Play it again" if state == "done" else ("Begin" if kind == "chapter" else "Hear it"), func() -> void: wants.emit(t.id))
	if row2.get_child_count() > 0:
		v.add_child(row2)
	else:
		row2.free()


func _button(to: HBoxContainer, text: String, cb: Callable) -> void:
	var b := UIButton.new(text)
	b.custom_minimum_size = Vector2(200, 56)
	b.pressed.connect(cb)
	to.add_child(b)


func _line(to: VBoxContainer, text: String, col := UITheme.TEXT) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(l)
