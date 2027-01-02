class_name MapCard
extends PanelContainer
## What is known of the place picked on the map: its picture, its name and
## sort, who holds it, how far it is, and what can be done about it.

signal goal_asked(at: Vector2)   ## INF to take the goal away
signal travel_asked(id: String)
signal tour_asked(id: String)
signal shut

const PICTURES := "res://assets/rojan/map/places/%s.webp"
const SIDES := {"peshmerga": "Held by the Peshmerga", "militia": "Held by the Varn Militia", "contested": "Held by nobody", "wild": "Open country"}

var atlas: RojanAtlas
var id := ""
var _photo: TextureRect
var _badge: Control
var _name: Label
var _sort: Label
var _about: Label
var _far: Label
var _goal: UIButton
var _go: UIButton
var _why: Label
var _tour: UIButton
var _sign := "flag"
var _col := UITheme.TEXT


func setup(p_atlas: RojanAtlas) -> MapCard:
	atlas = p_atlas
	name = "Card"
	custom_minimum_size = Vector2(330, 0)
	var box := UITheme.panel_box(UITheme.SURFACE)
	box.set_content_margin_all(0)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	_photo = TextureRect.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.custom_minimum_size = Vector2(0, 118)
	col.add_child(_photo)
	var pad := MarginContainer.new()
	for m: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(m, 12)
	col.add_child(pad)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	pad.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	inner.add_child(head)
	_badge = Control.new()
	_badge.custom_minimum_size = Vector2(34, 34)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge.draw.connect(func() -> void: MapSigns.badge(_badge, _sign, _badge.size * 0.5, 15.0, _col))
	head.add_child(_badge)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	_name = UITheme.label("", UITheme.FONT_BODY)
	_name.add_theme_font_override("font", UITheme.STRONG)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_name)
	_sort = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_sort.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_sort)
	var x := UIButton.new("×")
	x.custom_minimum_size = Vector2(48, 48)
	x.tooltip_text = "Close"
	x.pressed.connect(func() -> void: shut.emit())
	head.add_child(x)
	_far = UITheme.label("", UITheme.FONT_SMALL, UITheme.INFO)
	inner.add_child(_far)
	_about = UITheme.label("", UITheme.FONT_SMALL)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(300, 0)
	inner.add_child(_about)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	inner.add_child(row)
	_goal = UIButton.new("Set as goal", UIButton.Variant.PRIMARY)
	_go = UIButton.new("Travel")
	for b: UIButton in [_goal, _go]:
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_goal.pressed.connect(func() -> void: goal_asked.emit(Vector2.INF if _is_goal() else atlas.marks.all[id].at))
	_go.pressed.connect(func() -> void: travel_asked.emit(id))
	_tour = UIButton.new("See this place from the air")
	_tour.custom_minimum_size = Vector2(0, 52)
	_tour.pressed.connect(func() -> void: tour_asked.emit(id))
	inner.add_child(_tour)
	_why = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_why)
	visible = false
	return self


func _is_goal() -> bool:
	return atlas.rojan.minimap.own.distance_to(atlas.marks.all[id].at) < 1.0


## Shows the mark `p_id`, or nothing for "".
func show_mark(p_id: String, me: Vector2) -> void:
	id = p_id if atlas.marks.all.has(p_id) else ""
	visible = id != ""
	if id == "":
		return
	var m: Dictionary = atlas.marks.all[id]
	var kind: Dictionary = MapMarks.KINDS[m.kind]
	_sign = kind.sign
	_col = MapSigns.colour(m)
	_badge.queue_redraw()
	var at := PICTURES % id
	_photo.visible = ResourceLoader.exists(at) and not Screen.is_portrait()
	if _photo.visible:
		_photo.texture = load(at)
	_name.text = str(m.name)
	_name.add_theme_color_override("font_color", UITheme.GOLD if MapMarks.rare(m) else UITheme.TEXT)
	_sort.text = " · ".join([Lang.words(str(kind.name)), Lang.words(MapSpace.part_of(m.at)), RojanMap.square_of(m.at)])
	_far.text = Lang.words("%s away" % Rojan.distance_text(me.distance_to(m.at))) + ("" if str(m.side) == "" else " · " + Lang.words(SIDES[m.side]))
	_about.text = str(m.about)
	_about.visible = _about.text != ""
	_goal.text = "Clear the goal" if _is_goal() else "Set as goal"
	var place := RojanTerrain.PLACES.has(id)
	_go.visible = place
	_why.visible = false
	_tour.visible = id in PlaceGuide.all() and atlas.seen.has_been(id) or id == "land"
	_tour.disabled = _tour.visible and atlas.rojan.guide.refusal(id) != ""
	if place:
		var no := atlas.refusal(id)
		_go.disabled = no != ""
		_why.visible = no != ""
		_why.text = no
		var h := atlas.hours_to(id)
		_go.text = "Travel" if no != "" else "Travel, %d min" % roundi(h * 60.0)
	reset_size()
