class_name ZinarCity
extends Node3D
## Diyarbekir for "The Sheikh Said Uprising" (docs/HISTORY.md): its walls of
## black basalt with their towers, the Mardin gate to the south and the
## Mountain gate to the north, the street between them, houses of black stone
## with white joints, a court where somebody takes people in, and the bridge of
## ten arches.
##
## The real walls are more than five kilometres long, five to twelve metres
## thick and have some eighty towers, round, square and with many sides. Here a
## small part of them stands for all: the city is drawn in to one street, and
## the plan of it is ours.

const C := ZinarLand.CITY
const H := ZinarLand.HALF
const SG := ZinarLand.SOUTH_GATE
const NG := ZinarLand.NORTH_GATE
const Y := ZinarLand.CITY_Y
const BASALT := Color(0.40, 0.40, 0.42)
const TIMBER := Color(0.60, 0.52, 0.44)
const HIGH := 10.5
const STREET_X := -330.0
const COURT := Vector2(-300, 8)            ## Şuşan's house
const LANE_Z := 8.0                          ## a lane from the street to it
## What no house may stand on: the street's middle, lane, court, the squares inside the gates.
const KEPT: Array[Rect2] = [Rect2(-335, -96, 10, 166), Rect2(-330, 4.5, 20, 7), Rect2(-313, -6, 26, 27), Rect2(-345, 44, 30, 26), Rect2(-346, -96, 32, 24), Rect2(-352, -30, 20, 22)]

var land: ZinarLand
var spots := {}
var fronts: Array = []
var shut: Node3D                     ## the gates closed
var market: Node3D


func _init(l: ZinarLand) -> void:
	land = l
	name = "City"


func build() -> void:
	shut = _group("Shut")
	market = _group("Market")
	_walls()
	await LoadPacer.breathe()
	_gates()
	await _houses()
	_court()
	_street()
	await LoadPacer.breathe()
	_bridge()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0) -> MeshInstance3D:
	var t := EraThings.make(kind, 80.0)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


# --- the walls ---------------------------------------------------------------------------

func _walls() -> void:
	var a := C - H
	var b := C + H
	# each side: from, to, which way is out, where its gate is
	for side: Array in [[Vector2(a.x, b.y), b, Vector2.DOWN, SG, "South"], [b, Vector2(b.x, a.y), Vector2.RIGHT, Vector2.INF, "East"], [Vector2(b.x, a.y), a, Vector2.UP, NG, "North"], [a, Vector2(a.x, b.y), Vector2.LEFT, Vector2.INF, "West"]]:
		var m := EraMason.new(self, "Wall" + str(side[4]))
		m.seen = 1200.0
		var long: float = (side[0] as Vector2).distance_to(side[1])
		var n := roundi(long / 15.0)
		for i in n:
			var p := (side[0] as Vector2).lerp(side[1], (i + 0.5) / n)
			if p.distance_to(side[3]) < 12.0:
				continue
			_stretch(m, p, side[2], long / n + 0.1, i)
		var towers := roundi(long / 46.0)
		for i in towers:
			var p := (side[0] as Vector2).lerp(side[1], (i + 0.5) / towers)
			if p.distance_to(side[3]) < 26.0:
				continue
			if i % 2 == 0:
				_round_tower(m, p + (side[2] as Vector2) * 1.4, 5.0, HIGH + 2.4)
			else:
				_square_tower(m, p + (side[2] as Vector2) * 2.6, side[2], HIGH + 1.4)
		m.done()
	var m := EraMason.new(self, "Corners")
	m.seen = 1200.0
	for p: Vector2 in [a, b, Vector2(a.x, b.y), Vector2(b.x, a.y)]:
		_round_tower(m, p, 6.4, HIGH + 3.4)
	m.done()


static func _shade(i: int) -> Color:
	var s := 0.92 + 0.12 * sin(i * 2.7)
	return Color(BASALT.r * s, BASALT.g * s, BASALT.b * s)


