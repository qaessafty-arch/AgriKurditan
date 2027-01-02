class_name RawanduzLand
extends EraLand
## Rawanduz and its gorges, for the chapter "The Emir of Rawanduz"
## (docs/HISTORY.md).
##
## From a survey of 1888 and from the place as it still is: the town stands on
## the end of a spur between two deep, narrow gorges that meet below it. The
## ground falls from the gardens above to the river. A wooden bridge crosses
## the greater gorge under the town's west side, and a paved road climbs from
## it in bends cut out of the cliff to a gateway. A lesser bridge crosses the
## other gorge near the river. A square fort stands on a hill to the north.
##
## Made smaller to be walked: the fort is a quarter as far as it was, the
## gorges are about half as deep, and the mountains stand nearer. The village
## of the chapter's middle lies in a hollow in the far corner; no village
## stood there, and the ones the army struck were days away.
## x runs east, z runs south.

const TIP := 57.0                   ## the town's ground at the end of the spur
const HEAD := 80.0                  ## and at its upper edge
const BRIDGE_Y := 40.0
const EAST_Y := 46.0
## The beds of the two gorges: (x, height, z), downstream.
const GREAT: Array[Vector3] = [
	Vector3(760, 22, -270), Vector3(512, 18, -262), Vector3(330, 15, -232), Vector3(205, 13.5, -246), Vector3(110, 12.5, -214), Vector3(20, 11.5, -205),
	Vector3(-52, 11, -168), Vector3(-90, 10.5, -104), Vector3(-101, 10, -40), Vector3(-98, 9.5, 10), Vector3(-112, 9, 70), Vector3(-132, 8.5, 140),
	Vector3(-190, 8, 226), Vector3(-262, 7.4, 262), Vector3(-340, 6.8, 232), Vector3(-430, 6.2, 214), Vector3(-512, 5.6, 238), Vector3(-820, 4, 260)]
const LESSER: Array[Vector3] = [
	Vector3(330, 88, 760), Vector3(270, 62, 512), Vector3(226, 47, 372), Vector3(176, 36, 250), Vector3(136, 27, 140), Vector3(122, 21, 40), Vector3(108, 16.5, -58),
	Vector3(76, 13.5, -146), Vector3(38, 11.8, -200)]
const WEST_BRIDGE := Vector2(-98, 6)
## Where one comes off the west bridge on the town's side.
const LANDING := Vector2(-85.5, 5)
const EAST_BRIDGE := Vector2(113, -24)
## The zigzag from the west bridge to the gateway, cut in the cliff: one even
## climb, and at its top as high as the street behind the gate.
const ZIGZAG: Array[Vector3] = [Vector3(-90, 40, 6), Vector3(-84, 40.5, 3), Vector3(-80, 51.0, -44), Vector3(-73, 52.8, -48), Vector3(-70, 62.7, -4), Vector3(-66, 68.6, 22), Vector3(-58, 71.8, 34), Vector3(-46, 74.6, 36)]
## The gorge road: from the bridge up the west bank, away to the plain.
const GORGE_ROAD: Array[Vector2] = [Vector2(-110, 6), Vector2(-124, 26), Vector2(-150, 74), Vector2(-176, 128), Vector2(-226, 158), Vector2(-300, 152), Vector2(-372, 146), Vector2(-512, 128)]
## Off it, north along the bank and up to the fort.
const FORT_ROAD: Array[Vector2] = [Vector2(-124, 26), Vector2(-140, -30), Vector2(-138, -96), Vector2(-112, -166), Vector2(-66, -222), Vector2(-20, -262), Vector2(34, -288), Vector2(52, -318), Vector2(30, -340)]
const EAST_ROAD: Array[Vector2] = [Vector2(125, -24), Vector2(160, -40), Vector2(214, -20), Vector2(300, 20), Vector2(512, 40)]
## The town's own spine: from the gateway up to the court and the gardens.
const HIGH_STREET: Array[Vector2] = [Vector2(-46, 36), Vector2(-20, 30), Vector2(6, 22), Vector2(10, 52), Vector2(18, 92), Vector2(30, 128), Vector2(56, 190), Vector2(92, 280)]
const LOW_STREET: Array[Vector2] = [Vector2(6, 22), Vector2(4, -20), Vector2(0, -62), Vector2(6, -104), Vector2(22, -132)]
const CROSS_STREET: Array[Vector2] = [Vector2(4, -20), Vector2(40, -22), Vector2(72, -20), Vector2(98, -24)]
const FORT := Vector2(28, -358)
const CAMP := Vector2(-268, -70)
const BATTERY := Vector2(-168, -34)
const VILLAGE := Vector2(-392, 392)
const COURT := Vector2(24, 146)

