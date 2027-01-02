class_name HattinLand
extends EraLand
## The plateau west of the lake and the twin hill on its edge, for the chapter
## "The Horns of Hattin" (docs/HISTORY.md).
##
## From the sources: a waterless plateau between the springs of Saffuriya and
## the lake; the small spring of Tur'an in the west under its mountain; the
## old road across; the two heights with a wall older than anybody's memory
## round the hollow between them; the land falling away behind them to the
## lake in sight, and a strong spring in the north that nobody reached.
##
## Drawn in to be walked: from Tur'an to the horns is half a day in truth. The
## plain of the first camp lies south of Damascus and is put here in a corner
## that the story does not come back to.
## x runs east, z runs south.

const LAKE_Y := 4.0
const SHORE := 1180.0
const PLAIN := 78.0
const CAMP := Vector2(-322, 352)           ## the muster in spring
const SPRING := Vector2(-404, -196)        ## Tur'an
const FRANKS := Vector2(-176, 66)          ## where they spent the night
const NIGHT := Vector2(66, 262)            ## the sultan's camp that night
const WATER := Vector2(-8, 214)            ## the camels with the skins
const LINE := Vector2(54, -34)             ## the foot of the horns, held against the riders
const HOLLOW := Vector2(196, -62)          ## between the two heights
const SOUTH_HORN := Vector2(206, -10)
const NORTH_HORN := Vector2(186, -126)
const WELL := Vector2(160, -362)           ## the spring of Hattin
const ROAD: Array[Vector2] = [Vector2(-500, -60), Vector2(-400, -40), Vector2(-290, 20), Vector2(-176, 52), Vector2(-60, 74), Vector2(60, 66), Vector2(150, 84), Vector2(260, 70), Vector2(360, 96), Vector2(500, 60)]
const TO_SPRING: Array[Vector2] = [Vector2(-340, -8), Vector2(-366, -70), Vector2(-390, -130), Vector2(-402, -186)]
const TO_WELL: Array[Vector2] = [Vector2(60, 60), Vector2(66, -40), Vector2(94, -140), Vector2(120, -230), Vector2(150, -344)]
const TO_NIGHT: Array[Vector2] = [Vector2(20, 72), Vector2(-4, 140), Vector2(-4, 206), Vector2(56, 256)]
const UP: Array[Vector2] = [Vector2(66, -40), Vector2(104, -52), Vector2(138, -40), Vector2(164, -58), Vector2(190, -60)]
const CAMP_LANE: Array[Vector2] = [Vector2(-500, 372), Vector2(-400, 356), Vector2(-322, 352), Vector2(-250, 360), Vector2(-170, 420), Vector2(-120, 500)]

static var _big: FastNoiseLite
static var _fine: FastNoiseLite

var ways := {}                             ## name -> PackedVector3Array
var _by_way := {}


func _init() -> void:
	name = "HattinLand"
	if _big == null:
		_big = FastNoiseLite.new()
		_big.seed = 1187
		_big.frequency = 1.0 / 620.0
		_big.fractal_octaves = 4
		_fine = FastNoiseLite.new()
		_fine.seed = 1188
		_fine.frequency = 1.0 / 52.0
		_fine.fractal_octaves = 4
	for w: Array in [["road", ROAD, 5], ["spring", TO_SPRING, 4], ["well", TO_WELL, 4], ["night", TO_NIGHT, 4], ["up", UP, 2], ["lane", CAMP_LANE, 4]]:
		ways[w[0]] = laid(w[1], w[2], _wild)
	for id: String in ways:
		for q: Vector3 in ways[id]:
			for i: int in [-1, 0, 1]:
				for j: int in [-1, 0, 1]:
					_by_way[Vector2i(floori(q.x / 32.0) + i, floori(q.z / 32.0) + j)] = true


## How far up the twin hill, 0 outside it .. 1 on the rim, and its height there.
static func horns(x: float, z: float) -> float:
	# one broad back with a hollow along its top, higher at both its ends
	var p := Vector2(x, z)
	var a := Geometry2D.get_closest_point_to_segment(p, SOUTH_HORN, NORTH_HORN)
	var d := p.distance_to(a)
	# steeper where it falls away to the lake than where the plateau comes up to it
	var wide := 66.0 if x < a.x else 46.0
	var back := 21.0 * (1.0 - smoothstep(14.0, wide, d))
	var s := 15.0 * exp(-pow(p.distance_to(SOUTH_HORN) / 25.0, 2.0))
	var n := 11.0 * exp(-pow(p.distance_to(NORTH_HORN) / 23.0, 2.0))
	var hollow := 5.0 * exp(-pow(p.distance_to(HOLLOW) / 24.0, 2.0))
	return back + s + n - hollow


