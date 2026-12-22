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
	# the levelled top of the hill above the Old Village (S4): a site found
	# by a probe for a crown of ground 30-40 m above the village
	"hill_citadel": {"at": Vector2(-1290, -300), "radius": 36.0, "side": "peshmerga", "name": "The Hill Citadel"},
	# hamlets: civilian villages, no soldiers. Sites found by a probe for
	# flat dry ground off the roads and the river (see TEST_REPORT).
	"west_terrace": {"at": Vector2(-1350, 350), "radius": 48.0, "side": "peshmerga", "name": "West Terrace Hamlet"},
	"spring_hamlet": {"at": Vector2(-1100, 0), "radius": 48.0, "side": "peshmerga", "name": "Spring Hamlet"},
	"mill_hamlet": {"at": Vector2(-800, 100), "radius": 46.0, "side": "contested", "name": "Mill Hamlet"},
	"pasture_hamlet": {"at": Vector2(-850, 850), "radius": 46.0, "side": "wild", "name": "Pasture Hamlet"},
	"riverside_hamlet": {"at": Vector2(-400, 500), "radius": 46.0, "side": "contested", "name": "Riverside Hamlet"},
	"south_hamlet": {"at": Vector2(450, 1000), "radius": 46.0, "side": "wild", "name": "South Hamlet"},
	"lodge_hamlet": {"at": Vector2(1000, 700), "radius": 44.0, "side": "wild", "name": "Lodge Hamlet"},
	"north_hamlet": {"at": Vector2(-650, -1100), "radius": 46.0, "side": "contested", "name": "North Hamlet"},
}

## Roads as chains of place ids (and bends), each 7 m wide.
const ROADS := [
	["peshmerga_base", Vector2(-900, 640), "valley_checkpoint", Vector2(-180, 300), "river_crossing",
		Vector2(420, -60), "militia_outpost", Vector2(1000, -640), "militia_stronghold"],
	["old_village", Vector2(-860, -160), "valley_checkpoint"],
	["river_crossing", Vector2(480, 640), "hunting_lodge"],
	["militia_outpost", Vector2(420, -520), "sniper_ridge", Vector2(160, -1120), "high_pass"],
	# these end just outside the existing place's buildings, not on its centre
	["west_terrace", Vector2(-554, 321)],
	["mill_hamlet", Vector2(-547, 299)],
	["lodge_hamlet", Vector2(982, 1006)],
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
## The river's bed, sampled every BED_STEP metres along RIVER: [metres
## along, bed height]. It only falls from each end towards the valley's low
## basin, where the two streams meet in a lake.
var _bed: PackedFloat32Array = PackedFloat32Array()
var lake_at := Vector2.ZERO
var lake_level := 0.0
const BED_STEP := 8.0
const BED_HALF := 7.0            ## half the channel's flat floor
const BED_DEPTH := 1.2           ## the floor under the water's surface
const WATER_OVER_BED := 0.9      ## the water's surface above the floor
const LAKE_RADIUS := 55.0
const MEANDER := 26.0            ## metres the river swings off its straight line
static var _line: Array = []
## river_line's segments by 64 m cell: each lists the segments within
## SEG_REACH of the cell, so a lookup walks a handful, not all of them
static var _seg_grid: Dictionary = {}
static var _seg_along: PackedFloat32Array = PackedFloat32Array()
const SEG_CELL := 64.0
const SEG_REACH := 250.0


## The river's course: RIVER, swinging in slow bends between its points
## (it passes each point of RIVER exactly, so the crossing stays put).
static func river_line() -> Array:
	if not _line.is_empty():
		return _line
	var out: Array = [RIVER[0]]
	var along := 0.0
	for i in RIVER.size() - 1:
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i + 1]
		var l := a.distance_to(b)
		var side := Vector2(-(b - a).normalized().y, (b - a).normalized().x)
		var n := maxi(2, int(l / 16.0))
		for k in range(1, n + 1):
			var t := float(k) / n
			var s := along + t * l
			# two waves, faded to nothing at each of RIVER's points
			var swing := sin(s / 190.0) * 0.7 + sin(s / 71.0 + 1.3) * 0.3
			out.append(a.lerp(b, t) + side * swing * MEANDER * sin(t * PI))
		along += l
	_line = out
	_index_segments()
	return _line


