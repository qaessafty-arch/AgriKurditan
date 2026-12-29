class_name DimdimLand
extends EraLand
## Mount Dimdim and the ground round it, for the chapter "The Fortress of
## Dimdim" (docs/HISTORY.md).
##
## From the sources: one long, narrow rock between the Baranduz river and the
## Qasimlu valley, sheer along its length, to be come at only from its two
## ends; a high eastern part and a lower western one; a narrow path up to the
## south gate; Lake Urmia to the east, the frontier mountains to the west.
##
## Made smaller to be walked: the real mountain stands several hundred metres
## over the valley, this one TOP metres, and the lake is far nearer than it is.
## x runs east, z runs south.

const TOP := 122.0                  ## the main castle's ground
const LOW := 106.0                  ## the lower castle's
const FLOOR := 8.0                  ## the valley
const RIVER_Y := 5.2                ## the water of the Baranduz
const RIVER_WIDE := 15.0
const LAKE_Y := 3.0
const SHORE := 880.0                ## east of this lies the lake
## The path from the village up to the south gate (x, z). Its heights are the
## slope's own (_laid), but for the last part, a ramp along the cliff's foot.
const PATH: Array[Vector2] = [
	Vector2(112, 326), Vector2(62, 292), Vector2(-66, 262), Vector2(-98, 246), Vector2(-72, 228),
	Vector2(68, 202), Vector2(102, 186), Vector2(74, 168), Vector2(-62, 142), Vector2(-104, 122), Vector2(-96, 100), Vector2(-66, 88)]
const RAMP: Array[Vector3] = [Vector3(-20, 95, 74), Vector3(20, 107, 62), Vector3(46, 116.5, 50), Vector3(53, 121, 41), Vector3(52, 122, 30)]
## The way up the eastern end, from the besiegers' camp to the outer tower.
const EAST_WAY: Array[Vector2] = [
	Vector2(480, 128), Vector2(420, 96), Vector2(372, 58), Vector2(330, 26), Vector2(290, 6), Vector2(250, -2), Vector2(214, 0), Vector2(186, 0)]
## The road out of the valley, east along the foot and away by the lake.
const ROAD: Array[Vector2] = [
	Vector2(-490, 372), Vector2(-300, 354), Vector2(-120, 346), Vector2(60, 354), Vector2(200, 332), Vector2(330, 274), Vector2(490, 232)]
const VILLAGE := Vector2(126, 356)
const CAMP := Vector2(372, 96)
const BATTERY := Vector2(262, -2)
const FIELDS := Vector2(-150, 392)

static var _big: FastNoiseLite
static var _fine: FastNoiseLite
static var _range: FastNoiseLite

var path := PackedVector3Array()
var east_way := PackedVector3Array()
var road := PackedVector3Array()
var _by_way := {}                   ## squares of 32 m with a way in or beside them


func _init() -> void:
	name = "DimdimLand"
	if _big == null:
		_big = FastNoiseLite.new()
		_big.seed = 1609
		_big.frequency = 1.0 / 900.0
		_big.fractal_octaves = 5
		_fine = FastNoiseLite.new()
		_fine.seed = 1610
		_fine.frequency = 1.0 / 46.0
		_fine.fractal_octaves = 4
		_range = FastNoiseLite.new()
		_range.seed = 1609
		_range.frequency = 1.0 / 1500.0
		_range.fractal_octaves = 3
	path = _laid(PATH, 3)
	path.append_array(PackedVector3Array(RAMP))
	east_way = _laid(EAST_WAY, 5)
	road = _laid(ROAD, 4)
	for w: PackedVector3Array in [path, east_way, road]:
		for q in w:
			for i: int in [-1, 0, 1]:
				for j: int in [-1, 0, 1]:
					_by_way[Vector2i(floori(q.x / 32.0) + i, floori(q.z / 32.0) + j)] = true


## A way laid on the land as it is: its heights every 9 m, each the mean of
## its neighbours', so it climbs evenly and neither floats nor digs.
func _laid(at: Array[Vector2], mean: int) -> PackedVector3Array:
	var raw := PackedVector3Array()
	for i in at.size() - 1:
		var n := maxi(1, roundi(at[i].distance_to(at[i + 1]) / 9.0))
		for k in n:
			var p := at[i].lerp(at[i + 1], float(k) / n)
			raw.append(Vector3(p.x, _wild(p.x, p.y), p.y))
	var e := at[-1]
	raw.append(Vector3(e.x, _wild(e.x, e.y), e.y))
	var out := raw.duplicate()
	for i in raw.size():
		var sum := 0.0
		var count := 0
		var by := mini(mean, mini(i, raw.size() - 1 - i))
		for k in range(i - by, i + by + 1):
			sum += raw[k].y
			count += 1
		out[i].y = sum / count
	return out


