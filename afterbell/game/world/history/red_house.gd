class_name RedHouse
extends Node3D
## The Security Directorate of Sulaymaniyah and the street before it, for "The
## March Uprising" (docs/HISTORY.md). It was called the Red Security after its
## colour. It was stormed in March 1991 and is a museum today, its walls left
## as the fighting left them.
##
## Written down are that it was well built for defence, that those inside held
## out for a day or two, the cells, and the marks in the walls. Its plan here is
## ours, and drawn in. Nothing that was done to people in it is shown.

const C := RanyaLand.CITY
const R := RanyaLand.RED
const Z := 62.0                           ## the street
const BEYOND := [[272, 76, 10.4, 9.0, 6.4, 180], [285, 76, 10.0, 9.0, 6.4, 180], [298, 76, 10.6, 9.0, 3.2, 180], [312, 77, 10.0, 9.2, 6.4, 180], [326, 76, 10.4, 9.0, 6.4, 180], [340, 76, 10.0, 9.0, 3.2, 180], [354, 77, 10.6, 9.2, 6.4, 180], [368, 76, 10.0, 9.0, 6.4, 180], [382, 76, 10.4, 9.0, 3.2, 180],
	[278, 96, 10.4, 9.0, 3.2, 180], [294, 96, 10.0, 9.0, 6.4, 180], [310, 97, 10.4, 9.0, 3.2, 180], [330, 96, 10.0, 9.0, 3.2, 180], [348, 97, 10.4, 9.0, 6.4, 180], [366, 96, 10.0, 9.0, 3.2, 180],
	[272, 48, 10.2, 9.0, 6.4, 0], [284, 47, 9.6, 9.0, 3.2, 0], [378, 48, 10.2, 9.0, 6.4, 0], [391, 47, 9.8, 9.0, 3.2, 0], [270, 28, 10.2, 9.0, 3.2, 90], [271, 12, 10.2, 9.0, 6.4, 90], [391, 28, 10.2, 9.0, 3.2, 270], [390, 12, 10.2, 9.0, 3.2, 270]]
const RED := Color(1, 1, 1)
const CELL_W := 4.4

var land: RanyaLand
var spots := {}
var fronts: Array = []
var gate: Node3D                       ## its iron gate, shut
var broken: Node3D                     ## what the fighting left: a hole in the wall, marks, a burnt tank
var papers: Node3D                     ## lists thrown out of the windows
var shown: Node3D                      ## the museum: lamps, a rope, a board
var lamps: Node3D
var inside: Array = []                 ## [Rect2, height]


func _init(l: RanyaLand) -> void:
	land = l
	name = "RedHouse"


func build() -> void:
	gate = _group("Gate")
	broken = _group("Broken")
	papers = _group("Papers")
	shown = _group("Shown")
	lamps = _group("Lamps")
	_city()
	await LoadPacer.breathe()
	_wall()
	_front()
	await LoadPacer.breathe()
	_rooms()
	_yard()
	_after()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func _city() -> void:
	var m := EraMason.new(self, "City")
	m.seen = Settings.phone_value(260.0, 900.0)
	for i in BEYOND.size():
		var h: Array = BEYOND[i]
		var p := Vector2(h[0], h[1])
		var door := EraBlock.build(m, at(p), Vector3(h[2], h[4], h[3]), deg_to_rad(h[5]), 300 + i, i > 8)
		fronts.append([p, Vector2(h[2], h[3]), deg_to_rad(h[5]), Vector2(door.x, door.z), 300 + i])
	var tops := PackedVector3Array()
	for i in 6:
		var c := at(Vector2(262.0 + i * 27.0, Z + 5.4))
		m.box("cement", c + Vector3(0, 3.4, 0), Vector3(0.22, 7.6, 0.22))
		tops.append(c + Vector3(0, 7.0, 0))
	m.done()
	add_child(RanyaTown.wires(tops, Vector3(0, 0, 0.55)))
	spots.city_street = at(Vector2(308, Z))
	spots.city_west = at(Vector2(262, Z + 1))
	spots.city_east = at(Vector2(388, Z))


