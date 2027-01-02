class_name RojanTerrain
extends RefCounted
## The Rojan map: one 6144 m square of mountain country (x east, z south;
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

const SIZE := 6144.0
const HALF := SIZE * 0.5
const EDGE := 520.0          # the walling mountains rise over this band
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
	# the plain in the south-east (F77): a town at a crossing of ways
	"market_town": {"at": Vector2(385, 762), "radius": 92.0, "side": "wild", "name": "Market Town"},
	"lake_landing": {"at": Vector2(66, 868), "radius": 17.0, "side": "wild", "name": "Lake Landing"},
	# the land beyond the old mountains (F113)
	"long_valley_hamlet": {"at": Vector2(-2412, 756), "radius": 46.0, "side": "wild", "name": "Long Valley Hamlet"},
	"far_hills_hamlet": {"at": Vector2(-1470, 2235), "radius": 46.0, "side": "wild", "name": "Far Hills Hamlet"},
	"herders_rest": {"at": Vector2(-2276, -908), "radius": 28.0, "side": "wild", "name": "Herders' Rest"},
	"southern_camp": {"at": Vector2(308, 2292), "radius": 32.0, "side": "militia", "name": "Southern Camp"},
	"gorge_camp": {"at": Vector2(2060, -400), "radius": 30.0, "side": "militia", "name": "Gorge Camp"},
	"cliff_post": {"at": Vector2(2212, 772), "radius": 26.0, "side": "militia", "name": "Cliff Post"},
	"snow_camp": {"at": Vector2(-68, -2124), "radius": 28.0, "side": "militia", "name": "Snow Camp"},
	"high_shelf": {"at": Vector2(1180, -2284), "radius": 28.0, "side": "militia", "name": "High Shelf Camp"},
	# the settled land (F115): two towns, four large villages and eleven
	# hamlets, on flat dry ground near a road, found by a probe that kept
	# clear of every camp, patrol, wood, story place and field
	"valley_town": {"at": Vector2(-2184, 180), "radius": 92.0, "side": "wild", "name": "Valley Town"},
	"hills_town": {"at": Vector2(-1240, 2360), "radius": 92.0, "side": "wild", "name": "Hill Town"},
	"wheat_village": {"at": Vector2(-2280, 1440), "radius": 64.0, "side": "wild", "name": "Wheat Village"},
	"orchard_village": {"at": Vector2(620, 1180), "radius": 64.0, "side": "wild", "name": "Orchard Village"},
	"meadow_village": {"at": Vector2(-860, 380), "radius": 64.0, "side": "contested", "name": "Meadow Village"},
	"scarp_village": {"at": Vector2(-2260, -680), "radius": 64.0, "side": "wild", "name": "Scarp Village"},
	"gate_hamlet": {"at": Vector2(-2200, 840), "radius": 48.0, "side": "wild", "name": "Gate Hamlet"},
	"lower_hills_hamlet": {"at": Vector2(-40, 2080), "radius": 48.0, "side": "wild", "name": "Lower Hills Hamlet"},
	"reed_hamlet": {"at": Vector2(-20, 630), "radius": 48.0, "side": "wild", "name": "Reed Hamlet"},
	"poplar_hamlet": {"at": Vector2(-2280, 540), "radius": 48.0, "side": "wild", "name": "Poplar Hamlet"},
	"shepherd_hamlet": {"at": Vector2(-2280, -240), "radius": 48.0, "side": "wild", "name": "Shepherd Hamlet"},
	"threshing_hamlet": {"at": Vector2(-2260, 1160), "radius": 48.0, "side": "wild", "name": "Threshing Hamlet"},
	"pass_hamlet": {"at": Vector2(-1700, 1060), "radius": 48.0, "side": "peshmerga", "name": "Pass Hamlet"},
	"ford_hamlet": {"at": Vector2(-940, -180), "radius": 48.0, "side": "peshmerga", "name": "Ford Hamlet"},
	"walnut_hamlet": {"at": Vector2(-1700, 2260), "radius": 48.0, "side": "wild", "name": "Walnut Hamlet"},
	"ridge_hamlet": {"at": Vector2(320, -320), "radius": 48.0, "side": "contested", "name": "Ridge Hamlet"},
	"bend_hamlet": {"at": Vector2(180, 460), "radius": 48.0, "side": "contested", "name": "Bend Hamlet"},
}

