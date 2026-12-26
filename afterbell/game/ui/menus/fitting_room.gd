class_name FittingRoom
extends Control
## Where the player makes their Rojan fighter: a ready face, its shape, hair and
## colours, clothes, and a few looks to keep. Everything shows at once on the
## fighter of the first screen (TitleStage), who can be turned, looked at from
## near by and seen moving. Every step can be taken back. What is chosen is kept
## on the way out (Net.set_person) and goes to friends in co-op.

signal closed

const TABS := ["Faces", "Shape", "Hair", "Clothes", "Saved"]
const FACES := "res://assets/ui/faces_%s.webp"
const TILE := 96.0
const CELL := 144                       ## a face's size in the picture above
const CELLS := 7
const SHAPE_NAMES := {"face_width": "Face width", "jaw": "Jaw", "chin_length": "Chin length", "cheekbones": "Cheekbones", "cheeks": "Cheeks",
	"brow_ridge": "Brow ridge", "eye_size": "Eye size", "eye_apart": "Eyes apart", "eye_tilt": "Eye tilt", "nose_length": "Nose length",
	"nose_width": "Nose width", "nose_hump": "Nose bridge", "mouth_width": "Mouth width", "lips": "Lips", "ear_size": "Ears", "weight": "Fullness"}
const SHAPE_ORDER := {"FACE": ["face_width", "weight", "cheekbones", "cheeks", "jaw", "chin_length", "ear_size"],
	"EYES": ["eye_size", "eye_apart", "eye_tilt", "brow_ridge"], "NOSE AND MOUTH": ["nose_length", "nose_width", "nose_hump", "mouth_width", "lips"]}
const HISTORY := 40

var stage: TitleStage
var look := 0
var person := PersonLook.new()
var page := 0
var _past: Array = []                   ## [clothes, code] after every step
var _now := 0
var _panel: PanelContainer
var _tabs: Array[UIButton] = []
var _scroll: ScrollContainer
var _list: VBoxContainer
var _undo: UIButton
var _redo: UIButton
var _tools: HBoxContainer
var _closer: UIButton
var _moves: Array[UIButton] = []
var _sex := 0                           ## whose faces the first page shows
var _rng := RandomNumberGenerator.new()


