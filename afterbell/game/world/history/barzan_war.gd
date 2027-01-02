class_name BarzanWar
extends Node3D
## What the fighting of "The Barzan Revolt" needs (docs/HISTORY.md): the walls
## over the brook, the narrow place on the river road and what a column of
## mules set down there, the cave, the aeroplane that came down in the
## meadow, the pass and the border post behind it.
##
## Written down are a battalion with police in December 1931, a supply way cut
## in April 1932, villages bombed, two airmen taken and given back, and the
## crossing into Turkey in June. Where each of the walls stood is made up.

const TIMBER := BarzanHomes.TIMBER
const L := BarzanLand.LODGE
const CAVE := BarzanLand.CAVE
const N := BarzanLand.NARROWS
const PASS := BarzanLand.PASS
const BORDER := BarzanLand.BORDER
## On the brook's west bank, looking over it at the orchard.
const BROOK := [
	[Vector2(27, 18), Vector2(32, 22), Vector2(33, 29)], [Vector2(33, 38), Vector2(33.5, 45), Vector2(31, 51)], [Vector2(31, 60), Vector2(32.5, 67), Vector2(31, 74)],
	[Vector2(30, 98), Vector2(31, 105), Vector2(28, 111)], [Vector2(16, 58), Vector2(17.5, 65), Vector2(16, 72)], [Vector2(17, 90), Vector2(15, 97)]]
## Above the narrow place on the road, and down to it.
const OVER_ROAD := [
	[Vector2(270, 98), Vector2(277, 101), Vector2(284, 100)], [Vector2(294, 97), Vector2(301, 99), Vector2(308, 97)], [Vector2(322, 100), Vector2(329, 102), Vector2(336, 99)],
	[Vector2(286, 118), Vector2(291, 119.5)], [Vector2(306, 122), Vector2(311, 123)], [Vector2(328, 124), Vector2(334, 124.5)], [Vector2(350, 118), Vector2(355, 118)]]
## Across the pass, looking down the way they came up; two more below it.
const ON_PASS := [
	[Vector2(4, -393), Vector2(9, -390.5), Vector2(14, -391)], [Vector2(24, -390.5), Vector2(30, -391), Vector2(35, -394)], [Vector2(-14, -399), Vector2(-9, -395), Vector2(-4, -393.5)],
	[Vector2(44, -399), Vector2(50, -402)], [Vector2(12, -404), Vector2(17, -403.5)], [Vector2(24, -404), Vector2(29, -404.5)]]
## Terraces and walls about the village one can lie behind under the aeroplane.
const BITS := [Vector2(-96, 62), Vector2(-112, 40), Vector2(-124, 18), Vector2(-150, -4), Vector2(-160, -30), Vector2(-172, -62), Vector2(-188, -90), Vector2(-206, -112), Vector2(-150, 78), Vector2(-196, 92), Vector2(-240, 88), Vector2(-286, 84), Vector2(-318, 88), Vector2(-324, 120), Vector2(-302, 118), Vector2(-380, 92), Vector2(-372, 124),
	Vector2(-34, -98), Vector2(8, -104), Vector2(22, -122), Vector2(-52, -124)]

var land: BarzanLand
var spots := {}
var column: Node3D                     ## what the mules carried, on the road
var plane: Node3D                      ## the one that came down
var border: Node3D                     ## the post, while somebody is there


func _init(l: BarzanLand) -> void:
	land = l
	name = "War"


func build() -> void:
	for n: String in ["Column", "Plane", "Border"]:
		var g := Node3D.new()
		g.name = n
		add_child(g)
	column = $Column
	plane = $Plane
	border = $Border
	_walls()
	await LoadPacer.breathe()
	_cave()
	_road()
	_meadow()
	await LoadPacer.breathe()
	_pass()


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