func _stretch(m: EraMason, p: Vector2, out: Vector2, long: float, i: int) -> void:
	var yaw := atan2(out.x, out.y)
	var foot := minf(land.height(p.x + out.x * 2.4, p.y + out.y * 2.4), Y) - 1.0
	var top := Y + HIGH + 0.35 * sin(i * 1.9)
	m.box("stone", Vector3(p.x, (foot + top) * 0.5, p.y), Vector3(long, top - foot, 4.6), yaw, true, _shade(i))
	# a batter at its foot, and a parapet with gaps
	var low := p + out * 2.5
	m.box("stone", Vector3(low.x, foot + 1.7, low.y), Vector3(long, 3.4, 0.8), yaw, true, _shade(i + 3))
	var edge := p + out * 2.0
	m.box("stone", Vector3(edge.x, top + 0.45, edge.y), Vector3(long, 0.9, 0.6), yaw, false, _shade(i + 1))
	var on := Vector2(out.y, -out.x)
	for k in 5:
		var q := edge + on * ((k + 0.5) / 5.0 - 0.5) * long
		m.box("stone", Vector3(q.x, top + 1.3, q.y), Vector3(long * 0.11, 0.9, 0.6), yaw, false, _shade(i + k))


func _round_tower(m: EraMason, p: Vector2, r: float, high: float) -> void:
	var c := Vector3(p.x, Y - 5.0, p.y)
	m.turned("stone", c, PackedVector2Array([Vector2(r + 0.9, 0.0), Vector2(r + 0.1, 7.0), Vector2(r, high + 5.0), Vector2(r + 0.25, high + 5.1), Vector2(r + 0.25, high + 5.5), Vector2(0.02, high + 5.6)]), 20, false, true, BASALT)
	# a band of white stone with writing on it, too high to be read
	m.turned("plaster", c, PackedVector2Array([Vector2(r + 0.05, 11.6), Vector2(r + 0.07, 12.3)]), 20, false, false, Color(0.82, 0.78, 0.70))
	for i in 9:
		var a := TAU * i / 9.0
		m.box("stone", c + Vector3(cos(a) * (r - 0.2), high + 6.0, sin(a) * (r - 0.2)), Vector3(0.6, 1.0, 1.5), -a, false, _shade(i))
		m.box("dark", c + Vector3(cos(a + 0.35) * (r - 0.02), high + 2.0, sin(a + 0.35) * (r - 0.02)), Vector3(0.16, 0.9, 0.16), -a - 0.35, false)


func _square_tower(m: EraMason, p: Vector2, out: Vector2, high: float) -> void:
	var yaw := atan2(out.x, out.y)
	m.box("stone", Vector3(p.x, Y - 2.5 + (high + 2.5) * 0.5, p.y), Vector3(8.0, high + 2.5, 7.0), yaw, true, _shade(4))
	m.box("stone", Vector3(p.x, Y + high + 0.1, p.y), Vector3(8.4, 0.3, 7.4), yaw, false, _shade(1))
	var on := Vector2(out.y, -out.x)
	for k in 4:
		var q := p + out * 3.3 + on * ((k + 0.5) / 4.0 - 0.5) * 8.0
		m.box("stone", Vector3(q.x, Y + high + 0.7, q.y), Vector3(1.1, 1.0, 0.6), yaw, false, _shade(k))
	for s: float in [-2.0, 2.0]:
		var q := p + out * 3.52 + on * s
		m.box("dark", Vector3(q.x, Y + high - 2.6, q.y), Vector3(0.18, 1.0, 0.1), yaw, false)


# --- the gates ---------------------------------------------------------------------------

