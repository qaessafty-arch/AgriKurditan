class_name BackpackPanel
extends CanvasLayer
## The backpack's page (docs/BACKPACK.md, the owner's concept picture): what
## is worn on the left, the chosen thing large beside it, every thing in the
## pack as a grid with its number, kinds along the right, and the money and
## the other pages at the top. RojanPack and Backpack do the work.
##
## Touch: tap chooses, tap again on the same thing uses it, drag moves it or
## leaves it on the ground. Everything a gesture does has a button as well.
## Mouse: a right click uses, Ctrl and click splits, Shift and click keeps.
## Alone the game waits; in co-op it goes on, and only the player stands.

const KINDS := [["", "All", "all"], ["guns", "Guns", "shoot"], ["ammo", "Rounds", "rounds"], ["heal", "Healing", "firstaid"],
	["throw", "Grenades", "grenade"], ["tool", "Tools", "torch"], ["other", "Other", "sack"]]
const PAGES := [["map", "Map", "map"], ["missions", "Missions", "journal"], ["gear", "Equipment", "shoot"], ["commander", "Commander", "character"],
	["clan", "Clan", "guard"], ["settings", "Settings", "settings"]]
const PICTURE := "res://assets/ui/pack/%s.png"
const GUN := "res://assets/ui/guns/%s.png"
const OPEN_FOR := 0.24
const CLOSE_FOR := 0.18

static var kind := ""                  ## the kind last looked at

var rojan: Rojan
var chosen := {}                       ## the row shown large
var rows: Array[Dictionary] = []
var cells: Array[PackCell] = []        ## kept and filled again, never remade
var use_button: UIButton
var drop_button: UIButton
var split_button: UIButton
var keep_button: UIButton
var _root: Control
var _panel: PanelContainer
var _body: BoxContainer
var _left: BoxContainer
var _worn: GridContainer
var _grid: GridContainer
var _kinds: BoxContainer
var _notes: PackNotes
var _money: Label
var _weight: Label
var _bar: ProgressBar
var _picture: TextureRect
var _name: Label
var _text: Label
var _said: Label
var _held := false
var _closing := false


static func open(rj: Rojan) -> BackpackPanel:
	for c in rj.get_children():
		if c is BackpackPanel:
			return c
	var p := BackpackPanel.new()
	p.rojan = rj
	p.name = "BackpackPage"
	rj.hud.release_all()
	rj.free_mouse(true)
	rj.add_child(p)
	return p


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Net.active():
		_held = rojan.player.input_enabled
		rojan.player.input_enabled = false
	else:
		get_tree().paused = true
	rojan.hud.visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(_root)
	var dim := UITheme.dim(0.55)
	_root.add_child(dim)
	_root.add_child(PackNotes.GroundUnder.new().setup(self))
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	_root.add_child(_panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 10)
	_panel.add_child(all)
	_head(all)
	_pages(all)
	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 16)
	all.add_child(_body)
	_left_side()
	_middle()
	_right_side()
	_root.resized.connect(_fit)
	_panel.minimum_size_changed.connect(func() -> void: _hold_size.call_deferred())
	rojan.pack.changed.connect(fill)
	_fit()
	fill()
	Lang.page(_panel)
	if _panel.is_layout_rtl():       # rows longer than the screen begin at their right end
		for s: ScrollContainer in _panel.find_children("*", "ScrollContainer", true, false):
			s.set_deferred(&"scroll_horizontal", 100000)
	if not cells.is_empty():
		cells[0].grab_focus.call_deferred()
	Sfx.play_ui(&"pack_zip", -8.0)
	_slide(true)


func _slide(in_: bool) -> void:
	if Settings.get_value("ui/reduced_motion"):
		if not in_:
			queue_free()
		return
	var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT if in_ else Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_root.modulate.a = 0.0 if in_ else 1.0
	_panel.position.y += 46.0 if in_ else 0.0
	t.tween_property(_root, "modulate:a", 1.0 if in_ else 0.0, OPEN_FOR if in_ else CLOSE_FOR)
	t.tween_property(_panel, "position:y", _panel.position.y - (46.0 if in_ else -46.0), OPEN_FOR if in_ else CLOSE_FOR)
	if not in_:
		t.chain().tween_callback(queue_free)


