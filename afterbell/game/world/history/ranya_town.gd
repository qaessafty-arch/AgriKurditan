class_name RanyaTown
extends Node3D
## Ranya for "The March Uprising" (docs/HISTORY.md): one street of it, with the
## great mosque whose loudspeakers woke the town, a tea house opposite, a
## workshop for radios, the station of the security police at its end, and the
## houses behind.
##
## From the account of somebody who was there: the mosque, its loudspeakers, a
## tea house near it in which a radio station was set up, barrels and green
## market tables across the street, the prisoners brought together before the
## mosque. Where each of them stood in the street is made up, and so is every
## other house.

const T := RanyaLand.TOWN
const Z := RanyaLand.STREET_Z
## Houses on the street: x, wide, deep, high. The north side looks south.
const NORTH := [[-252, 9.0, 8.4, 3.2], [-241, 9.6, 8.6, 6.3], [-187, 9.4, 8.4, 6.3], [-176, 9.0, 8.2, 3.2], [-155, 9.6, 8.6, 6.3], [-144, 9.0, 8.4, 3.2], [-133, 9.4, 8.2, 3.2]]
const SOUTH := [[-286, 9.4, 8.4, 3.2], [-275, 9.0, 8.2, 6.3], [-264, 9.4, 8.6, 3.2], [-253, 9.0, 8.4, 3.2], [-242, 9.4, 8.4, 6.3], [-194, 8.6, 8.4, 6.3], [-183, 9.0, 8.4, 3.2], [-158, 9.4, 8.6, 3.2], [-147, 9.2, 8.4, 6.3], [-136, 9.0, 8.4, 3.2]]
## The rows behind: x, z, wide, deep, high, turned.
const BEHIND := [[-254, 62, 9.6, 8.6, 3.2, 0], [-240, 60, 9.4, 8.6, 3.2, 90], [-186, 60, 9.6, 8.6, 3.2, 180], [-172, 58, 9.4, 8.4, 6.3, 0], [-156, 60, 9.4, 8.6, 3.2, 0], [-141, 60, 9.2, 8.4, 3.2, 270], [-214, 42, 9.6, 8.6, 3.2, 0], [-198, 40, 9.2, 8.4, 3.2, 0], [-232, 40, 9.4, 8.6, 6.3, 0], [-180, 38, 9.4, 8.4, 3.2, 0],
	[-280, 126, 9.6, 8.6, 3.2, 180], [-266, 124, 9.4, 8.6, 6.3, 90], [-250, 126, 9.6, 8.4, 3.2, 180], [-234, 124, 9.2, 8.6, 3.2, 270], [-216, 126, 9.4, 8.6, 3.2, 180], [-200, 126, 9.6, 8.4, 6.3, 180], [-184, 126, 9.0, 8.4, 3.2, 90], [-150, 126, 9.4, 8.6, 3.2, 180], [-136, 124, 9.2, 8.4, 3.2, 180],
	[-258, 146, 9.4, 8.6, 3.2, 180], [-240, 146, 9.4, 8.4, 3.2, 180], [-222, 148, 9.4, 8.6, 3.2, 180], [-204, 148, 9.4, 8.6, 3.2, 180], [-168, 150, 9.4, 8.6, 3.2, 180], [-150, 148, 9.4, 8.6, 3.2, 180]]
const MOSQUE := Vector2(-212, 70)
const STATION := Vector2(-276, 70)
const HOME := Vector2(-167, 124)
const SHOP := Vector2(-229.5, 101.6)        ## where radios are mended
const TEA := Vector2(-210, 102.4)
const SHUT_X := -236.0                      ## where the street is barred
const GREEN := Color(0.62, 0.78, 0.70)

var land: RanyaLand
var spots := {}
var fronts: Array = []                      ## [middle, size, turn, door, number]
var market: Node3D                          ## the stalls of a common morning
var bars: Node3D                            ## what was dragged across the street
var banner: Node3D                          ## the picture by the station
var signs: Node3D                           ## lamps and cloths of the days after
var floors: Array = []                      ## [Rect2, height]: what is walked on over the ground


