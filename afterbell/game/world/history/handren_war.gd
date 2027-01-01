class_name HandrenWar
extends Node3D
## The mountain's own part in the chapter: walls of loose stone on the middle
## step, the cave with the stores above it, the army's outpost on a shoulder
## below, and its camp in the valley (docs/HISTORY.md).
##
## From an officer's memoir: the camp stood in the valley with the heights left
## open, the tents close together, water brought in cars. From the
## other side: fighters lay in the side valleys and in caves, food came on
## mules by night. How each wall ran is made up for the game.

const TIMBER := HandrenHomes.TIMBER
const F := HandrenLand.FRONT
const CAVE := HandrenLand.CAVE
const O := HandrenLand.OUTPOST
const CAMP := HandrenLand.CAMP
const HEAD := HandrenLand.HEAD_TENT
## Walls to lie behind, each a run of points, on the step's outer edge.
const WALLS := [
	[Vector2(-34, 171), Vector2(-29, 167.5), Vector2(-23, 167)],
	[Vector2(-12, 170), Vector2(-7, 167), Vector2(-1, 166.5), Vector2(4, 168.5)],
	[Vector2(18, 168), Vector2(24, 165.5), Vector2(31, 165.5), Vector2(37, 168)],
	[Vector2(50, 169), Vector2(56, 167), Vector2(62, 168)],
	[Vector2(78, 171), Vector2(84, 169), Vector2(90, 171.5)],
	[Vector2(20, 183), Vector2(27, 181.5), Vector2(34, 183)],
	[Vector2(-20, 183), Vector2(-14, 181.5), Vector2(-8, 183)]]
## Where one lies on the way up and down: short walls and heaps.
const BITS := [Vector2(-22, 140), Vector2(-6, 150), Vector2(12, 138), Vector2(30, 146), Vector2(44, 134), Vector2(20, 120), Vector2(-14, 124), Vector2(54, 118), Vector2(36, 108), Vector2(8, 106), Vector2(74, 126), Vector2(62, 100), Vector2(84, 104), Vector2(48, 92), Vector2(88, 62), Vector2(70, 40), Vector2(52, 24), Vector2(84, 20), Vector2(60, 0), Vector2(78, -8), Vector2(44, -4), Vector2(66, -26), Vector2(48, -34), Vector2(84, -36)]

var land: HandrenLand
var spots := {}
var army: Node3D                       ## outpost and camp, while the army is there
var truce: Node3D                      ## the two cars with white cloths
var left: Node3D                       ## what lies about when it has gone


func _init(l: HandrenLand) -> void:
	land = l
	name = "War"


func build() -> void:
	_walls()
	_cave()
	await LoadPacer.breathe()
	army = _group("Army")
	truce = _group("Truce")
	left = _group("Left")
	_outpost()
	_camp()
	await LoadPacer.breathe()
	_head_tent()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 110.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at(p)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


func solid(parent: Node3D, p: Vector2, size: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = Vector3(0, size.y * 0.5, 0)
	body.position = at(p)
	body.rotation.y = yaw
	body.add_child(cs)
	parent.add_child(body)


# --- walls of loose stone ----------------------------------------------------------

## Stones laid without earth, chest high to somebody who kneels, a gap here
## and there to fire through.
func loose_wall(m: EraMason, line: Array, high := 0.98) -> void:
	loose_wall_of(m, land, line, high)


## The same on any chapter's land.
static func loose_wall_of(m: EraMason, land: EraLand, line: Array, high := 0.98) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 0.62))
		var yaw := atan2((b - a).x, (b - a).y)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var y := land.height(p.x, p.y)
			var wild := sin(p.x * 3.1 + p.y * 1.7)
			var h := high * (0.92 + 0.12 * wild) - (0.34 if posmod(k + i * 3, 5) == 3 else 0.0)
			# two or three stones on one another, none like the next
			var up := y - 0.18
			var left_h := h + 0.18
			while left_h > 0.05:
				var one := minf(left_h, 0.30 + 0.09 * sin(up * 7.0 + k * 2.3))
				m.box("stone", Vector3(p.x + 0.05 * sin(up * 9.0 + k), up + one * 0.5, p.y + 0.05 * cos(up * 8.0 + k)), Vector3(0.52 + 0.10 * sin(k * 1.9 + up * 5.0), one, a.distance_to(b) / n + 0.07 * sin(up * 11.0 + k * 3.0) + 0.05), yaw + 0.13 * sin(up * 13.0 + k * 1.3), false, Color.WHITE * (0.94 + 0.10 * sin(k * 2.7 + up * 6.0)))
				up += one
				left_h -= one
		var mid := (a + b) * 0.5
		var low := minf(land.height(a.x, a.y), land.height(b.x, b.y))
		var top := maxf(land.height(a.x, a.y), land.height(b.x, b.y)) + high * 0.94
		var s := BoxShape3D.new()
		s.size = Vector3(0.55, top - low + 0.4, a.distance_to(b) + 0.1)
		m._solid(s, Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, (top + low) * 0.5 - 0.2, mid.y)))


