class_name ContinentMap
extends Control
## The whole continent (Continent) from above: every land where it lies,
## the passes between them, which lands are still sealed, the waystone
## links, and where you are. Pure drawing; no state of its own.

var region_id := ""
var player_pos := Vector2.ZERO      # XZ in the current land's coordinates

const SEA := Color(0.09, 0.12, 0.2, 1.0)
const LAND := Color(0.28, 0.33, 0.24, 1.0)
const SEALED := Color(0.2, 0.21, 0.22, 1.0)

var _font: Font


func _ready() -> void:
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(280, 280)
	resized.connect(queue_redraw)


## The continent's extent, in continent metres, with a margin of sea.
func _bounds() -> Rect2:
	var r := Rect2(Continent.offset("ash"), Vector2.ZERO)
	for id: String in Continent.OFFSET:
		r = r.expand(Continent.offset(id) - Vector2.ONE * Continent.HALF)
		r = r.expand(Continent.offset(id) + Vector2.ONE * Continent.HALF)
	return r.grow(30.0)   # room for the names at the edge


## Continent XZ -> local pixels. North (-Z) is up.
func to_map(p: Vector2) -> Vector2:
	var b := _bounds()
	var k := minf(size.x / b.size.x, size.y / b.size.y)
	return size / 2.0 + (p - b.get_center()) * k


func _scale() -> float:
	var b := _bounds()
	return minf(size.x / b.size.x, size.y / b.size.y)


func _draw() -> void:
	var k := _scale()
	var fs := int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale")))
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	# passes first, under the lands
	for p: Dictionary in Continent.PASSES:
		var ir_a := float(RegionData.region(p.a).island_radius)
		var pa: Dictionary = Continent.passes_of(p.a, ir_a).filter(func(x: Dictionary) -> bool: return x.to == p.b)[0]
		var ir_b := float(RegionData.region(p.b).island_radius)
		var pb: Dictionary = Continent.passes_of(p.b, ir_b).filter(func(x: Dictionary) -> bool: return x.to == p.a)[0]
		var a := to_map(pa.from + Continent.offset(p.a))
		var b := to_map(pb.from + Continent.offset(p.b))
		var open := RegionData.is_unlocked(p.a) and RegionData.is_unlocked(p.b)
		draw_line(a, b, LAND if open else SEALED, maxf(Continent.PASS_HALF * 2.0 * k, 3.0))
		draw_dashed_line(a, b, Color(UITheme.CREAM, 0.5 if open else 0.2), 1.5, 4.0)
	# waystone links: thin cyan arcs between the rings
	var drawn := {}
	for id: String in Continent.OFFSET:
		for pd: Dictionary in RegionData.region(id).get("portals", []):
			var to := str(pd.to)
			var key := [id, to] if id < to else [to, id]
			if drawn.has(str(key)) or not Continent.has(to):
				continue
			drawn[str(key)] = true
			var a := to_map(Continent.offset(id) + RegionData.region(id).areas[pd.area].center)
			var b := to_map(Continent.offset(to))
			for back: Dictionary in RegionData.region(to).get("portals", []):
				if str(back.to) == id:
					b = to_map(Continent.offset(to) + RegionData.region(to).areas[back.area].center)
			draw_dashed_line(a, b, Color(UITheme.CYAN, 0.55), 1.5, 6.0)
	for id: String in Continent.OFFSET:
		var d := RegionData.region(id)
		var c := to_map(Continent.offset(id))
		var open := RegionData.is_unlocked(id)
		var accent := DimensionStyles.accent(StringName(d.dim))
		draw_circle(c, float(d.island_radius) * k, LAND.lerp(accent, 0.18) if open else SEALED)
		var rim := Color(UITheme.MUSTARD, 0.9) if id == region_id else Color(UITheme.CREAM, 0.35 if open else 0.15)
		draw_arc(c, float(d.island_radius) * k, 0, TAU, 64, rim, 3.0 if id == region_id else 1.5, true)
		# names sit on each land's far side from the middle, clear of the others
		var out := Continent.offset(id).normalized()
		var at := c if out == Vector2.ZERO else c + out * (float(d.island_radius) * k + fs * 1.2)
		if absf(out.x) > 0.5:
			at.y -= fs * 0.5
		_label(at, str(d.get("name", id)).trim_prefix("The "), fs, UITheme.CREAM if open else Color(UITheme.CREAM, 0.45))
		if not open:
			_label(c, "Sealed", fs, UITheme.MUTED)
			_label(c + Vector2(0, fs * 1.3), "chapter %d" % int(d.chapter), fs, UITheme.MUTED)
	# you
	if Continent.has(region_id):
		var pp := to_map(player_pos + Continent.offset(region_id))
		draw_circle(pp, maxf(6.0, fs * 0.45), UITheme.HEALTH)
		draw_arc(pp, maxf(6.0, fs * 0.45), 0, TAU, 20, Color.WHITE, 2.0, true)
	_label(Vector2(fs, fs * 1.2), "N", fs, UITheme.MUTED)


func _label(at: Vector2, text: String, fs: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(clampf(at.x - w / 2.0, 2.0, size.x - w - 2.0), clampf(at.y + fs * 0.35, fs + 2.0, size.y - 4.0))
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