func _gates() -> void:
	for g: Array in [[SG, Vector2.DOWN, "MardinGate"], [NG, Vector2.UP, "MountainGate"]]:
		var p: Vector2 = g[0]
		var out: Vector2 = g[1]
		var m := EraMason.new(self, g[2])
		m.seen = 1200.0
		m.frame = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(p.x, Y, p.y))      # z is out
		for s: float in [-1.0, 1.0]:
			m.box("stone", Vector3(s * 6.6, 4.6, 0), Vector3(8.8, 13.2, 6.4), 0.0, true, _shade(2))
			m.box("plaster", Vector3(s * 2.5, 4.4, 3.24), Vector3(0.5, 0.5, 0.1), 0.0, false, Color(0.8, 0.76, 0.68))
			for k in 4:                          # arch stones
				var a := PI * 0.5 * (k + 0.5) / 4.0
				m.box("stone", Vector3(s * cos(a) * 2.35, 3.7 + sin(a) * 1.9, 3.22), Vector3(0.62, 0.62, 0.16), 0.0, false, _shade(k) * 1.25)
		m.box("stone", Vector3(0, 8.5, 0), Vector3(4.6, 5.4, 6.4), 0.0, true, _shade(1))
		for k in 4:                              # the vault under it, stepped
			var a := PI * 0.5 * (k + 0.5) / 4.0
			for s: float in [-1.0, 1.0]:
				m.box("stone", Vector3(s * (2.2 - 0.30 * (k + 0.5) * 0.9), 3.8 + sin(a) * 1.75, 0), Vector3(0.55 * (k + 1) * 0.7, 0.5, 6.2), 0.0, false, _shade(k + 5))
		m.box("plaster", Vector3(0, 7.4, 3.24), Vector3(3.6, 0.7, 0.08), 0.0, false, Color(0.82, 0.78, 0.70))
		for k in 9:
			m.box("stone", Vector3(-10.0 + k * 2.5, 11.8, 2.8), Vector3(1.3, 1.1, 0.7), 0.0, false, _shade(k))
		for s: float in [-1.0, 1.0]:             # leaves standing open against the sides
			m.box("wood", Vector3(s * 2.06, 2.0, 0.6), Vector3(0.14, 4.0, 2.0), 0.0, false, TIMBER * 0.8)
		m.frame = Transform3D.IDENTITY
		for s: float in [-1.0, 1.0]:
			_round_tower(m, p + Vector2(s * 14.6, 0) + out * 2.2, 5.6, HIGH + 2.6)
		m.done()
		# the leaves shut, iron over wood
		var d := EraMason.new(shut, str(g[2]) + "Shut")
		d.seen = 400.0
		d.frame = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(p.x, Y, p.y))
		d.box("wood", Vector3(0, 2.7, 2.1), Vector3(4.5, 5.6, 0.3), 0.0, true, TIMBER * 0.7)
		for k in 7:
			d.box("iron", Vector3(0, 0.5 + k * 0.75, 2.28), Vector3(4.4, 0.16, 0.05), 0.0, false)
		d.box("iron", Vector3(0, 2.7, 2.3), Vector3(0.12, 5.4, 0.06), 0.0, false)
		d.done()
	spots.south_out = at(SG + Vector2(0, 14.0))
	spots.south_in = at(SG + Vector2(0, -9.0))
	spots.north_out = at(NG + Vector2(0, -16.0))
	spots.north_in = at(NG + Vector2(0, 12.0))


# --- houses --------------------------------------------------------------------------------

func _fits(r: Rect2, others: Array[Rect2]) -> bool:
	if not Rect2(C - H + Vector2(5, 5), H * 2.0 - Vector2(10, 10)).encloses(r):
		return false
	for q: Rect2 in KEPT + others:
		if q.intersects(r):
			return false
	return true


