class_name HistoryCodex
extends Control
## The archive's pages on one chapter: what the sources say, where they
## disagree and what was made up for the game, each said plainly at its head;
## then the sources themselves. A page not met yet shows its title only.

signal closed

const COLOURS := {"documented": UITheme.INFO, "disputed": UITheme.WARN, "invented": UITheme.MUTED}

var chapter: HistoryChapter
var pages: Array = []
var _list: VBoxContainer


func setup(p_chapter: HistoryChapter, p_pages: Array) -> HistoryCodex:
	chapter = p_chapter
	pages = p_pages
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	all.add_child(PanelHeader.new(chapter.title, func() -> void: closed.emit()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_say(chapter.era + "\n" + chapter.place, UITheme.FONT_SMALL, UITheme.MUTED)
	for id: String in chapter.codex:
		var page: Dictionary = chapter.codex[id]
		var known := pages.has(id)
		_gap()
		_say(page.title, UITheme.FONT_BODY + 2, UITheme.TEXT if known else UITheme.MUTED)
		if known:
			_say(HistoryRules.KINDS[page.kind], UITheme.FONT_SMALL, COLOURS[page.kind])
			_say(page.text, UITheme.FONT_BODY, UITheme.TEXT)
		else:
			_say("Not met yet", UITheme.FONT_SMALL, UITheme.MUTED)
	_gap()
	_say("Sources", UITheme.FONT_BODY + 2, UITheme.TEXT)
	for s: Array in chapter.sources:
		_say("%s\n%s" % s, UITheme.FONT_SMALL, UITheme.TEXT)
	_say(chapter.verification, UITheme.FONT_SMALL, UITheme.WARN)


func _say(text: String, size: int, col: Color) -> void:
	var l := UITheme.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


func _gap() -> void:
	var c := Control.new()
	c.custom_minimum_size.y = 14
	_list.add_child(c)