func _init(l: RanyaLand) -> void:
	land = l
	name = "Town"


func build() -> void:
	market = _group("Market")
	bars = _group("Bars")
	banner = _group("Banner")
	signs = _group("Signs")
	_houses()
	await LoadPacer.breathe()
	_mosque()
	await LoadPacer.breathe()
	_station()
	_tea_house()
	_workshop()
	await LoadPacer.breathe()
	_home()
	_street()
	_bars()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0, seen := 80.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


func _house(m: EraMason, p: Vector2, size: Vector3, yaw: float, number: int, plain: bool) -> void:
	var door := EraBlock.build(m, at(p), size, yaw, number, plain)
	fronts.append([p, Vector2(size.x, size.z), yaw, Vector2(door.x, door.z), number])


func _houses() -> void:
	# in three parts, so that what is behind one is not drawn
	var parts := {}
	for k in 3:
		parts[k] = EraMason.new(self, "Houses%d" % k)
		(parts[k] as EraMason).seen = Settings.phone_value(260.0, 900.0)
	var part := func(x: float) -> EraMason: return parts[0 if x < -238.0 else (1 if x < -178.0 else 2)]
	for i in NORTH.size():
		var h: Array = NORTH[i]
		_house(part.call(h[0]), Vector2(h[0], Z - 6.2 - h[2] * 0.5), Vector3(h[1], h[3], h[2]), 0.0, 100 + i, false)
	for i in SOUTH.size():
		var h: Array = SOUTH[i]
		_house(part.call(h[0]), Vector2(h[0], Z + 6.2 + h[2] * 0.5), Vector3(h[1], h[3], h[2]), PI, 140 + i, false)
	for i in BEHIND.size():
		var h: Array = BEHIND[i]
		_house(part.call(h[0]), Vector2(h[0], h[1]), Vector3(h[2], h[4], h[3]), deg_to_rad(h[5]), 180 + i, true)
	# yards behind the street
	for y: Array in [[-258, 78, -236, 78, 9.0], [-258, 78, -258, 68, -1.0], [-236, 78, -236, 66, -1.0], [-192, 78, -162, 78, 24.0], [-260, 116, -230, 116, 6.0], [-200, 116, -178, 116, 5.0], [-162, 114, -130, 114, 20.0], [-130, 114, -130, 130, -1.0]]:
		EraBlock.yard_wall(part.call(y[0]), at(Vector2(y[0], y[1])), at(Vector2(y[2], y[3])), y[4], int(absf(y[0] + y[1])))
	for k: int in parts:
		(parts[k] as EraMason).done()


# --- the great mosque --------------------------------------------------------------------