## The river's middle, z at an x.
static func river_z(x: float) -> float:
	return -262.0 + 34.0 * sin(x / 170.0) + 13.0 * sin(x / 61.0 + 1.0)


## The crest: its height, and half its width, at an x. No rock: [-1, 0].
static func crest(x: float) -> Vector2:
	var y := lerpf(LOW, TOP, smoothstep(-66.0, -4.0, x))
	# the spring's hollow, under the western end
	y -= 11.0 * smoothstep(-128.0, -148.0, x)
	# the ends run down to the country, the only ways a crowd can come up
	y -= maxf(0.0, x - 214.0) * 0.52 + maxf(0.0, x - 214.0) * maxf(0.0, x - 214.0) * 0.0004
	y -= maxf(0.0, -x - 178.0) * 0.62
	var wide := 31.0 + 9.0 * smoothstep(-20.0, 20.0, x) * smoothstep(158.0, 120.0, x) - 13.0 * smoothstep(140.0, 178.0, x) - 5.0 * smoothstep(-120.0, -150.0, x)
	return Vector2(y, wide)


static func on_top(x: float, z: float) -> bool:
	return x > -170.0 and x < 206.0 and absf(z) < crest(x).y


func shape(x: float, z: float) -> float:
	var y := _wild(x, z)
	if absf(x) < 560.0 and absf(z) < 440.0:
		y = _ways(x, z, y)
	return maxf(y, 0.02)


## The land before anyone cut a path into it.
func _wild(x: float, z: float) -> float:
	var f := _fine.get_noise_2d(x, z)
	var b := _big.get_noise_2d(x, z)
	# the valley floor, and the hills that close it
	var south := smoothstep(430.0, 1500.0, z)
	var north := smoothstep(-330.0, -1300.0, z)
	var west := smoothstep(-420.0, -2100.0, x)
	var away := maxf(maxf(south * smoothstep(1700.0, 300.0, x), north * smoothstep(1500.0, 200.0, x)), west)
	var far := smoothstep(900.0, 2200.0, maxf(absf(x), absf(z)))
	b = lerpf(b, _range.get_noise_2d(x, z), far)
	f *= 1.0 - far
	var ridged := 1.0 - absf(b) * 1.7
	var y := FLOOR + 2.2 * f + 5.0 * b + away * (120.0 + 420.0 * maxf(ridged, 0.0) + 26.0 * f)
	y += smoothstep(-1500.0, -5200.0, x) * (260.0 + 700.0 * maxf(0.0, ridged)) # the frontier range
	# down to the lake
	var shore := smoothstep(SHORE - 330.0, SHORE + 240.0, x)
	y = lerpf(y, LAKE_Y - 3.0, shore * (1.0 - smoothstep(5200.0, 6600.0, x)))
	y += smoothstep(5400.0, 7000.0, x) * 330.0 * maxf(0.2, ridged)   # hills over the water
	# the river's bed
	var rd := absf(z - river_z(x))
	var broad := 60.0 * smoothstep(-2200.0, -1100.0, x) * smoothstep(half - 40.0, half + 20.0, absf(x))      # the far ring is too coarse for a narrow bed
	if rd < 140.0 and x > -2200.0 and x < SHORE:
		y = lerpf(maxf(RIVER_Y - 1.9 + 0.5 * f, 0.5), y, smoothstep(RIVER_WIDE * 0.42 + broad * 0.6, RIVER_WIDE * 0.5 + 15.0 + broad, rd))
	# the rock
	if absf(x) < 620.0 and absf(z) < 420.0:
		y = maxf(y, _rock(x, z, f))
	return y


