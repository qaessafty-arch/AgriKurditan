class_name RojanOutland
extends RefCounted
## The land beyond the first four kilometres (F113). Rojan was a square of
## 4 x 4 km with mountains all round it; it is 6 x 6 now, and those mountains
## are ranges with passes in them. Nothing within CORE of the middle has
## moved, so what was built, saved or told there stands where it stood.
##
##   north and north-east  the high range goes on: ridges, scree and peaks
##   east                  the gorge, a dry canyon between sheer walls
##   south                 broken hills, terraced by cliffs
##   west                  a wide farming valley under a long scarp
##
## Shapes only: plain numbers from (x, z), the same on every machine.

const OLD_HALF := 2048.0        ## the first map's edge
const OLD_EDGE := 700.0
const CORE := 1560.0            ## within this of the middle nothing is changed
const BEHIND := 720.0           ## the old mountains fall away over this much
## where the river rises and where it leaves the first map: they stay in the hills
const SOURCES := [Vector2(-1800, -1300), Vector2(1800, 1700)]
const WEST_VALLEY := [Vector2(-2150, -2150), Vector2(-2420, -1650), Vector2(-2260, -1050), Vector2(-2480, -500), Vector2(-2270, 80), Vector2(-2400, 700), Vector2(-2230, 1250), Vector2(-2420, 1800), Vector2(-2100, 2320), Vector2(-1500, 2440)]
const LOW := 52.0
const VALLEY_FLOOR := 78.0
const GORGE := [Vector2(2150, -1350), Vector2(2380, -950), Vector2(2210, -520), Vector2(2420, -60), Vector2(2250, 380), Vector2(2430, 850), Vector2(2300, 1200)]
const GORGE_DEEP := 92.0
const GORGE_WIDE := 24.0        ## half its floor
const STEP := 58.0              ## a cliff's height, where the hills are terraced
const WARP := 330.0             ## how far the ranges wander off straight lines
## The ways through the old mountains: the roads out go by these.
const PASSES := [
	[Vector2(-1500, 860), Vector2(-1900, 760), Vector2(-2300, 700)],
	[Vector2(-1500, -700), Vector2(-1900, -820), Vector2(-2300, -900)],
	[Vector2(420, 1500), Vector2(330, 1900), Vector2(420, 2350)],
	[Vector2(-1000, 1500), Vector2(-1180, 1950), Vector2(-1100, 2400)],
	[Vector2(1500, 780), Vector2(1950, 700), Vector2(2150, 520)],
	[Vector2(1480, -960), Vector2(1850, -860), Vector2(2110, -700)],
	[Vector2(-60, -1500), Vector2(-190, -1900), Vector2(-60, -2300)],
]
const PASS := Vector2(70.0, 400.0)      ## a pass is level this near its line, and none of it is left this far off


## From the middle to p, measured so that the land's corners are round.
static func out(p: Vector2) -> float:
	var a := p.x * p.x
	var b := p.y * p.y
	return sqrt(sqrt(a * a + b * b))


## Metres to the nearer end of the river.
static func spring(p: Vector2) -> float:
	return minf(p.distance_to(SOURCES[0]), p.distance_to(SOURCES[1]))


## How much of the old border's mountains would stand `m` metres out, 0..1.
static func ring(m: float) -> float:
	if m <= OLD_HALF:
		var t := clampf(1.0 - (OLD_HALF - m) / OLD_EDGE, 0.0, 1.0)
		return t * t * (3.0 - 2.0 * t)
	return 1.0 - smoothstep(0.0, BEHIND, m - OLD_HALF)


## How much of it is kept: all near the first country, ragged beyond, and
## little where there is a way through.
static func keep(p: Vector2, m: float, rough: float) -> float:
	if m <= CORE:
		return 1.0
	var k := smoothstep(0.22, 0.98, rough) * 0.86 + 0.04
	if p.y < -1500.0:
		k = maxf(k, 0.45)        # the north is mountain country
	for chain: Array in PASSES:
		var d := RojanTerrain._dist_to_chain(p, chain)
		if d < PASS.y:
			k *= smoothstep(PASS.x, PASS.y, d) * 0.92 + 0.08
	k = lerpf(1.0, k, smoothstep(300.0, 1000.0, spring(p)))
	return lerpf(1.0, k, smoothstep(CORE, 1980.0, m))


## The mountains that wall the land in: spurs run down from them with gullies
## between, and their crests are broken. `t`: 0 at their foot, 1 at the
## land's edge; `tops`: how high here, 0..1; `spur`, `rough`: noises, -1..1.
static func rim(t: float, tops: float, spur: float, rough: float) -> float:
	var foot := t + spur * 0.20 + rough * 0.15
	foot = maxf(foot, (t - 0.80) * 3.2)           # and no gully goes out of the land
	# an even climb of about forty degrees, eased only at the foot and the top
	var e := clampf(foot / 1.2, 0.0, 1.0)
	var up := lerpf(e, e * e * (3.0 - 2.0 * e), 0.35)
	return up * (180.0 + 270.0 * tops) + sin(up * PI) * (spur * 30.0 + rough * 34.0)


## The land beyond, from what it would be (h): the valley, the cliffs and the
## gorge. `q`: p, wandered off by WARP. `a`, `b`: two slow noises, 0..1;
## `fine`: a quick one, -1..1.
static func shape(p: Vector2, q: Vector2, h: float, a: float, b: float, fine: float) -> float:
	var m := maxf(absf(p.x), absf(p.y))
	var far := smoothstep(OLD_HALF - 260.0, OLD_HALF + 200.0, m)
	if far <= 0.0:
		return h
	var was := h
	# the south is broken up into higher hills
	h += (b - 0.30) * 150.0 * smoothstep(1300.0, 2100.0, p.y)
	# no hollow lies deeper than the valleys, where the mist would drown it
	if h < LOW + 40.0:
		h = LOW + 40.0 * exp((h - LOW - 40.0) / 40.0)
	# the farming valley: a wide floor between long slopes, wider here and narrower there
	var dv := INF
	if p.x < -900.0:
		dv = RojanTerrain._dist_to_chain(p.lerp(q, 0.35), WEST_VALLEY)
		var wide := lerpf(70.0, 330.0, a)
		if dv < wide + 480.0:
			var floor_y := VALLEY_FLOOR + 30.0 * (b - 0.5) + 14.0 * a + 2.6 * fine
			h = lerpf(floor_y, h, smoothstep(wide, wide + 480.0, dv))
	# cliffs: the ground climbs in steps, sheer between one bench and the next
	var w := smoothstep(0.50, 0.62, a) * smoothstep(260.0, 520.0, dv)
	if w > 0.0:
		var s := (h + b * 90.0) / STEP
		var f := s - floorf(s)
		var up := smoothstep(0.44, 0.60, f) * 0.80 + f * 0.20
		h = lerpf(h, (floorf(s) + up) * STEP - b * 90.0, w)
	# the gorge
	if p.x > 1900.0:
		var dg := RojanTerrain._dist_to_chain(p.lerp(q, 0.25), GORGE) + fine * 9.0 + (b - 0.5) * 26.0
		if dg < 150.0:
			var ends := minf(p.distance_to(GORGE[0]), p.distance_to(GORGE[-1]))
			var deep := GORGE_DEEP * smoothstep(20.0, 330.0, ends)
			h -= deep * (1.0 - smoothstep(GORGE_WIDE, GORGE_WIDE + 30.0, dg) * 0.86 - smoothstep(GORGE_WIDE + 30.0, 150.0, dg) * 0.14)
	return lerpf(was, h, far)