## The wall round it, two and a half metres, a watch box on two corners.
func _wall() -> void:
	var c := at(R)
	var m := EraMason.new(self, "Wall", c)
	m.seen = 500.0
	for w: Array in [[Vector3(-34, 0, 42), Vector3(-15, 0, 42)], [Vector3(-9.5, 0, 42), Vector3(-3.2, 0, 42)], [Vector3(3.2, 0, 42), Vector3(34, 0, 42)], [Vector3(-34, 0, -30), Vector3(-34, 0, 42)], [Vector3(34, 0, -30), Vector3(34, 0, 42)], [Vector3(-34, 0, -30), Vector3(34, 0, -30)]]:
		EraBlock.yard_wall(m, w[0], w[1], -1.0, 1, 2.5)
	# the neighbours' walls, from house to house: nobody gets round it from the street
	for w: Array in [[-53.0, -50.6], [-41.4, -34.0], [34.0, 43.2], [52.8, 56.4]]:
		EraBlock.yard_wall(m, Vector3(w[0], 0, 42), Vector3(w[1], 0, 42), -1.0, 1, 2.2)
	for s: float in [-1.0, 1.0]:
		m.box("red_wall", Vector3(s * 3.3, 1.5, 42), Vector3(0.7, 3.8, 0.7))
		# the boxes on the corners
		var q := Vector3(s * 32.0, 0, 40.0)
		m.box("coat", q + Vector3(0, 1.9, 0), Vector3(2.6, 4.4, 2.6))
		m.box("cement", q + Vector3(0, 4.15, 0), Vector3(3.2, 0.2, 3.2), 0.0, false)
		for e: Array in [[Vector3(0, 4.7, 1.4), Vector3(3.0, 1.0, 0.2)], [Vector3(0, 4.7, -1.4), Vector3(3.0, 1.0, 0.2)], [Vector3(1.4, 4.7, 0), Vector3(0.2, 1.0, 2.6)], [Vector3(-1.4, 4.7, 0), Vector3(0.2, 1.0, 2.6)]]:
			m.box("coat", q + e[0], e[1], 0.0, false)
		for k in 4:
			m.box("iron", q + Vector3(-1.35 if k < 2 else 1.35, 5.7, -1.35 if k % 2 else 1.35), Vector3(0.08, 1.2, 0.08), 0.0, false)
		m.box("grey_iron", q + Vector3(0, 6.35, 0), Vector3(3.2, 0.1, 3.2), 0.0, false)
	m.done()
	# the piece of the wall that is broken through, whole before
	var g := EraMason.new(gate, "GateLeaves", c)
	g.seen = 200.0
	for s: float in [-1.0, 1.0]:
		g.box("grey_iron", Vector3(s * 1.5, 1.3, 42), Vector3(2.9, 2.6, 0.08))
	EraBlock.yard_wall(g, Vector3(-15, 0, 42), Vector3(-9.5, 0, 42), -1.0, 1, 2.5)
	g.done()
	spots.red_gate = at(R + Vector2(0, 47))
	spots.breach = at(R + Vector2(-12.2, 46.5))
	spots.breach_in = at(R + Vector2(-12.2, 37.0))


## The ground rises toward the back: the floor lies over the highest of it.
func _floor() -> float:
	var y := -INF
	for q: Vector2 in [Vector2(-24, -6), Vector2(0, -6), Vector2(24, -6), Vector2(-24, 12), Vector2(0, 12), Vector2(24, 12)]:
		y = maxf(y, land.height(R.x + q.x, R.y + q.y))
	return y