## Roads as chains of place ids (and bends), each 7 m wide. East of the
## river they climb between the ridges by the gentlest way round (B24): the
## bends were found by a search over the ground's slopes.
const ROADS := [
	["peshmerga_base", Vector2(-900, 640), "valley_checkpoint", Vector2(-180, 300), "river_crossing",
		Vector2(100, 195), Vector2(125, 105), Vector2(180, 95), Vector2(160, 20), Vector2(80, -40), Vector2(60, -85), Vector2(140, -105),
		Vector2(185, -160), Vector2(300, -200), Vector2(375, -175), Vector2(440, -125), Vector2(520, -140), Vector2(565, -225), Vector2(600, -290), Vector2(630, -352), Vector2(672, -352),
		"militia_outpost", Vector2(740, -340), Vector2(820, -360), Vector2(860, -400), Vector2(980, -440), Vector2(1040, -500), Vector2(1060, -550),
		Vector2(1040, -620), Vector2(1060, -695), Vector2(1160, -745), Vector2(1250, -790), Vector2(1330, -870), Vector2(1350, -950), Vector2(1310, -985), Vector2(1205, -1000), Vector2(1200, -1058), "militia_stronghold"],
	["old_village", Vector2(-860, -160), "valley_checkpoint"],
	["river_crossing", Vector2(480, 640), "hunting_lodge"],
	["militia_outpost", Vector2(760, -440), Vector2(720, -485), Vector2(680, -595), Vector2(500, -680), Vector2(440, -662), Vector2(380, -738), "sniper_ridge",
		Vector2(340, -785), Vector2(280, -900), Vector2(315, -1000), Vector2(260, -1040), Vector2(220, -1140),
		Vector2(100, -1200), Vector2(40, -1280), Vector2(-60, -1340), Vector2(-80, -1420), "high_pass"],
	# these end just outside the existing place's buildings, not on its centre
	["west_terrace", Vector2(-554, 321)],
	["mill_hamlet", Vector2(-547, 299)],
	# over the ford, then along the bank to climb with the lodge's other road (B25)
	["market_town", Vector2(452, 690), Vector2(480, 640)],
	["market_town", Vector2(250, 800), Vector2(150, 838), "lake_landing"],
	["lodge_hamlet", Vector2(982, 990), Vector2(977, 1003), Vector2(962, 1004), Vector2(945, 1012)],
	# out through the old mountains and round beyond them, by the gentlest way
	# (tools/assets/find_roads.py)
	[Vector2(-1375, 900), Vector2(-1405, 930), Vector2(-1415, 1000), Vector2(-1530, 1125), Vector2(-1600, 1100), Vector2(-1630, 1030), Vector2(-1740, 1015), Vector2(-1810, 970), Vector2(-2004, 972), Vector2(-2370, 775)],
	# (from the herders back to the Old Village's road, which it meets at its height)
	[Vector2(-2262, -888), Vector2(-2196, -756), Vector2(-2196, -444), Vector2(-2148, -348), Vector2(-2028, -300), Vector2(-1956, -324), Vector2(-1812, -430), Vector2(-1716, -396),
		Vector2(-1625, -405), Vector2(-1560, -345), Vector2(-1490, -325), Vector2(-1400, -205), Vector2(-1332, -156), Vector2(-1260, -146), Vector2(-1150, -95), Vector2(-1000, -95), Vector2(-860, -160)],
	[Vector2(-2196, -730), Vector2(-2196, 180), Vector2(-2268, 324), Vector2(-2292, 492), Vector2(-2380, 728)],
	[Vector2(-2380, 780), Vector2(-2220, 880), Vector2(-2220, 1404), Vector2(-1980, 1884), Vector2(-1932, 1932), Vector2(-1716, 2028), Vector2(-1644, 2100), Vector2(-1506, 2202)],
	[Vector2(500, 1040), Vector2(660, 1380), Vector2(660, 1445), Vector2(770, 1520), Vector2(860, 1610), Vector2(804, 1740), Vector2(660, 1812), Vector2(560, 1865), Vector2(468, 1908), Vector2(468, 2004), Vector2(444, 2052), Vector2(372, 2100), "southern_camp"],
	["southern_camp", Vector2(228, 2292), Vector2(132, 2244), Vector2(-276, 2220), Vector2(-372, 2172), Vector2(-444, 2172), Vector2(-564, 2124), Vector2(-612, 2148), Vector2(-828, 2148), Vector2(-1068, 2262), Vector2(-1430, 2240)],
	[Vector2(1340, -1050), Vector2(1345, -996), Vector2(1390, -900), Vector2(1390, -708), Vector2(1452, -580), Vector2(1596, -612), Vector2(1644, -588), Vector2(1716, -468), Vector2(1836, -396), Vector2(1956, -372), "gorge_camp"],
	["gorge_camp", Vector2(1956, -350), Vector2(1884, -228), Vector2(1815, -170), Vector2(1812, -108), Vector2(1764, 12), Vector2(1836, 252), Vector2(1764, 396), Vector2(1775, 490), Vector2(1865, 595), Vector2(1925, 665), Vector2(2052, 690), "cliff_post"],
	["high_pass", Vector2(-120, -1545), Vector2(-240, -1620), Vector2(-180, -1764), Vector2(-84, -1812), Vector2(-12, -1908), Vector2(-12, -1980), "snow_camp"],
	["snow_camp", Vector2(228, -2268), Vector2(300, -2268), Vector2(420, -2220), Vector2(516, -2292), Vector2(570, -2400), Vector2(620, -2450), Vector2(700, -2430), Vector2(738, -2380), Vector2(828, -2316), "high_shelf"],
	# the new places' own ways to the nearest road (F115); Valley Town stands on one
	["hills_town", Vector2(-1233, 2252)],
	["wheat_village", Vector2(-2218, 1409)],
	["orchard_village", Vector2(576, 1201)],
	["meadow_village", Vector2(-862, 332)],
	["scarp_village", Vector2(-2196, -680)],
	["gate_hamlet", Vector2(-2211, 861)],
	["lower_hills_hamlet", Vector2(-84, 2172), Vector2(-49, 2233)],
	["reed_hamlet", Vector2(84, 780), "lake_landing"],
	["reed_hamlet", Vector2(-12, 468), Vector2(-36, 420), Vector2(-132, 372), Vector2(-172, 300)],
	["poplar_hamlet", Vector2(-2306, 530)],
	["shepherd_hamlet", Vector2(-2220, -252), Vector2(-2196, -240)],
	["threshing_hamlet", Vector2(-2220, 1160)],
	["pass_hamlet", Vector2(-1695, 1021)],
	["ford_hamlet", Vector2(-918, -133)],
	["walnut_hamlet", Vector2(-1668, 2196), Vector2(-1620, 2172), Vector2(-1604, 2130)],
	["ridge_hamlet", Vector2(276, -300), Vector2(252, -228), Vector2(300, -200)],
	["bend_hamlet", Vector2(248, 395)],
]
const ROAD_HALF := 3.5
## The steepest a road climbs (rise over run). Where the ground does more,
## the road is cut into it or banked up, BANK metres of slope for each metre.
const GRADE := 0.45
const BANK := 1.6
const STREAM_ROOM := 34.0       ## metres past the bed in which a place's easing gives way to its banks
const ROAD_STEP := 4.0
const ROAD_REACH := 60.0         ## no bank reaches further from a road
const ROAD_CELL := 64.0