func _rock(x: float, z: float, f: float) -> float:
	var c := crest(x)
	var out := absf(z) - c.y - f * 3.4 - 3.5 * sin(x / 19.0 + signf(z) * 1.7)
	var top := c.x + f * 0.5
	if out <= 0.0:
		return top
	var face := 62.0 if z < 0.0 else 23.0      # the north side is the sheer one
	face *= smoothstep(330.0, 170.0, x) * smoothstep(-300.0, -170.0, x)
	var deep := face / 1.0 / 3.4
	var cliff := minf(out / maxf(deep, 0.5), 1.0)
	# ledges in the rock
	var step := cliff + 0.05 * sin(cliff * 19.0 + x * 0.05)
	var y := top - face * clampf(step, 0.0, 1.0)
	var on := maxf(0.0, out - deep)
	# the scree below it, easing out into the valley
	return y - on * 0.50 + minf(on, 440.0) * minf(on, 440.0) * 0.00054 + f * 2.4 * minf(1.0, on / 20.0)


## Cuts the ways into the slope: level across, falling along.
func _ways(x: float, z: float, y: float) -> float:
	for w: Array in [] if not _by_way.has(Vector2i(floori(x / 32.0), floori(z / 32.0))) else [[path, 2.8, 9.0], [east_way, 5.0, 17.0], [road, 3.6, 12.0]]:
		var on := along(w[0], x, z)
		if on.x < float(w[2]):
			y = lerpf(on.y, y, smoothstep(float(w[1]), float(w[2]), on.x))
	# levelled ground: the village, the camp
	var v := Vector2(x, z).distance_to(VILLAGE)
	y = lerpf(11.0, y, smoothstep(34.0, 62.0, v))
	var k := Vector2(x, z).distance_to(CAMP)
	y = lerpf(13.0 + (x - CAMP.x) * -0.02, y, smoothstep(40.0, 74.0, k))
	var g := Vector2(x, z).distance_to(BATTERY)
	y = lerpf(crest(BATTERY.x).x + 0.4, y, smoothstep(12.0, 21.0, g))
	return y


func paint(x: float, z: float) -> Color:
	var c := Color(0, 0, 0)
	if _by_way.has(Vector2i(floori(x / 32.0), floori(z / 32.0))):
		c.r = 1.0 - smoothstep(1.6, 4.4, along(path, x, z).x)
		c.r = maxf(c.r, 1.0 - smoothstep(2.6, 7.0, along(east_way, x, z).x))
		c.r = maxf(c.r, 1.0 - smoothstep(2.2, 5.6, along(road, x, z).x))
	var p := Vector2(x, z)
	c.g = 1.0 - smoothstep(20.0, 48.0, p.distance_to(VILLAGE))
	c.g = maxf(c.g, 1.0 - smoothstep(26.0, 62.0, p.distance_to(CAMP)))
	c.g = maxf(c.g, 1.0 - smoothstep(9.0, 20.0, p.distance_to(BATTERY)))
	if on_top(x, z):
		c.g = maxf(c.g, 0.75)
		c.b = 0.25
	var rd := absf(z - river_z(x))
	c.b = maxf(c.b, 0.6 * (1.0 - smoothstep(RIVER_WIDE * 0.4, RIVER_WIDE * 0.5 + 9.0, rd)))
	return c


## The Baranduz and the lake.
func water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := RIVER_WIDE * 0.5 + 8.0
	var from := -half * 1.6
	var n := 110
	for i in n:
		var x0 := from + (SHORE + 60.0 - from) * i / n
		var x1 := from + (SHORE + 60.0 - from) * (i + 1) / n
		var q: Array = []
		for x: float in [x0, x1]:
			for k in 5:
				var s := (k / 2.0 - 1.0)
				q.append([Vector3(x, RIVER_Y, river_z(x) + s * w), Vector2(s * w, x), 1.0 - absf(s)])
		for k in 4:
			for v: int in [k, k + 5, k + 1, k + 1, k + 5, k + 6]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(0, 0, 1, 1))
				st.set_uv(q[v][1])
				st.set_color(Color(clampf(float(q[v][2]) * 0.8, 0.0, 1.0), 0.04, 0.2))
				st.add_vertex(q[v][0])
	var mat := EraWater.material()
	var mi := MeshInstance3D.new()
	mi.name = "Baranduz"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	var pm := PlaneMesh.new()
	pm.size = Vector2(6400, 14000)
	lake.mesh = pm
	lake.position = Vector3(SHORE - 120.0 + 3200.0, LAKE_Y, 0)
	lake.material_override = EraWater.lake()
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
