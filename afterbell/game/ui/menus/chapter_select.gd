class_name ChapterSelect
extends PanelContainer
## Twelve chapters as cards. Locked chapters are shown but disabled, so
## the player can see how far the story goes.

signal chosen(n: int)
signal region_chosen(id: String)
signal closed


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.06, 0.055, 0.09, 0.96), 20))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UITheme.label("Chapters", UITheme.FONT_TITLE, UITheme.MUSTARD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var back := UIButton.new("Back")
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 1 if Screen.is_portrait() else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var first: Button
	# Open regions sit before the chapter they lead into.
	for rid: String in RegionData.REGIONS:
		var r := RegionData.region(rid)
		var open_r := RegionData.is_unlocked(rid)
		var rb := UIButton.new("Explore  ·  %s\n%s" % [r.name if open_r else "???", "Open region" if open_r else "Reach Chapter %d" % int(r.chapter)])
		rb.custom_minimum_size = Vector2(300, 84)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.disabled = not open_r
		rb.name = "Region_" + rid
		rb.pressed.connect(func() -> void: region_chosen.emit(rid))
		grid.add_child(rb)
	for n in range(1, ChapterData.COUNT + 1):
		var c := ChapterData.get_chapter(n)
		var open := Campaign.is_unlocked(n)
		var done := n in Campaign.completed
		var label := "%d  ·  %s\n%s%s" % [n, c.title if open else "???", c.place if open else "Locked", "   ✓" if done else ""]
		var b := UIButton.new(label, UIButton.Variant.PRIMARY if n == Campaign.unlocked_chapter else UIButton.Variant.SECONDARY)
		b.custom_minimum_size = Vector2(300, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not open
		b.pressed.connect(func() -> void: chosen.emit(n))
		grid.add_child(b)
		if open and n == Campaign.unlocked_chapter:
			first = b
	if first:
		first.grab_focus.call_deferred()
	else:
		back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
