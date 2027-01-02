class_name RojanMapPanel
extends Control
## Rojan's map page (F78): the whole country (RojanMap) with, over it, where
## you are, a search of what you know, the layers of signs, a card for the
## place picked, the scale and the buttons that move the view. It changes
## nothing but the player's own mark; travelling asks the atlas.

signal closed
signal resume_asked

var rojan: Rojan
var map: RojanMap
var card: MapCard
var side: PanelContainer
var search: LineEdit
var _results: VBoxContainer
var _title: Label
var _under: Label
var _note: Label
var _rose: Control
var _ruler: Control
var _t := 0.0
var _relief: UIButton


func setup(rj: Rojan) -> RojanMapPanel:
	rojan = rj
	return self


func _ready() -> void:
	name = "MapPage"
	rojan.atlas.refresh()
	map = RojanMap.new()
	map.atlas = rojan.atlas
	map.mark = rojan.minimap.own
	map.layers = _layers()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(map)
	map.ground.set_houses(MapGround.houses_of(rojan))
	map.ground.put("seen", rojan.atlas.seen.texture())
	map.marked.connect(func(at: Vector2) -> void:
		rojan.minimap.own = at
		_pick("")
		_goal_changed())
	map.picked.connect(_pick)
	map.moved.connect(func() -> void:
		if _ruler:
			_ruler.queue_redraw()
			_rose.queue_redraw())
	_side()
	_tools()
	card = MapCard.new().setup(rojan.atlas)
	map.add_child(card)
	card.shut.connect(func() -> void: _pick(""))
	card.goal_asked.connect(func(at: Vector2) -> void:
		map.mark = at
		rojan.minimap.own = at
		_goal_changed()
		card.show_mark(card.id, map.me))
	card.travel_asked.connect(_travel)
	card.tour_asked.connect(_tour)
	card.resized.connect(_lay_out)
	_shade()
	_follow()
	map.relief = 1.0 if Settings.get_value("ui/map_relief") else 0.0
	map.look_at_point(map.me * 0.6, 2.0 if Screen.is_portrait() else 1.35)
	resized.connect(_lay_out)
	_lay_out()
	_goal_changed()
	map.grab_focus.call_deferred()


# --- the parts -------------------------------------------------------------------------

func _side() -> void:
	side = PanelContainer.new()
	side.name = "Side"
	side.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	map.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	side.add_child(col)
	_title = UITheme.label("", UITheme.FONT_BODY + 2)
	_title.add_theme_font_override("font", UITheme.STRONG)
	col.add_child(_title)
	_under = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	col.add_child(_under)
	col.add_child(Motif.new(7.0))
	search = LineEdit.new()
	search.placeholder_text = "Search known places"
	search.clear_button_enabled = true
	search.max_length = 40
	search.custom_minimum_size = Vector2(264, 46)
	search.text_changed.connect(_search)
	search.text_submitted.connect(func(t: String) -> void:
		var hits := rojan.atlas.marks.search(t, rojan.atlas.seen, 1)
		if not hits.is_empty():
			_show(hits[0].id))
	col.add_child(search)
	_results = VBoxContainer.new()
	_results.visible = false
	col.add_child(_results)
	var grid := GridContainer.new()
	grid.name = "Layers"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for l: Array in MapMarks.LAYERS:
		grid.add_child(_switch(l[1], l[0] in map.layers, func(on: bool) -> void:
			var off: Dictionary = Settings.get_value("ui/map_off")
			if on:
				off.erase(l[0])
			else:
				off[l[0]] = true
			Settings.set_value("ui/map_off", off)
			map.layers = _layers()
			map.queue_redraw(), _sign_of(l[0])))
	col.add_child(UITheme.heading("Show"))
	grid = GridContainer.new()
	grid.name = "Show"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	_relief = _switch("Relief", Settings.get_value("ui/map_relief"), func(on: bool) -> void:
		Settings.set_value("ui/map_relief", on)
		map.lean_to(1.0 if on else 0.0))
	grid.add_child(_relief)
	grid.add_child(_switch("Heights", Settings.get_value("ui/map_style") == "heights", func(on: bool) -> void:
		Settings.set_value("ui/map_style", "heights" if on else "land")
		_shade()))
	for s: Array in [["ui/map_control", "Who holds it"], ["ui/map_lines", "Height lines"], ["ui/map_grid", "Grid"], ["ui/map_names", "Names"]]:
		grid.add_child(_switch(s[1], Settings.get_value(s[0]), func(on: bool) -> void:
			Settings.set_value(s[0], on)
			_shade()))


static func _sign_of(layer: String) -> String:
	for k: String in MapMarks.KINDS:
		if MapMarks.KINDS[k].layer == layer:
			return MapMarks.KINDS[k].sign
	return ""


