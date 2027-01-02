class_name KobaneTown
extends Node3D
## Kobanê for the chapter of that name (docs/HISTORY.md): blocks of cement
## houses between straight streets, an old bakery with its own oven beside the
## street of the big one, and the same houses after four months: in the west
## most of them stand, in the east hardly one.
##
## Written down are an old bakery that was put in order during the siege, cloths
## hung across the streets against those who fired from far off, and that the
## east of the town was destroyed. Which house stood where is ours.

const L := preload("res://world/history/kobane_land.gd")
const BAKERY := Vector2(-58, -139.6)          ## its open side looks north to the street
const BIG := Vector2(-20, -161.2)               ## the bakery with the machine
const HOME := Vector2(-86, -138)
const ROW := [Vector2(58, -36), Vector2(70.4, -36), Vector2(82.8, -36)]      ## houses one goes through by the walls
const SCHOOL := Vector2(114, -34)
const SQUARE := Vector2(-70, -66)             ## where the bundle came down
const LANE := Vector2(-70, -36)               ## the way to it from the south
## Blocks of houses: x from, x to, z from, z to. `L.MAIN_X` lies between the second and the third.
const ACROSS := [[-118.0, -45.0], [-35.0, 13.5], [26.5, 75.5], [86.5, 150.0]]
const DOWN := [[-234.0, -155.6], [-144.4, -55.6], [-44.4, 48.0]]
const WIDE := 11.9                            ## one house and the gap beside it

var land: KobaneLand
var spots := {}
var fronts: Array = []                        ## [middle, size, turn, door, number]
var floors: Array = []
var whole: Node3D                             ## the east before October
var gutted: Node3D                            ## and after
var shut: Node3D                              ## the old bakery's closed shutter, and the dust
var baking: Node3D                            ## what stands in it once it works
var cloths: Node3D                            ## hung across the streets
var market: Node3D
var bars: Node3D
var _rng := RandomNumberGenerator.new()


func _init(l: KobaneLand) -> void:
	land = l
	name = "Town"


func build() -> void:
	whole = _group("Whole")
	gutted = _group("Gutted")
	shut = _group("Shut")
	baking = _group("Baking")
	cloths = _group("Cloths")
	market = _group("Market")
	bars = _group("Bars")
	_rng.seed = 714
	for i in ACROSS.size():
		for j in DOWN.size():
			_block(i, j)
			await LoadPacer.breathe()
	_row()
	_bakery()
	_big_bakery()
	_home()
	await LoadPacer.breathe()
	_streets()
	_cloths()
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


## What no house of the blocks may stand on.
static func kept_free(p: Vector2, r := 7.0) -> bool:
	for q: Array in [[BAKERY, Vector2(8, 7)], [HOME, Vector2(8, 11)], [BIG, Vector2(12, 8)], [SCHOOL, Vector2(17, 14)], [Vector2(70, -33), Vector2(21, 9)], [SQUARE, Vector2(24, 11)], [LANE, Vector2(8, 11)]]:
		var d: Vector2 = (p - (q[0] as Vector2)).abs() - (q[1] as Vector2)
		if d.x < r and d.y < r:
			return true
	return false


