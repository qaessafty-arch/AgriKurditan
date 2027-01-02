class_name ZinarHomes
extends Node3D
## The village of "The Sheikh Said Uprising" (docs/HISTORY.md): houses of
## stone and earth on a slope, the room that the state has made a school of,
## the mosque with the religious school beside it that the state has closed,
## and the same village burnt.
##
## That the religious schools were closed in 1924, and that villages of this
## region were burnt in 1925, is written down. Zinar itself is made up, and so
## is where everything in it stands.

const V := ZinarLand.VILLAGE
const S := ZinarLand.SCHOOL
const M := ZinarLand.MEDRESE
const TIMBER := Color(0.66, 0.58, 0.48)
## Houses round V: dx, dz, wide, deep, high, turned.
const HOUSES := [[-22, -10, 6.8, 5.4, 2.9, 12], [-8, -19, 6.6, 5.2, 5.0, -2], [8, -18, 6.8, 5.2, 2.9, 4], [23, -14, 6.4, 5.0, 2.9, -12], [-33, 3, 6.4, 5.2, 2.9, 22], [-18, 8, 6.6, 5.2, 2.9, 6], [20, 5, 6.6, 5.2, 5.0, -10], [-28, 19, 6.2, 5.0, 2.9, 16], [-8, 26, 6.6, 5.0, 2.9, 2], [36, -4, 6.2, 5.0, 2.9, -20], [34, -24, 6.4, 5.0, 2.9, -18], [0, -35, 6.6, 5.0, 2.9, 0], [18, -33, 6.2, 5.0, 2.9, -6]]
const HOME := Vector2(2, 3)
const ROOM := Vector3(8.4, 2.9, 6.2)       ## the schoolroom, within
const CELL := Vector3(7.0, 2.8, 4.6)       ## the teacher's room of the religious school

var land: ZinarLand
var spots := {}
var fronts: Array = []              ## [middle, size, turn, door, number]
var whole: Node3D
var burnt: Node3D


func _init(l: ZinarLand) -> void:
	land = l
	name = "Homes"


func build() -> void:
	whole = _group("Whole")
	burnt = _group("Burnt")
	_village()
	await LoadPacer.breathe()
	_school()
	_medrese()
	await LoadPacer.breathe()
	_ruins()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector3, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var t := EraThings.make(kind, 70.0)
	t.position = p
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