## The river runs from the north-west hills to the south-east, through
## the crossing.
const RIVER := [Vector2(-1800, -1300), Vector2(-1250, -900), Vector2(-700, -250), Vector2(-260, 120),
	Vector2(120, 260), Vector2(600, 620), Vector2(1200, 1180), Vector2(1800, 1700)]

var seed := 4096
var _ridges := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _road_segments: Array = []   # [a: Vector2, b: Vector2]
var _road_near := {}             ## FAR_CELL square -> the segments that can be nearest in it
var _near_lock := Mutex.new()    ## chunks and scatter ask from worker threads
const FAR_CELL := 128.0
const PLACE_CELL := 128.0
var _place_near := {}            ## PLACE_CELL square -> the places whose ground, or the slope to it, reaches into it
var _road_grid := {}             ## cell -> PackedInt32Array of segments near it
## Per segment, every ROAD_STEP or so along it: the road's height, and how
## far the ground was cut or raised for it.
var _road_heights: Array[PackedFloat32Array] = []
var _road_cuts: Array[PackedFloat32Array] = []
var _flat_height := {}           # place id -> levelled height
## The river's bed, sampled every BED_STEP metres along RIVER: [metres
## along, bed height]. It only falls from each end towards the valley's low
## basin, where the two streams meet in a lake.
var _bed: PackedFloat32Array = PackedFloat32Array()
var lake_at := Vector2.ZERO
var lake_level := 0.0
var lake2_level := 0.0           ## the Long Lake's surface (RojanLake)
const BED_STEP := 8.0
const BED_HALF := 7.0            ## half the channel's flat floor
const BED_DEPTH := 1.2           ## the floor under the water's surface
const WATER_OVER_BED := 0.9      ## the water's surface above the floor
const LAKE_RADIUS := 55.0
const RIM := 14.0                ## where the river's bank is at its height
const LAKE_SHORE := 90.0         ## no lake water lies further from its middle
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
		var at: Vector2 = PLACES[id].at
		var reach := Vector2.ONE * float(PLACES[id].radius) * 1.8
		var lo := Vector2i(((at - reach) / PLACE_CELL).floor())
		var hi := Vector2i(((at + reach) / PLACE_CELL).floor())
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				_place_near.get_or_add(Vector2i(x, y), []).append(id)
	lake2_level = RojanLake.level_in(_natural)
	for id: String in PLACES:
		var c: Vector2 = PLACES[id].at
		_flat_height[id] = _land(c)
	_carve_bed()
	for chain: Array in ROADS:
		var pts: Array[Vector2] = []
		for p: Variant in chain:
			pts.append(PLACES[p].at if p is String else p)
		_grade_road(pts)
	_index_roads()