func _houses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	var taken: Array[Rect2] = []
	# along the street, doors on it
	var m := EraMason.new(self, "Street")
	m.seen = Settings.phone_value(230.0, 700.0)
	for s: float in [-1.0, 1.0]:
		var z := -84.0
		while z < 60.0:
			var wide := rng.randf_range(8.0, 11.5)
			var deep := rng.randf_range(8.0, 10.0)
			var x := STREET_X + s * (5.3 + deep * 0.5)
			var r := Rect2(x - deep * 0.5, z, deep, wide)
			if _fits(r, taken):
				taken.append(r)
				_house(m, Vector2(x, z + wide * 0.5), Vector3(wide - 0.2, rng.randf_range(3.6, 4.2), deep), -s * PI * 0.5, rng, true)
				z += wide + (0.0 if rng.randf() < 0.8 else 1.6)
			else:
				z += 1.5
	m.done()
	await LoadPacer.breathe()
	# behind them roof after roof
	for part in 4:
		m = EraMason.new(self, "Roofs%d" % part)
		m.seen = Settings.phone_value(330.0, 900.0)
		var box := Rect2(C - H + Vector2(H.x * (part % 2), H.y * (part / 2)), H)
		for i in 9:
			for j in 6:
				var p := box.position + Vector2((i + 0.5) * box.size.x / 9.0, (j + 0.5) * box.size.y / 6.0) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.2, 1.2))
				var size := Vector2(rng.randf_range(9.0, 13.5), rng.randf_range(8.5, 11.5))
				var r := Rect2(p - size * 0.5, size)
				if _fits(r, taken):
					taken.append(r)
					_house(m, p, Vector3(size.x, rng.randf_range(3.2, 4.2), size.y), 0.0, rng, false)
		m.done()
		await LoadPacer.breathe()


## Black stone, white joints, a flat roof; some with a room over it. `near`:
## with its door, its windows and what the street sees of it.
func _house(m: EraMason, p: Vector2, size: Vector3, yaw: float, rng: RandomNumberGenerator, near: bool) -> void:
	m.frame = Transform3D(Basis(Vector3.UP, yaw), at(p))
	var tint := _shade(rng.randi() % 20)
	m.box("stone", Vector3(0, size.y * 0.5 - 0.4, 0), Vector3(size.x, size.y + 0.8, size.z), 0.0, true, tint)
	m.box("roof", Vector3(0, size.y + 0.1, 0), Vector3(size.x - 0.9, 0.2, size.z - 0.9), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(0, size.y + 0.35, s * (size.z * 0.5 - 0.2)), Vector3(size.x, 0.7, 0.4), 0.0, false, tint * 0.95)
		m.box("stone", Vector3(s * (size.x * 0.5 - 0.2), size.y + 0.35, 0), Vector3(0.4, 0.7, size.z), 0.0, false, tint * 0.95)
	var upper := rng.randf() < (0.55 if near else 0.3)
	if upper:
		var w := size.x * rng.randf_range(0.5, 0.8)
		var x := (size.x - w) * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := 0.55 if near else 0.0
		m.box("plaster" if near and rng.randf() < 0.4 else "stone", Vector3(x, size.y + 1.5, z - 0.6), Vector3(w, 3.0, size.z * 0.78 + (1.0 if near else 0.0)), 0.0, true, tint if not near else tint * 1.1)
		m.box("roof", Vector3(x, size.y + 3.1, z - 0.6), Vector3(w + 0.5, 0.24, size.z * 0.78 + 1.5), 0.0, false)
	if near:
		var front := size.z * 0.5
		var door := rng.randf_range(-0.25, 0.25) * size.x
		m.box("plaster", Vector3(door, 1.35, front + 0.02), Vector3(1.9, 2.7, 0.06), 0.0, false, Color(0.74, 0.70, 0.62))
		m.box("wood", Vector3(door, 1.1, front + 0.06), Vector3(1.25, 2.2, 0.08), 0.0, false, TIMBER * 0.75)
		m.box("stone", Vector3(door, 0.06, front + 0.4), Vector3(1.8, 0.2, 0.7), 0.0, true, tint)
		for y: float in [1.0, 2.0, 3.0]:           # white joints
			m.box("plaster", Vector3(0, y, front + 0.005), Vector3(size.x, 0.05, 0.03), 0.0, false, Color(0.78, 0.74, 0.66))
		for s: float in [-1.0, 1.0]:
			var x := s * size.x * 0.36
			if absf(x - door) > 1.7:
				m.box("plaster", Vector3(x, 2.35, front + 0.02), Vector3(1.05, 1.15, 0.05), 0.0, false, Color(0.74, 0.70, 0.62))
				m.box("dark", Vector3(x, 2.35, front + 0.05), Vector3(0.72, 0.86, 0.05), 0.0, false)
				for k in 3:
					m.box("iron", Vector3(x - 0.2 + k * 0.2, 2.35, front + 0.08), Vector3(0.03, 0.86, 0.03), 0.0, false)
		if upper:
			for s: float in [-1.2, 1.2]:
				m.box("dark", Vector3(s, size.y + 1.5, front + 0.12), Vector3(0.8, 1.2, 0.05), 0.0, false)
				m.box("wood", Vector3(s, size.y + 1.5, front + 0.14), Vector3(0.06, 1.2, 0.05), 0.0, false, TIMBER)
		var d := m.frame * Vector3(door, 0, front)
		fronts.append([p, Vector2(size.x, size.z), yaw, Vector2(d.x, d.z), 400 + fronts.size()])
	m.frame = Transform3D.IDENTITY