static func _index_segments() -> void:
	_seg_grid.clear()
	_seg_along.resize(_line.size())
	var along := 0.0
	for i in _line.size() - 1:
		var a: Vector2 = _line[i]
		var b: Vector2 = _line[i + 1]
		_seg_along[i] = along
		along += a.distance_to(b)
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * SEG_REACH
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * SEG_REACH
		for cx in range(floori(lo.x / SEG_CELL), floori(hi.x / SEG_CELL) + 1):
			for cz in range(floori(lo.y / SEG_CELL), floori(hi.y / SEG_CELL) + 1):
				var c := Vector2i(cx, cz)
				if not _seg_grid.has(c):
					_seg_grid[c] = PackedInt32Array()
				var list: PackedInt32Array = _seg_grid[c]
				list.append(i)
				_seg_grid[c] = list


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
	_carve_bed()
	for chain: Array in ROADS:
		var pts: Array[Vector2] = []
		for p: Variant in chain:
			pts.append(PLACES[p].at if p is String else p)
		for i in pts.size() - 1:
			_road_segments.append([pts[i], pts[i + 1]])


## The river's bed: the natural ground along the river, made to fall only
## downhill from each end to the lowest point, where the lake lies.
func _carve_bed() -> void:
	var hs := PackedFloat32Array()
	var total := _chain_length(river_line())
	var s := 0.0
	while s <= total:
		var c := _chain_point(river_line(), s)
		hs.append(_natural(c.x, c.y))
		s += BED_STEP
	# the low point, judged on the profile smoothed over 80 m
	var low := 0
	var best := INF
	for i in hs.size():
		var m := 0.0
		var n := 0
		for k in range(maxi(0, i - 5), mini(hs.size(), i + 6)):
			m += hs[k]
			n += 1
		if m / n < best:
			best = m / n
			low = i
	_bed = hs.duplicate()
	for i in range(1, low + 1):
		_bed[i] = minf(_bed[i], _bed[i - 1])
	for i in range(hs.size() - 2, low - 1, -1):
		_bed[i] = minf(_bed[i], _bed[i + 1])
	var floor_h := minf(_bed[low], hs[low]) - BED_DEPTH
	for i in _bed.size():
		_bed[i] = maxf(_bed[i] - BED_DEPTH, floor_h)
	lake_at = _chain_point(river_line(), low * BED_STEP)
	lake_level = floor_h + WATER_OVER_BED
	# a place on the river is a ford: levelled at the water's edge
	for id: String in PLACES:
		var c: Vector2 = PLACES[id].at
		var hit := _river_hit(c)
		if hit.x < float(PLACES[id].radius):
			_flat_height[id] = hit.y + WATER_OVER_BED - 0.15


static func _chain_length(chain: Array) -> float:
	var t := 0.0
	for i in chain.size() - 1:
		t += (chain[i] as Vector2).distance_to(chain[i + 1])
	return t


static func _chain_point(chain: Array, s: float) -> Vector2:
	for i in chain.size() - 1:
		var a: Vector2 = chain[i]
		var b: Vector2 = chain[i + 1]
		var l := a.distance_to(b)
		if s <= l or i == chain.size() - 2:
			return a.lerp(b, clampf(s / l, 0.0, 1.0))
		s -= l
	return chain[-1]


## Distance from p to the river's line, and the bed's height there.
func _river_hit(p: Vector2) -> Vector2:
	# far from the straight line, the bends cannot reach: skip the fine walk
	var coarse := _dist_to_chain(p, RIVER)
	if coarse > 220.0:
		return Vector2(coarse - MEANDER, 0.0) if _bed.is_empty() else Vector2(coarse - MEANDER, _bed[0])
	var line := river_line()
	var best := INF
	var at := 0.0
	# within 220 m of the chain the bends are within SEG_REACH, so the
	# nearest segment is always listed in p's cell: the answer is exact
	var cell := Vector2i(floori(p.x / SEG_CELL), floori(p.y / SEG_CELL))
	var segs: PackedInt32Array = _seg_grid.get(cell, PackedInt32Array())
	if segs.is_empty():
		segs = PackedInt32Array(range(line.size() - 1))
	for i in segs:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(q)
		if d < best:
			best = d
			at = _seg_along[i] + a.distance_to(q)
	if _bed.is_empty():
		return Vector2(best, 0.0)
	var f := at / BED_STEP
	var i0 := clampi(int(f), 0, _bed.size() - 1)
	var i1 := mini(i0 + 1, _bed.size() - 1)
	return Vector2(best, lerpf(_bed[i0], _bed[i1], f - float(i0)))