## Two floors of it in red, the lower one hollow.
func _front() -> void:
	var c := at(R)
	c.y = _floor()
	var m := EraMason.new(self, "Front", c)
	m.seen = 700.0
	# above: one body
	m.box("red_wall", Vector3(0, 5.5, 3.0), Vector3(48.0, 4.2, 18.0), 0.0, true, RED)
	m.box("cement", Vector3(0, 7.7, 3.0), Vector3(49.0, 0.25, 19.0), 0.0, false)
	m.box("cement", Vector3(0, 3.35, 12.3), Vector3(48.4, 0.16, 1.0), 0.0, false)
	for i in 15:
		var x := -21.0 + i * 3.0
		_window(m, Vector3(x, 5.5, 12.02))
		if absf(x) > 2.0:
			_window(m, Vector3(x, 1.75, 12.02))
	# the wings that come forward on both sides
	for s: float in [-1.0, 1.0]:
		m.box("red_wall", Vector3(s * 27.0, 3.2, 6.0), Vector3(6.4, 8.6, 30.0), 0.0, true, RED)
		m.box("cement", Vector3(s * 27.0, 7.6, 6.0), Vector3(7.0, 0.25, 30.6), 0.0, false)
		for i in 7:
			for f in 2:
				var w := Vector3(s * (27.0 - 3.21), 1.75 + f * 3.75, -4.0 + i * 3.6)
				if w.z > 13.0:
					m.box("pane", w, Vector3(0.05, 1.0, 1.2), 0.0, false)
					for k in 5:
						m.box("iron", w + Vector3(-s * 0.06, 0, -0.5 + k * 0.25), Vector3(0.025, 1.1, 0.025), 0.0, false)
	m.done()


static func _window(m: EraMason, p: Vector3) -> void:
	m.box("cement", p + Vector3(0, -0.62, 0.05), Vector3(1.6, 0.10, 0.24), 0.0, false)
	m.box("pane", p, Vector3(1.3, 1.1, 0.06), 0.0, false)
	for k in 7:
		m.box("iron", p + Vector3(-0.57 + k * 0.19, 0, 0.09), Vector3(0.026, 1.16, 0.026), 0.0, false)