func shape(x: float, z: float) -> float:
	var y := _wild(x, z)
	if _by_way.has(Vector2i(floori(x / 32.0), floori(z / 32.0))):
		for id: String in ways:
			var on := along(ways[id], x, z)
			var w := 2.6 if id == "road" else 1.5
			if on.x < w + 7.0:
				y = lerpf(on.y, y, smoothstep(w, w + 7.0, on.x))
	for l: Array in [[CAMP, 40.0, 74.0], [SPRING, 11.0, 26.0], [NIGHT, 30.0, 58.0], [WATER, 12.0, 30.0], [FRANKS, 26.0, 56.0], [WELL + Vector2(0, 20), 40.0, 74.0]]:
		var d := Vector2(x, z).distance_to(l[0])
		if d < float(l[2]):
			y = lerpf(_level(l[0]), y, smoothstep(float(l[1]), float(l[2]), d))
	return maxf(y, 0.02)


## The height a levelled place is brought to: its own middle.
func _level(p: Vector2) -> float:
	return _wild(p.x, p.y)


func _wild(x: float, z: float) -> float:
	var f := _fine.get_noise_2d(x, z)
	var b := _big.get_noise_2d(x, z)
	var y := PLAIN + 11.0 * b + 2.6 * f
	# Tur'an's mountain in the north west, and lower hills along the south
	var m := 1.0 - smoothstep(0.0, 1.0, Vector2((x + 560.0) / 470.0, (z + 560.0) / 340.0).length())
	y += m * (190.0 + 60.0 * f + 50.0 * b)
	y += smoothstep(430.0, 1300.0, z) * (70.0 + 130.0 * maxf(0.0, 1.0 - absf(b) * 2.0))
	y += smoothstep(-560.0, -2400.0, x) * (60.0 + 160.0 * maxf(0.0, 1.0 - absf(b) * 1.8))
	y += smoothstep(-900.0, -3000.0, z) * (200.0 + 340.0 * maxf(0.0, 1.0 - absf(b) * 1.6))
	# north of the horns the ground breaks off to the village and its spring
	var drop := smoothstep(-178.0, -300.0, z + 0.14 * (x - 100.0)) * smoothstep(-130.0, 30.0, x)
	y -= drop * 34.0
	# and east of them, in steps, to the lake
	var e := x + 0.20 * absf(z + 60.0) * smoothstep(-60.0, 300.0, z)
	y = lerpf(y, 40.0 + 6.0 * b + 2.0 * f, smoothstep(268.0, 470.0, e))
	y = lerpf(y, LAKE_Y - 3.0, smoothstep(520.0, SHORE + 120.0, x) * (1.0 - smoothstep(4300.0, 5200.0, x)))
	# the far shore stands up like a wall
	y += smoothstep(4500.0, 5600.0, x) * (330.0 + 60.0 * b)
	if x > 90.0 and x < 300.0 and z > -230.0 and z < 90.0:
		y += horns(x, z) * (1.0 + 0.10 * f)
	return y


func paint(x: float, z: float) -> Color:
	var c := Color(0, 0, 0)
	if _by_way.has(Vector2i(floori(x / 32.0), floori(z / 32.0))):
		for id: String in ways:
			var w := 2.4 if id == "road" else 1.2
			c.r = maxf(c.r, 1.0 - smoothstep(w, w + 2.8, along(ways[id], x, z).x))
	var p := Vector2(x, z)
	for t: Array in [[CAMP, 30.0, 62.0], [NIGHT, 22.0, 48.0], [FRANKS, 20.0, 50.0], [WATER, 7.0, 20.0], [SPRING, 6.0, 16.0], [WELL + Vector2(0, 16), 8.0, 30.0], [HOLLOW, 9.0, 24.0]]:
		c.g = maxf(c.g, 1.0 - smoothstep(float(t[1]), float(t[2]), p.distance_to(t[0])))
	# black rock of an old fire under the earth: most of it on the horns
	c.b = clampf(horns(x, z) / 40.0 + 0.5 * smoothstep(0.35, 0.6, _fine.get_noise_2d(x * 0.7 + 40.0, z * 0.7)), 0.0, 0.85) if absf(x) < half + 8.0 else 0.0
	return c


func near_way(p: Vector2, by: float) -> bool:
	if not _by_way.has(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))):
		return false
	for id: String in ways:
		if along(ways[id], p.x, p.y).x < by + (2.6 if id == "road" else 1.5):
			return true
	return false


## Where beds of rock may show (EraLedges): on the steep of the hills, and not
## where anybody walks.
func ledge_room(p: Vector2) -> float:
	var r := smoothstep(26.0, 40.0, p.distance_to(HOLLOW)) * smoothstep(60.0, 74.0, p.distance_to(WELL + Vector2(0, 20))) * smoothstep(20.0, 30.0, p.distance_to(SPRING))
	if _by_way.has(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))):
		for id: String in ways:
			r *= smoothstep(2.0, 6.0, along(ways[id], p.x, p.y).x)
	return r


## The lake, far below: the one water everybody sees.
func water() -> void:
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	var pm := PlaneMesh.new()
	pm.size = Vector2(4300, 9000)
	lake.mesh = pm
	lake.position = Vector3(SHORE - 260.0 + 2150.0, LAKE_Y, 600)
	lake.material_override = EraWater.lake()
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
