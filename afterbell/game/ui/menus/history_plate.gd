class_name HistoryPlate
extends Control
## What stands under a niche of the archive, opened by the player: the
## chapter's years and place, how far they are in it, and the question before
## every journey. A chapter that is not built can only be read about.

signal closed
signal go(again: bool)
signal pages

var id := ""
var saved := {}


func setup(p_id: String, p_saved: Dictionary) -> HistoryPlate:
	id = p_id
	saved = p_saved
	return self


## How far the player is, in words.
static func standing(c: HistoryChapter, s: Dictionary) -> String:
	if s.is_empty():
		return "Not begun"
	if s.told:
		return "Told to the end"
	return "You are at step %d of %d" % [s.beat + 1, c.beats.size()]


func _ready() -> void:
	var c := HistoryBook.chapter(id)
	var r := HistoryBook.row(id)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := UITheme.panel_box(UITheme.SURFACE)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = minf(620.0, Screen.safe_rect().size.x - 40.0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_say(box, r[1], UITheme.FONT_TITLE, UITheme.TEXT)
	_say(box, "%s\n%s" % [r[2], r[3]], UITheme.FONT_SMALL, UITheme.MUTED)
	if c == null:
		_say(box, HistoryBook.waits_for(id), UITheme.FONT_BODY, UITheme.TEXT)
	elif not Demo.has_history(id):
		_say(box, c.summary, UITheme.FONT_BODY, UITheme.TEXT)
		_say(box, Demo.FULL, UITheme.FONT_BODY, UITheme.ACCENT)
	else:
		_say(box, c.summary, UITheme.FONT_BODY, UITheme.TEXT)
		_say(box, standing(c, saved), UITheme.FONT_SMALL, UITheme.ACCENT)
		_say(box, "You leave the archive for these years. You can come back at any time.", UITheme.FONT_SMALL, UITheme.MUTED)
		_button(box, "Go there" if saved.is_empty() else "Go on where you were", func() -> void: go.emit(false), UIButton.Variant.PRIMARY)
		if not saved.is_empty():
			_button(box, "Begin this chapter again", func() -> void: go.emit(true))
		_button(box, "The archive's pages", func() -> void: pages.emit())
	_button(box, "Stay here", func() -> void: closed.emit())
	(box.get_child(box.get_child_count() - 1) as Button).grab_focus.call_deferred()


func _say(box: Control, text: String, size_: int, col: Color) -> void:
	var l := UITheme.label(text, size_, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _button(box: Control, text: String, cb: Callable, kind := UIButton.Variant.SECONDARY) -> void:
	var b := UIButton.new(text, kind)
	b.custom_minimum_size.y = 60
	b.pressed.connect(cb)
	box.add_child(b)
