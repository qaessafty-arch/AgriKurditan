class_name JournalPanel
extends Control
## The hunting journal: what the hunter knows of each animal, how well they
## read tracks, the lodge's tasks and the numbers. It reads HuntJournal and
## changes nothing.

signal closed

var rojan: Rojan
var _cols: BoxContainer
var _list: VBoxContainer
var _side: VBoxContainer


func setup(rj: Rojan) -> JournalPanel:
	rojan = rj
	name = "Journal"
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	panel.add_child(all)
	all.add_child(PanelHeader.new("Hunting journal", func() -> void: closed.emit()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	_cols = BoxContainer.new()
	_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 28)
	scroll.add_child(_cols)
	_list = _column(1.4)
	_side = _column(1.0)
	resized.connect(func() -> void: _cols.vertical = size.y > size.x)
	fill()


func _column(share: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = share
	v.add_theme_constant_override("separation", 8)
	_cols.add_child(v)
	return v


func fill() -> void:
	var j := rojan.wildlife.journal
	_head(_list, "Animals")
	for sp: String in WildKinds.ALL:
		var n := j.level(sp)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.INK))
		var col := VBoxContainer.new()
		row.add_child(col)
		_list.add_child(row)
		var top := HBoxContainer.new()
		col.add_child(top)
		var who := UITheme.label(str(WildKinds.of(sp).name) if n > 0 else "Not met yet", UITheme.FONT_BODY, UITheme.TEXT if n > 0 else UITheme.MUTED)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(who)
		if n == 0:
			continue
		top.add_child(UITheme.label(HuntJournal.KNOWN[n], UITheme.FONT_SMALL, UITheme.GOLD if n == 3 else UITheme.MUTED))
		for line in j.lines(sp):
			_line(col, line, UITheme.MUTED)
		if n < 3:
			_line(col, "Watch it longer and read more of its tracks to know more", UITheme.ACCENT)
	_head(_side, "Tracking")
	_line(_side, j.title())
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.01
	bar.value = j.progress()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10.0
	_side.add_child(bar)
	_line(_side, "You learn by reading signs, following them and watching. Never by killing.", UITheme.MUTED)
	_head(_side, "Tasks from the lodge")
	_line(_side, "Yours if you like. The lodge pays when you come by.", UITheme.MUTED)
	for id: String in HuntJournal.TASKS:
		var t: Dictionary = HuntJournal.TASKS[id]
		var got := j.done(id)
		_line(_side, str(t.name), UITheme.GOLD if id in j.paid else UITheme.TEXT)
		_line(_side, "Done" if id in j.paid else ("Ready: go to the lodge" if got >= 1.0 else str(t.text)), UITheme.MUTED)
	_head(_side, "So far")
	for r: Array in [["Signs read", "signs"], ["Trails followed to the end", "found"], ["Metres followed", "followed"], ["Clean shots", "clean"], ["Animals wounded first", "wounded"]]:
		_line(_side, "%s: %d" % [r[0], int(j.counts.get(r[1], 0))], UITheme.MUTED)
	_line(_side, "Places found: %d" % j.places.size(), UITheme.MUTED)


func _head(to: VBoxContainer, text: String) -> void:
	to.add_child(UITheme.label(text, UITheme.FONT_BODY, UITheme.ACCENT))


func _line(to: VBoxContainer, text: String, colour := UITheme.TEXT) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(l)
