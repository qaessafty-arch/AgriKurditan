class_name PackCell
extends Button
## One place on the backpack's page: the thing's picture, how many, and a
## mark on what is kept. Empty places stay, so the grid never jumps.

const TWICE := 0.35          ## seconds between two taps that use it

const HOLD := 260             ## ms a finger rests before it lifts a thing

var page: BackpackPanel
var index := 0
var row := {}
var _picture: TextureRect
var _count: Label
var _name: Label
var _kept: TextureRect
var _last := -10.0
var _down := 0


func setup(p: BackpackPanel, i: int) -> PackCell:
	page = p
	index = i
	name = "Place%d" % i
	custom_minimum_size = Vector2(0, 96)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	toggle_mode = true
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_picture.offset_bottom = -24
	add_child(_picture)
	_name = UITheme.label("", 16, UITheme.MUTED)
	_name.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_name.offset_top = -26
	_name.offset_left = 5
	_name.offset_right = -5
	_name.offset_bottom = -2
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_name)
	_count = UITheme.label("", UITheme.FONT_SMALL, UITheme.TEXT)
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_count.offset_left = -64
	_count.offset_right = -7
	_count.offset_top = 3
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count)
	_kept = TextureRect.new()
	_kept.texture = Icons.tex("guard", 20)
	_kept.modulate = UITheme.ACCENT
	_kept.position = Vector2(6, 6)
	add_child(_kept)
	for c: Control in [_picture, _name, _count, _kept]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pressed.connect(_tapped)
	button_down.connect(func() -> void: _down = Time.get_ticks_msec())
	return self


func show_row(r: Dictionary) -> void:
	if r == row and _name.text != "":
		return
	row = r
	disabled = r.is_empty()
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	_picture.texture = BackpackPanel._look(r)
	_picture.modulate = Color.WHITE if r.has("picture") else UITheme.MUTED
	_name.text = r.get("name", "")
	_count.text = "" if int(r.get("n", -1)) < 0 else str(r.n)
	_kept.visible = r.get("keep", false)
	tooltip_text = ""


func mark(on: bool) -> void:
	set_pressed_no_signal(on)


func _tapped() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var again := page.chosen == row and now - _last < TWICE
	_last = now
	Sfx.play_ui(&"pack_click", -14.0)
	page.choose(row)
	if Input.is_key_pressed(KEY_CTRL):
		page.split()
	elif Input.is_key_pressed(KEY_SHIFT):
		page.keep()
	elif again:
		page.use()


func _gui_input(event: InputEvent) -> void:
	var m := event as InputEventMouseButton
	if m and m.pressed and m.button_index == MOUSE_BUTTON_RIGHT and not row.is_empty():
		accept_event()
		page.choose(row)
		page.use()


## A finger holds a moment before it lifts the thing; moving at once pushes
## the list instead. A mouse lifts it straight away.
func _get_drag_data(_at: Vector2) -> Variant:
	var by_touch := Settings.touch_controls_visible()
	if int(row.get("at", -1)) < 0 or (by_touch and Time.get_ticks_msec() - _down < HOLD):
		return null
	var ghost := TextureRect.new()
	ghost.texture = _picture.texture
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.size = Vector2(84, 84)
	ghost.position = -ghost.size * 0.5
	var holder := Control.new()
	holder.add_child(ghost)
	set_drag_preview(holder)
	return row


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("at") and data != row


func _drop_data(_at: Vector2, data: Variant) -> void:
	page.moved(data, row)