func _village() -> void:
	var m := EraMason.new(whole, "Village")
	m.seen = Settings.phone_value(280.0, 900.0)
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var p := V + Vector2(h[0], h[1])
		var yaw := deg_to_rad(h[5])
		var door := EraHut.build(m, at(p), Vector3(h[2], h[4], h[3]), yaw, "stone" if i % 3 != 2 else "plaster", 250 + i)
		fronts.append([p, Vector2(h[2], h[3]), yaw, Vector2(door.x, door.z), 250 + i])
	m.done()
	var home := RojanHouse.build("stone", 7.4, 6.2, 2.8, 1925, "two_room", {"stair": 0.35, "window": 0.8})
	home.name = "Home"
	home.position = at(V + HOME, 0.05)
	whole.add_child(home)
	var door := home.transform * (home.get_meta("door") as Vector3) + Vector3(0, 0, 1.5)
	spots.home = at(Vector2(door.x, door.z))
	spots.square = at(V + Vector2(6.0, 12.6))
	spots.spring = at(V + Vector2(-15.0, 17.5))
	spots.oven = at(V + Vector2(11.6, 3.0))
	spots.stable = at(V + Vector2(30.0, 4.6))
	spots.village_top = at(V + Vector2(-6.0, -27.5))
	spots.village_low = at(V + Vector2(10.0, 22.0))
	thing(whole, "oven", at(V + Vector2(12.4, 1.4)), -0.6)
	var f := at(V + Vector2(-15, 19))
	m = EraMason.new(self, "Spring")
	m.seen = Settings.phone_value(100.0, 300.0)
	for e: Array in [[Vector3(0, 0.24, 0.5), Vector3(2.4, 0.5, 0.2)], [Vector3(0, 0.24, -0.5), Vector3(2.4, 0.5, 0.2)], [Vector3(-1.1, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(1.1, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(0, 0.75, 0.95), Vector3(1.7, 1.5, 0.6)]]:
		m.box("stone", f + e[0], e[1])
	m.done()
	var w := DimdimFort.water_sheet(Vector2(1.0, 0.42))
	w.position = f + Vector3(0, 0.40, 0)
	add_child(w)


## Walls about a room with a door and two windows in its south side, a floor,
## poles and a roof of earth. `c` is the middle of its floor.
func room(m: EraMason, c: Vector3, size: Vector3, tint := Color.WHITE) -> void:
	var w := size.x * 0.5
	var d := size.z * 0.5
	m.box("stone", c + Vector3(0, -0.7, 0), Vector3(size.x + 1.0, 1.36, size.z + 1.0), 0.0, true, tint)
	m.box("stone", c + Vector3(0, -0.45, d + 1.0), Vector3(2.4, 0.9, 1.3), 0.0, true, tint)
	m.box("stone", c + Vector3(0, -0.74, d + 1.7), Vector3(2.9, 0.9, 1.0), 0.0, true, tint)
	m.box("stone", c + Vector3(0, size.y * 0.5, -d - 0.25), Vector3(size.x + 1.0, size.y, 0.5), 0.0, true, tint)
	for s: float in [-1.0, 1.0]:
		m.box("stone", c + Vector3(s * (w + 0.25), size.y * 0.5, 0), Vector3(0.5, size.y, size.z), 0.0, true, tint)
		# beside the door, under, over and beyond the window
		var x0 := 0.68
		var wide := 1.1
		var mid := x0 + (w - x0) * 0.52
		var z := d + 0.25
		m.box("stone", c + Vector3(s * (x0 + mid - wide * 0.5) * 0.5, size.y * 0.5, z), Vector3(mid - wide * 0.5 - x0, size.y, 0.5), 0.0, true, tint)
		m.box("stone", c + Vector3(s * (mid + wide * 0.5 + w + 0.5) * 0.5, size.y * 0.5, z), Vector3(w + 0.5 - mid - wide * 0.5, size.y, 0.5), 0.0, true, tint)
		m.box("stone", c + Vector3(s * mid, 0.5, z), Vector3(wide, 1.0, 0.5), 0.0, true, tint)
		m.box("stone", c + Vector3(s * mid, (size.y + 2.05) * 0.5, z), Vector3(wide, size.y - 2.05, 0.5), 0.0, false, tint)
		for k in 2:
			m.box("wood", c + Vector3(s * mid + (k - 0.5) * 0.52, 1.52, z + 0.02), Vector3(0.06, 1.06, 0.06), 0.0, false, TIMBER)
		m.box("wood", c + Vector3(s * mid, 1.52, z + 0.02), Vector3(wide, 0.06, 0.06), 0.0, false, TIMBER)
	m.box("wood", c + Vector3(0, 2.14, d + 0.25), Vector3(1.7, 0.18, 0.56), 0.0, false, TIMBER)
	m.box("stone", c + Vector3(0, (size.y + 2.2) * 0.5, d + 0.25), Vector3(1.4, size.y - 2.2, 0.5), 0.0, false, tint)
	for i in int(size.x / 0.62):
		m.box("wood", c + Vector3(-w + 0.3 + i * 0.62, size.y + 0.05, 0), Vector3(0.15, 0.15, size.z + 1.9), 0.0, false, TIMBER * 0.85)
	m.box("roof", c + Vector3(0, size.y + 0.29, 0), Vector3(size.x + 1.5, 0.34, size.z + 1.5))


# --- the school ----------------------------------------------------------------------

func _school() -> void:
	var g := at(S, 0.34)
	var m := EraMason.new(whole, "School", g)
	m.seen = Settings.phone_value(200.0, 700.0)
	room(m, Vector3.ZERO, ROOM, Color(0.96, 0.94, 0.90))
	m.box("plaster", Vector3(0, ROOM.y * 0.5, -ROOM.z * 0.5 + 0.03), Vector3(ROOM.x, ROOM.y, 0.06), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box("plaster", Vector3(s * (ROOM.x * 0.5 - 0.03), ROOM.y * 0.5, 0), Vector3(0.06, ROOM.y, ROOM.z), 0.0, false)
	# the board on its frame, a shelf for the chalk
	m.box("dark", Vector3(-1.0, 1.55, -2.98), Vector3(2.3, 1.15, 0.05), 0.0, false, Color(0.10, 0.12, 0.11))
	for e: Array in [[Vector3(-1.0, 2.15, -2.97), Vector3(2.44, 0.08, 0.07)], [Vector3(-1.0, 0.95, -2.95), Vector3(2.44, 0.08, 0.13)], [Vector3(-2.19, 1.55, -2.97), Vector3(0.08, 1.2, 0.07)], [Vector3(0.19, 1.55, -2.97), Vector3(0.08, 1.2, 0.07)]]:
		m.box("wood", e[0], e[1], 0.0, false, TIMBER)
	# the teacher's table, and benches on trestles
	m.box("wood", Vector3(2.5, 0.72, -1.9), Vector3(1.3, 0.06, 0.66), 0.0, true, TIMBER)
	for q: Vector2 in [Vector2(-0.56, -0.25), Vector2(0.56, -0.25), Vector2(-0.56, 0.25), Vector2(0.56, 0.25)]:
		m.box("wood", Vector3(2.5 + q.x, 0.36, -1.9 + q.y), Vector3(0.07, 0.72, 0.07), 0.0, false, TIMBER * 0.9)
	m.thing("open_book", Vector3(2.3, 0.76, -1.9), 0.3)
	for row in 2:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(s * 2.35, 0, 0.1 + row * 1.5)
			m.box("wood", p + Vector3(0, 0.66, -0.38), Vector3(2.3, 0.05, 0.34), 0.0, true, TIMBER * 0.95)
			m.box("wood", p + Vector3(0, 0.38, 0.12), Vector3(2.3, 0.05, 0.28), 0.0, false, TIMBER * 0.9)
			for x: float in [-1.0, 1.0]:
				m.box("wood", p + Vector3(x, 0.33, -0.14), Vector3(0.06, 0.66, 0.62), 0.0, false, TIMBER * 0.8)
	# a stove of sheet iron and its pipe
	m.turned("iron", Vector3(3.5, 0.0, 2.3), PackedVector2Array([Vector2(0.02, 0.14), Vector2(0.27, 0.15), Vector2(0.27, 0.86), Vector2(0.24, 0.92), Vector2(0.02, 0.93)]), 14, false, true)
	m.turned("iron", Vector3(3.5, 0.9, 2.3), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.06, 2.9)]), 8)
	m.thing("firewood", Vector3(5.6, -0.34, 0.8), 1.57, 0.8)
	m.done()
	spots.school = g + Vector3(0.0, 0.02, 1.2)
	spots.school_desk = g + Vector3(2.4, 0.02, -1.0)
	spots.school_board = g + Vector3(-1.0, 0.02, -2.1)
	spots.stove = g + Vector3(2.8, 0.02, 2.4)
	spots.school_door = at(S + Vector2(0.0, 6.4))
	spots.school_wood = at(S + Vector2(6.6, 2.6))