# --- the court of the seamstress ---------------------------------------------------------------

## A court of black stone with a basin in it, a room open to it under an arch,
## and a door to the lane that is kept shut.
func _court() -> void:
	var g := at(COURT)
	var m := EraMason.new(self, "House", g)
	m.seen = Settings.phone_value(150.0, 400.0)
	# the walls of the court, 20 by 18; its way in is to the west
	for e: Array in [[Vector3(0, 2.2, 10.6), Vector3(23, 5.0, 0.8)], [Vector3(11.1, 2.2, 1.0), Vector3(0.8, 5.0, 20)], [Vector3(-11.1, 2.2, -6.2), Vector3(0.8, 5.0, 9.6)], [Vector3(-11.1, 2.2, 6.6), Vector3(0.8, 5.0, 8.8)], [Vector3(-11.1, 3.6, 0.4), Vector3(0.8, 2.2, 3.8)]]:
		m.box("stone", e[0], e[1], 0.0, true, _shade(int((e[0] as Vector3).x)))
		m.box("plaster", (e[0] as Vector3) + Vector3(0, 0.9, 0), (e[1] as Vector3) * Vector3(1, 0.012, 1) + Vector3(0.04, 0, 0.04), 0.0, false, Color(0.78, 0.74, 0.66))
	# the house: closed rooms either side of the open one
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * 7.6, 2.4, -7.4), Vector3(7.0, 5.4, 6.4), 0.0, true, _shade(7))
		m.box("plaster", Vector3(s * 6.4, 2.0, -4.17), Vector3(1.3, 1.8, 0.06), 0.0, false, Color(0.76, 0.72, 0.64))
		m.box("dark", Vector3(s * 6.4, 2.0, -4.14), Vector3(0.9, 1.4, 0.06), 0.0, false)
		m.box("plaster", Vector3(s * 9.0, 2.0, -4.17), Vector3(1.3, 1.8, 0.06), 0.0, false, Color(0.76, 0.72, 0.64))
		m.box("dark", Vector3(s * 9.0, 2.0, -4.14), Vector3(0.9, 1.4, 0.06), 0.0, false)
		for y: float in [1.0, 3.2, 4.4]:
			m.box("plaster", Vector3(s * 7.6, y, -4.185), Vector3(7.0, 0.07, 0.05), 0.0, false, Color(0.78, 0.74, 0.66))
	m.box("stone", Vector3(0, 2.4, -10.2), Vector3(8.4, 5.4, 0.8), 0.0, true, _shade(5))
	m.box("stone", Vector3(0, 4.5, -7.2), Vector3(8.2, 1.2, 6.0), 0.0, false, _shade(6))
	m.box("roof", Vector3(0, 5.2, -7.3), Vector3(22.6, 0.3, 6.9), 0.0, false)
	m.box("stone", Vector3(0, 0.02, -7.2), Vector3(8.2, 0.5, 6.0), 0.0, true, _shade(3))
	for s: float in [-1.0, 1.0]:                # the arch's shoulders
		m.box("stone", Vector3(s * 3.5, 3.5, -4.4), Vector3(1.3, 1.0, 0.5), 0.0, false, _shade(9))
	m.box("red_cloth", Vector3(0, 0.30, -8.4), Vector3(6.6, 0.05, 1.6), 0.0, false)
	m.box("ochre_cloth", Vector3(-2.9, 0.30, -6.4), Vector3(1.2, 0.05, 2.6), 0.0, false)
	m.thing("quilts", Vector3(2.9, 0.28, -9.2), 0.1)
	m.thing("quilts", Vector3(1.6, 0.28, -9.3), -0.1)
	m.thing("oil_lamp", Vector3(-0.6, 0.28, -7.6), 0.0)
	m.thing("tea_things", Vector3(0.5, 0.29, -6.4), 0.3)
	for q: Array in [["big_jar", -9.6, -2.6, 0.0], ["water_jar", -9.0, -2.0, 0.7], ["basket", 9.8, -2.4, 0.3], ["log_seat", 7.0, 7.6, 1.4], ["copper_pot", 9.4, -1.4, 0.0], ["washing", 6.4, 4.4, 0.5]]:
		m.thing(q[0], Vector3(q[1], 0, q[2]), q[3])
	# the basin
	for e: Array in [[Vector3(0, 0.25, 3.7), Vector3(4.4, 0.6, 0.3)], [Vector3(0, 0.25, 0.3), Vector3(4.4, 0.6, 0.3)], [Vector3(-2.05, 0.25, 2.0), Vector3(0.3, 0.6, 3.1)], [Vector3(2.05, 0.25, 2.0), Vector3(0.3, 0.6, 3.1)]]:
		m.box("stone", e[0], e[1], 0.0, true, _shade(2) * 1.3)
	m.done()
	var w := DimdimFort.water_sheet(Vector2(1.95, 1.6))
	w.position = g + Vector3(0, 0.42, 2.0)
	add_child(w)
	spots.court = g + Vector3(-5.0, 0.0, 1.0)
	spots.open_room = g + Vector3(0.0, 0.30, -6.2)
	spots.court_door = at(COURT + Vector2(-13.6, 0.4))