func _walls() -> void:
	for set_: Array in [["Brook", BROOK], ["OverRoad", OVER_ROAD], ["OnPass", ON_PASS]]:
		var m := EraMason.new(self, set_[0])
		m.seen = Settings.phone_value(120.0, 320.0)
		for w: Array in set_[1]:
			HandrenWar.loose_wall_of(m, land, w)
		m.done()
	var m := EraMason.new(self, "Bits")
	m.seen = Settings.phone_value(110.0, 260.0)
	for i in BITS.size():
		var p: Vector2 = BITS[i]
		var way := Vector2.from_angle(0.7 * sin(i * 2.1)) * (1.1 + 0.4 * sin(i * 1.3))
		HandrenWar.loose_wall_of(m, land, [p - way, p + way], 0.88 + 0.12 * sin(i * 3.7))
	m.done()
	spots.wall_high = at(Vector2(30.2, 25.0))
	spots.wall_mid = at(Vector2(30.4, 44.0))
	spots.wall_low = at(Vector2(29.4, 67.0))
	spots.wall_mill = at(Vector2(28.0, 104.0))
	spots.wall_back = at(Vector2(13.6, 65.0))


# --- the cave ------------------------------------------------------------------------

func _cave() -> void:
	var c := at(CAVE)
	var root := Node3D.new()
	root.name = "Cave"
	add_child(root)
	for r: Array in [["boulder_01", -5.8, -1.6, 7.4, 0.4, 0.0], ["boulder_01", 6.0, -1.8, 7.8, 2.1, 0.0], ["boulder_01", 0.2, -6.0, 9.8, 3.3, 0.0], ["boulder_01", 0.0, -2.8, 12.4, 1.2, 1.9], ["rock_09", 8.6, 2.8, 3.4, 0.9, 0.0], ["rock_07", -8.4, 2.6, 3.0, 2.2, 0.0]]:
		var mesh: Mesh = load(EraMason.ROCK % [r[0], r[0]])
		var a := mesh.get_aabb()
		var s: float = float(r[3]) / maxf(a.size.x, a.size.z)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var flat := Vector3(1.0, 1.0 if r[5] == 0.0 else 0.42, 1.0)
		mi.basis = Basis(Vector3.UP, r[4]).scaled(flat * s)
		# each on its own ground: the hill falls away beside the mouth
		var foot := c.y if r[5] > 0.0 else minf(c.y, at(CAVE + Vector2(r[1], r[2])).y)
		mi.position = Vector3(c.x, foot, c.z) + Vector3(r[1], float(r[5]) - (a.position.y + (a.size.y * 0.12 if r[5] == 0.0 else 0.0)) * s * flat.y, r[2])
		root.add_child(mi)
		mi.create_trimesh_collision()
	var m := EraMason.new(self, "CaveWork")
	m.seen = Settings.phone_value(70.0, 200.0)
	HandrenWar.loose_wall_of(m, land, [CAVE + Vector2(3.6, 2.9), CAVE + Vector2(0.8, 3.4)], 1.1)
	m.done()
	for q: Array in [["quilts", -2.6, -2.0, 0.4], ["quilts", -1.6, -2.6, 0.1], ["grain_sack", 2.4, -2.4, 0.3], ["grain_sack", 2.9, -1.9, 1.3], ["copper_pot", 1.4, 0.6, 0.0], ["cradle", -2.9, -0.6, 1.2], ["water_skin", 2.8, 0.4, 0.4], ["bundle", -3.2, 0.8, 0.8]]:
		thing(root, q[0], CAVE + Vector2(q[1], q[2]), q[3], 1.0, 45.0)
	spots.cave = at(CAVE + Vector2(-0.4, 4.8))
	spots.cave_in = at(CAVE + Vector2(-0.6, -0.8))
	spots.cave_fire = at(CAVE + Vector2(0.2, 0.4))
	spots.cave_side = at(CAVE + Vector2(10.0, 8.0))


# --- the narrow place on the river road --------------------------------------------------

