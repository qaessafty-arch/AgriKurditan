class_name RojanMinimap
extends Minimap
## The HUD's corner map on the Rojan map (docs/ROJAN.md, Stage 5b). It
## takes the story minimap's place in the HUD (same slot, same layout) and
## draws the land shaded from the terrain, the river, the roads and the
## places coloured by who holds them. Soldiers and animals are not shown.

const MAP_RANGE := 320.0     ## metres from the centre to the rim
const GRID := 192            ## pixels across the baked land picture
const SIDE_COLOURS := {
	"peshmerga": Color(0.36, 0.55, 0.32),
	"militia": Color(0.66, 0.27, 0.2),
	"contested": Color(0.78, 0.66, 0.32),
	"wild": Color(0.6, 0.6, 0.55),
}

var terrain: RojanTerrain
var land: ImageTexture
## Where the mission points, in world metres; INF for nowhere.
var marker := Vector2.INF


func setup(t: RojanTerrain) -> RojanMinimap:
	terrain = t
	land = ImageTexture.create_from_image(bake(t))
	return self


## A top-down picture of the land: grass low down, rock on the steep and
## the high, snow on the tops, shaded from the north-west.
static func bake(t: RojanTerrain) -> Image:
	var hs := PackedFloat32Array()
	hs.resize(GRID * GRID)
	var cell := RojanTerrain.SIZE / float(GRID)
	for j in GRID:
		for i in GRID:
			var x := -RojanTerrain.HALF + (i + 0.5) * cell
			var z := -RojanTerrain.HALF + (j + 0.5) * cell
			hs[j * GRID + i] = t.height(x, z)
	var img := Image.create(GRID, GRID, false, Image.FORMAT_RGB8)
	var light := Vector3(-0.6, 1.0, -0.6).normalized()
	for j in GRID:
		for i in GRID:
			var h := hs[j * GRID + i]
			var dx := hs[j * GRID + mini(i + 1, GRID - 1)] - hs[j * GRID + maxi(i - 1, 0)]
			var dz := hs[mini(j + 1, GRID - 1) * GRID + i] - hs[maxi(j - 1, 0) * GRID + i]
			var n := Vector3(-dx, 2.0 * cell, -dz).normalized()
			var col := Color(0.33, 0.42, 0.22)
			col = col.lerp(Color(0.5, 0.47, 0.4), clampf((h - 260.0) / 220.0, 0.0, 1.0))
			col = col.lerp(Color(0.52, 0.5, 0.46), clampf((1.0 - n.y) * 3.0, 0.0, 1.0))
			col = col.lerp(Color(0.9, 0.9, 0.88), clampf((h - 620.0) / 120.0, 0.0, 1.0))
			var shade := clampf(n.dot(light) * 0.9 + 0.25, 0.35, 1.15)
			img.set_pixel(i, j, Color(col.r * shade, col.g * shade, col.b * shade))
	return img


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
	# the river and the roads, in short pieces kept inside the rim
	_chain(RojanTerrain.river_line(), Color(0.22, 0.36, 0.42, 0.95), 3.0, c, r)
	for road: Array in RojanTerrain.ROADS:
		var pts2: Array = []
		for q: Variant in road:
			pts2.append(RojanTerrain.PLACES[q].at if q is String else q)
		_chain(pts2, Color(0.72, 0.62, 0.46, 0.95), 2.0, c, r)
	# the places
	var font := get_theme_default_font()
	var marks := DiscBatch.new()
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var mp := to_map(pl.at)
		var dv := mp - c
		var col: Color = SIDE_COLOURS.get(pl.side, Color.WHITE)
		if dv.length() <= r - 6.0:
			var pr := maxf(4.0, float(pl.radius) / MAP_RANGE * r)
			marks.disc(mp, pr, Color(col, 0.55)).ring(mp, pr, 1.5, col)
		else:
			# off the map: a small mark on the rim, pointing at it
			var dir := dv.normalized()
			marks.disc(c + dir * (r - 5.0), 3.0, col)
	marks.ring(c, r, 2.0, Color(UITheme.CREAM, 0.55)).flush(self)
	_draw_marker(c, r)
	# the player
	var f := player_facing.normalized() if player_facing.length() > 0.01 else Vector2(0, -1)
	draw_colored_polygon(PackedVector2Array([c + f * 8.0, c + f.rotated(2.5) * 6.0, c + f.rotated(-2.5) * 6.0]), UITheme.CREAM)
	var fs := 13
	draw_string_outline(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(c.x - 4.0, c.y - r + 15.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.CREAM)


## The mission's mark: a cream diamond at the place, or on the rim pointing
## the way there.
func _draw_marker(c: Vector2, r: float) -> void:
	if marker == Vector2.INF:
		return
	var dv := to_map(marker) - c
	var at := c + dv if dv.length() <= r - 9.0 else c + dv.normalized() * (r - 9.0)
	for d: Array in [[9.0, UITheme.SURFACE], [6.0, UITheme.MUSTARD]]:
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