## Works out one road's line: the ground under it, eased to climb no more
## than GRADE (as much cut as raised), and level with the places it joins.
func _grade_road(pts: Array[Vector2]) -> void:
	var at: PackedVector2Array = []
	var starts: PackedInt32Array = []
	for i in pts.size() - 1:
		starts.append(at.size())
		var n := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / ROAD_STEP))
		for k in n:
			at.append(pts[i].lerp(pts[i + 1], float(k) / n))
	starts.append(at.size())
	at.append(pts[-1])
	var n_at := at.size()
	var land := PackedFloat32Array()
	var least := PackedFloat32Array()   # the bounds the places set
	var most := PackedFloat32Array()
	for p in at:
		land.append(_land(p))
		least.append(-INF)
		most.append(INF)
		for id: String in PLACES:
			if p.distance_to(PLACES[id].at) <= float(PLACES[id].radius) + ROAD_STEP:
				least[-1] = _flat_height[id]
				most[-1] = _flat_height[id]
	var low := land.duplicate()
	var high := land.duplicate()
	# a road that ends on one already drawn meets it at its height
	var met := _road_height(at[-1])
	if not is_nan(met):
		least[-1] = met
		most[-1] = met
	for back: bool in [false, true]:
		for j in range(1, n_at):
			var i := n_at - 1 - j if back else j
			var from := i + 1 if back else i - 1
			var rise := GRADE * at[i].distance_to(at[from])
			low[i] = minf(low[i], low[from] + rise)
			high[i] = maxf(high[i], high[from] - rise)
			least[i] = maxf(least[i], least[from] - rise)
			most[i] = minf(most[i], most[from] + rise)
	for s in pts.size() - 1:
		var hs := PackedFloat32Array()
		var cuts := PackedFloat32Array()
		for i in range(starts[s], starts[s + 1] + 1):
			var h := clampf((low[i] + high[i]) * 0.5, least[i], maxf(least[i], most[i]))
			hs.append(h)
			cuts.append(absf(h - land[i]))
		_road_segments.append([pts[s], pts[s + 1]])
		_road_heights.append(hs)
		_road_cuts.append(cuts)