## The lower floor: a way in, a long corridor, rooms that kept the lists before
## it, cells behind it.
func _rooms() -> void:
	var c := at(R)
	c.y = _floor()
	var m := EraMason.new(self, "Rooms", c)
	m.seen = 120.0
	const H := 3.3
	var coat := Color(0.66, 0.68, 0.62)
	m.box("cement_floor", Vector3(0, -0.45, 3.0), Vector3(48.0, 1.0, 18.0))                       # 5 cm over the highest of the yard
	m.box("cement", Vector3(0, -0.58, 12.6), Vector3(4.6, 1.0, 1.4))                       # and a step before the door
	m.box("cement", Vector3(0, H + 0.05, 3.0), Vector3(47.6, 0.14, 17.6), 0.0, false)
	var wall := func(x0: float, z0: float, x1: float, z1: float) -> void:
		var along_x := absf(x1 - x0) > absf(z1 - z0)
		m.box("coat", Vector3((x0 + x1) * 0.5, H * 0.5, (z0 + z1) * 0.5), Vector3(absf(x1 - x0) if along_x else 0.3, H, 0.3 if along_x else absf(z1 - z0)), 0.0, true, coat)
	# outside walls, and the door in the middle of the front
	m.box("red_wall", Vector3(-12.9, H * 0.5 - 0.4, 11.8), Vector3(22.2, H + 0.8, 0.4))
	m.box("red_wall", Vector3(12.9, H * 0.5 - 0.4, 11.8), Vector3(22.2, H + 0.8, 0.4))
	m.box("red_wall", Vector3(0, 3.0, 11.8), Vector3(3.7, 0.7, 0.4), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box("red_wall", Vector3(s * 23.8, H * 0.5, 3.0), Vector3(0.4, H, 18.0))
	m.box("red_wall", Vector3(0, H * 0.5, -5.8), Vector3(48.0, H, 0.4))
	# grey on the inside of all of it
	m.box("coat", Vector3(0, H * 0.5, -5.585), Vector3(47.2, H, 0.03), 0.0, false, coat)
	for s: float in [-1.0, 1.0]:
		m.box("coat", Vector3(s * 23.585, H * 0.5, 3.0), Vector3(0.03, H, 17.2), 0.0, false, coat)
		m.box("coat", Vector3(s * 12.9, H * 0.5, 11.585), Vector3(22.2, H, 0.03), 0.0, false, coat)
	# the passage, with a doorway to each side
	for s: float in [-1.0, 1.0]:
		wall.call(s * 1.95, 8.4, s * 1.95, 11.7)
		wall.call(s * 1.95, 2.2, s * 1.95, 6.9)
		m.box("coat", Vector3(s * 1.95, 2.85, 7.65), Vector3(0.3, 0.9, 1.5), 0.0, false, coat)
		wall.call(s * 1.95, 2.2, s * 23.6, 2.2)
		wall.call(s * 12.0, 2.2, s * 12.0, 11.6)
	# the cells: five to each side of the middle, each with an iron door
	for i in 11:
		var x := -24.2 + i * CELL_W
		wall.call(x, -5.6, x, -1.0)
	for i in 10:
		var x := -24.2 + (i + 0.5) * CELL_W
		wall.call(x - 2.2, -1.0, x - 0.75, -1.0)
		wall.call(x + 0.75, -1.0, x + 2.2, -1.0)
		m.box("coat", Vector3(x, 2.75, -1.0), Vector3(1.5, 1.1, 0.3), 0.0, false, coat)
		# its door, thrown open against the wall
		m.box("grey_iron", Vector3(x + 1.47, 1.1, -0.78), Vector3(1.42, 2.1, 0.06), 0.0, false)
		m.box("dark", Vector3(x + 1.47, 1.62, -0.74), Vector3(0.30, 0.16, 0.02), 0.0, false)
		m.box("dark", Vector3(x, 2.75, -5.56), Vector3(0.7, 0.34, 0.06), 0.0, false)
		if i % 2 == 0:
			m.box("felt", Vector3(x - 1.2, 0.09, -4.4), Vector3(0.9, 0.06, 2.0), 0.1, false)
		if i % 3 == 1:
			m.thing("left_behind", Vector3(x + 0.6, 0.05, -4.6), i * 1.3, 0.8)
		# what was scratched into the plaster: strokes in fives
		for k in 23:
			m.box("dark", Vector3(x - 1.9 + (k % 12) * 0.13 + 0.02 * sin(k * 3.0), 1.45 - 0.26 * (k / 12), -5.565), Vector3(0.014, 0.19, 0.01), 0.0, false, Color.WHITE, Vector2(0, 0.06 * sin(k * 2.0) + (1.1 if k % 6 == 5 else 0.0)))
	_drawing(m, Vector3(-24.2 + 6.5 * CELL_W + 0.1, 0.0, -5.56))
	# the rooms in front: desks, cabinets, what was pulled out of them
	for q: Array in [["desk", -7.0, 7.4, 0.2], ["desk", 7.0, 7.0, -0.1], ["desk", -17.0, 7.0, 1.5], ["desk", 17.4, 7.6, 3.0]]:
		m.thing(q[0], Vector3(q[1], 0.05, q[2]), q[3])
		m._solid(RanyaTown._box(Vector3(1.5, 0.8, 0.75)), Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[1], 0.45, q[2])))
	for i in 7:
		m.thing("file_cabinet", Vector3(-10.9 + i * 0.52, 0.05, 2.68), 0.0)
		m.thing("file_cabinet", Vector3(4.2 + i * 0.52, 0.05, 2.68), 0.0)
	m._solid(RanyaTown._box(Vector3(3.8, 1.4, 0.7)), Transform3D(Basis.IDENTITY, Vector3(-9.3, 0.7, 2.68)))
	m._solid(RanyaTown._box(Vector3(3.8, 1.4, 0.7)), Transform3D(Basis.IDENTITY, Vector3(5.8, 0.7, 2.68)))
	for q: Array in [[-6.0, 5.2, 0.4], [-9.0, 6.4, 1.9], [-4.4, 9.4, 0.2], [6.2, 4.9, 1.1], [9.0, 8.8, 2.1], [0.4, 1.0, 0.7], [-3.6, 0.4, 2.0]]:
		m.thing("scattered_papers", Vector3(q[0], 0.05, q[1]), q[2])
	m.thing("shoes", Vector3(9.6, 0.05, 10.9), PI)
	m.thing("shoes", Vector3(8.2, 0.05, 11.0), PI + 0.1)
	m.done()
	inside.append([Rect2(c.x - 23.6, c.z - 5.6, 47.2, 17.6), c.y + 0.05])
	# bulbs on a wire, and what light they give
	for q: Array in [[0.0, 7.0, 1.0], [-13.0, 0.6, 0.8], [0.0, 0.4, 0.9], [13.0, 0.6, 0.8], [-7.0, 7.4, 0.9], [7.0, 7.4, 0.9]]:
		var l := OmniLight3D.new()
		l.position = c + Vector3(q[0], 2.7, q[1])
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 1.3 * float(q[2])
		l.omni_range = 9.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 26.0
		l.distance_fade_length = 8.0
		lamps.add_child(l)
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.045
		sm.height = 0.10
		sm.radial_segments = 8
		sm.rings = 4
		b.mesh = sm
		b.position = l.position
		b.visibility_range_end = 40.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.9, 0.7)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.84, 0.58)
		mat.emission_energy_multiplier = 1.4
		b.material_override = mat
		lamps.add_child(b)
	var inn := func(x: float, z: float) -> Vector3: return c + Vector3(x, 0.05, z)
	spots.red_door = at(R + Vector2(0, 14.6))
	spots.hall = inn.call(0.0, 6.0)
	spots.corridor = inn.call(0.0, 0.6)
	spots.lists = inn.call(-7.0, 6.0)
	spots.cabinets = inn.call(-9.0, 4.0)
	spots.guard_room = inn.call(7.4, 5.4)
	spots.shoes = inn.call(8.8, 9.9)
	# cells counted from the west
	spots.cell_low = inn.call(-24.2 + 2.5 * CELL_W, -3.2)
	spots.cell_his = inn.call(-24.2 + 6.5 * CELL_W, -3.4)
	spots.cell_end = inn.call(-24.2 + 8.5 * CELL_W, -3.2)
	spots.corridor_west = inn.call(-11.0, 0.6)
	spots.corridor_east = inn.call(12.0, 0.6)