## A hall with a low dome, a porch of arches, one minaret, a court behind a
## wall with a wide gate, and a stair up its side to the roof.
func _mosque() -> void:
	var c := at(MOSQUE)
	var m := EraMason.new(self, "Mosque", c)
	m.seen = 1100.0
	var pale := Color(1.0, 0.99, 0.95)
	m.box("coat", Vector3(0, 1.9, -3.0), Vector3(17.0, 5.0, 11.0), 0.0, true, pale)
	m.box("cement", Vector3(0, 4.46, -3.0), Vector3(17.5, 0.16, 11.5), 0.0, false)
	for s: float in [-1.0, 1.0]:                       # the low wall round its roof, open where the stair comes up
		m.box("coat", Vector3(0, 4.86, -3.0 + s * 5.5), Vector3(17.2, 0.8, 0.22), 0.0, true, pale)
	m.box("coat", Vector3(-8.5, 4.86, -3.0), Vector3(0.22, 0.8, 11.0), 0.0, true, pale)
	m.box("coat", Vector3(8.5, 4.86, -4.4), Vector3(0.22, 0.8, 8.2), 0.0, true, pale)
	m.box("coat", Vector3(8.5, 4.86, 2.1), Vector3(0.22, 0.8, 0.8), 0.0, true, pale)
	# the dome on its drum
	m.turned("coat", Vector3(0, 4.5, -4.2), PackedVector2Array([Vector2(3.4, 0), Vector2(3.4, 1.0)]), 20, false, true, pale)
	var dome := PackedVector2Array()
	for k in 9:
		var a := k / 8.0 * PI * 0.5
		dome.append(Vector2(3.3 * cos(a) + 0.01, 1.0 + 2.7 * sin(a)))
	m.turned("green_iron", Vector3(0, 4.5, -4.2), dome, 20, false, false)
	# the porch
	for i in 6:
		m.box("coat", Vector3(-7.0 + i * 2.8, 1.5, 5.2), Vector3(0.46, 3.2, 0.46), 0.0, true, pale)
	m.box("coat", Vector3(0, 3.3, 5.2), Vector3(15.0, 0.6, 0.5), 0.0, false, pale)
	m.box("cement", Vector3(0, 3.64, 3.9), Vector3(15.4, 0.16, 3.4), 0.0, false)
	m.box("floor", Vector3(0, -0.1, 3.9), Vector3(15.4, 0.44, 3.6))
	for i in 5:
		var x := -5.6 + i * 2.8
		if i == 2:
			m.box("walnut", Vector3(x, 1.24, 2.56), Vector3(1.5, 2.3, 0.10), 0.0, false)
			for s: float in [-0.37, 0.37]:
				m.box("timber", Vector3(x + s, 1.3, 2.62), Vector3(0.5, 1.7, 0.04), 0.0, false)
		else:
			m.box("pale_wood", Vector3(x, 1.7, 2.54), Vector3(1.2, 1.5, 0.06), 0.0, false)
			m.box("pane", Vector3(x, 1.7, 2.57), Vector3(1.05, 1.36, 0.04), 0.0, false)
	# the stair to the roof, along the east wall
	m.stairs("cement", Vector3(9.5, 0.0, 9.2), Vector3(9.5, 4.54, 0.6), 1.5)
	m.box("cement", Vector3(9.5, 4.40, -0.1), Vector3(1.7, 0.28, 1.8))
	m.box("cement", Vector3(9.0, 4.40, 1.0), Vector3(1.6, 0.28, 1.2), 0.0, true)
	# the minaret
	var mp := Vector3(-10.4, 0, -6.0)
	m.box("coat", mp + Vector3(0, 2.6, 0), Vector3(2.9, 6.4, 2.9), 0.0, true, pale)
	m.turned("coat", mp + Vector3(0, 5.8, 0), PackedVector2Array([Vector2(1.16, 0), Vector2(1.02, 10.0), Vector2(1.5, 10.7), Vector2(1.5, 10.9)]), 16, false, false, pale)
	m.turned("cement", mp + Vector3(0, 16.7, 0), PackedVector2Array([Vector2(1.56, 0), Vector2(1.56, 0.95), Vector2(1.46, 0.95)]), 16, false, false)
	m.turned("coat", mp + Vector3(0, 16.7, 0), PackedVector2Array([Vector2(0.74, 0), Vector2(0.72, 2.9), Vector2(0.95, 3.0), Vector2(0.55, 4.0), Vector2(0.02, 5.2)]), 14, false, false, pale)
	# the court and its wall; the gate to the street is wide
	for w: Array in [[Vector3(-13.5, 0, -10), Vector3(-13.5, 0, 14.6)], [Vector3(12.6, 0, -10), Vector3(12.6, 0, 14.6)], [Vector3(-13.5, 0, 14.6), Vector3(-3.2, 0, 14.6)], [Vector3(3.2, 0, 14.6), Vector3(12.6, 0, 14.6)]]:
		EraBlock.yard_wall(m, w[0], w[1], -1.0, 1, 1.5)
	for s: float in [-1.0, 1.0]:
		m.box("coat", Vector3(s * 3.1, 1.6, 14.6), Vector3(0.6, 3.6, 0.6), 0.0, true, pale)
	m.box("green_iron", Vector3(0, 3.3, 14.6), Vector3(6.4, 0.14, 0.14), 0.0, false)
	# where one washes: a row of taps over a trough
	m.box("cement", Vector3(-9.6, 0.25, 9.5), Vector3(0.9, 0.5, 5.0))
	m.box("cement", Vector3(-10.0, 0.9, 9.5), Vector3(0.2, 1.3, 5.0))
	for i in 5:
		m.box("brass", Vector3(-9.8, 0.95, 7.5 + i), Vector3(0.20, 0.03, 0.03), 0.0, false)
		m.box("cement", Vector3(-8.7, 0.16, 7.5 + i), Vector3(0.36, 0.34, 0.36), 0.0, false)
	m.thing("loudspeakers", Vector3(5.6, 4.54, 0.6), 0.5)
	m.thing("loudspeakers", mp + Vector3(0, 16.9, 0.9), 0.9)
	m.thing("amplifier", Vector3(3.9, 0.9, 3.3), PI)
	m.box("timber", Vector3(3.9, 0.5, 3.3), Vector3(1.3, 0.75, 0.6))
	m.done()
	floors.append([Rect2(c.x - 8.6, c.z - 8.6, 18.9, 11.2), c.y + 4.54, 2.0])
	spots.horn = c + Vector3(5.2, 4.54, -0.4)
	spots.roof = c + Vector3(7.0, 4.54, -0.3)
	spots.stair_foot = at(MOSQUE + Vector2(9.5, 10.4))
	spots.amplifier = c + Vector3(3.9, 0.12, 4.1)
	floors.append([Rect2(c.x - 7.6, c.z + 2.1, 15.2, 3.5), c.y + 0.12, 1.0])
	spots.porch = c + Vector3(-0.4, 0.12, 3.9)
	spots.court = at(MOSQUE + Vector2(0, 9.6))
	spots.mosque_gate = at(MOSQUE + Vector2(0, 17.0))
	spots.taps = at(MOSQUE + Vector2(-7.6, 9.4))