## Mountains to look at: middle, height, half their length and breadth.
const RIDGES := [[950.0, -1250.0, 640.0, 2700.0, 980.0], [2500.0, -100.0, 470.0, 2300.0, 900.0], [-2050.0, 520.0, 560.0, 2700.0, 960.0], [-900.0, -2900.0, 760.0, 3400.0, 1100.0], [300.0, 2700.0, 420.0, 2600.0, 1000.0]]

static var _fine: FastNoiseLite
static var _range: FastNoiseLite
static var _broken: FastNoiseLite

var great := PackedVector3Array(GREAT)
var lesser := PackedVector3Array(LESSER)
var zigzag := PackedVector3Array(ZIGZAG)
var gorge_road := PackedVector3Array()
var fort_road := PackedVector3Array()
var east_road := PackedVector3Array()
var streets: Array[PackedVector3Array] = []
var _spur := PackedVector2Array()
var _ways: Array = []               ## [line, half its width, how far its cutting reaches]
var _by_way := {}                   ## squares of 32 m -> which of _ways are near


func _init() -> void:
	name = "RawanduzLand"
	if _fine == null:
		_fine = _noise(1831, 1.0 / 52.0, 4)
		_range = _noise(1836, 1.0 / 2900.0, 4)
		_broken = _noise(1834, 1.0 / 17.0, 2)
	for p in GREAT:
		if p.x < 60.0 and p.z < 420.0 and p.x > -300.0:
			_spur.append(Vector2(p.x, p.z))
	_spur.append(Vector2(-300, 700))
	_spur.append(Vector2(330, 760))
	for p in LESSER:
		_spur.append(Vector2(p.x, p.z))
	gorge_road = laid(GORGE_ROAD, 4, _wild)
	fort_road = laid(FORT_ROAD, 4, _wild)
	east_road = laid(EAST_ROAD, 4, _wild)
	# a way starts at the height of what it leaves, and climbs as a mule can
	gorge_road = eased(gorge_road, {0: BRIDGE_Y, 1: BRIDGE_Y + 0.6}, 0.22)
	fort_road = eased(fort_road, {0: along(gorge_road, fort_road[0].x, fort_road[0].z).y}, 0.3)
	east_road = eased(east_road, {0: EAST_Y}, 0.4)
	for s: Array in [HIGH_STREET, LOW_STREET, CROSS_STREET]:
		var at: Array[Vector2] = []
		at.assign(s)
		streets.append(laid(at, 2, _wild))
	streets[2] = eased(streets[2], {streets[2].size() - 1: EAST_Y}, 0.35)
	_ways = [[zigzag, 2.4, 4.6], [gorge_road, 3.2, 10.0], [fort_road, 2.8, 9.0], [east_road, 2.8, 9.0]]
	for s in streets:
		_ways.append([s, 2.2, 6.0])
	for w in _ways.size():
		var line: PackedVector3Array = _ways[w][0]
		for i in line.size() - 1:
			for k in 5:
				var q := line[i].lerp(line[i + 1], k / 4.0)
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


func on_spur(x: float, z: float) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(x, z), _spur)


func shape(x: float, z: float) -> float:
	var y := _wild(x, z)
	if absf(x) < 540.0 and absf(z) < 540.0:
		y = _cut(x, z, y)
		y = _levelled(x, z, y)
	return maxf(y, 0.02)