func _road() -> void:
	var loads := [[Vector2(-30, 1.5), "crates", 0.3], [Vector2(-12, -1.4), "crates", 1.2], [Vector2(8, 1.2), "crates", -0.4], [Vector2(-20, -2.0), "grain_sack", 0.2], [Vector2(0, 2.0), "baggage", 0.9], [Vector2(16, -1.6), "cartridge_box", 0.2], [Vector2(-38, -1.0), "baggage", 2.0]]
	for i in loads.size():
		var p := N + (loads[i][0] as Vector2)
		p.y = _road_z(p.x) + float((loads[i][0] as Vector2).y)
		thing(column, loads[i][1], p, loads[i][2], 1.0, 160.0)
		if loads[i][1] == "crates":
			solid(column, p, Vector3(1.3, 0.7, 1.1), loads[i][2])
			spots["load_%d" % i] = at(p + Vector2(0.0, 1.3 if (loads[i][0] as Vector2).y < 0.0 else -1.3))
	spots.over_road = at(Vector2(301, 95.0))
	spots.road = at(Vector2(N.x - 8.0, _road_z(N.x - 8.0)))


func _road_z(x: float) -> float:
	var way: PackedVector3Array = land.ways.river
	for i in way.size() - 1:
		if way[i].x >= x and x >= way[i + 1].x:
			return lerpf(way[i].z, way[i + 1].z, (x - way[i].x) / minf(-0.01, way[i + 1].x - way[i].x))
	return way[-1].z


# --- the meadow, and what came down in it ------------------------------------------------

func _meadow() -> void:
	var c := BarzanLand.MEADOW + Vector2(-8, 2)
	var b := EraThings.make("biplane", 900.0)
	var s := EraThings.make("screw", 300.0)
	s.position = Vector3(0, 0, 3.46)
	s.rotation.z = 0.7
	b.add_child(s)
	# one wheel gone, a wing on the ground, the tail up
	b.position = at(c, 1.42)
	b.basis = Basis(Vector3.UP, 2.3) * Basis(Vector3.BACK, 0.23) * Basis(Vector3.RIGHT, 0.10)
	plane.add_child(b)
	solid(plane, c, Vector3(1.6, 2.2, 8.0), 2.3)
	var wear := [[3.0, 0.0], [8.0, 0.6], [14.0, -0.5]]
	for w: Array in wear:
		var p := c + Vector2(-sin(2.3), -cos(2.3)) * float(w[0]) + Vector2(w[1], 0)
		thing(plane, "timber_pile", p, 1.0 + float(w[0]), 0.35, 60.0)
	spots.plane = at(c + Vector2(3.4, 2.2))
	spots.meadow = at(BarzanLand.MEADOW + Vector2(16.0, 0.0))


# --- the pass and the border ---------------------------------------------------------------

func _pass() -> void:
	var m := EraMason.new(self, "Cairn")
	m.seen = Settings.phone_value(200.0, 600.0)
	for i in 5:                                           # stones on stones: the way goes here
		m.box("stone", at(PASS + Vector2(-6.0, -2.0), 0.2 + i * 0.42), Vector3(1.5 - i * 0.24, 0.46, 1.4 - i * 0.22), i * 0.7, i < 3)
	m.done()
	for q: Array in [[Vector2(-9, 2), 0.4], [Vector2(8, 6), -0.5]]:
		thing(border, "bell_tent", BORDER + q[0], q[1], 1.0, 260.0)
		solid(border, BORDER + q[0], Vector3(3.2, 2.2, 3.2), q[1])
	for q: Array in [["stacked_arms", Vector2(4.0, 1.0), 0.3], ["firewood", Vector2(-5.6, 5.0), 0.0], ["seat", Vector2(0.6, 2.4), 0.2], ["cooking", Vector2(-4.0, 1.0), 0.6]]:
		thing(border, q[0], BORDER + q[1], q[2])
	spots["pass"] = at(PASS)
	spots.pass_wall = at(Vector2(19.0, -396.0))
	spots.pass_left = at(Vector2(9.0, -393.4))
	spots.pass_right = at(Vector2(29.6, -394.0))
	spots.pass_foot = at(Vector2(10.0, -372.0))
	spots.border = at(BORDER + Vector2(0.0, 6.0))
	spots.pile = at(BORDER + Vector2(3.0, 4.4))


func put(state: Dictionary) -> void:
	DimdimCountry._show(column, state.get("column", false))
	DimdimCountry._show(plane, state.get("plane", false))
	DimdimCountry._show(border, state.get("border", false))