## Two rows back to back, each looking to its street; a yard wall between them.
func _block(i: int, j: int) -> void:
	var x0: float = ACROSS[i][0]
	var x1: float = ACROSS[i][1]
	var z0: float = DOWN[j][0]
	var z1: float = DOWN[j][1]
	# what lies east of the big street or at the town's southern edge does not last
	var falls := i >= 2 or j == 2
	var seen: float = Settings.phone_value(210.0, 900.0)
	var m := EraMason.new(whole if falls else self, "Block%d%d" % [i, j])
	m.seen = seen
	var g: EraMason = null
	if falls:
		g = EraMason.new(gutted, "Gutted%d%d" % [i, j])
		g.seen = seen
	var n := int((x1 - x0) / WIDE)
	var step := (x1 - x0) / n
	for row in 3:
		for k in n:
			var number := i * 100 + j * 30 + row * 10 + k
			var deep := 8.6
			var size := Vector3(_rng.randf_range(9.6, 11.2), 6.2 if _rng.randf() < 0.45 else 3.2, deep)
			var z := [z0 + deep * 0.5 + 1.0, (z0 + z1) * 0.5, z1 - deep * 0.5 - 1.0][row] as float
			var p := Vector2(x0 + (k + 0.5) * step + _rng.randf_range(-0.6, 0.6), z + _rng.randf_range(-0.5, 0.5))
			var yaw: float = [PI, PI if k % 2 else 0.0, 0.0][row]
			if kept_free(p) or (row == 1 and _rng.randf() < 0.35):
				continue
			var door := EraBlock.build(m, at(p), size, yaw, number, row == 1)
			fronts.append([p, Vector2(size.x, size.z), yaw, Vector2(door.x, door.z), number, falls])
			if row != 1 and j < 2 and number % 3 != 1:
				KobaneStreet.shop(m, Transform3D(Basis(Vector3.UP, yaw), at(p)), size, door, number)
			if g == null:
				continue
			if _rng.randf() < 0.16:       # one that still stands, nobody knows why
				EraBlock.build(g, at(p), size, yaw, number, true)
			else:
				EraGutted.build(g, at(p), size, yaw, number)
	KobaneStreet.yards(self, m, g, Rect2(x0, z0, x1 - x0, z1 - z0), step, n)
	m.done()
	if g:
		g.done()


## Three houses side by side and a school, whose walls were broken through so
## that nobody had to go out into the street.
func _row() -> void:
	var w := EraMason.new(whole, "RowWhole")
	var g := EraMason.new(gutted, "Row")
	w.seen = 400.0
	g.seen = 400.0
	for k in ROW.size():
		var size := Vector3(12.3, 6.2 if k == 1 else 3.3, 9.0)
		EraBlock.build(w, at(ROW[k]), size - Vector3(0.9, 0, 0), PI, 900 + k, false)
		EraGutted.build(g, at(ROW[k]), size, 0.0, 901 + k, [[2, [0.6, -1.9, 1.6][k]], [3, [1.4, 0.6, -1.9][k]]], true)
		floors.append([Rect2(ROW[k].x - 6.1, ROW[k].y - 4.4, 12.2, 8.8), land.height(ROW[k].x, ROW[k].y) + 0.06, 1.0])
	EraBlock.build(w, at(SCHOOL), Vector3(22.0, 6.6, 9.6), PI, 920, false)
	EraGutted.build(g, at(SCHOOL), Vector3(22.0, 6.6, 9.6), 0.0, 923, [[3, 1.2], [1, 2.0], [0, -4.0]], true)
	floors.append([Rect2(SCHOOL.x - 10.9, SCHOOL.y - 4.7, 21.8, 9.4), land.height(SCHOOL.x, SCHOOL.y) + 0.06, 1.0])
	# what one can lie behind between the last house and the school
	for q: Array in [[Vector2(93.6, -37.4), 1.0], [Vector2(97.4, -32.6), 1.25], [Vector2(94.4, -28.6), 0.9]]:
		EraGutted.heap(g, at(q[0]), q[1], _rng)
	w.done()
	g.done()
	spots.row_west = at(Vector2(47.0, -34.6))
	spots.row_one = at(ROW[0], 0.06)
	spots.row_two = at(ROW[1], 0.06)
	spots.row_three = at(ROW[2], 0.06)
	spots.row_east = at(Vector2(92.0, -34.0))
	spots.school = at(SCHOOL + Vector2(0, 0.6), 0.06)
	spots.school_west = at(SCHOOL + Vector2(-7.4, 1.0), 0.06)
	spots.school_yard = at(SCHOOL + Vector2(-4.0, 9.0))
	spots.blackboard = at(SCHOOL + Vector2(6.4, -2.6), 0.06)


# --- bread ------------------------------------------------------------------------------

