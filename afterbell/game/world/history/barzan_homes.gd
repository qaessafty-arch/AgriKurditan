class_name BarzanHomes
extends Node3D
## Where people live in "The Barzan Revolt" (docs/HISTORY.md): the village over
## the Great Zab with the lodge and its guest house, the mill in the brook,
## walled orchards, wet terraces for rice, the ferry's landing on both sides
## and the summer huts of branches on the high pasture.
##
## A village of stone with a lodge where guests were fed and disputes settled
## is what is told of Barzan. How the houses stood is made up: no plan or
## picture of the village of 1931 was found.

const V := BarzanLand.VILLAGE
const L := BarzanLand.LODGE
const O := BarzanLand.ORCHARD
const MILL := BarzanLand.MILL
const TIMBER := Color(0.70, 0.62, 0.52)
## Houses round V: dx, dz, wide, deep, high, turned. They look down to the river.
const HOUSES := [[-24, -14, 7.0, 5.4, 2.9, 10], [-9, -20, 6.6, 5.2, 5.1, -4], [7, -17, 6.8, 5.2, 2.9, 4], [22, -9, 6.4, 5.0, 2.9, -14], [-34, 1, 6.4, 5.2, 2.9, 24], [-19, 6, 6.8, 5.2, 5.1, 6], [19, 7, 6.6, 5.2, 2.9, -10], [-31, 15, 6.2, 5.0, 2.9, 18], [28, 19, 6.2, 5.0, 2.9, -18], [-8, 25, 6.6, 5.0, 2.9, 2], [10, 27, 6.0, 4.8, 2.9, -6], [-46, -10, 6.2, 5.0, 2.9, 30], [36, -24, 6.4, 5.0, 2.9, -20], [-20, -33, 6.4, 5.0, 2.9, 6], [2, -36, 6.6, 5.0, 2.9, 0]]
const HOME := Vector2(-2, 4)
## Orchard walls: runs of points round O, breast high, with gaps to go through.
const WALLS := [
	[Vector2(-36, -34), Vector2(-20, -37), Vector2(2, -38), Vector2(24, -36)], [Vector2(31, -35), Vector2(46, -30), Vector2(50, -10)], [Vector2(51, -4), Vector2(48, 18), Vector2(40, 30)],
	[Vector2(-38, -28), Vector2(-40, -8)], [Vector2(-40, -2), Vector2(-39, 18), Vector2(-32, 27)], [Vector2(-26, 29), Vector2(-4, 31), Vector2(12, 30)], [Vector2(18, 31), Vector2(34, 32)],
	[Vector2(4, -36), Vector2(3, -20), Vector2(4, -8)], [Vector2(5, 2), Vector2(6, 16), Vector2(6, 29)]]

var land: BarzanLand
var spots := {}
var fronts: Array = []              ## [middle, size, turn, door, number, "village" or "lodge"]
var whole: Node3D                   ## roofs and wood, while the village stands
var burnt: Node3D                   ## what is left when it has been bombed and burnt
var huts: Node3D


func _init(l: BarzanLand) -> void:
	land = l
	name = "Homes"


func build() -> void:
	whole = _group("Whole")
	burnt = _group("Burnt")
	huts = _group("Huts")
	_village()
	await LoadPacer.breathe()
	_ruins()
	_lodge()
	await LoadPacer.breathe()
	_mill()
	_orchard()
	_rice()
	await LoadPacer.breathe()
	_ferry()
	_pasture()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var t := EraThings.make(kind, 90.0)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	(parent if parent else self).add_child(t)
	return t


# --- the village ------------------------------------------------------------------