## What one of them drew on his wall with a nail: the house in Ranya, the mast
## of its radio, crooked, smoke from the chimney, and a line of writing under it.
func _drawing(m: EraMason, at_wall: Vector3) -> void:
	var line := func(a: Vector2, b: Vector2) -> void:
		var mid := (a + b) * 0.5
		m.box("dark", at_wall + Vector3(mid.x, mid.y, 0), Vector3(a.distance_to(b) + 0.01, 0.014, 0.012), 0.0, false, Color.WHITE, Vector2(0, (b - a).angle()))
	for l: Array in [[0.0, 1.22, 0.92, 1.20], [0.92, 1.20, 0.94, 1.62], [0.94, 1.62, -0.01, 1.64], [-0.01, 1.64, 0.0, 1.22],       # walls and a flat roof
			[0.36, 1.21, 0.37, 1.45], [0.37, 1.45, 0.52, 1.45], [0.52, 1.45, 0.52, 1.21],                                       # the door
			[0.10, 1.38, 0.25, 1.38], [0.25, 1.38, 0.25, 1.52], [0.25, 1.52, 0.10, 1.52], [0.10, 1.52, 0.10, 1.38], [0.66, 1.38, 0.82, 1.38], [0.82, 1.38, 0.82, 1.52], [0.82, 1.52, 0.66, 1.52], [0.66, 1.52, 0.66, 1.38],
			[0.74, 1.63, 0.86, 2.02], [0.70, 1.90, 0.95, 1.86], [0.73, 1.97, 0.97, 1.94],                                       # the mast
			[0.14, 1.64, 0.14, 1.74], [0.14, 1.74, 0.24, 1.74], [0.24, 1.74, 0.24, 1.64], [0.19, 1.76, 0.24, 1.83], [0.24, 1.83, 0.18, 1.90], [0.18, 1.90, 0.24, 1.98]]:
		line.call(Vector2(l[0], l[1]), Vector2(l[2], l[3]))
	for k in 17:                          # the writing, too small to be read from here
		line.call(Vector2(0.06 + k * 0.05, 1.10 + 0.012 * sin(k * 2.3)), Vector2(0.09 + k * 0.05, 1.10 + 0.03 * sin(k * 1.7)))