## A room open to the street, an oven of bricks along its back wall with a
## black mouth, a trough, a long board, shelves.
func _bakery() -> void:
	var c := at(BAKERY)
	c.y = land.height(BAKERY.x, L.BREAD_Z + 5.0) + 0.14
	var m := EraMason.new(self, "Bakery", c)
	m.seen = 300.0
	var size := Vector2(11.0, 9.0)
	var coat := Color(0.90, 0.84, 0.76)
	m.box("coat", Vector3(0, 1.4, size.y * 0.5 - 0.15), Vector3(size.x, 3.6, 0.3), 0.0, true, coat)
	for s: float in [-1.0, 1.0]:
		m.box("coat", Vector3(s * (size.x * 0.5 - 0.15), 1.4, 0), Vector3(0.3, 3.6, size.y), 0.0, true, coat)
		m.box("coat", Vector3(s * 4.2, 1.4, -size.y * 0.5 + 0.15), Vector3(2.6, 3.6, 0.3), 0.0, true, coat)
	m.box("coat", Vector3(0, 2.95, -size.y * 0.5 + 0.15), Vector3(6.0, 0.5, 0.3), 0.0, false, coat)
	m.box("cement_floor", Vector3(0, -0.35, 0), Vector3(size.x, 0.7, size.y))
	m.box("cement", Vector3(0, 3.28, -0.3), Vector3(size.x + 0.4, 0.2, size.y + 1.0))
	# the oven
	m.box("block", Vector3(-1.2, 0.85, 3.1), Vector3(5.0, 1.9, 2.2), 0.0, true, Color(0.80, 0.66, 0.56))
	m.box("cement", Vector3(-1.2, 1.86, 3.0), Vector3(5.2, 0.14, 2.5), 0.0, false)
	m.box("coat", Vector3(-1.2, 2.55, 3.5), Vector3(1.5, 1.4, 1.2), 0.0, false, coat * 0.75)
	m.box("dark", Vector3(-1.2, 1.02, 1.985), Vector3(1.15, 0.44, 0.05), 0.0, false)
	m.box("iron", Vector3(-1.2, 1.28, 1.97), Vector3(1.4, 0.06, 0.10), 0.0, false)
	m.box("iron", Vector3(-1.2, 0.76, 1.90), Vector3(1.5, 0.05, 0.30), 0.0, false)
	m.box("dark", Vector3(-1.2, 0.34, 1.985), Vector3(0.7, 0.36, 0.05), 0.0, false)
	m.box("cement", Vector3(-1.2, 4.3, 3.5), Vector3(0.7, 2.2, 0.7), 0.0, false)      # its chimney
	# trough, board, shelves
	m.box("timber", Vector3(3.9, 0.78, 1.0), Vector3(1.1, 0.08, 4.4))
	for q: Vector2 in [Vector2(3.5, -1.0), Vector2(4.3, -1.0), Vector2(3.5, 3.0), Vector2(4.3, 3.0)]:
		m.box("timber", Vector3(q.x, 0.38, q.y), Vector3(0.09, 0.76, 0.09), 0.0, false)
	m.box("steel", Vector3(-4.3, 0.55, 0.6), Vector3(1.1, 0.62, 2.0))
	m.box("dark", Vector3(-4.3, 0.87, 0.6), Vector3(0.94, 0.02, 1.84), 0.0, false)
	for y: float in [1.3, 1.9]:
		m.box("timber", Vector3(4.9, y, 1.0), Vector3(0.5, 0.05, 4.2), 0.0, false)
	m.done()
	floors.append([Rect2(c.x - 5.6, c.z - 4.6, 11.2, 9.2), c.y, 1.0])
	spots.oven = c + Vector3(-1.2, 0, 1.1)
	spots.board = c + Vector3(3.0, 0, 0.6)
	spots.trough = c + Vector3(-3.3, 0, 0.6)
	spots.bakery = c + Vector3(0.4, 0, -1.6)
	spots.bakery_front = at(Vector2(BAKERY.x, L.BREAD_Z + 3.2))
	spots.chimney = c + Vector3(-1.2, 0, 1.2)
	# shut for years
	var s := EraMason.new(shut, "Shutter", c)
	s.seen = 300.0
	s.box("grey_iron", Vector3(0, 1.32, -4.36), Vector3(5.8, 2.76, 0.06), 0.0, true, Color(0.9, 0.9, 0.9))
	for i in 13:
		s.box("grey_iron", Vector3(0, 0.1 + i * 0.21, -4.40), Vector3(5.8, 0.035, 0.03), 0.0, false, Color(0.7, 0.7, 0.7))
	s.done()
	var b := EraMason.new(baking, "Bread", c)
	b.seen = 70.0
	b.box("ember", Vector3(-1.2, 0.86, 2.02), Vector3(1.0, 0.07, 0.10), 0.0, false)
	for i in 4:
		b.thing("bread_board", Vector3(3.9, 0.84, -0.6 + i * 1.05), 0.1 * i, 0.8)
	for i in 5:
		b.thing("bread_bundle", Vector3(4.86, 1.34 if i < 3 else 1.94, -0.6 + (i % 3) * 1.3), 0.4 * i, 0.62)
	for q: Array in [[-4.4, 2.6, 0.3], [-4.0, 3.5, 1.4], [-4.7, -1.4, 0.8]]:
		b.thing("grain_sack", Vector3(q[0], 0, q[1]), q[2])
	b.thing("timber_pile", Vector3(-3.6, 0, -3.0), 0.1, 0.55)
	b.done()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.66, 0.36)
	lamp.light_energy = 1.1
	lamp.omni_range = 8.0
	lamp.position = c + Vector3(-1.0, 1.9, 0.8)
	lamp.shadow_enabled = false
	baking.add_child(lamp)