func close() -> void:
	if _closing:
		return
	_closing = true
	if Net.active():
		if _held:
			rojan.player.input_enabled = true
	else:
		get_tree().paused = false
	rojan.hud.visible = true
	rojan.free_mouse(false)
	if rojan.pack.changed.is_connected(fill):
		rojan.pack.changed.disconnect(fill)
	Sfx.play_ui(&"pack_cloth", -10.0)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide(false)


## To another page: this one closes and the pause menu opens there.
func go(tab: String) -> void:
	var rj := rojan
	close()
	match tab:
		"land":
			HomesteadPanel.open(rj.land)
		"owner":
			rj._toggle_pause()
			rj.pause_menu._open_page(RojanOwnerPanel.new().setup(rj))
		_:
			rj._toggle_pause()
			rj.pause_menu.go(tab)


func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(InputActions.BACKPACK):
		get_viewport().set_input_as_handled()
		close()


# --- building the page -----------------------------------------------------------

func _head(all: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	all.add_child(row)
	var title := UITheme.label("Backpack", UITheme.FONT_TITLE)
	row.add_child(title)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(90, 10)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override("background", _flat(UITheme.PANEL_HOVER))
	_bar.add_theme_stylebox_override("fill", _flat(UITheme.ACCENT))
	row.add_child(_bar)
	_weight = UITheme.label("", UITheme.FONT_SMALL, UITheme.TEXT)
	row.add_child(_weight)
	_money = UITheme.label("", UITheme.FONT_BODY, UITheme.ACCENT)
	row.add_child(_money)
	var shut := UIButton.new("Close")
	shut.custom_minimum_size = Vector2(110, 56)
	shut.pressed.connect(close)
	row.add_child(shut)


func _flat(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(3)
	return sb


func _pages(all: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	all.add_child(scroll)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	scroll.add_child(line)
	var pages := PAGES.duplicate()
	if rojan.land and rojan.land.claimed and rojan.land.here():
		pages.append(["land", "Your land", "map"])
	if rojan.commander and RojanOwner.allowed():
		pages.append(["owner", "Owner", "guard"])
	for p: Array in pages:
		if p[0] == "commander" and rojan.commander == null or p[0] == "clan" and Demo.on():
			continue
		var b := UIButton.new(p[1]).with_icon(p[2])
		b.name = str(p[0]).capitalize()
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale"))))
		b.pressed.connect(go.bind(p[0]))
		line.add_child(b)


func _scrolling(to: Control, share: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = share
	to.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	return v


func _left_side() -> void:
	_left = BoxContainer.new()
	_left.add_theme_constant_override("separation", 12)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.size_flags_stretch_ratio = 1.0
	_body.add_child(_left)
	_worn = GridContainer.new()
	_worn.add_theme_constant_override("v_separation", 8)
	_worn.add_theme_constant_override("h_separation", 8)
	_left.add_child(_worn)
	for w: Array in RojanGearPanel.WORN + [["", "", ""]]:
		_worn.add_child(WornSlot.new().setup(rojan, w))
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 8)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.add_child(card)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picture.custom_minimum_size = Vector2(0, 90)
	card.add_child(_picture)
	_name = UITheme.label("", UITheme.FONT_BODY)
	card.add_child(_name)
	_text = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(_text)
	_said = UITheme.label("", UITheme.FONT_SMALL, UITheme.WARN)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(_said)
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 8)
	keys.add_theme_constant_override("v_separation", 8)
	card.add_child(keys)
	use_button = _key(keys, "Use", use, UIButton.Variant.PRIMARY)
	drop_button = _key(keys, "Drop", drop)
	split_button = _key(keys, "Split", split)
	keep_button = _key(keys, "Keep", keep)


func _key(to: Control, words: String, cb: Callable, look := UIButton.Variant.SECONDARY) -> UIButton:
	var b := UIButton.new(words, look)
	b.custom_minimum_size = Vector2(96, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	to.add_child(b)
	return b


func _middle() -> void:
	var v := _scrolling(_body, 1.7)
	_notes = PackNotes.new().setup(rojan)
	v.add_child(_notes.advice)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(_grid)
	v.add_child(_notes)


func _right_side() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Kinds"
	scroll.follow_focus = true
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.add_child(scroll)
	_kinds = BoxContainer.new()
	_kinds.add_theme_constant_override("separation", 6)
	scroll.add_child(_kinds)
	for k: Array in KINDS:
		var b := UIButton.new(k[1]).with_icon(k[2])
		b.custom_minimum_size = Vector2(146, 48)
		b.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale"))))
		b.set_meta(&"kind", k[0])
		b.pressed.connect(show_kind.bind(k[0]))
		_kinds.add_child(b)
	var tidy := UIButton.new("Sort")
	tidy.custom_minimum_size = Vector2(110, 48)
	tidy.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale"))))
	tidy.disabled = not rojan.pack.stores
	tidy.pressed.connect(func() -> void:
		rojan.pack.pack.sort()
		Sfx.play_ui(&"pack_cloth", -8.0)
		rojan.pack.changed.emit())
	_kinds.add_child(tidy)


## Words that wrap ask for too much height until they know their width.
func _hold_size() -> void:
	_panel.size = Screen.safe_rect().grow(-14.0).size


func _fit() -> void:
	var sr := Screen.safe_rect().grow(-14.0)
	_panel.position = sr.position
	_panel.size = sr.size
	var up := Screen.is_portrait()
	_body.vertical = up
	_left.vertical = false
	_worn.columns = 1 if not up else 2
	_grid.columns = 5
	_kinds.vertical = not up
	var side := _kinds.get_parent() as ScrollContainer
	side.custom_minimum_size = Vector2(0, 52) if up else Vector2(152, 0)
	side.size_flags_vertical = Control.SIZE_FILL
	if up:
		_body.move_child(side, 1)       # the kinds lie between the card and the grid
	else:
		_body.move_child(side, 2)
	_left.size_flags_stretch_ratio = 0.8 if up else 1.25


# --- what is in it -----------------------------------------------------------------

## Every row there is to show: {kind, id, n, name, text, picture, at}. `at` is
## its place in the backpack, or -1 for what hangs outside or waits at home.
func gather() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := rojan.player
	for g: String in p.firearm.carried if not p.firearm.carried.is_empty() else [p.firearm.gun.id]:
		var left: int = p.firearm.pouch.rounds_for(g) if p.firearm.pouch else -1
		out.append({"kind": "guns", "id": g, "n": -1, "name": str(Firearm.KINDS[g].name), "at": -1, "picture": GUN % g, "lit": g == p.firearm.gun.id,
			"text": "On a sling, not in the pack." if left < 0 else "%s: %d" % [Lang.words("Rounds left for it"), left]})
	if rojan.pack.stores:
		for i in rojan.pack.pack.places.size():
			var s := rojan.pack.pack.places[i]
			var it: Dictionary = PackItems.ALL[s.id]
			out.append({"kind": it.kind, "id": s.id, "n": s.n, "name": it.name, "at": i, "picture": PICTURE % s.id, "keep": s.keep,
				"text": "%s\n%s: %s" % [Lang.words(it.text), Lang.words("Weight"), _num(PackItems.weight(s.id, s.n))]})
	if rojan.grenades and rojan.grenades.left > 0:
		out.append({"kind": "throw", "id": "grenade", "n": rojan.grenades.left, "name": "Grenades", "at": -1, "picture": PICTURE % "grenade", "text": "Thrown with their own key or button."})
	if rojan.wildlife:
		for sp: String in rojan.wildlife.carried:
			if int(rojan.wildlife.carried[sp]) > 0:
				out.append({"kind": "other", "id": sp, "n": int(rojan.wildlife.carried[sp]), "name": sp.capitalize(), "at": -1, "sign": "sack",
					"text": "Game you carry. Hand it in at the lodge, or sell it at the market."})
	if rojan.land and rojan.land.claimed:
		for g: String in rojan.land.goods:
			if int(rojan.land.goods[g]) > 0:
				out.append({"kind": "other", "id": g, "n": int(rojan.land.goods[g]), "name": str(HomesteadRules.GOODS[g][0]), "at": -1, "sign": "sack", "text": "Kept at home, on your land."})
	return out


func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func fill() -> void:
	rows.clear()
	for r in gather():
		if kind == "" or r.kind == kind:
			rows.append(r)
	# places kept and filled again: opening it in a fight makes nothing anew
	var want := maxi(rows.size(), 15) if kind == "" else maxi(rows.size(), 5)
	while cells.size() < want:
		var c := PackCell.new().setup(self, cells.size())
		cells.append(c)
		_grid.add_child(c)
	for i in cells.size():
		cells[i].visible = i < want
		cells[i].show_row(rows[i] if i < rows.size() else {})
	for b: Node in _kinds.get_children():
		if b.has_meta(&"kind"):
			(b as UIButton).set_chosen(b.get_meta(&"kind") == kind)
	var b := rojan.pack.pack
	_weight.text = "%s / %s" % [_num(b.weight()), _num(b.room())] if rojan.pack.stores else ""
	_weight.add_theme_color_override("font_color", UITheme.WARN if b.burden() > 0.0 else UITheme.TEXT)
	_bar.max_value = b.room()
	_bar.value = b.weight() if rojan.pack.stores else 0.0
	(_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = UITheme.WARN if b.burden() > 0.0 else UITheme.ACCENT
	_money.text = Purse.words(rojan.market.purse.dinars) if rojan.market else ""
	for w: WornSlot in _worn.get_children():
		w.refresh()
	_notes.say_advice()
	_notes.list_near()
	var again := {}
	for r in rows:
		if r.id == chosen.get("id") and r.at == chosen.get("at"):
			again = r
	choose(again if not again.is_empty() else (rows[0] if not rows.is_empty() else {}))


func show_kind(k: String) -> void:
	kind = k
	chosen = {}
	fill()


# --- choosing and doing --------------------------------------------------------------

func choose(r: Dictionary) -> void:
	chosen = r
	for i in cells.size():
		cells[i].mark(not r.is_empty() and i < rows.size() and rows[i] == r)
	_name.text = r.get("name", "")
	_text.text = r.get("text", "Nothing here yet.")
	_picture.texture = _look(r)
	_picture.modulate = Color.WHITE if r.has("picture") else UITheme.MUTED
	_said.text = ""
	var at := int(r.get("at", -1))
	use_button.text = "Take out" if r.get("kind") == "guns" else "Use"
	use_button.disabled = not _can_use(r)
	drop_button.disabled = at < 0 or bool(r.get("keep", false))
	split_button.disabled = at < 0 or int(r.n) < 2
	keep_button.disabled = at < 0
	keep_button.set_chosen(bool(r.get("keep", false)))


static func _look(r: Dictionary) -> Texture2D:
	if r.is_empty():
		return null
	return load(r.picture) if r.has("picture") else Icons.tex(str(r.get("sign", "sack")), 96)


func _can_use(r: Dictionary) -> bool:
	if r.get("kind") == "guns":
		return not r.lit
	return int(r.get("at", -1)) >= 0 and PackItems.ALL[r.id].kind != "ammo"


func use() -> void:
	if not _can_use(chosen):
		return
	if chosen.kind == "guns":
		rojan.player.firearm.take_out(chosen.id)
		close()
		return
	var no := rojan.pack.why_not(chosen.id)
	if no != "":
		_said.text = no
		Sfx.play_ui(&"fail", -12.0)
		return
	rojan.pack.use(chosen.id)
	close()              # it takes its time, out in the world


func drop() -> void:
	if int(chosen.get("at", -1)) >= 0:
		rojan.pack.drop(chosen.at, chosen.n)


func split() -> void:
	if int(chosen.get("at", -1)) >= 0 and rojan.pack.pack.split(chosen.at):
		rojan.pack.changed.emit()


func keep() -> void:
	if int(chosen.get("at", -1)) >= 0:
		rojan.pack.pack.set_keep(chosen.at, not chosen.keep)
		rojan.pack.changed.emit()


func moved(from: Dictionary, to: Dictionary) -> void:
	var last := rojan.pack.pack.places.size()
	if rojan.pack.pack.move(from.at, to.at if int(to.get("at", -1)) >= 0 else last):
		Sfx.play_ui(&"pack_cloth", -10.0)
		rojan.pack.changed.emit()