# --- the religious school ----------------------------------------------------------------

## The mosque with its low dome and a short tower for the call, and beside it
## the teacher's room, where the books are, round a small court.
func _medrese() -> void:
	var g := at(M)
	var m := EraMason.new(whole, "Mosque", g)
	m.seen = Settings.phone_value(260.0, 900.0)
	var under := func(x: float, z: float) -> float: return land.height(M.x + x, M.y + z) - g.y
	var t := Vector3(-6.4, under.call(-6.4, -5.0) + 0.1, -5.0)
	m.box("stone", t + Vector3(0, 1.5, 0), Vector3(7.4, 4.3, 7.0))
	m.box("dark", t + Vector3(0.6, 1.05, 3.52), Vector3(1.2, 2.1, 0.05), 0.0, false)
	m.box("wood", t + Vector3(0.6, 2.2, 3.53), Vector3(1.7, 0.2, 0.12), 0.0, false, TIMBER)
	m.box("roof", t + Vector3(0, 3.72, 0), Vector3(7.8, 0.2, 7.4))
	var dome := PackedVector2Array()
	for i in 9:
		var a := i / 8.0 * PI * 0.5
		dome.append(Vector2(cos(a) * 2.7 + 0.01, sin(a) * 1.9))
	m.turned("plaster", t + Vector3(0, 3.78, 0), dome, 22)
	m.box("stone", t + Vector3(-4.6, 2.8, 2.4), Vector3(1.7, 7.0, 1.7))
	m.box("stone", t + Vector3(-4.6, 6.5, 2.4), Vector3(2.1, 0.3, 2.1), 0.0, false)
	for q: Vector2 in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
		m.box("wood", t + Vector3(-4.6 + q.x, 7.3, 2.4 + q.y), Vector3(0.14, 1.5, 0.14), 0.0, false, TIMBER)
	m.box("roof", t + Vector3(-4.6, 8.1, 2.4), Vector3(2.3, 0.22, 2.3), 0.0, false)
	m.done()
	# the room with the books
	var c := Vector3(5.2, under.call(5.2, -3.4) + 0.34, -3.4)
	m = EraMason.new(whole, "BookRoom", g)
	m.seen = Settings.phone_value(200.0, 700.0)
	room(m, c, CELL, Color(0.94, 0.92, 0.88))
	m.box("plaster", c + Vector3(0, CELL.y * 0.5, -CELL.z * 0.5 + 0.03), Vector3(CELL.x, CELL.y, 0.06), 0.0, false)
	# niches in the wall with what is left in them
	for i in 3:
		var x := -2.3 + i * 2.3
		m.box("dark", c + Vector3(x, 1.45, -2.22), Vector3(1.3, 0.95, 0.06), 0.0, false, Color(0.16, 0.13, 0.11))
		m.box("wood", c + Vector3(x, 0.95, -2.16), Vector3(1.44, 0.06, 0.24), 0.0, false, TIMBER)
		for k in [7, 3, 5][i]:
			var tall := 0.24 + 0.05 * sin(k * 2.3 + i)
			m.box("felt", c + Vector3(x - 0.5 + k * 0.15, 0.98 + tall * 0.5, -2.14), Vector3(0.085, tall, 0.18), 0.0, false, [Color(0.40, 0.22, 0.16), Color(0.24, 0.27, 0.22), Color(0.50, 0.38, 0.22)][(k + i) % 3])
	m.box("red_cloth", c + Vector3(0, 0.03, -0.2), Vector3(4.6, 0.04, 2.4), 0.0, false)
	m.box("felt", c + Vector3(0, 0.05, 1.4), Vector3(5.6, 0.03, 0.9), 0.0, false)
	m.thing("oil_lamp", c + Vector3(1.9, 0.05, -1.2), 0.0)
	m.thing("open_book", c + Vector3(-1.2, 0.06, -0.6), 0.2)
	m.done()
	var walls := EraMason.new(self, "Court")
	walls.seen = Settings.phone_value(130.0, 380.0)
	for w: Array in [[Vector2(-10.5, -1.0), Vector2(-9.6, 6.0)], [Vector2(-9.6, 6.0), Vector2(-1.4, 7.6)], [Vector2(2.4, 7.6), Vector2(10.4, 6.0)], [Vector2(10.4, 6.0), Vector2(11.0, -1.4)]]:
		HandrenWar.loose_wall_of(walls, land, [M + w[0], M + w[1]], 1.25)
	walls.done()
	spots.books = g + c + Vector3(0.0, 0.04, 0.6)
	spots.niche = g + c + Vector3(-2.2, 0.04, -1.2)
	spots.medrese = at(M + Vector2(-1.0, 3.4))
	spots.medrese_gate = at(M + Vector2(0.5, 9.4))
	spots.mosque_door = at(M + Vector2(-5.6, 0.0))