## The machine's bakery: a long hall with a counter at a window. A shell took it.
func _big_bakery() -> void:
	var w := EraMason.new(whole, "BigWhole")
	var g := EraMason.new(gutted, "BigGutted")
	w.seen = 400.0
	g.seen = 400.0
	var size := Vector3(22.0, 4.6, 9.0)
	EraBlock.build(w, at(BIG), size - Vector3(0, 0.3, 0), 0.0, 950, true)
	EraGutted.build(g, at(BIG), size, 0.0, 951)
	var c := at(BIG + Vector2(4.6, 5.0))
	w.box("cement", c + Vector3(0, 0.5, 0), Vector3(3.6, 1.06, 0.7))
	w.box("steel", c + Vector3(0, 1.06, 0), Vector3(3.7, 0.05, 0.8), 0.0, false)
	w.box("cement", c + Vector3(0, 2.7, 0.2), Vector3(4.2, 0.10, 1.5), 0.0, false)
	for i in 3:
		w.thing("bread_bundle", c + Vector3(-1.1 + i * 1.1, 1.08, 0), 0.5 * i, 0.7)
	w.done()
	g.done()
	spots.counter = at(BIG + Vector2(4.6, 6.6))
	spots.big_bakery = at(BIG + Vector2(-4.0, 8.0))


func _home() -> void:
	var home := RojanHouse.build("plaster", 9.0, 7.4, 3.0, 2014, "two_room", {"stair": 0.35, "window": 0.8})
	home.name = "Home"
	home.position = at(HOME, 0.05)
	home.rotation.y = PI
	add_child(home)
	spots.home = home.transform * (home.get_meta("door") as Vector3) + Vector3(0, 0, -1.7)
	spots.yard = at(HOME + Vector2(3.0, -6.6))


# --- the streets ----------------------------------------------------------------------------