## Whether somebody there stands on the floor of the open room.
func floor_here(x: float, z: float) -> float:
	return spots.open_room.y if absf(x - COURT.x) < 4.1 and absf(z - COURT.y + 7.2) < 3.0 else -INF


# --- the street ---------------------------------------------------------------------------------

func _street() -> void:
	var m := EraMason.new(self, "Minaret")
	m.seen = 900.0
	var g := at(Vector2(-342, -19))
	m.frame = Transform3D(Basis.IDENTITY, g)
	# a tower for the call that stands on four pillars, as one in this city does
	for q: Vector2 in [Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(-1.3, 1.3), Vector2(1.3, 1.3)]:
		m.turned("stone", Vector3(q.x, -0.2, q.y), PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.30, 0.3), Vector2(0.28, 2.2), Vector2(0.44, 2.5)]), 12, false, true, BASALT)
	m.box("stone", Vector3(0, 2.6, 0), Vector3(3.6, 0.7, 3.6), 0.0, true, _shade(1))
	for k in 6:
		m.box("stone" if k % 2 == 0 else "plaster", Vector3(0, 3.9 + k * 2.0, 0), Vector3(3.0, 2.0, 3.0), 0.0, k == 0, _shade(k) if k % 2 == 0 else Color(0.62, 0.58, 0.52))
	m.box("stone", Vector3(0, 15.0, 0), Vector3(4.0, 0.4, 4.0), 0.0, false, _shade(2))
	m.box("stone", Vector3(0, 16.6, 0), Vector3(1.9, 3.0, 1.9), 0.0, false, _shade(3))
	m.turned("roof", Vector3(0, 18.1, 0), PackedVector2Array([Vector2(1.3, 0.0), Vector2(0.02, 1.9)]), 14)
	m.frame = Transform3D.IDENTITY
	m.done()
	for q: Array in [["basket_of_apples", -333.8, 34, 0.0], ["grain_sack", -334.0, 32.4, 0.4], ["basket", -326.2, 29, 0.3], ["big_jar", -326.0, 26, 0.0], ["big_jar", -326.1, 24.8, 0.0], ["cart", -326.6, -40, 1.5], ["copper_pot", -334.0, 16, 0.0], ["copper_pot", -334.1, 15, 0.9], ["bundle", -326.0, -14, 0.2], ["basket_of_apples", -334.0, -44, 1.0], ["log_seat", -326.0, 42, 1.5], ["tea_table", -334.0, 48, 0.2], ["tea_table", -336.4, 50, 1.0]]:
		thing(market, q[0], Vector2(q[1], q[2]), q[3])
	spots.street = at(Vector2(-330, 22))
	spots.market = at(Vector2(-330, 32))
	spots.tea = at(Vector2(-337.6, 47.6))
	spots.minaret = at(Vector2(-337.0, -19))
	spots.office = at(Vector2(-330, -52))