func _village() -> void:
	var m := EraMason.new(whole, "Village")
	m.seen = Settings.phone_value(300.0, 900.0)
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var p := V + Vector2(h[0], h[1])
		var yaw := deg_to_rad(h[5])
		var door := EraHut.build(m, at(p), Vector3(h[2], h[4], h[3]), yaw, "stone" if i % 4 != 2 else "plaster", 310 + i)
		fronts.append([p, Vector2(h[2], h[3]), yaw, Vector2(door.x, door.z), 310 + i, "village"])
	m.done()
	var home := RojanHouse.build("stone", 7.4, 6.2, 2.8, 1931, "two_room", {"stair": 0.35, "window": 0.8})
	home.name = "Home"
	home.position = at(V + HOME, 0.05)
	whole.add_child(home)
	spots.home = home.transform * (home.get_meta("door") as Vector3) + Vector3(0, 0, 1.5)
	spots.square = at(V + Vector2(4.0, 13.0))
	spots.spring = at(V + Vector2(-19.0, 15.5))
	spots.oven = at(V + Vector2(8.6, 6.4))
	spots.mule_yard = at(V + Vector2(29.0, 4.0))
	spots.village_top = at(V + Vector2(8.0, -26.0))
	thing("oven", V + Vector2(10.2, 7.4), -0.6)
	# the spring: a basin of dressed stone
	var f := at(V + Vector2(-19, 17))
	m = EraMason.new(self, "Spring")
	m.seen = Settings.phone_value(100.0, 300.0)
	for e: Array in [[Vector3(0, 0.24, 0.5), Vector3(2.6, 0.5, 0.2)], [Vector3(0, 0.24, -0.5), Vector3(2.6, 0.5, 0.2)], [Vector3(-1.2, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(1.2, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(0, 0.75, 0.95), Vector3(1.7, 1.5, 0.6)]]:
		m.box("stone", f + e[0], e[1])
	m.done()
	var w := DimdimFort.water_sheet(Vector2(1.1, 0.42))
	w.position = f + Vector3(0, 0.40, 0)
	add_child(w)


## The same houses with their roofs fallen in: walls of uneven height, burnt
## poles across them, earth and stone within.
func _ruins() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32
	var m := EraMason.new(burnt, "Ruins")
	m.seen = Settings.phone_value(260.0, 700.0)
	var all: Array = HOUSES.duplicate()
	all.append([HOME.x, HOME.y, 7.4, 6.2, 2.8, 0])
	for i in all.size():
		var h: Array = all[i]
		var c := at(V + Vector2(h[0], h[1]))
		var yaw := deg_to_rad(h[5])
		var b := Basis(Vector3.UP, yaw)
		var size := Vector3(h[2], 2.8, h[3])
		var soot := Color(1, 1, 1).lerp(Color(0.34, 0.31, 0.29), rng.randf_range(0.2, 0.8))
		for side in 4:
			var along: float = size.x if side < 2 else size.z
			var n := int(along / 1.1)
			for k in n:
				var t := (k + 0.5) / n - 0.5
				if side == 0 and absf(t * along) < 0.6:
					continue                      # the door
				var corner := smoothstep(0.25, 0.5, absf(t))
				var high := lerpf(rng.randf_range(0.5, 1.7), 2.7, corner * rng.randf_range(0.5, 1.0))
				var q := Vector3(t * along, high * 0.5 - 0.3, (size.z * 0.5 if side == 0 else -size.z * 0.5)) if side < 2 else Vector3((size.x * 0.5 if side == 2 else -size.x * 0.5), high * 0.5 - 0.3, t * along)
				m.box("stone", c + b * q, Vector3(along / n + 0.05, high + 0.6, 0.55) if side < 2 else Vector3(0.55, high + 0.6, along / n + 0.05), yaw, true, soot.lerp(Color.WHITE, rng.randf() * 0.4))
		for k in 7:                                 # poles of the roof
			var q := Vector3(rng.randf_range(-0.4, 0.4) * size.x, rng.randf_range(0.3, 1.3), rng.randf_range(-0.2, 0.2) * size.z)
			m.box("wood", c + b * q, Vector3(0.15, 0.15, size.z * rng.randf_range(0.5, 0.95)), yaw + rng.randf_range(-0.7, 0.7), false, Color(0.14, 0.12, 0.11), Vector2(rng.randf_range(-0.45, 0.45), 0.0))
		m.thing("stone_heap_low", c + b * Vector3(rng.randf_range(-1.5, 1.5), 0.05, rng.randf_range(-1.0, 1.0)), rng.randf() * TAU, 1.8)
		m.thing("stone_heap_low", c + b * Vector3(rng.randf_range(-2.0, 2.0), 0.0, size.z * 0.5 + 0.9), rng.randf() * TAU, 1.2)
	m.done()
	spots.home_ruin = at(V + HOME + Vector2(0.0, 4.6))


# --- the lodge and the guest house --------------------------------------------------------

## A court with a long room for guests on one side, a porch on posts before
## it, and the lodge with its low dome across.
func _lodge() -> void:
	var m := EraMason.new(self, "Lodge", at(L))
	m.seen = Settings.phone_value(280.0, 800.0)
	var land_under := func(x: float, z: float) -> float: return land.height(L.x + x, L.y + z) - land.height(L.x, L.y)
	# the guest room, 11 by 5, open to the porch by two doors
	const W := 11.0
	const D := 5.0
	var g := Vector3(-3.0, 0.25, -7.5)
	m.box("stone", g + Vector3(0, -0.75, 0.6), Vector3(W + 0.6, 1.6, D + 3.0))
	m.box("stone", g + Vector3(0, 1.5, -D * 0.5), Vector3(W, 3.0, 0.6))
	for s: float in [-1.0, 1.0]:
		m.box("stone", g + Vector3(s * (W * 0.5 - 0.3), 1.5, 0), Vector3(0.6, 3.0, D))
	for q: Array in [[-4.6, 1.8], [0.0, 3.6], [4.6, 1.8]]:
		m.box("plaster", g + Vector3(q[0], 1.5, D * 0.5), Vector3(q[1], 3.0, 0.5))
	for x: float in [-2.75, 2.75]:
		m.box("wood", g + Vector3(x, 2.35, D * 0.5), Vector3(2.0, 0.22, 0.56), 0.0, false, TIMBER)
		m.box("plaster", g + Vector3(x, 2.75, D * 0.5), Vector3(2.0, 0.60, 0.5), 0.0, false)
	for i in 20:
		m.box("wood", g + Vector3(-W * 0.5 + 0.35 + i * 0.54, 3.08, 0.9), Vector3(0.15, 0.16, D + 2.6), 0.0, false, TIMBER * 0.9)
	m.box("roof", g + Vector3(0, 3.33, 0.9), Vector3(W + 0.8, 0.36, D + 3.0))
	m.box("red_cloth", g + Vector3(0, 0.08, -1.6), Vector3(W - 1.6, 0.05, 1.3), 0.0, false)
	m.box("ochre_cloth", g + Vector3(-4.2, 0.08, 0.4), Vector3(1.1, 0.05, 2.8), 0.0, false)
	m.box("felt", g + Vector3(1.0, 0.07, 0.4), Vector3(8.0, 0.03, 2.8), 0.0, false)
	m.thing("tea_things", g + Vector3(-1.2, 0.09, 0.3), 0.2)
	m.thing("quilts", g + Vector3(4.2, 0.08, -1.8), 0.0)
	m.thing("oil_lamp", g + Vector3(2.4, 0.09, -0.2), 0.0)
	for i in 5:                                       # the porch
		m.box("wood", g + Vector3(-W * 0.5 + 0.5 + i * 2.5, 1.5, D * 0.5 + 1.8), Vector3(0.20, 3.0, 0.20), 0.0, true, TIMBER)
	m.box("wood", g + Vector3(0, 2.93, D * 0.5 + 1.8), Vector3(W + 0.2, 0.20, 0.24), 0.0, false, TIMBER)
	# what a house full of guests stands about with, along its walls
	var out := func(kind: String, x: float, z: float, turn: float) -> void: m.thing(kind, Vector3(x, land_under.call(x, z), z), turn)
	for q: Array in [["firewood", -9.4, -3.0, 1.57], ["firewood", -9.5, 0.4, 1.5], ["hay", -8.2, 5.6, 0.4], ["hay", 7.6, 6.2, 1.9], ["grain_sack", -8.3, -5.0, 0.3], ["grain_sack", -7.6, -4.6, 1.4],
			["big_jar", 4.2, -2.6, 0.0], ["water_jar", 3.4, -2.4, 0.8], ["water_jar", 3.1, -3.0, 2.0], ["basin", 1.2, 1.0, 0.0], ["copper_pot", 0.4, 0.4, 0.6], ["bundle", 2.0, -3.1, 0.9], ["straw_bundle", 8.6, 4.4, 0.7], ["log_seat", -4.6, 3.6, 1.1]]:
		out.call(q[0], q[1], q[2], q[3])
	# the lodge: a square room under a dome
	var t := Vector3(8.6, land_under.call(8.6, -5.0) + 0.2, -5.0)
	m.box("stone", t + Vector3(0, 1.45, 0), Vector3(6.0, 4.1, 6.0))
	m.box("dark", t + Vector3(-3.02, 1.0, 0.8), Vector3(0.05, 2.0, 1.1), 0.0, false)
	m.box("wood", t + Vector3(-3.03, 2.08, 0.8), Vector3(0.12, 0.2, 1.5), 0.0, false, TIMBER)
	m.box("roof", t + Vector3(0, 3.55, 0), Vector3(6.4, 0.2, 6.4))
	var dome := PackedVector2Array()
	for i in 9:
		var a := i / 8.0 * PI * 0.5
		dome.append(Vector2(cos(a) * 2.3 + 0.01, sin(a) * 1.7))
	m.turned("plaster", t + Vector3(0, 3.6, 0), dome, 22)
	m.done()
	# the wall of the court
	m = EraMason.new(self, "Court")
	m.seen = Settings.phone_value(130.0, 380.0)
	for w: Array in [[Vector2(-10, -11), Vector2(-11, 0)], [Vector2(-11, 0), Vector2(-9, 8)], [Vector2(-9, 8), Vector2(-3, 9)], [Vector2(2, 9), Vector2(10, 8)], [Vector2(10, 8), Vector2(12.5, -1)]]:
		HandrenWar.loose_wall_of(m, land, [L + w[0], L + w[1]], 1.45)
	m.done()
	spots.court = at(L + Vector2(-1.0, 3.0))
	spots.gate = at(L + Vector2(-0.5, 10.5))
	spots.guests = at(L) + g + Vector3(0.6, 0.06, 0.7)
	spots.porch = at(L) + g + Vector3(0.4, 0.06, D * 0.5 + 1.0)
	spots.lodge_door = at(L + Vector2(4.4, -4.2))


## Whether somebody there stands on the guest room's floor, not on the ground.
func floor_here(x: float, z: float) -> bool:
	return absf(x - (L.x - 3.0)) < 5.7 and absf(z - (L.y - 6.9)) < 4.0


func floor_height() -> float:
	return spots.guests.y


# --- the mill, the orchard, the rice ---------------------------------------------------------

func _mill() -> void:
	var m := EraMason.new(self, "Mill")
	m.seen = Settings.phone_value(200.0, 600.0)
	var door := EraHut.build(m, at(MILL), Vector3(5.4, 2.8, 4.6), 0.5, "stone", 345)
	# the race on stones, and the fall into it
	var a := MILL + Vector2(10.4, -13.0)
	for i in 7:
		var p := a.lerp(MILL + Vector2(3.4, -2.6), i / 6.0)
		var top: float = lerpf(land.height(a.x, a.y) + 0.5, land.height(MILL.x, MILL.y) + 2.0, i / 6.0)
		m.box("stone", Vector3(p.x, top - 1.1, p.y), Vector3(0.9, 2.2, 1.5), 0.6)
		m.box("wood", Vector3(p.x, top + 0.10, p.y), Vector3(0.55, 0.12, 2.3), 0.6, false, TIMBER * 0.8)
	m.done()
	thing("millstone", MILL + Vector2(-3.4, 2.4), 0.4, 1.4)
	thing("grain_sack", MILL + Vector2(-2.0, 3.6), 1.0)
	spots.mill = Vector3(door.x, land.height(door.x, door.z), door.z) + Vector3(0.4, 0, 1.0)


func _orchard() -> void:
	var m := EraMason.new(self, "OrchardWalls")
	m.seen = Settings.phone_value(170.0, 480.0)
	for w: Array in WALLS:
		HandrenWar.loose_wall_of(m, land, w.map(func(p: Vector2) -> Vector2: return O + p), 1.05)
	m.done()
	spots.orchard = at(O + Vector2(-20.0, 0.0))
	spots.orchard_far = at(O + Vector2(30.0, 4.0))


## Low banks along the steps, and water lying on them.
func _rice() -> void:
	var m := EraMason.new(self, "Terraces")
	m.seen = Settings.phone_value(130.0, 420.0)
	var wet := SurfaceTool.new()
	wet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 7:
		var z0 := 124.0 + row * 10.6
		var wide := 15 if row < 5 else 12
		for i in wide:
			var x := -116.0 + i * 9.4 + 3.0 * sin(row * 1.7)
			if x > 26.0 or land.near_way(Vector2(x + 4.7, z0), 3.4) or land.near_way(Vector2(x, z0), 3.0):
				continue
			var p := Vector2(x + 4.7, z0 + 1.4 * sin(i * 0.55 + row))
			var next := Vector2(x + 14.1, z0 + 1.4 * sin((i + 1) * 0.55 + row))
			var yaw := -atan2(next.y - p.y, next.x - p.x)
			m.box("stone", at(p, -0.12), Vector3(9.5, 0.75, 0.55), yaw, true, Color(0.86, 0.80, 0.72))
			if (i + row) % 4 != 3:                 # one in four lies dry
				var y := land.height(p.x, p.y) + 0.20
				var back := p + Vector2(0, -7.2)
				for q: Vector2 in [Vector2(-4.7, 0), Vector2(4.7, 0), Vector2(4.7, -7.2), Vector2(-4.7, 0), Vector2(4.7, -7.2), Vector2(-4.7, -7.2)]:
					wet.set_normal(Vector3.UP)
					wet.set_tangent(Plane(1, 0, 0, 1))
					wet.set_uv(Vector2(p.x + q.x, p.y + q.y) * 0.3)
					wet.set_color(Color(0.10, 0.0, 0.0))
					wet.add_vertex(Vector3(p.x + q.x, y, p.y + q.y))
				if back.x < -900.0:
					return
	m.done()
	var mi := MeshInstance3D.new()
	mi.name = "Paddies"
	mi.mesh = wet.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.17, 0.13, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.metallic_specular = 0.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Settings.phone_value(220.0, 600.0)
	add_child(mi)
	spots.rice = at(Vector2(-44, 160))


# --- the ferry -------------------------------------------------------------------------------

func _ferry() -> void:
	var f := BarzanLand.FERRY
	var s := BarzanLand.FAR_SIDE
	var m := EraMason.new(self, "Landing")
	m.seen = Settings.phone_value(150.0, 420.0)
	for q: Array in [[f + Vector2(-3.4, -3.0), 0.2], [f + Vector2(3.6, -3.4), -0.1], [s + Vector2(-3.2, 3.0), 0.1], [s + Vector2(3.4, 3.2), 0.0]]:
		m.box("wood", at(q[0], 0.55), Vector3(0.22, 1.9, 0.22), q[1], true, TIMBER * 0.8)
	m.done()
	thing("skins_drying", f + Vector2(-7.0, -4.6), 0.5)
	thing("hung_skins", f + Vector2(-10.6, -7.4), 0.2)
	thing("log_seat", f + Vector2(5.4, -7.0), 0.4)
	spots.ferry = at(f + Vector2(0.0, -2.0))
	spots.far_side = at(s + Vector2(0.0, 2.0))
	spots.raft_here = Vector3(f.x + 1.0, land.valley[4].y, land.line_z(f.x) - land.river.x + 1.0)
	spots.raft_there = Vector3(s.x, land.valley[4].y, land.line_z(s.x) + land.river.x - 1.0)


# --- the high pasture ---------------------------------------------------------------------------

## Summer huts: a floor of stones, four posts, a roof and walls of branches.
func _pasture() -> void:
	var p := BarzanLand.PASTURE
	var m := EraMason.new(huts, "Huts")
	m.seen = Settings.phone_value(200.0, 600.0)
	for q: Array in [[Vector2(-12, -8), 0.2], [Vector2(-2, -13), -0.1], [Vector2(10, -9), -0.35], [Vector2(18, 1), -0.7]]:
		var c := at(p + q[0])
		var b := Basis(Vector3.UP, q[1])
		for s: Vector3 in [Vector3(-2, 0, -1.6), Vector3(2, 0, -1.6), Vector3(-2, 0, 1.6), Vector3(2, 0, 1.6)]:
			m.box("wood", c + b * (s + Vector3(0, 1.05, 0)), Vector3(0.12, 2.3, 0.12), q[1], true, TIMBER * 0.85)
		for k in 9:
			m.box("wood", c + b * Vector3(-2.2 + k * 0.55, 2.25, 0), Vector3(0.07, 0.07, 4.1), float(q[1]) + 0.05 * sin(k * 2.0), false, TIMBER * 0.75)
		m.box("straw", c + b * Vector3(0, 2.36, 0), Vector3(4.7, 0.18, 3.9), q[1], false, Color(0.62, 0.60, 0.42))
		m.box("straw", c + b * Vector3(0, 1.1, -1.7), Vector3(4.2, 2.1, 0.12), q[1], true, Color(0.55, 0.53, 0.38))
		m.box("straw", c + b * Vector3(-2.1, 1.1, 0), Vector3(0.12, 2.1, 3.3), q[1], true, Color(0.58, 0.56, 0.40))
		m.box("stone", c + b * Vector3(0, 0.04, 0), Vector3(4.2, 0.22, 3.4), q[1], false)
	m.done()
	# the fold: a ring of thorn and stone
	m = EraMason.new(self, "Fold")
	m.seen = Settings.phone_value(150.0, 420.0)
	var ring: Array = []
	for i in 15:
		var a := 0.5 + i * TAU / 17.0
		ring.append(p + Vector2(-2, 14) + Vector2(cos(a) * 9.5, sin(a) * 7.5))
	HandrenWar.loose_wall_of(m, land, ring, 0.92)
	m.done()
	for q: Array in [["churn", Vector2(-7, -4), 0.4], ["cooking", Vector2(3, -8), 0.0], ["wool", Vector2(14, -4), 0.8], ["firewood", Vector2(-15, -4), 0.2]]:
		thing(q[0], p + q[1], q[2], 1.0, 0.0, huts)
	spots.pasture = at(p + Vector2(0.0, -4.0))
	spots.fold = at(p + Vector2(-2.0, 14.0))
	spots.pasture_fire = at(p + Vector2(4.6, -4.4))


func put(state: Dictionary) -> void:
	DimdimCountry._show(whole, not state.get("burnt", false))
	DimdimCountry._show(burnt, state.get("burnt", false))
	DimdimCountry._show(huts, state.get("huts", false))
