class_name RegionMap
extends Control
## Top-down map of an open region, drawn from RegionData: the island, the
## settlement, named areas, waystones, the player and the current quest
## target. Pure drawing; no state of its own.

var region_id := ""
var player_pos := Vector2.ZERO      # world XZ
var player_facing := Vector2(0, -1)
var target_area := ""               # area id of the tracked objective
var event_area := ""                # area id of a running world event
var fog := false                    # hide areas not yet discovered (Discovery)

var _font: Font

const SEA := Color(0.09, 0.12, 0.2, 1.0)
const LAND := Color(0.28, 0.33, 0.24, 1.0)


func _ready() -> void:
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(280, 280)
	resized.connect(queue_redraw)


## World XZ -> local pixels. North (-Z) is up.
func to_map(p: Vector2) -> Vector2:
	var d := RegionData.region(region_id)
	var r: float = d.get("island_radius", 60.0) * 1.12
	var side := minf(size.x, size.y)
	var origin := size / 2.0
	return origin + p / r * (side / 2.0)


func _draw() -> void:
	var d := RegionData.region(region_id)
	if d.is_empty():
		return
	var side := minf(size.x, size.y)
	var c := size / 2.0
	var k := side / 2.0 / (float(d.get("island_radius", 60.0)) * 1.12)
	var fs := int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale")))
	draw_rect(Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), SEA)
	draw_circle(c, float(d.island_radius) * k, LAND)
	draw_arc(c, float(d.island_radius) * k, 0, TAU, 96, Color(UITheme.CREAM, 0.35), 2.0, true)
	# the passes out to the continent's other lands, named at the map's edge
	var box := Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side))
	for ps: Dictionary in Continent.passes_of(region_id, float(d.island_radius)):
		var a := to_map(ps.from)
		var b := to_map(ps.edge)
		var hit = null   # where the road leaves the map
		for edge: Array in [[box.position, box.position + Vector2(box.size.x, 0)], [box.end, box.position + Vector2(box.size.x, 0)],
				[box.end, box.position + Vector2(0, box.size.y)], [box.position, box.position + Vector2(0, box.size.y)]]:
			var x = Geometry2D.segment_intersects_segment(a, b, edge[0], edge[1])
			if x != null:
				hit = x
		var end: Vector2 = hit if hit != null else b
		draw_line(a, end, LAND, Continent.PASS_HALF * 2.0 * k)
		var to := str(ps.to)
		var open := RegionData.is_unlocked(to)
		var name := str(RegionData.region(to).get("name", to))
		var col := UITheme.CYAN if open else Color(UITheme.CREAM, 0.45)
		var inward: Vector2 = -ps.dir * fs * (1.6 if absf(ps.dir.y) > 0.5 else 0.0)
		_label(end + inward, ("To " + name) if open else (name + " (sealed)"), fs, col)
	var st: Dictionary = d.get("settlement", {})
	if not st.is_empty():
		draw_circle(to_map(st.center), float(st.radius) * k, Color(UITheme.CREAM, 0.18))
		_label(to_map(st.center), "Village", fs, UITheme.CREAM)
	var areas: Dictionary = d.get("areas", {})
	var portal_areas := {}
	for p: Dictionary in d.get("portals", []):
		portal_areas[p.area] = p.to
	for id: String in areas:
		var a: Dictionary = areas[id]
		var mp := to_map(a.center)
		if portal_areas.has(id):
			var t := Icons.tex("waystone", int(fs * 1.6))
			if t:
				var s := float(fs) * 1.6
				draw_texture_rect(t, Rect2(mp - Vector2(s, s) / 2.0, Vector2(s, s)), false, UITheme.CYAN)
			_label(mp + Vector2(0, fs * 1.4), "To " + str(RegionData.region(portal_areas[id]).get("name", "")), fs, UITheme.CYAN)
			continue
		if Discovery.shrines(region_id).has(id):
			_shrine(mp, id, fs)
			continue
		if fog and not Discovery.is_seen(region_id, id) and id != target_area:
			draw_arc(mp, maxf(float(a.radius) * k, 6.0), 0, TAU, 24, Color(UITheme.CREAM, 0.2), 1.0, true)
			_label(mp, "?", fs, Color(UITheme.CREAM, 0.35))
			continue
		var col := UITheme.MUSTARD if id == target_area else Color(UITheme.CREAM, 0.7)
		if id == event_area:
			col = UITheme.CYAN
			draw_arc(mp, maxf(float(a.radius) * k, 6.0) + 6.0, 0, TAU, 32, UITheme.CYAN, 2.0, true)
		draw_arc(mp, maxf(float(a.radius) * k, 6.0), 0, TAU, 32, col, 3.0 if id == target_area else 1.5, true)
		_label(mp, id.capitalize(), fs, col)
	# The player: a triangle pointing along the facing.
	var pp := to_map(player_pos)
	var f := player_facing.normalized() if player_facing.length() > 0.01 else Vector2(0, -1)
	var sz := maxf(10.0, fs * 0.7)
	var pts := PackedVector2Array([pp + f * sz, pp + f.rotated(2.5) * sz * 0.8, pp + f.rotated(-2.5) * sz * 0.8])
	draw_colored_polygon(pts, UITheme.HEALTH)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 2.0, true)
	# North marker.
	_label(Vector2(c.x, c.y - side / 2.0 + fs), "N", fs, UITheme.MUTED)


func _shrine(mp: Vector2, id: String, fs: int) -> void:
	var on := Discovery.is_attuned(region_id, id)
	if fog and not on and not Discovery.is_seen(region_id, id):
		_label(mp, "?", fs, Color(UITheme.CREAM, 0.35))
		return
	var col := UITheme.MUSTARD if on else Color(UITheme.CREAM, 0.45)
	var s := float(fs) * 1.4
	draw_rect(Rect2(mp - Vector2(s, s) * 0.18, Vector2(s, s) * 0.36), col)
	draw_arc(mp, s * 0.5, 0, TAU, 24, col, 2.0, true)
	if on:   # unattuned shrines are a dim mark only: their names crowd the map
		_label(mp + Vector2(0, fs * 1.3), id.capitalize(), fs, col)


func _label(at: Vector2, text: String, fs: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(clampf(at.x - w / 2.0, 2.0, size.x - w - 2.0), at.y + fs * 0.35)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