func _streets() -> void:
	KobaneStreet.pavements(self)
	var m := EraMason.new(self, "Poles")
	m.seen = Settings.phone_value(200.0, 420.0)
	for line: Array in [[Vector2(-118, -144.6), Vector2(26, 0), 6], [Vector2(25.4, -226), Vector2(0, 27), 11]]:
		var tops := PackedVector3Array()
		for i in int(line[2]):
			var c := at((line[0] as Vector2) + (line[1] as Vector2) * i)
			m.box("cement", c + Vector3(0, 3.4, 0), Vector3(0.22, 7.6, 0.22), 0.0, true)
			m.box("iron", c + Vector3(0, 6.9, 0), Vector3(1.3, 0.07, 0.07) if absf(line[1].y) > 1.0 else Vector3(0.07, 0.07, 1.3), 0.0, false)
			tops.append(c + Vector3(0, 7.0, 0))
		add_child(RanyaTown.wires(tops, Vector3(0.55, 0, 0) if absf(line[1].y) > 1.0 else Vector3(0, 0, 0.55)))
	m.done()
	for q: Array in [[-34, -146.0, "basket_of_apples"], [-40, -145.8, "grain_sack"], [4, -154.4, "basket"], [-76, -154.2, "basket_of_apples"]]:
		thing(market, "market_table", Vector2(q[0], q[1]), 0.05 * sin(float(q[0])))
		for k in 3:
			thing(market, q[2], Vector2(float(q[0]) - 0.6 + k * 0.6, q[1]), k * 1.3, 0.62, 0.81, 45.0)
	# burnt cars and heaps of houses in the east, when it is over
	var g := EraMason.new(gutted, "Heaps")
	g.seen = Settings.phone_value(170.0, 400.0)
	for i in 30:
		var p := Vector2(_rng.randf_range(32, 148), L.EAST_Z + (-1.0 if i % 2 else 1.0) * _rng.randf_range(4.2, 5.6))
		if absf(p.x - 44.0) < 5.0 or absf(p.x - 81.0) < 5.0:
			continue
		EraGutted.heap(g, at(p), _rng.randf_range(0.6, 1.3), _rng)
	g.done()
	spots.street = at(Vector2(-44, L.BREAD_Z))
	spots.street_west = at(Vector2(-108, L.BREAD_Z))
	spots.crossing = at(Vector2(L.MAIN_X, L.BREAD_Z))
	spots.crossing_south = at(Vector2(L.MAIN_X, L.EAST_Z))
	spots.main_north = at(Vector2(L.MAIN_X, -214))
	spots.main_south = at(Vector2(L.MAIN_X, 58))
	spots.square = at(SQUARE)
	spots.east_street = at(Vector2(56, L.EAST_Z))
	spots.pigeons = at(Vector2(-96.0, -147.0))


## Blankets and bed sheets on a rope from roof to roof: who cannot be seen is not fired at.
func _cloths() -> void:
	var m := EraMason.new(cloths, "Sheets")
	m.seen = 260.0
	var keys := ["white_cloth", "blue_cloth", "red_cloth", "ochre_cloth", "white_cloth", "green_cloth"]
	for q: Array in [[Vector2(-2, L.BREAD_Z), 9.4, false], [Vector2(L.MAIN_X, -126), 10.0, true], [Vector2(L.MAIN_X, -76), 10.0, true]]:
		var c := at(q[0])
		var wide: float = q[1]
		var n := 6
		for i in n:
			var t := (i + 0.5) / n - 0.5
			var p := Vector3(t * wide, 0, 0) if q[2] else Vector3(0, 0, t * wide)
			var drop := 2.1 + 0.3 * sin(i * 2.3)
			m.box(keys[(i + int(absf(c.x))) % keys.size()], c + p + Vector3(0, 4.3 - drop * 0.5 - 0.3 * cos(t * PI), 0), Vector3(wide / n * 0.94, drop, 0.03) if q[2] else Vector3(0.03, drop, wide / n * 0.94), 0.06 * sin(i * 1.7), false)
		m.box("rope", c + Vector3(0, 4.18, 0), Vector3(wide + 3.0, 0.02, 0.02) if q[2] else Vector3(0.02, 0.02, wide + 3.0), 0.0, false)
	m.done()
	spots.rope_bread = at(Vector2(-2.0, L.BREAD_Z + 3.4))
	spots.rope_north = at(Vector2(L.MAIN_X - 3.6, -126))
	spots.rope_south = at(Vector2(L.MAIN_X - 3.6, -76))