func _walls() -> void:
	for w in WALLS.size():
		var m := EraMason.new(self, "Wall%d" % w)
		m.seen = Settings.phone_value(110.0, 320.0)
		loose_wall(m, WALLS[w])
		m.done()
	var m := EraMason.new(self, "Bits")
	m.seen = Settings.phone_value(110.0, 260.0)
	for i in BITS.size():
		var p: Vector2 = BITS[i]
		var way := Vector2.from_angle(0.5 * sin(i * 2.1)) * (1.0 + 0.4 * sin(i * 1.3))
		loose_wall(m, [p - way, p + way], 0.86 + 0.12 * sin(i * 3.7))
	m.done()
	spots.front = at(F)
	spots.wall_left = at(Vector2(-4, 170.6))
	spots.wall_mid = at(Vector2(27, 168.4))
	spots.wall_right = at(Vector2(57, 170.4))
	spots.wall_far = at(Vector2(84, 172.4))
	spots.behind = at(Vector2(27, 185.6))
	spots.roll_1 = at(Vector2(12, 170.0))
	spots.lookout = at(Vector2(44, 170.0))


# --- the cave ------------------------------------------------------------------------

## A hollow under great blocks, a wall of stones across half its mouth; the
## stores inside it.
func _cave() -> void:
	var c := at(CAVE)
	var root := _group("Cave")
	for r: Array in [["namaqualand_boulder_04", -5.6, 1.5, 7.0, 0.4, 0.0], ["namaqualand_boulder_02", 5.8, 1.8, 7.6, 2.1, 0.0], ["namaqualand_boulder_04", 0.2, 5.8, 9.4, 3.3, 0.0], ["namaqualand_boulder_02", 0.0, 2.6, 12.0, 1.2, 2.55], ["rock_09", -7.8, -2.6, 3.4, 0.7, 0.0], ["boulder_01", 8.4, -2.2, 3.0, 1.9, 0.0]]:
		var mesh: Mesh = load(EraMason.ROCK % [r[0], r[0]])
		var a := mesh.get_aabb()
		var s: float = float(r[3]) / maxf(a.size.x, a.size.z)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var flat := Vector3(1.0, 1.0 if r[5] == 0.0 else 0.42, 1.0)
		mi.basis = Basis(Vector3.UP, r[4]).scaled(flat * s)
		mi.position = c + Vector3(r[1], float(r[5]) - (a.position.y + (a.size.y * 0.12 if r[5] == 0.0 else 0.0)) * s * flat.y, r[2])
		root.add_child(mi)
		mi.create_trimesh_collision()
	var m := EraMason.new(self, "CaveWork", Vector3.ZERO)
	m.seen = Settings.phone_value(70.0, 200.0)
	loose_wall(m, [CAVE + Vector2(-3.4, -2.8), CAVE + Vector2(-0.6, -3.2)], 1.15)
	m.done()
	for q: Array in [["grain_sack", -2.4, 2.2, 0.4], ["grain_sack", -1.9, 2.5, 1.4], ["grain_sack", -2.2, 1.6, 2.4], ["oil_tins", 2.4, 2.3, 0.3], ["cartridge_box", 1.6, 1.6, 0.5], ["cartridge_box", 1.0, 2.4, 1.6], ["rifles_leaning", 2.7, 0.6, -PI * 0.5], ["cot", -2.3, -0.7, 1.5], ["hearth", 0.4, -0.6, 0.0], ["water_jar", -0.7, 2.7, 0.0], ["wireless", 0.4, 2.9, PI]]:
		var t := thing(root, q[0], CAVE + Vector2(q[1], q[2]), q[3], 1.0, 45.0)
		if q[0] == "wireless":
			t.position.y += 0.02
	spots.cave = at(CAVE + Vector2(0.2, -4.6))
	spots.stores = at(CAVE + Vector2(0.8, 0.8))
	spots.cave_fire = at(CAVE + Vector2(0.4, -0.6))
	spots.cave_bed = at(CAVE + Vector2(-1.2, -0.7))


# --- the army --------------------------------------------------------------------------

func _outpost() -> void:
	for q: Array in [[Vector2(0, 7.4), 0.0], [Vector2(-2.6, 7.0), 0.25], [Vector2(2.7, 7.1), -0.22], [Vector2(-7.4, 3.0), 1.3], [Vector2(7.6, 3.2), -1.3], [Vector2(-7.6, 0.4), 1.6], [Vector2(7.8, 0.6), -1.6]]:
		thing(army, "sack_wall", O + q[0], q[1], 1.0, 160.0)
		solid(army, O + q[0], Vector3(2.2, 0.98, 0.42), q[1])
	for q: Array in [[Vector2(-3.4, -3.0), 0.3], [Vector2(3.6, -3.6), -0.2]]:
		thing(army, "army_tent", O + q[0], q[1], 1.0, 220.0)
		solid(army, O + q[0], Vector3(4.0, 1.9, 5.2), q[1])
	for q: Array in [["mortar", Vector2(0.2, 1.4), 0.0], ["cartridge_box", Vector2(1.4, 1.8), 0.6], ["cartridge_box", Vector2(-5.4, 2.0), 1.6], ["field_phone", Vector2(-1.6, 0.4), 0.4], ["oil_tins", Vector2(6.2, -0.6), 0.2], ["log_seat", Vector2(0.4, -0.8), 0.1]]:
		thing(army, q[0], O + q[1], q[2])
	spots.outpost = at(O + Vector2(0.4, 3.6))
	spots.outpost_back = at(O + Vector2(0.0, -8.4))
	spots.radio_wire = at(O + Vector2(-1.6, 1.0))