# --- the bridge ------------------------------------------------------------------------------------

## Ten arches of black stone over the Tigris, higher in the middle.
func _bridge() -> void:
	var b := ZinarLand.BRIDGE
	var half := ZinarLand.BRIDGE_HALF
	var m := EraMason.new(self, "Bridge")
	m.seen = 900.0
	var n := 20
	for i in n:
		var z := b.y - half + (i + 0.5) * half * 2.0 / n
		var top := deck(z)
		# each length lies as steep as the bridge is there: level lengths made steps nobody could walk up
		var lean := Vector2(-atan2(deck(z + half / n) - deck(z - half / n), half * 2.0 / n), 0.0)
		m.box("stone", Vector3(b.x, top - 0.45, z), Vector3(6.0, 0.9, half * 2.0 / n + 0.12), 0.0, true, _shade(i), lean)
		for s: float in [-1.0, 1.0]:
			m.box("stone", Vector3(b.x + s * 2.75, top + 0.42, z), Vector3(0.5, 0.95, half * 2.0 / n + 0.1), 0.0, true, _shade(i + 2), lean)
	for i in 11:
		var z := b.y - half + i * half * 0.2
		var top := deck(clampf(z, b.y - half + 0.1, b.y + half - 0.1)) - 0.8
		var low := land.height(b.x, z) - 1.5
		m.box("stone", Vector3(b.x, (top + low) * 0.5, z), Vector3(5.6, top - low, 1.9), 0.0, true, _shade(i * 3))
		for s: float in [-1.0, 1.0]:                # breakwaters
			m.box("stone", Vector3(b.x + s * 3.3, low + 1.9, z), Vector3(1.5, 3.8, 1.5), PI * 0.25, false, _shade(i))
		if i < 10:
			for k in 3:                              # the shoulders of each arch
				for s: float in [-1.0, 1.0]:
					var a := (k + 0.5) / 3.0
					m.box("stone", Vector3(b.x, top + 0.1 - 1.5 * a * a, z + half * 0.1 + s * (half * 0.1 - 0.5 - 1.6 * (1.0 - a))), Vector3(5.5, 1.5 * a + 0.5, 1.15), 0.0, false, _shade(i + k))
	m.done()
	spots.bridge_near = at(Vector2(b.x, b.y - half - 4.0))
	spots.bridge = Vector3(b.x, deck(b.y), b.y)
	spots.bridge_far = at(Vector2(b.x, b.y + half + 4.0))


static func deck(z: float) -> float:
	var a := (z - ZinarLand.BRIDGE.y) / ZinarLand.BRIDGE_HALF
	return 44.6 + 3.2 * (1.0 - a * a)


func bridge_floor(x: float, z: float) -> float:
	return deck(z) if absf(x - ZinarLand.BRIDGE.x) < 2.6 and absf(z - ZinarLand.BRIDGE.y) < ZinarLand.BRIDGE_HALF else -INF


func put(state: Dictionary) -> void:
	DimdimCountry._show(shut, state.get("shut", false))
	DimdimCountry._show(market, state.get("market", false))