## Sacks and low walls in the yard, for those who held it and those who came in.
func _yard() -> void:
	var c := at(R)
	var m := EraMason.new(self, "Yard", c)
	m.seen = 220.0
	for q: Array in [[-4.6, 17.0, 0.0], [4.6, 17.0, 0.0], [-14.0, 20.0, 0.3], [13.0, 19.0, -0.3], [0.0, 25.5, 0.0], [-19.5, 27.0, 0.1], [20.0, 27.5, 0.0], [9.0, 31.0, 0.2]]:
		var p := Vector3(q[0], land.height(R.x + q[0], R.y + q[1]) - c.y, q[1])
		m.thing("sack_wall", p, q[2])
		m._solid(RanyaTown._box(Vector3(2.0, 0.95, 0.42)), Transform3D(Basis(Vector3.UP, q[2]), p + Vector3(0, 0.45, 0)))
	for q: Array in [[-20.5, 35.0, 1.4], [18.0, 36.0, 1.7]]:
		var p := Vector3(q[0], land.height(R.x + q[0], R.y + q[1]) - c.y, q[1])
		m.thing("army_car", p, q[2])
		m._solid(RanyaTown._box(Vector3(1.7, 1.4, 3.6)), Transform3D(Basis(Vector3.UP, q[2]), p + Vector3(0, 0.7, 0)))
	for q: Array in [[-9.0, 31.5, 0.1], [-16.0, 32.5, -0.1], [-6.0, 36.0, 0.5]]:       # heaps of cement blocks by the wall
		var p := Vector3(q[0], land.height(R.x + q[0], R.y + q[1]) - c.y, q[1])
		m.box("block", p + Vector3(0, 0.45, 0), Vector3(2.2, 0.95, 0.7), q[2])
		m.box("block", p + Vector3(0.3, 1.0, 0), Vector3(1.0, 0.24, 0.6), q[2] + 0.06, false)
	m.done()
	spots.yard_sacks = at(R + Vector2(0, 27.4))
	spots.yard_west = at(R + Vector2(-16, 29.4))
	spots.red_yard = at(R + Vector2(-6, 29))
	spots.side_door = at(R + Vector2(22.0, 16.0))
	# outside: what one can lie behind in the street
	var o := EraMason.new(self, "StreetCover", c)
	o.seen = 200.0
	for q: Array in [["oil_barrels", -18.0, 50.5, 0.2, Vector3(1.9, 0.9, 1.0)], ["table_down", -24.0, 51.0, PI, Vector3(1.9, 1.0, 0.5)], ["tyres", -8.0, 51.6, 0.4, Vector3(1.5, 0.6, 0.9)], ["table_down", 10.0, 51.0, PI, Vector3(1.9, 1.0, 0.5)], ["laden_car", 22.0, 54.4, PI * 0.5, Vector3(1.7, 1.5, 4.2)]]:
		var p := Vector3(q[1], land.height(R.x + q[1], R.y + q[2]) - c.y, q[2])
		o.thing(q[0], p, q[3])
		o._solid(RanyaTown._box(q[4]), Transform3D(Basis(Vector3.UP, q[3]), p + Vector3(0, (q[4] as Vector3).y * 0.5, 0)))
	o.done()