## Tents close together along the stream, cars on the road behind them.
func _camp() -> void:
	var tents: Array = []
	for row in 3:
		for i in 9:
			var q := CAMP + Vector2(-58.0 + i * 11.0 + row * 2.0, 26.0 - row * 13.0)
			if q.distance_to(HEAD) < 20.0 or (absf(q.x - 60.0) < 5.0 and row < 2):
				continue
			tents.append([q, 0.06 * sin(i * 2.0 + row) + (PI if row == 1 else 0.0)])
	var one := EraThings.make("army_tent")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = tents.size()
	for i in tents.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, tents[i][1]), at(tents[i][0], -0.03)))
		solid(army, tents[i][0], Vector3(4.0, 1.9, 5.2), tents[i][1])
	one.free()
	var mi := MultiMeshInstance3D.new()
	mi.name = "Tents"
	mi.multimesh = mm
	mi.visibility_range_end = Settings.phone_value(330.0, 700.0)
	army.add_child(mi)
	for q: Array in [[Vector2(-40, 0.5), 1.5], [Vector2(-28, 0.0), 1.62], [Vector2(-4, 0.4), 1.55]]:
		var p: Vector2 = Vector2(CAMP.x, -106.0) + q[0]
		thing(army, "army_lorry", p, q[1], 1.0, 330.0)
		solid(army, p, Vector3(2.1, 2.6, 6.2), q[1])
	for q: Array in [[Vector2(-22, 34), 0.1], [Vector2(-12, 36), -0.1], [Vector2(8, 35), 0.1], [Vector2(20, 33), -0.2], [Vector2(34, 31), 0.05]]:
		thing(army, "sack_wall", CAMP + q[0], q[1], 1.0, 160.0)
		solid(army, CAMP + q[0], Vector3(2.2, 0.98, 0.42), q[1])
	spots.camp_edge = at(CAMP + Vector2(6, 46))


## Three tents at the camp's end from which it is all directed.
func _head_tent() -> void:
	for q: Array in [[Vector2(4, 2), -1.45], [Vector2(5, -9), -1.6], [Vector2(-7, -12), -0.2]]:
		thing(army, "army_tent", HEAD + q[0], q[1], 1.12, 240.0)
		solid(army, HEAD + q[0], Vector3(4.4, 2.1, 5.8), q[1])
	for q: Array in [["map_table", Vector2(-1.8, -3.4), 0.3], ["field_phone", Vector2(-3.0, -5.0), 0.2], ["baggage", Vector2(1.6, 8.0), 0.8]]:
		thing(army, q[0], HEAD + q[1], q[2])
	for q: Array in [[Vector2(-8, 9), 0.5], [Vector2(-10.4, 7.4), 0.7], [Vector2(-1.0, 11.0), 0.0], [Vector2(6.0, 11.2), -0.1], [Vector2(-12.0, 0.0), 1.55], [Vector2(-12.0, -3.0), 1.6]]:
		thing(army, "sack_wall", HEAD + q[0], q[1], 1.0, 160.0)
		solid(army, HEAD + q[0], Vector3(2.2, 0.98, 0.42), q[1])
	var way := land.ways.army as PackedVector3Array
	for i in 2:
		var p := Vector2(HEAD.x + 24.0 + i * 8.0, 0.0)
		p.y = EraLand.along(way, p.x, -110.0).y
		p.y = _road_z(p.x)
		var car := thing(truce, "army_car_flag", p, -PI * 0.5 + 0.06, 1.0, 330.0)
		car.name = "Car%d" % i
		solid(truce, p, Vector3(1.6, 1.4, 3.6), -PI * 0.5)
	for q: Array in [[Vector2(-3, 4), 0.4], [Vector2(2, -4), 1.7], [Vector2(-14, 6), 2.8]]:
		thing(left, "bundle", CAMP + q[0], q[1])
	spots.head_tent = at(HEAD + Vector2(-2.0, 3.0))
	spots.map = at(HEAD + Vector2(-1.8, -2.2))
	spots.cars = at(Vector2(HEAD.x + 18.0, _road_z(HEAD.x + 18.0)))


func _road_z(x: float) -> float:
	var way := land.ways.army as PackedVector3Array
	for i in way.size() - 1:
		if way[i].x <= x and x <= way[i + 1].x:
			return lerpf(way[i].z, way[i + 1].z, (x - way[i].x) / maxf(0.01, way[i + 1].x - way[i].x))
	return way[-1].z


func put(state: Dictionary) -> void:
	DimdimCountry._show(army, state.get("army", false))
	DimdimCountry._show(truce, state.get("truce", false))
	DimdimCountry._show(left, state.get("gone", false))