## The height of a road already worked out that passes under p, or NAN.
func _road_height(p: Vector2) -> float:
	for i in _road_segments.size():
		var a: Vector2 = _road_segments[i][0]
		var b: Vector2 = _road_segments[i][1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if p.distance_to(q) < 1.0:
			var hs := _road_heights[i]
			var f := a.distance_to(q) / a.distance_to(b) * (hs.size() - 1)
			var k := clampi(int(f), 0, hs.size() - 2)
			return lerpf(hs[k], hs[k + 1], f - k)
	return NAN


func _index_roads() -> void:
	for i in _road_segments.size():
		var a: Vector2 = _road_segments[i][0]
		var b: Vector2 = _road_segments[i][1]
		var lo := ((a.min(b) - Vector2.ONE * ROAD_REACH) / ROAD_CELL).floor()
		var hi := ((a.max(b) + Vector2.ONE * ROAD_REACH) / ROAD_CELL).floor()
		for cx in range(int(lo.x), int(hi.x) + 1):
			for cz in range(int(lo.y), int(hi.y) + 1):
				var c := Vector2i(cx, cz)
				var list: PackedInt32Array = _road_grid.get(c, PackedInt32Array())
				list.append(i)
				_road_grid[c] = list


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
	if RojanLake.off(p) < RojanLake.DRAWN:
		return lake2_level
	if p.distance_to(lake_at) < LAKE_RADIUS:
		return lake_level
	var hit := _river_hit(p)
	if hit.x > half_width:
		return lake_level if p.distance_to(lake_at) < LAKE_SHORE else NAN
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
	# the first map's own mountains, which are ranges with passes now
	# (RojanOutland), and the peaks that wall the land in at its edge
	var m := maxf(absf(x), absf(z))
	if m > RojanOutland.OLD_HALF - RojanOutland.OLD_EDGE:
		var slow := _hills.get_noise_2d(z, x) * 0.5 + 0.5
		var tops := ridge * 0.55 + slow * 0.45
		var a := _hills.get_noise_2d(x * 0.42 - 5200.0, z * 0.42)
		var b := _hills.get_noise_2d(x * 0.45 + 900.0, z * 0.45 + 7700.0)
		var q := p + Vector2(a, b) * RojanOutland.WARP * 1.6 * smoothstep(RojanOutland.CORE, RojanOutland.OLD_HALF, m) * smoothstep(300.0, 900.0, RojanOutland.spring(p))
		var ring := RojanOutland.ring(maxf(absf(q.x), absf(q.y)))
		if ring > 0.0:
			var spurs := (_ridges.get_noise_2d(x * 1.7 + 400.0, z * 1.7) * 0.35 + _hills.get_noise_2d(x * 1.3, z * 1.3 + 300.0) * 0.4) * smoothstep(RojanOutland.OLD_HALF - 330.0, RojanOutland.OLD_HALF, m)
			h += ring * (220.0 + 420.0 * tops) * (1.0 + spurs) * RojanOutland.keep(p, m, _hills.get_noise_2d(x * 0.6 + 3100.0, z * 0.6) * 0.8 + 0.5)
		h = RojanOutland.shape(p, q, h, a * 0.8 + 0.5, slow, _detail.get_noise_2d(x * 2.0, z * 2.0))
		var t := maxf(1.0 - (HALF - RojanOutland.out(q)) / EDGE, 1.0 - (HALF - m) / 300.0)
		if t > -0.6:
			h += RojanOutland.rim(t, tops, _ridges.get_noise_2d(x * 1.7 + 400.0, z * 1.7), _hills.get_noise_2d(x * 1.3, z * 1.3 + 300.0))
	return h


## The land with the Long Lake in it, before the places and roads.
func _land(p: Vector2) -> float:
	return RojanLake.shape(_natural(p.x, p.y), p, lake2_level)


## Height of the ground at (x, z), in metres.
func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := _land(p)
	# roads: the cross-section is levelled to the road's centre line
	var off_road := INF
	var near: PackedInt32Array = _road_grid.get(Vector2i(floori(x / ROAD_CELL), floori(z / ROAD_CELL)), PackedInt32Array())
	if not near.is_empty():
		var best := INF
		var which := -1
		var on_road := Vector2.ZERO
		for i in near:
			var s: Array = _road_segments[i]
			var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
			var d := p.distance_squared_to(q)
			if d < best:
				best = d
				which = i
				on_road = q
		best = sqrt(best)
		off_road = best
		if best < ROAD_REACH:
			var a: Vector2 = _road_segments[which][0]
			var hs := _road_heights[which]
			var f := a.distance_to(on_road) / a.distance_to(_road_segments[which][1]) * (hs.size() - 1)
			var k := clampi(int(f), 0, hs.size() - 2)
			var verge := minf(ROAD_REACH, ROAD_HALF + 10.0 + BANK * lerpf(_road_cuts[which][k], _road_cuts[which][k + 1], f - k))
			if best < verge:
				h = lerpf(lerpf(hs[k], hs[k + 1], f - k), h, smoothstep(ROAD_HALF, verge, best))
	# the river's channel: a flat floor, banks that widen with the cut's
	# depth (a gully in the meadows, a gorge through a ridge), and the lake
	if not _bed.is_empty():
		var hit := _river_hit(p)
		var depth := h - hit.y
		var bank := BED_HALF + 6.0 + maxf(depth, 0.0) * 1.6
		if bank > 190.0:
			# no wider than _river_hit looks, or a gorge in the outland ends at a wall
			bank = lerpf(bank, 190.0, smoothstep(RojanOutland.CORE, 1800.0, maxf(absf(x), absf(z))))
		if hit.x < bank and depth > 0.0:
			# a road through it is a ford, shallow enough for an engine
			var floor_y := hit.y + 0.5 * (1.0 - smoothstep(ROAD_HALF, ROAD_HALF + 5.0, off_road))
			h = minf(h, lerpf(floor_y, h, smoothstep(BED_HALF, bank, hit.x)))
		# along a hillside the land falls away on one side: a bank there holds
		# the water in, or its sheet hangs in the air (B35)
		var rim := hit.y + WATER_OVER_BED + 0.5
		if hit.x < RIM + 40.0 and h < rim and p.distance_to(lake_at) > LAKE_SHORE:
			var foot := maxf(6.0, (rim - h) * 2.4)
			var clear := smoothstep(ROAD_HALF + 1.0, ROAD_HALF + 7.0, off_road)   # a road keeps its own height
			if hit.x < RIM:
				# beside the bed a road stays as shallow as in it
				h = lerpf(maxf(h, hit.y + 0.5), h, smoothstep(ROAD_HALF, ROAD_HALF + 5.0, off_road))
				h = lerpf(h, maxf(h, lerpf(hit.y, rim, smoothstep(BED_HALF, RIM - 2.0, hit.x))), clear)
			else:
				h = lerpf(h, rim, (1.0 - smoothstep(0.0, foot, hit.x - RIM)) * clear)
		var dl := p.distance_to(lake_at)
		var lake_floor := lake_level - 2.5
		if dl < LAKE_RADIUS + 40.0 and h > lake_floor:
			h = minf(h, lerpf(lake_floor, h, smoothstep(LAKE_RADIUS * 0.7, LAKE_RADIUS + 40.0, dl)))
	# places: level ground, eased into the land around it, but never over the
	# river: the Old Village's had buried a hundred metres of it (F144)
	var stream := 0.0
	if not _bed.is_empty():
		stream = (1.0 - smoothstep(BED_HALF + 4.0, BED_HALF + STREAM_ROOM, _river_hit(p).x)) * smoothstep(ROAD_HALF, ROAD_HALF + 16.0, off_road)
	for id: String in _place_near.get(Vector2i((p / PLACE_CELL).floor()), []):
		var pl: Dictionary = PLACES[id]
		var d := p.distance_to(pl.at)
		var r: float = pl.radius
		if d < r * 1.8:
			var own := smoothstep(r, r * 1.8, d)
			if d > r and off_road < ROAD_HALF + 16.0:
				# a road already climbs from the place at its own grade: eased
				# as well it was twice as steep (B36)
				own = lerpf(smoothstep(r, r + ROAD_STEP, d), own, smoothstep(ROAD_HALF, ROAD_HALF + 16.0, off_road))
			if d > r:
				own = maxf(own, stream * smoothstep(r, r + 12.0, d))
			h = lerpf(_flat_height[id], h, own)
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
	for i in _roads_near(p):
		var s: Array = _road_segments[i]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return best


## The segments one of which is nearest to p, whatever p is in its
## FAR_CELL square: those no further from the square's middle than the
## nearest is, and the square's own width more.
func _roads_near(p: Vector2) -> PackedInt32Array:
	var c := Vector2i(floori(p.x / FAR_CELL) + 64, floori(p.y / FAR_CELL) + 64)
	var k := c.y * 128 + c.x
	_near_lock.lock()
	var had: Variant = _road_near.get(k)
	_near_lock.unlock()
	if had != null:
		return had
	var mid := (Vector2(c) - Vector2.ONE * 63.5) * FAR_CELL
	var far := PackedFloat32Array()
	var least := INF
	for s: Array in _road_segments:
		var d := mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, s[0], s[1]))
		far.append(d)
		least = minf(least, d)
	var out := PackedInt32Array()
	for i in far.size():
		if far[i] <= least + FAR_CELL * 1.4143:
			out.append(i)
	if not _road_grid.is_empty():        # all the roads are laid
		_near_lock.lock()
		_road_near[k] = out
		_near_lock.unlock()
	return out