## What is there only after it has been stormed, and what is there today.
func _after() -> void:
	var c := at(R)
	var m := EraMason.new(broken, "Marks", c)
	m.seen = 160.0
	var base := land.height(R.x, R.y + 12.0) - c.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in int(Settings.phone_value(170, 420)):
		var p := Vector3(rng.randf_range(-23.5, 23.5), base + rng.randf_range(0.4, 7.2), 12.03)
		var r := rng.randf_range(0.05, 0.16) * (2.6 if rng.randf() < 0.07 else 1.0)
		for k in 3 if r > 0.12 else 2:       # plaster knocked off in uneven flakes, the hole in the middle small
			m.box("cement", p + Vector3(rng.randf_range(-0.5, 0.5) * r, rng.randf_range(-0.5, 0.5) * r, k * 0.002), Vector3(r * rng.randf_range(0.9, 1.7), r * rng.randf_range(0.8, 1.5), 0.02), 0.0, false, Color(0.9, 0.9, 0.9), Vector2(0, rng.randf() * PI))
		m.box("block", p + Vector3(0, 0, 0.006), Vector3(r * 0.42, r * 0.38, 0.02), 0.0, false, Color(0.45, 0.43, 0.4), Vector2(0, rng.randf() * PI))
	for i in 22:                          # rubble of the wall
		var p := Vector3(rng.randf_range(-15.4, -9.0), 0, 42.0 + rng.randf_range(-3.0, 2.6))
		if absf(p.x + 12.2) < 1.5:
			continue
		m.box("block", p + Vector3(0, 0.1, 0), Vector3(0.4, 0.2, 0.2) * rng.randf_range(0.7, 1.6), rng.randf() * TAU, false, Color.WHITE, Vector2(rng.randf() * 0.5, rng.randf() * 0.5))
	var t := Vector3(16.0, land.height(R.x + 16.0, R.y + 24.0) - c.y, 24.0)
	m.thing("tank_burnt", t, 2.3)
	m._solid(RanyaTown._box(Vector3(3.2, 1.9, 6.0)), Transform3D(Basis(Vector3.UP, 2.3), t + Vector3(0, 0.9, 0)))
	m.done()
	m = EraMason.new(papers, "Blown", c)
	m.seen = 90.0
	for i in 16:
		var q := Vector2(rng.randf_range(-18, 18), rng.randf_range(13.5, 38.0))
		m.thing("scattered_papers", Vector3(q.x, land.height(R.x + q.x, R.y + q.y) - c.y + 0.01, q.y), rng.randf() * TAU)
	m.done()
	m = EraMason.new(shown, "Museum", c)
	m.seen = 120.0
	for i in 7:
		var x := -9.0 + i * 3.0
		m.box("brass", Vector3(x, base + 0.5, 19.6), Vector3(0.05, 1.0, 0.05), 0.0, false)
		if i < 6:
			m.box("red_cloth", Vector3(x + 1.5, base + 0.86, 19.6), Vector3(3.0, 0.035, 0.035), 0.0, false)
	m.box("grey_iron", Vector3(-6.0, base + 1.2, 15.4), Vector3(1.8, 1.2, 0.06), 0.0, false)
	m.box("white_cloth", Vector3(-6.0, base + 1.2, 15.44), Vector3(1.6, 1.0, 0.02), 0.0, false)
	for s: float in [-0.7, 0.7]:
		m.box("grey_iron", Vector3(-6.0 + s, base + 0.5, 15.36), Vector3(0.06, 1.2, 0.06), 0.0, false)
	m.done()
	spots.museum_board = at(R + Vector2(-6.0, 16.8))


func put(state: Dictionary) -> void:
	var fallen: bool = state.get("fallen", false)
	DimdimCountry._show(gate, not fallen and not state.get("breached", false))
	DimdimCountry._show(broken, fallen)
	DimdimCountry._show(papers, fallen and not state.get("museum", false))
	DimdimCountry._show(shown, state.get("museum", false))
	lamps.visible = not state.get("dark", false)


func floor_here(x: float, z: float) -> float:
	for f: Array in inside:
		if (f[0] as Rect2).has_point(Vector2(x, z)):
			return f[1]
	return -INF
