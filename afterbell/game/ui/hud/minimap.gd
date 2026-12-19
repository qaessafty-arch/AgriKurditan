class_name Minimap
extends Control
## A small north-up map in the HUD corner for open regions: the coast,
## the village, discovered areas, shrines and the tracked objective (an
## arrow on the rim when it is out of range). Hidden outside regions.

const RANGE := 55.0          # metres from the centre to the rim
const SEA := Color(0.07, 0.09, 0.15, 0.78)
const LAND := Color(0.26, 0.3, 0.22, 0.9)

var region_id := ""
var player_pos := Vector2.ZERO     # world XZ
var player_facing := Vector2(0, -1)
var target_area := "":
	set(v):
		if v != target_area:
			target_area = v
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_player(pos: Vector2, facing: Vector2) -> void:
	if pos.distance_to(player_pos) > 0.25 or facing.angle_to(player_facing) > 0.05:
		player_pos = pos
		player_facing = facing
		queue_redraw()


## World XZ -> local pixels, centred on the player.
func to_map(p: Vector2) -> Vector2:
	var r := minf(size.x, size.y) * 0.5
	return size * 0.5 + (p - player_pos) / RANGE * r


func _draw() -> void:
	var d := RegionData.region(region_id)
	if d.is_empty():
		return
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	var k := r / RANGE
	draw_circle(c, r, SEA)
	# land: the island disc, clipped by hand to the rim
	var island := to_map(Vector2.ZERO)
	var ir := float(d.get("island_radius", 60.0)) * k
	_disc_clipped(island, ir, c, r, LAND)
	# the continent: the other lands where they lie, and the passes to them
	if Continent.has(region_id):
		for id: String in Continent.OFFSET:
			if id != region_id:
				var o := Continent.offset(id) - Continent.offset(region_id)
				_disc_clipped(to_map(o), float(RegionData.region(id).island_radius) * k, c, r, LAND)
		for ps: Dictionary in Continent.passes_of(region_id, float(d.get("island_radius", 60.0))):
			var far: Vector2 = ps.edge + ps.dir * (Continent.HALF - 30.0)
			_strip_clipped(to_map(ps.from), to_map(far), Continent.PASS_HALF * 2.0 * k, c, r, LAND)
	var st: Dictionary = d.get("settlement", {})
	if not st.is_empty():
		_disc_clipped(to_map(st.center), float(st.radius) * k, c, r, Color(UITheme.CREAM, 0.22))
	var areas: Dictionary = d.get("areas", {})
	for id: String in areas:
		var mp := to_map(areas[id].center)
		if mp.distance_to(c) > r - 4.0:
			continue
		if Discovery.shrines(region_id).has(id):
			if Discovery.is_seen(region_id, id) or Discovery.is_attuned(region_id, id):
				var col := UITheme.MUSTARD if Discovery.is_attuned(region_id, id) else Color(UITheme.CREAM, 0.5)
				draw_rect(Rect2(mp - Vector2(3.5, 3.5), Vector2(7, 7)), col)
			continue
		if Discovery.is_seen(region_id, id) and id != target_area:
			draw_circle(mp, 3.0, Color(UITheme.CREAM, 0.55))
	# objective: a ring in range, else an arrow on the rim
	if target_area != "" and areas.has(target_area):
		var tp := to_map(areas[target_area].center)
		var dv := tp - c
		if dv.length() <= r - 8.0:
			draw_arc(tp, 6.0, 0, TAU, 20, UITheme.MUSTARD, 2.5, true)
		else:
			var dir := dv.normalized()
			var tip := c + dir * (r - 3.0)
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.0 + dir.orthogonal() * 6.0,
				tip - dir * 10.0 - dir.orthogonal() * 6.0]), UITheme.MUSTARD)
	# the player
	var f := player_facing.normalized() if player_facing.length() > 0.01 else Vector2(0, -1)
	var pts := PackedVector2Array([c + f * 8.0, c + f.rotated(2.5) * 6.0, c + f.rotated(-2.5) * 6.0])
	draw_colored_polygon(pts, UITheme.HEALTH)
	draw_arc(c, r, 0, TAU, 48, Color(UITheme.CREAM, 0.55), 2.0, true)
	var font := get_theme_default_font()
	var fs := 13
	draw_string_outline(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.CREAM)


## A thick straight strip (a pass), intersected with the minimap's circle.
func _strip_clipped(a: Vector2, b: Vector2, w: float, c: Vector2, r: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal() * maxf(w, 3.0) * 0.5
	var strip := PackedVector2Array([a + n, b + n, b - n, a - n])
	var rim := PackedVector2Array()
	for i in 48:
		rim.append(c + Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0)) * r)
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(strip, rim):
		draw_colored_polygon(poly, col)


## A filled disc, intersected with the minimap's own circle (polygon).
func _disc_clipped(at: Vector2, rad: float, c: Vector2, r: float, col: Color) -> void:
	if rad <= 0.5 or at.distance_to(c) > rad + r:
		return
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 48:
		var t := TAU * i / 48.0
		a.append(at + Vector2(cos(t), sin(t)) * rad)
		b.append(c + Vector2(cos(t), sin(t)) * r)
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(a, b):
		draw_colored_polygon(poly, col)
