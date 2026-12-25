class_name RojanProfilePanel
extends Control
## Rojan's "Commander" page: the five values with what each means and why it
## last moved, and what Rojan's people think of you. Read from the running
## game; nothing here changes it.

signal closed

## The newest reasons shown under each value.
const REASONS := 2

var rojan: Rojan
var side: VBoxContainer
var _cols: BoxContainer


func setup(rj: Rojan) -> RojanProfilePanel:
	rojan = rj
	return self


func _ready() -> void:
	var rep := rojan.commander.rep
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	var head := PanelHeader.new("Commander", func() -> void: closed.emit())
	head.note().text = "Rojan's opinion of you: %s" % rep.opinion()
	all.add_child(head)
	_cols = BoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 24)
	all.add_child(_cols)
	var list := _scroll()
	list.add_child(UITheme.label("Reputation", UITheme.FONT_BODY, UITheme.ACCENT))
	for v in Reputation.VALUES:
		var why := rep.log.filter(func(e: Dictionary) -> bool: return e.value == v)
		list.add_child(ReputationRow.new(rep, v, -1, why.slice(-REASONS), Reputation.MEANING[v]))
	side = _scroll()
	side.add_child(UITheme.label("What you are remembered for", UITheme.FONT_BODY, UITheme.ACCENT))
	_deeds(rep)
	resized.connect(_turn)
	_turn()
	head.back.grab_focus.call_deferred()


## The reasons, newest first, each once with all it moved.
func _deeds(rep: Reputation) -> void:
	var told: Array[Dictionary] = []
	for i in range(rep.log.size() - 1, -1, -1):
		var e := rep.log[i]
		if not told.is_empty() and told[-1].why == e.why and told[-1].day == e.day:
			told[-1].what = "%s %+d, %s" % [Reputation.NAMES[e.value], e.by, told[-1].what]
		else:
			told.append({"why": e.why, "day": e.day, "what": "%s %+d" % [Reputation.NAMES[e.value], e.by]})
	if told.is_empty():
		_line("Nothing yet. What you do here will be remembered.", UITheme.MUTED)
	for t in told:
		_line("Day %d: %s" % [t.day, t.why], UITheme.TEXT)
		_line(t.what, UITheme.MUTED)


func _line(text: String, col: Color) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(l)


## Side by side, or one above the other on an upright phone.
func _turn() -> void:
	_cols.vertical = size.y > size.x


func _scroll() -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(s)
	var pad := MarginContainer.new()     # the scroll bar's own room
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	s.add_child(pad)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	pad.add_child(box)
	return box
