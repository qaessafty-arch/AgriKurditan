class_name RojanMinimap
extends Control
## The HUD's corner map (docs/ROJAN.md, Stage 5b), north up. It shows the
## whole map's own picture of the land (MapSpace.PICTURE), the
## places coloured by who holds them, the way to the goal, and under it
## where one is. Soldiers and animals are not shown.

## Touched: show the whole map.
signal asked

const REACHED := 12.0       ## metres from the own mark: you are there
const MAP_RANGE := 320.0     ## metres from the centre to the rim
const SIDE_COLOURS := {
	"peshmerga": Color(0.36, 0.55, 0.32),
	"militia": Color(0.66, 0.27, 0.2),
	"contested": Color(0.78, 0.66, 0.32),
	"wild": Color(0.6, 0.6, 0.55),
}

## Places that are the player's own now, and what they are called (RojanBase).
## The race's next gate (RaceCard); INF for none. It goes before the mission's mark.
var race := Vector2.INF
static var ours := {}
## The player's own ground, or what could be (Homestead); INF for none.
static var land_at := Vector2.INF

var player_pos := Vector2.ZERO     ## world XZ
var player_facing := Vector2(0, -1)
var terrain: RojanTerrain
var land: Texture2D
## The way to the goal along the roads, set by RojanAtlas.
var way := PackedVector2Array()
## Where the mission points, in world metres; INF for nowhere.
var marker := Vector2.INF
## The player's own mark, set on the full map (RojanMap); gone once reached.
var own := Vector2.INF:
	set(v):
		own = v
		queue_redraw()
## Friends' marks, [[name, where]] (RojanMarks).
var theirs: Array = []
## Posts someone told the player of (RojanMission.told_posts), in world metres.
var told: Array[Vector2] = []
var _tap := -1
var _tap_at := Vector2.ZERO
var _tap_ms := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(t: RojanTerrain) -> RojanMinimap:
	terrain = t
	land = load(MapSpace.PICTURE)
	return self


func update_player(pos: Vector2, facing: Vector2) -> void:
	if pos.distance_to(player_pos) > 0.25 or facing.angle_to(player_facing) > 0.05:
		player_pos = pos
		player_facing = facing
		queue_redraw()
	if own != Vector2.INF and own.distance_to(pos) < REACHED:
		own = Vector2.INF


## A short tap on the corner map asks for the whole one. The press is left to
## the look area underneath, so a thumb that turns the view still may.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or not is_visible_in_tree():
		return
	var at := (get_canvas_transform().affine_inverse() * (event as InputEventScreenTouch).position)
	if event.pressed:
		if get_global_rect().has_point(at):
			_tap = event.index
			_tap_at = at
			_tap_ms = Time.get_ticks_msec()
	elif event.index == _tap:
		_tap = -1
		if at.distance_to(_tap_at) < 14.0 and Time.get_ticks_msec() - _tap_ms < 350:
			asked.emit()


## World XZ -> local pixels, centred on the player.
func to_map(p: Vector2) -> Vector2:
	var r := minf(size.x, size.y) * 0.5
	return size * 0.5 + (p - player_pos) / MAP_RANGE * r


