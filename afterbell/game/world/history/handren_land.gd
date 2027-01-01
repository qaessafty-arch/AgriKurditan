class_name HandrenLand
extends EraLand
## Mount Handren over the plain of Diana, for the chapter "Mount Handren"
## (docs/HISTORY.md).
##
## From the accounts of 1966 and from the mountain as it is: Handren and Zozik
## stand with a valley between them, Handren the higher and wooded in many
## places. The army camped in the valley and left the heights. The slope the
## player walks is one side of that valley, made a good deal smaller and in
## steps, so that it can be climbed in minutes; the two side valleys in it are
## those that fighters are said to have lain in. The village on its lower step and the
## street of Rawanduz in the far corner are put here for the story: the real
## town lies some hours' walk away.
## x runs east, z runs south, up Handren.

const VALLEY: Array[Vector3] = [Vector3(-900, 50, -120), Vector3(-512, 56, -150), Vector3(-300, 58, -156), Vector3(-120, 60, -134), Vector3(40, 63, -124), Vector3(200, 67, -140), Vector3(360, 73, -172), Vector3(512, 80, -182), Vector3(900, 100, -240)]
## Metres up Handren from the valley's middle, and the height won: two steps
## to walk along, and a third with the cave.
const UP: Array[Vector2] = [Vector2(0, 0), Vector2(46, 3), Vector2(100, 22), Vector2(160, 52), Vector2(196, 66), Vector2(222, 68), Vector2(262, 88), Vector2(300, 112), Vector2(334, 115), Vector2(384, 146), Vector2(416, 166), Vector2(446, 168), Vector2(520, 218), Vector2(640, 306), Vector2(900, 520)]
const ZOZIK: Array[Vector2] = [Vector2(0, 0), Vector2(46, 3), Vector2(96, 22), Vector2(170, 74), Vector2(270, 150), Vector2(400, 236), Vector2(700, 380)]
## The side valleys: the line of each bed, from its head down.
const GULLIES: Array[PackedVector2Array] = [
	[Vector2(-96, 262), Vector2(-84, 200), Vector2(-70, 140), Vector2(-76, 80), Vector2(-60, 10)],
	[Vector2(188, 256), Vector2(176, 190), Vector2(160, 130), Vector2(150, 70), Vector2(160, 8)]]
const VILLAGE := Vector2(-322, 60)
const TOWN := Vector2(-404, 404)
const FRONT := Vector2(30, 190)
const CAVE := Vector2(52, 312)
const OUTPOST := Vector2(66, 78)
const CAMP := Vector2(64, -96)
const HEAD_TENT := Vector2(128, -112)

const MULE_PATH: Array[Vector2] = [Vector2(-300, 62), Vector2(-246, 70), Vector2(-196, 92), Vector2(-160, 122), Vector2(-134, 150), Vector2(-104, 176), Vector2(-66, 184), Vector2(-20, 188), Vector2(30, 192), Vector2(92, 190), Vector2(134, 184)]
const CAVE_PATH: Array[Vector2] = [Vector2(60, 192), Vector2(98, 222), Vector2(108, 246), Vector2(70, 258), Vector2(24, 274), Vector2(18, 296), Vector2(46, 304)]
const DOWN_PATH: Array[Vector2] = [Vector2(4, 184), Vector2(-20, 150), Vector2(16, 122), Vector2(44, 96), Vector2(66, 78), Vector2(92, 50), Vector2(70, 14), Vector2(56, -30), Vector2(60, -80)]
const ARMY_ROAD: Array[Vector2] = [Vector2(-512, -128), Vector2(-300, -136), Vector2(-120, -112), Vector2(40, -104), Vector2(200, -120), Vector2(360, -150), Vector2(512, -160)]
const VILLAGE_ROAD: Array[Vector2] = [Vector2(-322, 60), Vector2(-344, 24), Vector2(-318, -20), Vector2(-330, -70), Vector2(-316, -134)]
const TOWN_ROAD: Array[Vector2] = [Vector2(-404, 440), Vector2(-404, 404), Vector2(-406, 366), Vector2(-420, 336)]

const RIDGES := [[260.0, 1750.0, 900.0, 2600.0, 900.0], [-200.0, -1650.0, 520.0, 2300.0, 800.0], [2700.0, 300.0, 700.0, 2300.0, 900.0], [-2600.0, 500.0, 620.0, 2500.0, 900.0], [-900.0, -3300.0, 760.0, 3200.0, 1000.0]]

static var _fine: FastNoiseLite
static var _range: FastNoiseLite
static var _broken: FastNoiseLite