# --- what the fire leaves -----------------------------------------------------------------

func _ruins() -> void:
	var all: Array = HOUSES.duplicate()
	all.append([HOME.x, HOME.y, 7.4, 6.2, 2.8, 0])
	all.append([S.x - V.x, S.y - V.y, ROOM.x + 1.0, ROOM.z + 1.0, 2.8, 0])
	all.append([M.x + 5.2 - V.x, M.y - 3.4 - V.y, CELL.x + 1.0, CELL.z + 1.0, 2.8, 0])
	all.append([M.x - 6.4 - V.x, M.y - 5.0 - V.y, 7.4, 7.0, 2.8, 0])
	EraRuin.lay(burnt, land, V, all, 25)
	# the place in the wall behind which something was put away
	var p := M + Vector2(5.2 - 2.2, -3.4 - 1.3)
	spots.niche_ruin = at(p)
	spots.home_ruin = at(V + HOME + Vector2(0.0, 4.6))
	spots.school_ruin = at(S + Vector2(0.0, 5.0))


## Whether somebody there stands on a laid floor, and how high it is.
func floor_here(x: float, z: float) -> float:
	if not whole.visible:
		return -INF
	if absf(x - S.x) < ROOM.x * 0.5 and absf(z - S.y) < ROOM.z * 0.5 + 0.5:
		return spots.school.y
	var c: Vector3 = spots.books
	if absf(x - c.x) < CELL.x * 0.5 and absf(z - c.z + 0.6) < CELL.z * 0.5 + 0.5:
		return c.y
	return -INF


func put(state: Dictionary) -> void:
	DimdimCountry._show(whole, not state.get("burnt", false))
	DimdimCountry._show(burnt, state.get("burnt", false))