func _draw() -> void:
	if terrain == null or land == null:
		return
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	# the land: a disc whose texture coordinates are the world under it
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var d := Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0))
		pts.append(c + d * r)
		var w := player_pos + d * MAP_RANGE
		uvs.append((w + Vector2.ONE * RojanTerrain.HALF) / RojanTerrain.SIZE)
	draw_colored_polygon(pts, Color(1, 1, 1, 0.92), uvs, land)
	# the roads, in short pieces kept inside the rim
	for road: Array in RojanTerrain.ROADS:
		var pts2: Array = []
		for q: Variant in road:
			pts2.append(RojanTerrain.PLACES[q].at if q is String else q)
		_chain(pts2, Color(0.80, 0.72, 0.56, 0.7), 1.5, c, r)
	if way.size() > 1:
		_chain(Array(way), Color(HudStyle.CHARCOAL, 0.8), 5.0, c, r)
		_chain(Array(way), HudStyle.GOLD, 2.5, c, r)
	# the places
	var font := get_theme_default_font()
	var marks := DiscBatch.new()
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var mp := to_map(pl.at)
		var dv := mp - c
		var col: Color = SIDE_COLOURS.get("peshmerga" if ours.has(id) else pl.side, Color.WHITE)
		if dv.length() <= r - 6.0:
			var pr := maxf(4.0, float(pl.radius) / MAP_RANGE * r)
			marks.disc(mp, pr, Color(col, 0.55)).ring(mp, pr, 1.5, col)
		else:
			# off the map: a small mark on the rim, pointing at it
			var dir := dv.normalized()
			marks.disc(c + dir * (r - 5.0), 3.0, col)
	if land_at != Vector2.INF:
		var to_land := to_map(land_at) - c
		marks.ring(c + to_land.limit_length(r - 5.0), 8.0 if to_land.length() < r - 9.0 else 3.0, 2.0, SIDE_COLOURS.peshmerga.lightened(0.2))
	for p in told:
		if to_map(p).distance_to(c) < r - 8.0:
			marks.disc(to_map(p), 5.0, HudStyle.CHARCOAL).disc(to_map(p), 3.5, HudStyle.RED)
	marks.ring(c, r, 5.0, Color(HudStyle.CHARCOAL, 0.85)).ring(c, r + 1.0, 1.5, Color(HudStyle.SOFT, 0.6)).flush(self)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		draw_line(c + d * (r - (5.0 if i % 3 == 0 else 2.5)), c + d * r, Color(HudStyle.SOFT, 0.75), 1.5, true)
	_draw_marker(c, r)
	for m: Array in theirs:
		RojanMap.flag(self, c + (to_map(m[1]) - c).limit_length(r - 9.0), 6.0, HudStyle.FRIEND)
	if own != Vector2.INF:
		var to_own := to_map(own) - c
		RojanMap.flag(self, c + to_own.limit_length(r - 9.0), 6.0)
	# the player
	var f := player_facing.normalized() if player_facing.length() > 0.01 else Vector2(0, -1)
	draw_colored_polygon(PackedVector2Array([c + f * 8.0, c + f.rotated(2.5) * 6.0, c + f.rotated(-2.5) * 6.0]), HudStyle.SOFT)
	var fs := 13
	draw_string_outline(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HudStyle.SOFT)
	# where that is: the part of the land and its square on the whole map
	var here := "%s  %s" % [Lang.words(MapSpace.part_of(player_pos)), Lang.figures(RojanMap.square_of(player_pos))]
	var w := font.get_string_size(here, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var left := name_left(c.x, w, global_position.x, get_viewport_rect().size.x)
	draw_string_outline(font, Vector2(left, c.y + r + 17.0), here, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(HudStyle.CHARCOAL, 0.8))
	draw_string(font, Vector2(left, c.y + r + 17.0), here, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(HudStyle.SOFT, 0.9))


## Where the name `w` wide begins: under the map's middle, but never past the
## edge of a screen `wide` wide when the map stands `at` its side.
static func name_left(mid: float, w: float, at: float, wide: float) -> float:
	return maxf(minf(mid - w * 0.5, wide - at - w - 6.0), 6.0 - at)


## The mission's mark: a cream diamond at the place, or on the rim pointing
## the way there.
func _draw_marker(c: Vector2, r: float) -> void:
	var goal := race if race != Vector2.INF else marker
	if goal == Vector2.INF:
		return
	var dv := to_map(goal) - c
	var at := c + dv if dv.length() <= r - 9.0 else c + dv.normalized() * (r - 9.0)
	for d: Array in [[9.0, HudStyle.CHARCOAL], [6.0, HudStyle.GOLD]]:
		var k: float = d[0]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k, 0), at + Vector2(0, k), at + Vector2(-k, 0)]), d[1])


## A polyline in world metres, cut into 20 m pieces; the pieces with both
## ends inside the rim are drawn, one line for each unbroken run of them.
func _chain(chain: Array, col: Color, width: float, c: Vector2, r: float) -> void:
	var run := PackedVector2Array()
	for i in chain.size() - 1:
		var a: Vector2 = chain[i]
		var b: Vector2 = chain[i + 1]
		# skip a stretch that cannot touch the disc
		var near := Geometry2D.get_closest_point_to_segment(player_pos, a, b)
		if near.distance_to(player_pos) > MAP_RANGE:
			run = _line(run, col, width)
			continue
		var n := maxi(1, int(a.distance_to(b) / 20.0))
		for k in n:
			var p0 := to_map(a.lerp(b, float(k) / n))
			var p1 := to_map(a.lerp(b, float(k + 1) / n))
			if p0.distance_to(c) < r - 1.5 and p1.distance_to(c) < r - 1.5:
				if run.is_empty():
					run.append(p0)
				run.append(p1)
			else:
				run = _line(run, col, width)
	_line(run, col, width)


## Draws a run and hands back an empty one.
func _line(run: PackedVector2Array, col: Color, width: float) -> PackedVector2Array:
	if run.size() > 1:
		draw_polyline(run, col, width, true)
	return PackedVector2Array()