## What stands across the eastern street in October, and by the square.
func _bars() -> void:
	var m := EraMason.new(bars, "Barricade")
	m.seen = 220.0
	for q: Array in [["sack_wall", 42.0, -53.6, PI * 0.5, Vector3(2.0, 0.95, 0.42)], ["oil_barrels", 42.6, -51.2, 1.3, Vector3(1.9, 0.9, 1.0)], ["sack_wall", 42.2, -48.4, PI * 0.5 + 0.1, Vector3(2.0, 0.95, 0.42)], ["laden_car", 47.8, -46.2, 1.5, Vector3(1.7, 1.5, 4.2)], ["tyres", 54.0, -52.6, 0.4, Vector3(1.5, 0.6, 0.9)], ["table_down", 62.0, -47.4, PI * 0.5, Vector3(1.9, 1.0, 0.5)], ["oil_barrels", 69.0, -53.0, 0.4, Vector3(1.9, 0.9, 1.0)], ["laden_car", 80.0, -47.8, 0.9, Vector3(1.7, 1.5, 4.2)], ["table_down", 90.0, -53.4, PI * 0.5 - 0.1, Vector3(1.9, 1.0, 0.5)],
			["sack_wall", 97.0, -47.6, PI * 0.5, Vector3(2.0, 0.95, 0.42)], ["laden_car", 101.0, -53.0, 1.6, Vector3(1.7, 1.5, 4.2)], ["oil_barrels", 103.0, -47.2, 0.3, Vector3(1.9, 0.9, 1.0)], ["table_down", 109.0, -52.6, PI * 0.5, Vector3(1.9, 1.0, 0.5)], ["tyres", 110.6, -47.8, 0.9, Vector3(1.5, 0.6, 0.9)],
			["laden_car", -74.6, -46.4, 1.4, Vector3(1.7, 1.5, 4.2)], ["table_down", -63.0, -45.8, 0.1, Vector3(1.9, 1.0, 0.5)], ["oil_barrels", -66.4, -38.4, 0.5, Vector3(1.9, 0.9, 1.0)], ["sack_wall", -74.0, -36.6, 0.1, Vector3(2.0, 0.95, 0.42)], ["tyres", -44.0, -47.0, 0.2, Vector3(1.5, 0.6, 0.9)], ["laden_car", -96.0, -48.6, 1.7, Vector3(1.7, 1.5, 4.2)],
			["sack_wall", -66.0, -58.0, 0.0, Vector3(2.0, 0.95, 0.42)], ["sack_wall", -74.4, -57.6, 0.1, Vector3(2.0, 0.95, 0.42)]]:
		var p := at(Vector2(q[1], q[2]))
		m.thing(q[0], p, q[3])
		m._solid(RanyaTown._box(q[4]), Transform3D(Basis(Vector3.UP, q[3]), p + Vector3(0, (q[4] as Vector3).y * 0.5, 0)))
	m.done()
	spots.barricade = at(Vector2(39.0, -50.4))
	spots.barricade_north = at(Vector2(39.8, -53.6))
	spots.barricade_south = at(Vector2(39.8, -48.2))


func put(state: Dictionary) -> void:
	var ruined: bool = state.get("ruined", false)
	DimdimCountry._show(whole, not ruined)
	DimdimCountry._show(gutted, ruined)
	DimdimCountry._show(shut, not (state.get("baking", false) or state.get("open", false)))
	DimdimCountry._show(baking, state.get("baking", false))
	DimdimCountry._show(cloths, state.get("cloths", false))
	DimdimCountry._show(market, state.get("market", false))
	DimdimCountry._show(bars, state.get("barred", false))


func floor_here(x: float, z: float) -> float:
	for f: Array in floors:
		if (f[0] as Rect2).has_point(Vector2(x, z)):
			return f[1]
	return -INF