func setup(p_stage: TitleStage) -> FittingRoom:
	stage = p_stage
	look = stage.look
	person = stage.person.copy()
	_sex = person.woman if person.face > 0 else 0
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE      # the fighter behind is turned by hand
	_rng.randomize()
	_past = [[look, person.code()]]
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	add_child(_panel)
	Lang.page(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	box.add_child(PanelHeader.new("Fitting room", done, "Done"))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for i in TABS.size():
		var b := UIButton.new(TABS[i])
		b.custom_minimum_size.y = 56
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale"))))
		b.pressed.connect(show_page.bind(i))
		tabs.add_child(b)
		_tabs.append(b)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	box.add_child(foot)
	_undo = _foot(foot, "Undo", undo)
	_redo = _foot(foot, "Redo", redo)
	_foot(foot, "Random", random)
	_foot(foot, "Reset", reset)

	_tools = HBoxContainer.new()
	_tools.add_theme_constant_override("separation", 6)
	add_child(_tools)
	_closer = UIButton.new("Close up")
	_closer.custom_minimum_size = Vector2(120, 56)
	_closer.pressed.connect(func() -> void: _look_close(stage.close < 0.5))
	_tools.add_child(_closer)
	for i in TitleStage.MOVES.size():
		var b := UIButton.new(TitleStage.MOVES[i][0])
		b.custom_minimum_size = Vector2(84, 56)
		b.pressed.connect(func() -> void:
			stage.show_move(i)
			if i > 0:
				_look_close(false)
			_mark())
		_tools.add_child(b)
		_moves.append(b)
	stage.fit(true)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	show_page(0)
	_tabs[0].grab_focus.call_deferred()


func _foot(row: HBoxContainer, text: String, cb: Callable) -> UIButton:
	var b := UIButton.new(text)
	b.custom_minimum_size.y = 56
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	row.add_child(b)
	return b


## The panel down the left side, or across the lower half of an upright phone;
## the fighter in what is left of the screen, with their buttons under them.
func _lay_out() -> void:
	var all := get_viewport_rect().size
	var safe := Screen.safe_rect()
	var free: Rect2
	if Screen.is_portrait():
		var tall := all.y * 0.50
		_panel.position = Vector2(0.0, all.y - tall)
		_panel.size = Vector2(all.x, tall)
		free = Rect2(0.0, safe.position.y, all.x, all.y - tall - safe.position.y)
	else:
		var wide := clampf(all.x * 0.44, 540.0, 620.0)
		_panel.position = Vector2(safe.position.x, 0.0)
		_panel.size = Vector2(wide, all.y)
		free = Rect2(_panel.position.x + wide, 0.0, safe.end.x - _panel.position.x - wide, all.y)
	_tools.reset_size()
	var need := _tools.get_combined_minimum_size()
	_tools.position = Vector2(free.get_center().x - need.x * 0.5, free.end.y - need.y - 14.0)
	stage.middle = Vector2(free.get_center().x / all.x, (free.get_center().y - (need.y * 0.35 if Screen.is_portrait() else 0.0)) / all.y)
	stage._aim()


# ---------------------------------------------------------------- the pages

func show_page(i: int) -> void:
	page = clampi(i, 0, TABS.size() - 1)
	for j in _tabs.size():
		_tabs[j].set_chosen(j == page)
	_look_close(page in [0, 1, 2])
	_scroll.scroll_vertical = 0
	_fill()


## Builds the page again from what is chosen now.
func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	match page:
		0: _faces()
		1: _shape()
		2: _hair()
		3: _clothes()
		4: _saved()
	_mark()


func _mark() -> void:
	_undo.disabled = _now <= 0
	_redo.disabled = _now >= _past.size() - 1
	for i in _moves.size():
		_moves[i].set_chosen(i == stage.move)
	_closer.text = "Whole body" if stage.close >= 0.5 else "Close up"


func _faces() -> void:
	var who := _row()
	for i in 2:
		_pick(who, ["Men", "Women"][i], _sex == i, pick_sex.bind(i))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_list.add_child(grid)
	var own := UIButton.new("Outfit's\nown")
	own.custom_minimum_size = Vector2(TILE, TILE)
	own.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
	own.set_chosen(person.face == 0)
	own.pressed.connect(func() -> void: pick_face(0))
	grid.add_child(own)
	var path := FACES % ["women" if _sex else "men"]
	var sheet: Texture2D = load(path) if ResourceLoader.exists(path) else null
	for i in FaceRecipes.count(_sex == 1):
		var b := UIButton.new("" if sheet else str(i + 1))
		b.custom_minimum_size = Vector2(TILE, TILE)
		b.tooltip_text = "Face %d" % (i + 1)
		if sheet:
			var part := AtlasTexture.new()
			part.atlas = sheet
			part.region = Rect2(i % CELLS * CELL, i / CELLS * CELL, CELL, CELL)
			b.icon = part
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for st in ["normal", "hover", "pressed", "hover_pressed"]:
				var sb := UITheme.panel_box(UITheme.PANEL_LIGHT, UITheme.RADIUS_SMALL, UITheme.ACCENT if st.contains("pressed") else UITheme.EDGE)
				sb.set_border_width_all(3 if st.contains("pressed") else 1)
				sb.set_content_margin_all(4)
				b.add_theme_stylebox_override(st, sb)
		b.set_chosen(person.face == i + 1 and person.woman == _sex)
		b.pressed.connect(pick_face.bind(i + 1))
		grid.add_child(b)
	if person.face > 0:
		_steps("Age", "age", int(PersonLook.FIELDS.age), true)
		_swatches("SKIN", "tone", FaceKit.TONES)
		_choices("MARKS", "mark", FaceKit.MARKS)


func _shape() -> void:
	if _needs_face("shape"):
		return
	for group: String in SHAPE_ORDER:
		_list.add_child(UITheme.heading(group))
		for k: String in SHAPE_ORDER[group]:
			_slider(SHAPE_NAMES[k], -PersonLook.REACH, PersonLook.REACH, person.shaped[PersonLook.SLIDERS.find(k)],
				func(v: int) -> void: person.shaped[PersonLook.SLIDERS.find(k)] = v, true)


func _hair() -> void:
	if _needs_face("hair, brows and beard"):
		return
	_headwear()
	if person.bare == 1:
		_list.add_child(UITheme.heading("HAIR"))
		var flow := _flow()
		for i in FaceKit.hairs(person.woman == 1):
			_pick(flow, FaceKit.HAIRS[i][0], person.hair == i, _choose.bind("hair", i, true))
	if person.woman == 0:
		_choices("BEARD", "beard", FaceKit.BEARD_NAMES, true)
	_choices("BROWS", "brow", FaceKit.BROWS.map(func(b: String) -> String: return b.capitalize()))
	_swatches("HAIR COLOUR", "hair_color", FaceKit.HAIR_COLORS)
	_swatches("EYES", "eyes", FaceKit.IRIS, FaceKit.IRIS_NAMES)


func _clothes() -> void:
	_list.add_child(UITheme.heading("OUTFIT"))
	var flow := _flow()
	for i in FieldClothes.LOOKS:
		_pick(flow, "Outfit %d" % (i + 1), look == i, func() -> void:
			look = i
			_keep_step()
			_show_all())
	if person.face > 0:
		_headwear()
	var own: Array = FieldClothes.DYES.peshmerga[look]
	_swatches("JACKET", "jacket", _with_own(own[0], FaceKit.DYES))
	_swatches("TROUSERS", "trousers", _with_own(own[1], FaceKit.DYES))
	_swatches("SASH", "sash", _with_own(own[2], FaceKit.DYES))
	if person.bare == 0:
		_swatches("HEADSCARF", "scarf", _with_own(own[3], FaceKit.SCARVES.map(func(s: Array) -> String: return s[0] if s else "")))
	_note("On the Varn side you wear that side's own colours, so everyone can tell the sides apart.")


func _saved() -> void:
	var kept: Array = Net.profile.looks
	_note("Keep up to %d looks on this device and change between them." % Net.LOOKS_KEPT)
	var add := UIButton.new("Keep this look", UIButton.Variant.PRIMARY)
	add.custom_minimum_size.y = 60
	add.disabled = kept.size() >= Net.LOOKS_KEPT or [look, person.code()] in kept
	add.pressed.connect(func() -> void:
		Net.set_looks(kept + [[look, person.code()]])
		_fill())
	_list.add_child(add)
	for i in kept.size():
		var row := _row()
		var words := _pick(row, "Look %d: %s" % [i + 1, describe(kept[i])], kept[i] == [look, person.code()], func() -> void: _go_to(kept[i], true))
		words.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var drop := UIButton.new("Remove")
		drop.custom_minimum_size = Vector2(120, 56)
		drop.pressed.connect(func() -> void:
			var left := kept.duplicate()
			left.remove_at(i)
			Net.set_looks(left)
			_fill())
		row.add_child(drop)


## A kept look in a few words.
static func describe(e: Array) -> String:
	var p := PersonLook.read(e[1])
	return "%s, outfit %d" % ["outfit's own face" if p.face == 0 else "%s %d" % ["woman" if p.woman else "man", p.face], int(e[0]) + 1]


# ---------------------------------------------------------- rows on the pages

func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	_list.add_child(r)
	return r


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	_list.add_child(f)
	return f


func _pick(into: Container, text: String, on: bool, cb: Callable) -> UIButton:
	var b := UIButton.new(text)
	b.custom_minimum_size = Vector2(108, 56)
	if into is HBoxContainer:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_chosen(on)
	b.pressed.connect(cb)
	into.add_child(b)
	return b


func _note(text: String) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


func _needs_face(what: String) -> bool:
	if person.face > 0:
		return false
	_note("The outfit's own face can't be changed. Pick another face first to change its %s." % what)
	var b := UIButton.new("Show the faces", UIButton.Variant.PRIMARY)
	b.custom_minimum_size.y = 60
	b.pressed.connect(show_page.bind(0))
	_list.add_child(b)
	return true


func _headwear() -> void:
	_list.add_child(UITheme.heading("HEAD"))
	var r := _row()
	for i in 2:
		_pick(r, ["Headscarf", "Bare head"][i], person.bare == i, func() -> void:
			person.bare = i
			_keep_step()
			_show_all())


func _choices(title: String, field: String, names: Array, shape := false) -> void:
	_list.add_child(UITheme.heading(title))
	var flow := _flow()
	for i in names.size():
		_pick(flow, names[i], int(person.get(field)) == i, _choose.bind(field, i, shape))


func _with_own(own: String, all: Array) -> Array:
	var out := all.duplicate()
	out[0] = own
	return out


func _swatches(title: String, field: String, colors: Array, names: Array = []) -> void:
	_list.add_child(UITheme.heading(title))
	var flow := _flow()
	for i in colors.size():
		var b := UIButton.new("")
		b.custom_minimum_size = Vector2(52, 52)
		b.tooltip_text = str(names[i]) if names else "%s %d" % [title.capitalize(), i + 1]
		var on := int(person.get(field)) == i
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb := UITheme.panel_box(Color(str(colors[i])), UITheme.RADIUS_SMALL, UITheme.ACCENT if on else Color(1, 1, 1, 0.45 if st == "hover" else 0.18))
			sb.set_border_width_all(4 if on else 1)
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(_choose.bind(field, i, false))
		flow.add_child(b)


func _steps(text: String, field: String, count: int, shape: bool) -> void:
	_slider(text, 0, count - 1, int(person.get(field)), func(v: int) -> void: person.set(field, v), shape)


## A named slider: the face follows it, and letting go is one step.
func _slider(text: String, least: int, most: int, value: int, cb: Callable, shape: bool) -> void:
	var r := _row()
	var l := UITheme.label(text, UITheme.FONT_SMALL)
	l.custom_minimum_size.x = 150
	r.add_child(l)
	var s := HSlider.new()
	s.min_value = least
	s.max_value = most
	s.step = 1
	s.value = value
	s.custom_minimum_size.y = 48
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = text
	r.add_child(s)
	var held := [false]
	s.drag_started.connect(func() -> void: held[0] = true)
	s.value_changed.connect(func(v: float) -> void:
		cb.call(int(v))
		stage.wear_head(person, shape)
		if not held[0]:      # by key, wheel or a tap on the track
			_keep_step()
			_mark())
	s.drag_ended.connect(func(_changed: bool) -> void:
		held[0] = false
		_keep_step()
		_mark())


# --------------------------------------------------------------- the choices

func pick_sex(i: int) -> void:
	_sex = i
	_fill()


func pick_face(i: int) -> void:
	var was := person.woman
	var bare := person.bare
	person.take_face(_sex == 1, i)
	if i > 0:
		person.bare = bare
	_keep_step()
	if i == 0 or was != person.woman or stage.person.face == 0:
		_show_all()
	else:
		stage.wear_head(person)
		_refill()


## One field of the person; `shape` when the head's form changes with it.
func _choose(field: String, v: int, shape: bool) -> void:
	person.set(field, v)
	_keep_step()
	if field in ["jacket", "trousers", "sash", "scarf"]:
		_show_all()
	else:
		stage.wear_head(person, shape)
		_refill()


## A look made up by chance, in the same clothes.
func random() -> void:
	var bare := person.bare
	person.woman = _sex
	person.shuffle(_rng)
	person.bare = bare
	_keep_step()
	_show_all()


## Back to the clothes as they are, with their own face.
func reset() -> void:
	person = PersonLook.new()
	_keep_step()
	_show_all()


func undo() -> void:
	if _now > 0:
		_now -= 1
		_go_to(_past[_now], false)


func redo() -> void:
	if _now < _past.size() - 1:
		_now += 1
		_go_to(_past[_now], false)


func _go_to(e: Array, step: bool) -> void:
	look = int(e[0])
	person = PersonLook.read(e[1])
	if person.face > 0:
		_sex = person.woman
	if step:
		_keep_step()
	_show_all()


## Remembers what is chosen now, if it changed; what was taken back is dropped.
func _keep_step() -> void:
	var e := [look, person.code()]
	if _past[_now] == e:
		return
	_past.resize(_now + 1)
	_past.append(e)
	if _past.size() > HISTORY:
		_past.pop_front()
	_now = _past.size() - 1


func _show_all() -> void:
	stage.wear(look, person)
	_refill()


## The page again, where it was scrolled to and with the same button in focus.
func _refill() -> void:
	var at := _scroll.scroll_vertical
	var holder := get_viewport().gui_get_focus_owner()
	if holder and _list.is_ancestor_of(holder):
		var steps: Array[int] = []
		var n: Node = holder
		while n != _list:
			steps.push_front(n.get_index())
			n = n.get_parent()
		_fill()
		n = _list
		for i in steps:
			n = n.get_child(mini(i, n.get_child_count() - 1)) if n.get_child_count() > 0 else n
		if n is Control and (n as Control).focus_mode != Control.FOCUS_NONE:
			(n as Control).grab_focus()
	else:
		_fill()
	_scroll.set_deferred("scroll_vertical", at)


func _look_close(on: bool) -> void:
	if on and stage.move > 0:
		stage.show_move(0)
	stage.close = 1.0 if on else 0.0
	_mark()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		done()


func done() -> void:
	Net.set_person(look, person.code())
	stage.look = look
	stage.person = person
	stage.fit(false)
	closed.emit()