## Metres to the nearest water, the river or a lake; 0 in a lake.
func river_distance(p: Vector2) -> float:
	return minf(_to_river(p), maxf(0.0, RojanLake.off(p)))


func _to_river(p: Vector2) -> float:
	if p.distance_to(lake_at) < LAKE_SHORE and height(p.x, p.y) < lake_level + 0.1:
		return 0.0
	var coarse := _dist_to_chain(p, RIVER)
	if coarse > 220.0:
		return coarse - MEANDER
	return _river_hit(p).x


## The place whose levelled ground holds p, or "".
func place_at(p: Vector2) -> String:
	for id: String in _place_near.get(Vector2i((p / PLACE_CELL).floor()), []):
		if p.distance_to(PLACES[id].at) <= float(PLACES[id].radius):
			return id
	return ""


## How far a place's bare, trodden ground reaches. A camp's or a fort's is
## the whole place; a village's is its houses, with grass and gardens round.
static func trodden(id: String) -> float:
	var r: float = PLACES[id].radius
	if id == "old_village":
		return 52.0
	if id.ends_with("_town"):
		return r * 0.86
	if id.ends_with("_village"):
		return r * 0.8
	return r * 0.72 if id.ends_with("_hamlet") or id == "west_terrace" else r


## Whether p is on a place's trodden ground, where nothing grows.
func is_trodden(p: Vector2) -> bool:
	var id := place_at(p)
	return id != "" and p.distance_to(PLACES[id].at) < trodden(id)