# --- the security police -------------------------------------------------------------------

func _station() -> void:
	var c := at(STATION)
	var m := EraMason.new(self, "Station", c)
	m.seen = 700.0
	var coat := Color(0.86, 0.84, 0.76)
	m.box("coat", Vector3(0, 3.0, -4.0), Vector3(16.0, 7.0, 9.0), 0.0, true, coat)
	for y: float in [3.3, 6.56]:
		m.box("cement", Vector3(0, y, -3.8), Vector3(16.6, 0.2, 9.9), 0.0, false)
	for f in 2:
		for i in 5:
			var x := -6.0 + i * 3.0
			if f == 0 and i == 2:
				m.box("dark", Vector3(x, 1.2, 0.52), Vector3(1.5, 2.3, 0.06), 0.0, false)
				continue
			m.box("pale_wood", Vector3(x, 1.75 + f * 3.3, 0.52), Vector3(1.4, 1.1, 0.06), 0.0, false)
			m.box("pane", Vector3(x, 1.75 + f * 3.3, 0.55), Vector3(1.24, 0.96, 0.04), 0.0, false)
			for k in 7:
				m.box("iron", Vector3(x - 0.54 + k * 0.18, 1.75 + f * 3.3, 0.64), Vector3(0.025, 1.1, 0.025), 0.0, false)
	m.box("cement", Vector3(0, 0.05, 1.3), Vector3(3.0, 0.3, 1.7))
	EraBlock.yard_wall(m, Vector3(-11, 0, 16.0), Vector3(-2.2, 0, 16.0), -1.0, 2, 2.3)
	EraBlock.yard_wall(m, Vector3(2.2, 0, 16.0), Vector3(11, 0, 16.0), -1.0, 2, 2.3)
	for x: float in [-11.0, 11.0]:
		EraBlock.yard_wall(m, Vector3(x, 0, -9), Vector3(x, 0, 16), -1.0, 2, 2.3)
	# what they stand behind: sacks by the gate, a low wall in the yard
	for q: Array in [[-3.4, 18.2, 0.0], [3.6, 18.2, 0.0], [-5.0, 8.0, 0.1], [5.2, 9.0, -0.1]]:
		m.thing("sack_wall", Vector3(q[0], 0, q[1]), q[2])
		m._solid(_box(Vector3(2.0, 0.95, 0.4)), Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.45, q[1])))
	m.thing("army_car", Vector3(7.4, 0, 4.4), 2.6)
	m._solid(_box(Vector3(1.6, 1.5, 3.6)), Transform3D(Basis(Vector3.UP, 2.6), Vector3(7.4, 0.7, 4.4)))
	m.done()
	spots.station = at(STATION + Vector2(0, 11.0))
	spots.station_gate = at(STATION + Vector2(0, 19.4))
	spots.station_door = at(STATION + Vector2(0, 3.4))
	# the man on the wall: a picture with no face that one could name
	var f := EraMason.new(banner, "Board", at(STATION + Vector2(13.2, 17.4)))
	f.seen = 160.0
	f.box("iron", Vector3(-1.1, 1.6, 0), Vector3(0.09, 3.8, 0.09))
	f.box("iron", Vector3(1.1, 1.6, 0), Vector3(0.09, 3.8, 0.09))
	f.box("pale_wood", Vector3(0, 2.7, 0), Vector3(2.5, 2.9, 0.08), 0.0, false)
	f.box("green_cloth", Vector3(0, 2.7, 0.045), Vector3(2.3, 2.7, 0.02), 0.0, false)
	f.box("khaki", Vector3(0, 1.95, 0.062), Vector3(1.5, 1.1, 0.02), 0.0, false)
	f.box("dark_clay", Vector3(0, 2.9, 0.066), Vector3(0.62, 0.8, 0.02), 0.0, false)
	f.box("dark", Vector3(0, 3.28, 0.072), Vector3(0.76, 0.22, 0.02), 0.0, false)
	f.done()
	spots.picture = at(STATION + Vector2(13.2, 19.4))