## The land before anyone built or cut a road on it.
func _wild(x: float, z: float) -> float:
	var f := _fine.get_noise_2d(x, z)
	var out := maxf(absf(x), absf(z))
	var far := smoothstep(430.0, 2300.0, out)
	var g := along(great, x, z)
	var l := along(lesser, x, z)
	# the benches above the gorges, rising to the mountains
	var y := 62.0 + minf(g.x, 700.0) * 0.10 + 3.2 * f
	if on_spur(x, z):
		y = lerpf(TIP, HEAD, smoothstep(-150.0, 110.0, z)) + maxf(0.0, z - 110.0) * 0.14 + 1.3 * f
		# a back to it: highest along the middle, easing to both rims
		y -= 5.0 * smoothstep(60.0, 20.0, minf(g.x, l.x))
	elif x > -30.0:
		# the eastern bench, running into the western one north of the town
		y = lerpf(y, 66.0 + minf(l.x, 700.0) * 0.12 + minf(g.x, 300.0) * 0.03 + 3.2 * f, smoothstep(-30.0, 110.0, x))
	var ridge := 1.0 - absf(_range.get_noise_2d(x, z)) * 2.4
	y += far * (40.0 + 430.0 * maxf(ridge, 0.0) * maxf(ridge, 0.0)) + smoothstep(300.0, 900.0, out) * 46.0 * f
	# long ridges lying as the Zagros lies, north-west to south-east: Handren over
	# the town, Zozik across the eastern gorge, Korek and Bradost to the west
	for m: Array in RIDGES:
		var q := Vector2(x - m[0], z - m[1]).rotated(-0.62)
		var over := maxf(0.0, 1.0 - Vector2(q.x / float(m[3]), q.y / float(m[4])).length())
		if over > 0.0:
			y += float(m[2]) * smoothstep(0.0, 0.85, over) * (0.66 + 0.5 * ridge * ridge + 0.10 * f + 0.10 * sin(q.x * 0.006 + m[0]))
	# the fort's hill, and the hollow of the village
	var h := Vector2(x, z).distance_to(FORT)
	y += 30.0 * smoothstep(104.0, 26.0, h)
	var v := Vector2(x, z).distance_to(VILLAGE)
	y = lerpf(56.0 + 1.5 * f, y, smoothstep(58.0, 128.0, v))
	# the gorges: sheer below, broken above; narrow where the bridges are
	var narrow := smoothstep(16.0, 60.0, Vector2(x, z).distance_to(WEST_BRIDGE))
	var rock := _broken.get_noise_2d(x, z)
	y = _gorge(y, g, lerpf(3.2, 7.5, narrow), lerpf(6.4, 3.3, narrow), 30.0, rock)
	y = _gorge(y, l, lerpf(2.4, 4.2, smoothstep(14.0, 50.0, Vector2(x, z).distance_to(EAST_BRIDGE))), 4.0, 26.0, rock)
	return y


## `y` cut down to a gorge's walls: its bed `wide` metres each way, then up at
## `steep` for `sheer` metres, then easier to the rim.
func _gorge(y: float, at: Vector3, wide: float, steep: float, sheer: float, rock: float) -> float:
	if at.x > 150.0:
		return y
	var d := at.x + rock * 2.2
	var up := maxf(0.0, d - wide) * steep
	if up > sheer:
		up = sheer + (up - sheer) / steep * 0.92
	# ledges in the wall
	up += 1.1 * sin(up * 0.55 + rock * 3.0) * smoothstep(1.0, 6.0, up)
	return minf(y, at.y + up)


## The roads cut into the slopes: level across, falling along.
func _cut(x: float, z: float, y: float) -> float:
	for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var on := along(_ways[w][0], x, z)
		y = cut(y, on.y, on.x, float(_ways[w][1]), float(_ways[w][2]))
	return y


