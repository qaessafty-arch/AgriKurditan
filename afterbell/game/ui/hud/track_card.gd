class_name TrackCard
extends Control
## The tracking view on the screen (RojanTracks): the edges darken a little,
## and a small card reads the nearest sign and shows the wind. The arrow
## points where the wind blows, turned with the view, so "into the wind" is
## something to see and not to work out.

const WIDE := 440.0

var tracks: RojanTracks
var _edge: TextureRect
var _panel: PanelContainer
var _lines: Label
var _wind: Label
var _arrow: Control
var _turn := 0.0


func setup(p_tracks: RojanTracks) -> TrackCard:
	tracks = p_tracks
	name = "TrackCard"
	return self


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.55))
	g.set_offset(0, 0.45)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	_edge = TextureRect.new()
	_edge.texture = tex
	_edge.stretch_mode = TextureRect.STRETCH_SCALE
	_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edge)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HUD.backing_plate())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(v)
	_lines = UITheme.label("", UITheme.FONT_SMALL)
	_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.custom_minimum_size.x = WIDE - 28.0
	v.add_child(_lines)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_arrow = Control.new()
	_arrow.custom_minimum_size = Vector2(26, 26)
	_arrow.draw.connect(_draw_arrow)
	row.add_child(_arrow)
	_wind = UITheme.label("", UITheme.FONT_SMALL, HudStyle.FRIEND)
	row.add_child(_wind)
	tracks.view_changed.connect(func(on: bool) -> void: visible = on)


func _process(_delta: float) -> void:
	if not visible:
		return
	var said := "\n".join(tracks.reading) if not tracks.reading.is_empty() else "No sign here. Look at the ground, crouch to see more"
	if _lines.text != said:
		_lines.text = said
	_wind.text = Hunting.wind_words(tracks.wind)
	# the map's angle of the wind, less the way the view looks
	var look := -tracks.rojan.rig.camera.global_basis.z
	_turn = tracks.wind.angle() - Vector2(look.x, look.z).angle()
	_arrow.queue_redraw()
	var sr := Screen.safe_rect()
	# high up, clear of the thumbs: under the messages sideways, under the
	# gun's card upright
	var up := Screen.is_portrait()
	var wide := minf(WIDE, sr.size.x * (0.6 if up else 0.32))
	_lines.custom_minimum_size.x = wide - 28.0
	_panel.size = Vector2(wide, 0.0)
	var under := sr.position.y + 300.0
	var people := get_parent().get_node_or_null("SquadList") as Control
	if up and people and people.visible:
		under = maxf(under, people.position.y + people.size.y + 8.0)
	_panel.position = Vector2(sr.position.x + 20.0, under) if up else Vector2(sr.get_center().x - _panel.size.x * 0.5, sr.position.y + 136.0)


## Up on the arrow is ahead of the view.
func _draw_arrow() -> void:
	var c := _arrow.size * 0.5
	var f := Vector2.UP.rotated(_turn)
	_arrow.draw_line(c - f * 11.0, c + f * 5.0, HudStyle.FRIEND, 2.5, true)
	_arrow.draw_colored_polygon(PackedVector2Array([c + f * 12.0, c + f.rotated(2.4) * 7.0, c + f.rotated(-2.4) * 7.0]), HudStyle.FRIEND)


## The words on the card now (tests).
func words() -> String:
	return "%s\n%s" % [_lines.text, _wind.text]