static func _box(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


# --- tea house, workshop, home ---------------------------------------------------------------

## Open to the street under a slab on round posts; benches, a radio, a stove.
func _tea_house() -> void:
	var c := at(TEA)
	c.y = land.height(TEA.x, Z + 5.0) + 0.14
	var m := EraMason.new(self, "TeaHouse", c)
	m.seen = 300.0
	_room(m, Vector2(11.6, 8.0), Color(0.86, 0.90, 0.88))
	for s: float in [-1.9, 1.9]:
		m.box("iron", Vector3(s, 1.5, -3.8), Vector3(0.12, 3.0, 0.12))
	m.box("timber", Vector3(0, 0.45, 3.35), Vector3(10.6, 0.08, 0.6))
	m.box("red_cloth", Vector3(0, 0.50, 3.35), Vector3(10.4, 0.03, 0.55), 0.0, false)
	m.box("cement", Vector3(-4.6, 0.5, 1.2), Vector3(1.3, 1.0, 2.4))
	m.thing("tea_things", Vector3(-4.6, 1.0, 1.0), PI * 0.5)
	m.thing("copper_pot", Vector3(-4.6, 1.0, 2.0), 0.3)
	m.box("timber", Vector3(4.9, 1.35, 3.5), Vector3(1.0, 0.05, 0.4), 0.0, false)
	m.thing("cassette_radio", Vector3(4.9, 1.38, 3.5), PI)
	for q: Array in [[-1.6, 0.8, 0.2], [1.6, 1.0, 1.2], [3.4, -1.6, 2.2], [-2.2, -1.9, 0.6]]:
		m.thing("tea_table", Vector3(q[0], 0.0, q[1]), q[2])
	m.done()
	floors.append([Rect2(c.x - 5.9, c.z - 4.1, 11.8, 8.2), c.y, 1.0])
	spots.tea = c + Vector3(0.2, 0, -1.0)
	spots.tea_radio = c + Vector3(4.6, 0, 2.6)
	spots.tea_bench = c + Vector3(0.4, 0, 2.75)
	spots.tea_front = at(Vector2(TEA.x, Z + 3.2))
	# the days after: a board on the roof, and the mast of the station in the tea house
	var w := EraMason.new(signs, "Mast", c + Vector3(3.0, 3.3, 1.0))
	w.box("iron", Vector3(0, 3.0, 0), Vector3(0.07, 6.0, 0.07), 0.0, false)
	for k in 3:
		w.box("iron", Vector3(0, 2.0 + k * 1.6, 0), Vector3(1.5 - k * 0.3, 0.03, 0.03), 0.6 * k, false)
	w.done()


## Four walls less the one to the street, a floor and a slab. -z is the street.
func _room(m: EraMason, size: Vector2, coat: Color) -> void:
	m.box("coat", Vector3(0, 1.4, size.y * 0.5 - 0.15), Vector3(size.x, 3.6, 0.3), 0.0, true, coat)
	for s: float in [-1.0, 1.0]:
		m.box("coat", Vector3(s * (size.x * 0.5 - 0.15), 1.4, 0), Vector3(0.3, 3.6, size.y), 0.0, true, coat)
	m.box("floor", Vector3(0, -0.35, 0), Vector3(size.x, 0.7, size.y))
	m.box("cement", Vector3(0, 3.28, -0.3), Vector3(size.x + 0.4, 0.2, size.y + 1.0))
	m.box("coat", Vector3(0, 3.0, -size.y * 0.5 + 0.15), Vector3(size.x, 0.4, 0.26), 0.0, false, coat)


func _workshop() -> void:
	var c := at(SHOP)
	c.y = land.height(SHOP.x, Z + 5.0) + 0.14
	var m := EraMason.new(self, "Workshop", c)
	m.seen = 220.0
	_room(m, Vector2(6.0, 6.4), Color(0.96, 0.88, 0.76))
	m.box("timber", Vector3(0, 0.86, 2.3), Vector3(4.6, 0.07, 0.9))
	for s: float in [-2.1, 2.1]:
		m.box("timber", Vector3(s, 0.42, 2.3), Vector3(0.1, 0.85, 0.8), 0.0, false)
	m.thing("wireless", Vector3(-1.5, 0.9, 2.3), PI)
	m.thing("cassette_radio", Vector3(-0.5, 0.9, 2.4), PI + 0.3)
	m.thing("amplifier", Vector3(1.0, 0.9, 2.3), PI)
	for y: float in [1.5, 2.1]:
		m.box("timber", Vector3(0, y, 2.8), Vector3(4.6, 0.05, 0.36), 0.0, false)
		for i in 5:
			m.thing(["wireless", "cassette_radio"][(i + int(y)) % 2], Vector3(-1.9 + i * 0.95, y + 0.03, 2.8), PI + 0.1 * sin(i * 2.0))
	m.done()
	floors.append([Rect2(c.x - 3.1, c.z - 3.3, 6.2, 6.6), c.y, 1.0])
	spots.workshop = c + Vector3(0.6, 0, 0.2)
	spots.bench = c + Vector3(0.2, 0, 1.35)
	spots.shop_front = at(Vector2(SHOP.x, Z + 3.4))


func _home() -> void:
	var home := RojanHouse.build("plaster", 8.4, 7.0, 3.0, 1991, "two_room", {"stair": 0.35, "window": 0.8})
	home.name = "Home"
	home.position = at(HOME, 0.05)
	home.rotation.y = PI
	add_child(home)
	spots.home = home.transform * (home.get_meta("door") as Vector3) + Vector3(0, 0, -1.7)
	spots.yard = at(HOME + Vector2(3.0, -7.4))
	spots.lane = at(Vector2(-169.5, 104))


# --- the street -----------------------------------------------------------------------------------

func _street() -> void:
	var m := EraMason.new(self, "Poles")
	m.seen = Settings.phone_value(200.0, 420.0)
	var tops := PackedVector3Array()
	for i in 8:
		var c := at(Vector2(-298.0 + i * 24.0, Z + 5.2))
		m.box("cement", c + Vector3(0, 3.4, 0), Vector3(0.22, 7.6, 0.22), 0.0, true)
		m.box("iron", c + Vector3(0, 6.9, 0), Vector3(0.07, 0.07, 1.3), 0.0, false)
		tops.append(c + Vector3(0, 7.0, 0))
	# kerbs, broken here and there
	for s: float in [-1.0, 1.0]:
		for i in 34:
			var x := -294.0 + i * 5.0
			if s < 0.0 and (absf(x - MOSQUE.x) < 4.0 or absf(x - STATION.x) < 4.0):
				continue
			if s > 0.0 and (absf(x + 169.5) < 4.0 or absf(x - TEA.x) < 6.5 or absf(x - SHOP.x) < 4.5):
				continue
			m.box("cement", at(Vector2(x, Z + s * 4.55), 0.03), Vector3(4.9, 0.20, 0.24), 0.0, false)
	m.done()
	add_child(wires(tops, Vector3(0, 0, 0.55)))
	# stalls
	for q: Array in [[-262, 88.6, "basket_of_apples"], [-256, 88.8, "grain_sack"], [-248, 95.6, "basket"], [-243, 95.4, "basket_of_apples"], [-200, 88.4, "basket"], [-190, 88.6, "basket_of_apples"], [-184, 95.6, "grain_sack"], [-178, 88.6, "basket"]]:
		thing(market, "market_table", Vector2(q[0], q[1]), 0.05 * sin(float(q[0])))
		for k in 3:
			thing(market, q[2], Vector2(float(q[0]) - 0.6 + k * 0.6, q[1]), k * 1.3, 0.62, 0.81, 45.0)
	spots.street = at(Vector2(-216, Z))
	spots.street_west = at(Vector2(-256, Z))
	spots.street_east = at(Vector2(-140, Z))
	spots.east_out = at(Vector2(-114, Z))
	spots.tables = at(Vector2(-246.5, 94.2))
	spots.drums = at(Vector2(-222.6, 95.0))
	spots.tyres = at(Vector2(-250.0, 97.4))


## Wires from pole to pole, two and two, hanging.
static func wires(tops: PackedVector3Array, side: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for i in tops.size() - 1:
		for s: float in [-1.0, 1.0]:
			for k in 10:
				for e: int in [k, k + 1]:
					var t := e / 10.0
					st.add_vertex(tops[i].lerp(tops[i + 1], t) + side * s - Vector3.UP * 0.5 * sin(t * PI))
	var mi := MeshInstance3D.new()
	mi.name = "Wires"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.09, 0.09, 0.09)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.visibility_range_end = 70.0
	return mi


## Green tables on their sides, barrels, tyres, a cart: what there was.
func _bars() -> void:
	var m := EraMason.new(bars, "Barricade")
	m.seen = 200.0
	for q: Array in [["table_down", -236.0, 88.6, -PI * 0.5, Vector3(1.9, 1.0, 0.5)], ["oil_barrels", -235.4, 91.4, 0.3, Vector3(1.9, 0.9, 1.0)], ["table_down", -236.2, 94.6, -PI * 0.5 + 0.1, Vector3(1.9, 1.0, 0.5)], ["tyres", -233.6, 95.8, 0.2, Vector3(1.5, 0.6, 0.9)], ["table_down", -247.6, 90.0, -PI * 0.5, Vector3(1.9, 1.0, 0.5)], ["oil_barrels", -249.0, 95.6, 1.2, Vector3(1.9, 0.9, 1.0)], ["table_down", -259.0, 89.4, -PI * 0.5 - 0.1, Vector3(1.9, 1.0, 0.5)], ["tyres", -260.0, 95.0, 1.4, Vector3(1.5, 0.6, 0.9)]]:
		var p := at(Vector2(q[1], q[2]))
		m.thing(q[0], p, q[3])
		m._solid(_box(q[4]), Transform3D(Basis(Vector3.UP, q[3]), p + Vector3(0, (q[4] as Vector3).y * 0.5, 0)))
	m.done()
	spots.barricade = at(Vector2(-232.6, 90.6))
	spots.barricade_south = at(Vector2(-233.4, 93.4))


func put(state: Dictionary) -> void:
	var barred: bool = state.get("barred", false)
	DimdimCountry._show(bars, barred)
	DimdimCountry._show(market, state.get("market", false))
	DimdimCountry._show(banner, state.get("banner", false))
	DimdimCountry._show(signs, state.get("station", false))


## The height of the floor here, or -INF where there is only ground. Of a roof
## that one can also stand under, the ground is what counts here.
func floor_here(x: float, z: float) -> float:
	for f: Array in floors:
		if (f[0] as Rect2).has_point(Vector2(x, z)):
			return f[1]
	return -INF