var valley := PackedVector3Array(VALLEY)
var ways := {}                      ## name -> line
var _ways: Array = []               ## [line, half its width, how far its cutting reaches]
var _by_way := {}


func _init() -> void:
	name = "HandrenLand"
	if _fine == null:
		_fine = _noise(1966, 1.0 / 58.0, 4)
		_range = _noise(1961, 1.0 / 2700.0, 4)
		_broken = _noise(1967, 1.0 / 19.0, 2)
	for w: Array in [["mule", MULE_PATH, 1.5, 4.6, 3], ["cave", CAVE_PATH, 1.3, 4.0, 2], ["down", DOWN_PATH, 1.4, 4.2, 2], ["army", ARMY_ROAD, 3.0, 8.0, 4], ["village", VILLAGE_ROAD, 2.0, 6.0, 4], ["town", TOWN_ROAD, 3.6, 8.0, 3]]:
		var at: Array[Vector2] = []
		at.assign(w[1])
		ways[w[0]] = laid(at, w[4], _wild)
		_ways.append([ways[w[0]], w[2], w[3]])
	for w in _ways.size():
		var line: PackedVector3Array = _ways[w][0]
		for i in line.size() - 1:
			for k in 3:
				var q := line[i].lerp(line[i + 1], k / 2.0)
				for c: int in 9:
					var key := Vector2i(floori(q.x / 32.0) + c % 3 - 1, floori(q.z / 32.0) + c / 3 - 1)
					if not _by_way.has(key):
						_by_way[key] = []
					if not (_by_way[key] as Array).has(w):
						(_by_way[key] as Array).append(w)


static func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


static func risen(by: Array[Vector2], far: float) -> float:
	for i in by.size() - 1:
		if far < by[i + 1].x:
			var t := clampf((far - by[i].x) / (by[i + 1].x - by[i].x), 0.0, 1.0)
			return lerpf(by[i].y, by[i + 1].y, lerpf(t, t * t * (3.0 - 2.0 * t), 0.55))
	return by[-1].y


func shape(x: float, z: float) -> float:
	var y := _wild(x, z)
	if absf(x) < 540.0 and absf(z) < 540.0:
		for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
			var on := along(_ways[w][0], x, z)
			if on.x < float(_ways[w][2]):
				y = lerpf(on.y, y, smoothstep(float(_ways[w][1]), float(_ways[w][2]), on.x))
	return maxf(y, 0.02)


func _wild(x: float, z: float) -> float:
	var f := _fine.get_noise_2d(x, z)
	var rock := _broken.get_noise_2d(x, z)
	var v := along(valley, x, z)
	var south := z > valley_z(x)
	# the steps are not ruled across the mountain: they rise and sink, and lean
	var far := v.x + 13.0 * _fine.get_noise_2d(x * 0.5 + 400.0, 7.0) + 5.0 * f
	var y := v.y + risen(UP if south else ZOZIK, far)
	var rough := smoothstep(60.0, 150.0, v.x)
	y += rough * (2.6 * f + 1.1 * rock) + 0.5 * f
	# ribs of rock running down the slope
	y += rough * 5.0 * maxf(0.0, sin(x * 0.045 + 2.0 * f) - 0.55) * smoothstep(90.0, 160.0, v.x)
	var out := maxf(absf(x), absf(z))
	var away := smoothstep(430.0, 2300.0, out)
	var ridge := 1.0 - absf(_range.get_noise_2d(x, z)) * 2.4
	y += away * (30.0 + 260.0 * maxf(ridge, 0.0) * maxf(ridge, 0.0))
	for m: Array in RIDGES:
		var q := Vector2(x - m[0], z - m[1]).rotated(-0.28)
		var over := maxf(0.0, 1.0 - Vector2(q.x / float(m[3]), q.y / float(m[4])).length())
		if over > 0.0:
			y += float(m[2]) * smoothstep(0.0, 0.85, over) * (0.66 + 0.5 * ridge * ridge + 0.10 * f + 0.10 * sin(q.x * 0.006 + m[0]))
	for g: PackedVector2Array in GULLIES:
		y -= _gully(g, x, z, rock)
	var p := Vector2(x, z)
	for q: Array in [[VILLAGE, 124.5, 30.0, 58.0], [TOWN, 238.0, 46.0, 104.0], [OUTPOST, 128.0, 9.0, 20.0], [CAVE, 230.0, 8.0, 20.0]]:
		var d := p.distance_to(q[0])
		if d < float(q[3]):
			y = lerpf(float(q[1]) + (p.y - (q[0] as Vector2).y) * 0.05, y, smoothstep(float(q[2]), float(q[3]), d))
	# where the army camped: level enough for tents
	var c := Vector2((x - CAMP.x) * 0.55, z - CAMP.y).length()
	return lerpf(v.y + 2.2 + (z - CAMP.y) * 0.02, y, smoothstep(26.0, 60.0, c))


