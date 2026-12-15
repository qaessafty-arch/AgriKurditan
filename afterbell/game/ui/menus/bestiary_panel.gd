class_name BestiaryPanel
extends Control
## The bestiary: every foe and warden, revealed by the first defeat. Rows
## are buttons (touch and gamepad focus); the selected entry's notes show
## below the list.

signal closed

var _list: VBoxContainer
var _detail: Label
var _count: Label
var rows := {}    # id -> Button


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
	var title := UITheme.label("Bestiary", UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	head.add_child(_count)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_detail = UITheme.label("", UITheme.FONT_BODY, UITheme.CREAM)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(0, 96)
	col.add_child(_detail)
	var back := UIButton.new("Back", UIButton.Variant.PRIMARY)
	back.pressed.connect(func() -> void: closed.emit())
	col.add_child(back)
	refresh()


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	rows.clear()
	var known := 0
	var all := BestiaryDB.entries()
	var first: Button = null
	for e in all:
		var kills := int(Campaign.bestiary.get(e.id, 0))
		var seen := kills > 0
		if seen:
			known += 1
		var label := "%s%s   ×%d" % ["◆ " if e.kind == "warden" else "", e.name, kills] if seen else ("◆ ???" if e.kind == "warden" else "???")
		var b := UIButton.new(label, UIButton.Variant.SECONDARY)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 56
		var text: String = e.text if seen else "Not yet met."
		b.focus_entered.connect(func() -> void: _detail.text = text)
		b.pressed.connect(func() -> void: _detail.text = text)
		_list.add_child(b)
		rows[e.id] = b
		if first == null:
			first = b
	_count.text = "%d / %d" % [known, all.size()]
	_detail.text = "Defeat something to learn about it."
	if first and is_inside_tree():
		first.grab_focus.call_deferred()