## The water's surface over the river at p (NAN off the river), and over
## the lake.
func water_level(p: Vector2, half_width: float) -> float:
	if p.distance_to(lake_at) < LAKE_RADIUS:
		return lake_level
	var hit := _river_hit(p)
	if hit.x > half_width:
		return NAN
	return hit.y + WATER_OVER_BED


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
	# the river's channel: a flat floor, banks that widen with the cut's
	# depth (a gully in the meadows, a gorge through a ridge), and the lake
	if not _bed.is_empty():
		var hit := _river_hit(p)
		var depth := h - hit.y
		var bank := BED_HALF + 6.0 + maxf(depth, 0.0) * 1.6
		if hit.x < bank and depth > 0.0:
			h = minf(h, lerpf(hit.y, h, smoothstep(BED_HALF, bank, hit.x)))
		var dl := p.distance_to(lake_at)
		var lake_floor := lake_level - 2.5
		if dl < LAKE_RADIUS + 40.0 and h > lake_floor:
			h = minf(h, lerpf(lake_floor, h, smoothstep(LAKE_RADIUS * 0.7, LAKE_RADIUS + 40.0, dl)))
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
	var coarse := _dist_to_chain(p, RIVER)
	if coarse > 220.0:
		return coarse - MEANDER
	return _river_hit(p).x


## The place whose levelled ground holds p, or "".
func place_at(p: Vector2) -> String:
	for id: String in PLACES:
		if p.distance_to(PLACES[id].at) <= float(PLACES[id].radius):
			return id
	return ""


## How far a place's bare, trodden ground reaches. A camp's or a fort's is
## the whole place; a village's is its houses, with grass and gardens round.
static func trodden(id: String) -> float:
	var r: float = PLACES[id].radius
	if id == "old_village":
		return 52.0
	return r * 0.72 if id.ends_with("_hamlet") or id == "west_terrace" else r


## Whether p is on a place's trodden ground, where nothing grows.
func is_trodden(p: Vector2) -> bool:
	var id := place_at(p)
	return id != "" and p.distance_to(PLACES[id].at) < trodden(id)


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
	# R: roads; G: the places' trodden ground; B: the river's bed
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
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
				var was := img.get_pixel(px, py)
				if v > was.r:
					img.set_pixel(px, py, Color(v, was.g, was.b))
	# the levelled places are bare, trodden ground too
	for id: String in PLACES:
		var pl: Dictionary = PLACES[id]
		var c: Vector2 = (pl.at + Vector2.ONE * HALF) / metres
		var r: float = trodden(id) / metres
		for py in range(maxi(0, int(c.y - r)), mini(n, int(c.y + r) + 1)):
			for px in range(maxi(0, int(c.x - r)), mini(n, int(c.x + r) + 1)):
				var d := Vector2(px + 0.5, py + 0.5).distance_to(c) / r
				# trodden most at the middle, thinning out to grass at the
				# edge (the shader breaks it into patches)
				var v := 1.0 - smoothstep(0.15, 1.0, d)
				var was := img.get_pixel(px, py)
				if v > was.g:
					img.set_pixel(px, py, Color(was.r, v, was.b))
	# the river's bed: gravel under the water and along its edge
	var line := river_line()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var lo := (a.min(b) - Vector2.ONE * (BED_HALF + 6.0) + Vector2.ONE * HALF) / metres
		var hi := (a.max(b) + Vector2.ONE * (BED_HALF + 6.0) + Vector2.ONE * HALF) / metres
		for py in range(maxi(0, int(lo.y)), mini(n, int(hi.y) + 1)):
			for px in range(maxi(0, int(lo.x)), mini(n, int(hi.x) + 1)):
				var w := Vector2(px + 0.5, py + 0.5) * metres - Vector2.ONE * HALF
				var d := w.distance_to(Geometry2D.get_closest_point_to_segment(w, a, b))
				var v := 1.0 - smoothstep(BED_HALF + 1.0, BED_HALF + 5.0, d)
				var was := img.get_pixel(px, py)
				if v > was.b:
					img.set_pixel(px, py, Color(was.r, was.g, v))
	var c := (lake_at + Vector2.ONE * HALF) / metres
	var lr := (LAKE_RADIUS + 10.0) / metres
	for py in range(maxi(0, int(c.y - lr)), mini(n, int(c.y + lr) + 1)):
		for px in range(maxi(0, int(c.x - lr)), mini(n, int(c.x + lr) + 1)):
			var v := 1.0 - smoothstep(0.75, 1.0, Vector2(px + 0.5, py + 0.5).distance_to(c) / lr)
			var was := img.get_pixel(px, py)
			if v > was.b:
				img.set_pixel(px, py, Color(was.r, was.g, v))
	return ImageTexture.create_from_image(img)


static func _dist_to_chain(p: Vector2, chain: Array) -> float:
	var best := INF
	for i in chain.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, chain[i], chain[i + 1])))
	return best