static func valley_z(x: float) -> float:
	for i in VALLEY.size() - 1:
		if x < VALLEY[i + 1].x:
			return lerpf(VALLEY[i].z, VALLEY[i + 1].z, clampf((x - VALLEY[i].x) / (VALLEY[i + 1].x - VALLEY[i].x), 0.0, 1.0))
	return VALLEY[-1].z


## How far down a side valley is cut there: deep in the middle, nothing at its ends.
func _gully(g: PackedVector2Array, x: float, z: float, rock: float) -> float:
	var p := Vector2(x, z)
	var least := INF
	var share := 0.0
	for i in g.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, g[i], g[i + 1])
		var d := q.distance_to(p)
		if d < least:
			least = d
			share = (i + g[i].distance_to(q) / g[i].distance_to(g[i + 1])) / (g.size() - 1)
	if least > 26.0:
		return 0.0
	var deep := 12.0 * smoothstep(0.0, 0.28, share) * smoothstep(1.0, 0.72, share)
	return deep * (1.0 - smoothstep(3.0, 21.0 + rock * 4.0, least))


## 0..1: how far inside one of the side valleys.
func in_gully(x: float, z: float) -> float:
	var most := 0.0
	for g: PackedVector2Array in GULLIES:
		most = maxf(most, _gully(g, x, z, 0.0) / 12.0)
	return most


func paint(x: float, z: float) -> Color:
	var c := Color(0, 0, 0)
	for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var wide := float(_ways[w][1])
		c.r = maxf(c.r, 1.0 - smoothstep(wide * 0.7, wide * 2.1, along(_ways[w][0], x, z).x))
	var p := Vector2(x, z)
	for q: Array in [[VILLAGE, 14.0, 40.0], [TOWN, 30.0, 52.0], [OUTPOST, 6.0, 13.0], [CAVE, 6.0, 13.0], [HEAD_TENT, 12.0, 26.0]]:
		c.g = maxf(c.g, 1.0 - smoothstep(float(q[1]), float(q[2]), p.distance_to(q[0])))
	c.g = maxf(c.g, 0.7 * (1.0 - smoothstep(24.0, 52.0, Vector2((x - CAMP.x) * 0.55, z - CAMP.y).length())))
	c.b = 0.8 * (1.0 - smoothstep(3.0, 8.0, along(valley, x, z).x))
	return c


## Where ledges of rock may lie: not on a path, not where people live or fight.
func ledge_room(p: Vector2) -> float:
	var r := 1.0
	for q: Array in [[VILLAGE, 44.0], [TOWN, 70.0], [CAVE, 12.0], [OUTPOST, 14.0], [HEAD_TENT, 20.0]]:
		r *= smoothstep(float(q[1]), float(q[1]) + 7.0, p.distance_to(q[0]))
	for w: int in _by_way.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):
		var wide := float(_ways[w][2])
		r *= smoothstep(wide - 1.0, wide + 2.5, along(_ways[w][0], p.x, p.y).x)
	return r


## The valley's stream.
func water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var run := 0.0
	for i in range(1, valley.size() - 2):
		var n := maxi(1, int(valley[i].distance_to(valley[i + 1]) / 12.0))
		for k in n + (1 if i == valley.size() - 3 else 0):
			var p := valley[i].lerp(valley[i + 1], float(k) / n)
			p.y = height(p.x, p.z) + 0.24
			var on := (valley[i + 1] - valley[i]).normalized()
			var side := Vector3(-on.z, 0, on.x).normalized()
			var row: Array = []
			for s in 5:
				var a := s / 2.0 - 1.0
				row.append([p + side * a * 2.6, Vector2(a * 2.6, run), 1.0 - absf(a)])
			rows.append(row)
			run += 12.0
	for i in rows.size() - 1:
		for k in 4:
			for v: Array in [rows[i][k], rows[i][k + 1], rows[i + 1][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(0, 0, 1, 1))
				st.set_uv(v[1])
				st.set_color(Color(clampf(float(v[2]) * 0.8, 0.0, 1.0), 0.10, 0.2))
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = st.commit()
	mi.material_override = EraWater.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
