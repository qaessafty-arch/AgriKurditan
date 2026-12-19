class_name RojanTerrain
extends RefCounted
## The Rojan map: one 4096 m square of mountain country (x east, z south;
## the centre at 0,0). The shape of the land is a function, so any point
## can be asked for its height without building anything:
##
## - a Zagros-like range runs north-west to south-east across the
##   north-east half, its ridges from ridged noise;
## - rolling hills and a river valley across the south and west;
## - steep mountains close the map on every side, so its edge is a wall of
##   peaks, not a drop;
## - the places (bases, checkpoints, the village, the stronghold) sit on
##   ground levelled to their own height, and dirt roads join them.
##
## Territories: every point belongs to the side of its nearest place, and
## a strip where both sides are near is contested. The Peshmerga hold the
## south-west; the Varn Militia (fictional) the mountains to the north-east.
## Place names are plain English descriptions for now: Kurdish names wait
## for a fluent reviewer (docs/MASTER_GAME_DESIGN.md, section 4).

const SIZE := 4096.0
const HALF := SIZE * 0.5
const EDGE := 700.0          # the walling mountains rise over this band
const BASE_HEIGHT := 60.0

const SIDES := {
	"peshmerga": {"name": "Peshmerga territory", "color": Color(0.36, 0.52, 0.3)},
	"militia": {"name": "Varn Militia territory", "color": Color(0.6, 0.24, 0.2)},
	"contested": {"name": "Contested ground", "color": Color(0.72, 0.6, 0.3)},
	"wild": {"name": "Hunting grounds", "color": Color(0.45, 0.42, 0.3)},
}

## id -> centre (x, z), flat radius, side, name. A place's ground is
## levelled to the land's height at its centre.
const PLACES := {
	"peshmerga_base": {"at": Vector2(-1300, 900), "radius": 75.0, "side": "peshmerga", "name": "Peshmerga Forward Base"},
	"valley_checkpoint": {"at": Vector2(-520, 320), "radius": 28.0, "side": "peshmerga", "name": "Valley Checkpoint"},
	"old_village": {"at": Vector2(-1120, -560), "radius": 95.0, "side": "peshmerga", "name": "The Old Village"},
	"river_crossing": {"at": Vector2(120, 260), "radius": 30.0, "side": "contested", "name": "River Crossing"},
	"militia_outpost": {"at": Vector2(720, -280), "radius": 32.0, "side": "militia", "name": "Militia Outpost"},
	"sniper_ridge": {"at": Vector2(320, -760), "radius": 18.0, "side": "militia", "name": "Sniper Ridge"},
	"militia_stronghold": {"at": Vector2(1260, -1060), "radius": 85.0, "side": "militia", "name": "Varn Stronghold"},
	"high_pass": {"at": Vector2(-60, -1480), "radius": 30.0, "side": "militia", "name": "The High Pass"},
	"hunting_lodge": {"at": Vector2(980, 1040), "radius": 26.0, "side": "wild", "name": "Hunting Lodge"},
}

## Roads as chains of place ids (and bends), each 7 m wide.
const ROADS := [
	["peshmerga_base", Vector2(-900, 640), "valley_checkpoint", Vector2(-180, 300), "river_crossing",
		Vector2(420, -60), "militia_outpost", Vector2(1000, -640), "militia_stronghold"],
	["old_village", Vector2(-860, -160), "valley_checkpoint"],
	["river_crossing", Vector2(480, 640), "hunting_lodge"],
	["militia_outpost", Vector2(420, -520), "sniper_ridge", Vector2(160, -1120), "high_pass"],
]
const ROAD_HALF := 3.5

## The river runs from the north-west hills to the south-east, through
## the crossing.
const RIVER := [Vector2(-1800, -1300), Vector2(-1250, -900), Vector2(-700, -250), Vector2(-260, 120),
	Vector2(120, 260), Vector2(600, 620), Vector2(1200, 1180), Vector2(1800, 1700)]

var seed := 4096
var _ridges := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _road_segments: Array = []   # [a: Vector2, b: Vector2]
var _flat_height := {}           # place id -> levelled height


func _init(p_seed := 4096) -> void:
	seed = p_seed
	_ridges.seed = seed
	_ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	# few octaves and a low gain: long limestone ridges, not needles
	_ridges.fractal_octaves = 4
	_ridges.fractal_gain = 0.38
	_ridges.frequency = 1.0 / 1000.0
	_hills.seed = seed + 1
	_hills.fractal_octaves = 4
	_hills.frequency = 1.0 / 520.0
	_detail.seed = seed + 2
	_detail.fractal_octaves = 3
	_detail.frequency = 1.0 / 70.0
	for id: String in PLACES:
		var c: Vector2 = PLACES[id].at
		_flat_height[id] = _natural(c.x, c.y)
	for chain: Array in ROADS:
		var pts: Array[Vector2] = []
		for p: Variant in chain:
			pts.append(PLACES[p].at if p is String else p)
		for i in pts.size() - 1:
			_road_segments.append([pts[i], pts[i + 1]])