## How much of the grass grows at p: none on beaten ground, more and more
## toward its edge, where the ground is drawn green in patches (road_mask).
func turf_share(p: Vector2) -> float:
	var id := place_at(p)
	if id == "":
		return 1.0
	var town := id.ends_with("_town")
	return smoothstep(0.81 if town else 0.46, 0.98 if town else 0.86, p.distance_to(PLACES[id].at) / trodden(id))


## The share of a place's trodden ground that is bare all through: hundreds
## of feet a day keep a town's streets open nearly to its last houses.
static func _beaten(id: String) -> float:
	return 0.5 if id.ends_with("_town") else 0.15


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
		var beaten := _beaten(id)
		for py in range(maxi(0, int(c.y - r)), mini(n, int(c.y + r) + 1)):
			for px in range(maxi(0, int(c.x - r)), mini(n, int(c.x + r) + 1)):
				var d := Vector2(px + 0.5, py + 0.5).distance_to(c) / r
				# trodden most at the middle, thinning out to grass at the
				# edge (the shader breaks it into patches)
				var v := 1.0 - smoothstep(beaten, 1.0, d)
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
	# the Long Lake: gravel under its water and along the beach
	var lo2 := (RojanLake.AT + Vector2.ONE * (HALF - RojanLake.MOST - 16.0)) / metres
	var hi2 := (RojanLake.AT + Vector2.ONE * (HALF + RojanLake.MOST + 16.0)) / metres
	for py in range(int(lo2.y), int(hi2.y) + 1):
		for px in range(int(lo2.x), int(hi2.x) + 1):
			var v := 1.0 - smoothstep(1.5, 10.0, RojanLake.off(Vector2(px + 0.5, py + 0.5) * metres - Vector2.ONE * HALF))
			var was := img.get_pixel(px, py)
			if v > was.b:
				img.set_pixel(px, py, Color(was.r, was.g, v))
	return ImageTexture.create_from_image(img)


static func _dist_to_chain(p: Vector2, chain: Array) -> float:
	var best := INF
	for i in chain.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, chain[i], chain[i + 1])))
	return best