## Ground made level for building and camping.
func _levelled(x: float, z: float, y: float) -> float:
	var p := Vector2(x, z)
	y = lerpf(111.0, y, smoothstep(26.0, 52.0, p.distance_to(FORT)))
	y = lerpf(HEAD + 4.0, y, smoothstep(26.0, 40.0, p.distance_to(COURT)))
	y = lerpf(76.0 + (x - CAMP.x) * -0.02, y, smoothstep(46.0, 84.0, p.distance_to(CAMP)))
	y = lerpf(66.0, y, smoothstep(10.0, 20.0, p.distance_to(BATTERY)))
	y = lerpf(BRIDGE_Y + 0.2, y, smoothstep(7.2, 11.0, p.distance_to(LANDING)))
	y = lerpf(56.0, y, smoothstep(24.0, 56.0, p.distance_to(VILLAGE)))
	return y


func paint(x: float, z: float) -> Color:
	var c := Color(0, 0, 0)
	for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var wide := float(_ways[w][1])
		c.r = maxf(c.r, 1.0 - smoothstep(wide * 0.7, wide * 1.9, along(_ways[w][0], x, z).x))
	var p := Vector2(x, z)
	for q: Array in [[CAMP, 30.0, 66.0], [BATTERY, 8.0, 18.0], [VILLAGE, 18.0, 44.0], [FORT, 18.0, 30.0], [COURT, 24.0, 36.0]]:
		c.g = maxf(c.g, 1.0 - smoothstep(float(q[1]), float(q[2]), p.distance_to(q[0])))
	if on_spur(x, z) and z < 132.0 and z > -146.0:
		c.g = maxf(c.g, 0.85 * smoothstep(16.0, 30.0, minf(along(great, x, z).x, along(lesser, x, z).x)))
	var g := along(great, x, z)
	c.b = 0.7 * (1.0 - smoothstep(7.0, 14.0, g.x))
	return c


## Where the walls of the gorges may stand out in ledges: not on the ways cut
## into them, and not where a bridge rests.
func ledge_room(p: Vector2) -> float:
	var r := smoothstep(6.0, 13.0, p.distance_to(WEST_BRIDGE)) * smoothstep(6.0, 13.0, p.distance_to(EAST_BRIDGE))
	for w: int in _by_way.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):
		var wide := float(_ways[w][2])
		r *= smoothstep(wide - 1.0, wide + 2.5, along(_ways[w][0], p.x, p.y).x)
	return r


## The river of the great gorge, and the lesser one's stream.
func water() -> void:
	for r: Array in [[great, 9.0, "River", 1.5], [lesser, 4.6, "Stream", 0.9]]:
		var line: PackedVector3Array = r[0]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var run := 0.0
		var rows: Array = []
		for i in line.size() - 1:
			var n := maxi(1, int(line[i].distance_to(line[i + 1]) / 14.0))
			for k in n + (1 if i == line.size() - 2 else 0):
				var p := line[i].lerp(line[i + 1], float(k) / n)
				var on := (line[i + 1] - line[i]).normalized()
				if k == 0 and i > 0:
					on = (line[i + 1] - line[i - 1]).normalized()
				var side := Vector3(-on.z, 0, on.x).normalized()
				var row: Array = []
				for s in 5:
					var a := s / 2.0 - 1.0
					row.append([p + side * a * float(r[1]) + Vector3.UP * float(r[3]), Vector2(a * float(r[1]), run), 1.0 - absf(a)])
				rows.append(row)
				run += 14.0
		for i in rows.size() - 1:
			for k in 4:
				for v: Array in [rows[i][k], rows[i][k + 1], rows[i + 1][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]:
					st.set_normal(Vector3.UP)
					st.set_tangent(Plane(0, 0, 1, 1))
					st.set_uv(v[1])
					st.set_color(Color(clampf(float(v[2]) * 0.8, 0.0, 1.0), 0.10, 0.2))
					st.add_vertex(v[0])
		var mi := MeshInstance3D.new()
		mi.name = r[2]
		mi.mesh = st.commit()
		mi.material_override = EraWater.material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