## The land before the places and roads are cut into it.
func _natural(x: float, z: float) -> float:
	var p := Vector2(x, z)
	# the range: rises towards the north-east, across a NW-SE line
	var across := (x - z) * 0.70710678 - 250.0
	var range_w := smoothstep(-700.0, 900.0, across)
	var ridge := _ridges.get_noise_2d(x, z) * 0.5 + 0.5
	# soften the ridged crests with the rounder hills noise: worn limestone
	ridge = lerpf(ridge, _hills.get_noise_2d(x * 0.7, z * 0.7) * 0.5 + 0.5, 0.3)
	var h := BASE_HEIGHT + range_w * (180.0 + 520.0 * ridge * ridge)
	h += _hills.get_noise_2d(x, z) * 55.0 * (1.0 - range_w * 0.5)
	h += _detail.get_noise_2d(x, z) * 6.0
	# the river valley
	var rd := _dist_to_chain(p, RIVER)
	h -= (1.0 - smoothstep(0.0, 260.0, rd)) * 45.0 * (1.0 - range_w)
	h = maxf(h, 4.0)
	# the walling mountains at the edge of the map
	var edge := minf(HALF - absf(x), HALF - absf(z))
	if edge < EDGE:
		# a range of peaks, not a wall: the ridges decide how high each
		# stretch of the border climbs
		var t := 1.0 - edge / EDGE
		t = t * t * (3.0 - 2.0 * t)
		var shape := ridge * 0.55 + (_hills.get_noise_2d(z, x) * 0.5 + 0.5) * 0.45
		h += t * (220.0 + 420.0 * shape)
	return h


## Height of the ground at (x, z), in metres.
func height(x: float, z: float) -> float:
	var h := _natural(x, z)
	var p := Vector2(x, z)
	# roads: the cross-section is levelled to the road's centre line
	var best := INF
	var on_road := Vector2.ZERO
	for s: Array in _road_segments:
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		var d := p.distance_to(q)
		if d < best:
			best = d
			on_road = q
	if best < ROAD_HALF + 10.0:
		h = lerpf(_natural(on_road.x, on_road.y), h, smoothstep(ROAD_HALF, ROAD_HALF + 10.0, best))
	# places: level ground, eased into the land around it
	for id: String in PLACES:
		var pl: Dictionary = PLACES[id]
		var d := p.distance_to(pl.at)
		var r: float = pl.radius
		if d < r * 1.8:
			h = lerpf(_flat_height[id], h, smoothstep(r, r * 1.8, d))
	return h


func normal(x: float, z: float, step := 2.0) -> Vector3:
	var dx := height(x + step, z) - height(x - step, z)
	var dz := height(x, z + step) - height(x, z - step)
	return Vector3(-dx, 2.0 * step, -dz).normalized()


func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, height(p.x, p.y), p.y)


func place_point(id: String) -> Vector3:
	var c: Vector2 = PLACES[id].at
	return Vector3(c.x, _flat_height[id], c.y)


func inside(p: Vector2, margin := 0.0) -> bool:
	return absf(p.x) <= HALF - margin and absf(p.y) <= HALF - margin


## Distance to the nearest road's centre line.
func road_distance(p: Vector2) -> float:
	var best := INF
	for s: Array in _road_segments:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return best


func river_distance(p: Vector2) -> float:
	return _dist_to_chain(p, RIVER)


## The place whose levelled ground holds p, or "".
func place_at(p: Vector2) -> String:
	for id: String in PLACES:
		if p.distance_to(PLACES[id].at) <= float(PLACES[id].radius):
			return id
	return ""


## Who holds the ground at p: peshmerga, militia, contested or wild.
func side_at(p: Vector2) -> String:
	var near := {}
	for id: String in PLACES:
		var side: String = PLACES[id].side
		var d := p.distance_to(PLACES[id].at)
		if not near.has(side) or d < near[side]:
			near[side] = d
	var best := ""
	var best_d := INF
	for side: String in near:
		if near[side] < best_d:
			best_d = near[side]
			best = side
	if best in ["peshmerga", "militia"]:
		var other := "militia" if best == "peshmerga" else "peshmerga"
		if near.has(other) and near[other] - best_d < 160.0:
			return "contested"
	return best


## A mask of the roads over the whole map, one texel per `metres`, for
## the terrain shader (red: road, eased at the verges).
func road_mask(metres := 4.0) -> ImageTexture:
	var n := int(SIZE / metres)
	var img := Image.create(n, n, false, Image.FORMAT_R8)
	for s: Array in _road_segments:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var lo := (a.min(b) - Vector2.ONE * (ROAD_HALF + 3.0) + Vector2.ONE * HALF) / metres
		var hi := (a.max(b) + Vector2.ONE * (ROAD_HALF + 3.0) + Vector2.ONE * HALF) / metres
		for py in range(maxi(0, int(lo.y)), mini(n, int(hi.y) + 1)):
			for px in range(maxi(0, int(lo.x)), mini(n, int(hi.x) + 1)):
				var w := Vector2(px + 0.5, py + 0.5) * metres - Vector2.ONE * HALF
				var d := w.distance_to(Geometry2D.get_closest_point_to_segment(w, a, b))
				var v := 1.0 - smoothstep(ROAD_HALF - 1.0, ROAD_HALF + 2.5, d)
				if v > img.get_pixel(px, py).r:
					img.set_pixel(px, py, Color(v, 0, 0))
	# the levelled places are bare, trodden ground too
	for id: String in PLACES:
		var pl: Dictionary = PLACES[id]
		var c: Vector2 = (pl.at + Vector2.ONE * HALF) / metres
		var r: float = float(pl.radius) / metres
		for py in range(maxi(0, int(c.y - r)), mini(n, int(c.y + r) + 1)):
			for px in range(maxi(0, int(c.x - r)), mini(n, int(c.x + r) + 1)):
				var d := Vector2(px + 0.5, py + 0.5).distance_to(c) / r
				var v := (1.0 - smoothstep(0.6, 1.0, d)) * 0.85
				if v > img.get_pixel(px, py).r:
					img.set_pixel(px, py, Color(v, 0, 0))
	return ImageTexture.create_from_image(img)


static func _dist_to_chain(p: Vector2, chain: Array) -> float:
	var best := INF
	for i in chain.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, chain[i], chain[i + 1])))
	return best