func _switch(text: String, on: bool, act: Callable, sign := "") -> UIButton:
	var b := UIButton.new(text)
	b.set_chosen(on)
	b.custom_minimum_size = Vector2(129, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale")) * 0.92))
	b.toggled.connect(act)
	if sign != "":
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.draw.connect(func() -> void:
			MapSigns.shape(b, sign, Vector2(b.size.x - 18.0 if b.is_layout_rtl() else 18.0, b.size.y * 0.5), 8.0, UITheme.ACCENT if b.button_pressed else UITheme.MUTED))
	return b


func _tools() -> void:
	var col := VBoxContainer.new()
	col.name = "Tools"
	col.add_theme_constant_override("separation", 6)
	map.add_child(col)
	_rose = Control.new()
	_rose.custom_minimum_size = Vector2(76, 76)
	_rose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rose.draw.connect(_draw_rose)
	col.add_child(_rose)
	for b: Array in [["+", "Closer", func() -> void: map.zoom_by(1.6)], ["−", "Further", func() -> void: map.zoom_by(1.0 / 1.6)],
			["Me", "Where I am", func() -> void: map.glide_to(map.me, maxf(map.zoom, 3.0))], ["All", "The whole map", func() -> void: map.reset()],
			["Layers", "What is shown", func() -> void:
				side.visible = not side.visible
				_lay_out()]]:
		var button := UIButton.new(b[0])
		button.tooltip_text = b[1]
		button.custom_minimum_size = Vector2(76, 50)
		button.add_theme_font_size_override("font_size", int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale"))))
		button.pressed.connect(b[2])
		col.add_child(button)
	_ruler = Control.new()
	_ruler.name = "Ruler"
	_ruler.custom_minimum_size = Vector2(200, 34)
	_ruler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ruler.draw.connect(_draw_ruler)
	map.add_child(_ruler)
	_note = UITheme.label("", UITheme.FONT_SMALL)
	_note.name = "Note"
	var plate := UITheme.plate(0.8)
	plate.content_margin_left = 12
	plate.content_margin_right = 12
	plate.content_margin_top = 4
	plate.content_margin_bottom = 4
	_note.add_theme_stylebox_override("normal", plate)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(_note)


## Everything in its corner; an upright phone starts with the layers away.
func _lay_out() -> void:
	var m := 10.0
	var tall := size.y > size.x
	var rtl := is_layout_rtl()
	if tall and _t == 0.0:
		side.visible = false
	side.reset_size()
	side.position = Vector2(size.x - side.size.x - m if rtl else m, m)
	var tools := map.get_node("Tools") as Control
	tools.reset_size()
	tools.position = Vector2(m if rtl else size.x - tools.size.x - m, m)
	_note.reset_size()
	_note.position = Vector2((size.x - _note.size.x) * 0.5, size.y - _note.size.y - m)
	_ruler.size = _ruler.custom_minimum_size
	_ruler.position = Vector2(m if rtl else size.x - _ruler.size.x - m, size.y - _ruler.size.y - m)
	card.reset_size()
	# under the layers while there is room, else beside them
	var x := m
	if side.visible and side.position.y + side.size.y + card.size.y + m * 2.0 > size.y:
		x = side.size.x + m * 2.0
	if tall:
		x = (size.x - card.size.x) * 0.5
	card.position = Vector2(size.x - card.size.x - x if rtl else x, size.y - card.size.y - (m if not tall else 56.0))
	_note.visible = not (card.visible and Rect2(card.position, card.size).intersects(Rect2(_note.position, _note.size)))
	map.queue_redraw()


func _draw_rose() -> void:
	var c := _rose.size * 0.5
	var r := 27.0
	var flat := cos(map.eye.lean)
	_rose.draw_circle(c, r + 8.0, Color(MapSigns.DARK, 0.75), true, -1.0, true)
	_rose.draw_arc(c, r + 8.0, 0, TAU, 40, UITheme.EDGE, 1.0, true)
	for i in 8:
		var a := TAU * i / 8.0
		var long := r if i % 2 == 0 else r * 0.55
		var d := Vector2(sin(a), -cos(a) * lerpf(1.0, flat, 0.4))
		var s := Vector2(d.y, -d.x) * long * 0.17
		_rose.draw_colored_polygon(PackedVector2Array([c + d * long, c + s, c - s]), UITheme.ACCENT if i == 0 else Color(UITheme.TEXT, 0.85 if i % 2 == 0 else 0.45))
	_rose.draw_string(UITheme.STRONG, c + Vector2(-5, -r + 1), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT)


func _draw_ruler() -> void:
	var k := map.scale_now()
	var m := RojanMap.ruler_for(k, 170.0)
	var b := Vector2(_ruler.size.x - 6.0, 28.0)
	var a := b - Vector2(m * k, 0)
	for w: Array in [[4.0, UITheme.INK], [1.5, UITheme.TEXT]]:
		_ruler.draw_polyline(PackedVector2Array([a + Vector2(0, -6), a, b, b + Vector2(0, -6)]), w[1], w[0])
	map._text_on(_ruler, Lang.figures(Rojan.distance_text(m)), (a + b) * 0.5 + Vector2(0, -8))


# --- what is shown -----------------------------------------------------------------------

static func _layers() -> Array:
	var off: Dictionary = Settings.get_value("ui/map_off")
	return MapMarks.LAYERS.map(func(l: Array) -> String: return l[0]).filter(func(id: String) -> bool: return not off.has(id))


func _shade() -> void:
	var g := map.ground
	g.put("topographic", 1.0 if Settings.get_value("ui/map_style") == "heights" else 0.0)
	g.put("lines", 1.0 if Settings.get_value("ui/map_lines") or Settings.get_value("ui/map_style") == "heights" else 0.0)
	g.put("grid", 1.0 if Settings.get_value("ui/map_grid") else 0.0)
	g.put("control", 1.0 if Settings.get_value("ui/map_control") else 0.0)
	var holds := holds_of(rojan.atlas)
	g.put("holds", holds)
	g.put("held", holds.size())
	map.queue_redraw()


## Whose ground is whose, for the shader: only what the player knows of.
static func holds_of(atlas: RojanAtlas) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for id: String in RojanTerrain.PLACES:
		var who: int = {"peshmerga": 1, "militia": 2, "contested": 3}.get(atlas.side_now(id), 0)
		if who > 0 and atlas.seen.has_found(id) and out.size() < 32:
			var at: Vector2 = RojanTerrain.PLACES[id].at
			out.append(Vector4(at.x, at.y, float(RojanTerrain.PLACES[id].radius) * 2.0 + 260.0, who))
	return out


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.25:      # in co-op the others go on moving
		_t = 0.01
		_follow()


func _follow() -> void:
	rojan.atlas.refresh()
	var mover: Node3D = rojan.player.vehicle if rojan.player.vehicle else rojan.player
	map.me = Vector2(mover.global_position.x, mover.global_position.z)
	map.facing = rojan.minimap.player_facing
	_title.text = MapSpace.part_of(map.me)
	var n := RojanTerrain.PLACES.keys().filter(func(id: String) -> bool: return rojan.atlas.seen.has_found(id)).size()
	_under.text = "Explored %s, places %d of %d" % ["%d%%" % roundi(rojan.atlas.seen.share() * 100.0), n, RojanTerrain.PLACES.size()]
	map.queue_redraw()


func _goal_changed() -> void:
	rojan.atlas._find_way(map.me)
	var to := rojan.atlas.goal()
	if to == Vector2.INF:
		_note.text = "Tap open ground to set your goal" if Settings.touch_controls_visible() else "Click open ground to set your goal"
	else:
		var way := MapRoute.length(rojan.atlas.way) if rojan.atlas.way.size() > 1 else map.me.distance_to(to)
		_note.text = "%s: %s, square %s" % [Lang.words("Your goal" if map.mark != Vector2.INF else "The mission"), Rojan.distance_text(way), RojanMap.square_of(to)]
	_lay_out()


func _pick(id: String) -> void:
	map.chosen = id
	card.show_mark(id, map.me)
	_lay_out()


## Goes to a known mark and picks it, whatever layer it is on.
func _show(id: String) -> void:
	var m: Dictionary = rojan.atlas.marks.all[id]
	search.text = ""
	_search("")
	map.glide_to(m.at, maxf(map.zoom, 3.2))
	if not MapMarks.layer_of(m) in map.layers:
		map.layers.append(MapMarks.layer_of(m))
	_pick(id)


func show_place(at: Vector2) -> void:
	map.glide_to(at, 3.2)


func _search(text: String) -> void:
	for c in _results.get_children():
		_results.remove_child(c)
		c.queue_free()
	for m: Dictionary in rojan.atlas.marks.search(text, rojan.atlas.seen, 4):
		var b := UIButton.new(str(m.name))
		b.custom_minimum_size = Vector2(0, 42)
		b.pressed.connect(_show.bind(m.id))
		_results.add_child(b)
	_results.visible = _results.get_child_count() > 0
	if text.strip_edges() != "" and not _results.visible:
		var none := UITheme.label("Nothing you know of", UITheme.FONT_SMALL, UITheme.MUTED)
		_results.add_child(none)
		_results.visible = true
	_lay_out()


## The game goes on, and the drone goes up over the place.
func _tour(id: String) -> void:
	if rojan.guide.refusal(id) != "":
		card.show_mark(id, map.me)
		return
	resume_asked.emit()
	rojan.guide.show_place(id)


func _travel(id: String) -> void:
	if rojan.atlas.refusal(id) != "":
		card.show_mark(id, map.me)
		return
	resume_asked.emit()
	rojan.atlas.travel(id)
