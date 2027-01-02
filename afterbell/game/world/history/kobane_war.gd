class_name KobaneWar
extends Node3D
## What the siege and the border need in "Kobanê" (docs/HISTORY.md): the
## railway with its fence and its gate, earth and stones on the hill, the
## fallen boxes, the cars of those who left, and what is left lying about.
##
## Written down are a fence along the railway with people before it for days, a
## hill that was lost in October and taken back in January, boxes dropped from
## aeroplanes in one night, and attacks on the gate. Where each wall, box and
## car stood is ours. No flag, sign or writing of any side is shown.

const GATE := KobaneLand.GATE
const HILL := KobaneLand.HILL
## Earth and stone on the hill's south side, looking down.
const ON_HILL := [
	[Vector2(38, 306), Vector2(44, 308), Vector2(50, 307)], [Vector2(24, 302), Vector2(29, 305)], [Vector2(60, 304), Vector2(65, 301)], [Vector2(36, 290), Vector2(40, 288)],
	[Vector2(30, 346), Vector2(35, 348)], [Vector2(52, 340), Vector2(57, 341)], [Vector2(12, 336), Vector2(17, 339)], [Vector2(76, 334), Vector2(80, 331)], [Vector2(42, 366), Vector2(48, 367)], [Vector2(66, 360), Vector2(71, 359)], [Vector2(20, 364), Vector2(25, 366)]]
## By the gate, looking east along the railway.
const AT_GATE := [
	[Vector2(36, -256), Vector2(36.6, -251)], [Vector2(35, -246), Vector2(37, -242)], [Vector2(58, -254), Vector2(59, -249)], [Vector2(74, -247), Vector2(75, -242)], [Vector2(92, -255), Vector2(93, -250)], [Vector2(104, -246), Vector2(105.6, -241.6)], [Vector2(46, -248.6), Vector2(46.6, -245)], [Vector2(83, -251.6), Vector2(83.6, -248)]]

var land: KobaneLand
var spots := {}
var leaving: Node3D                    ## cars and tractors by the fence
var bundle: Node3D                     ## what fell
var spent: Node3D                      ## burnt things after it all
var closed: Node3D                     ## the gate, shut


func _init(l: KobaneLand) -> void:
	land = l
	name = "War"


func build() -> void:
	leaving = _group("Leaving")
	bundle = _group("Bundle")
	spent = _group("Spent")
	closed = _group("Closed")
	_border()
	await LoadPacer.breathe()
	_hill()
	_lines()
	_boxes()
	_spent()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 110.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	var b := Basis(Quaternion(Vector3.UP, land.normal_at(p.x, p.y, 1.6))) * Basis(Vector3.UP, yaw)
	t.transform = Transform3D(b.scaled(Vector3.ONE * size), at(p))
	parent.add_child(t)
	return t


func solid(parent: Node3D, p: Vector2, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.set_meta(&"surface", &"stone")
	var cs := CollisionShape3D.new()
	cs.shape = RanyaTown._box(size)
	cs.position = Vector3(0, size.y * 0.5 - 0.1, 0)
	b.add_child(cs)
	b.position = at(p)
	b.rotation.y = yaw
	parent.add_child(b)


## A low bank with two rails on it, and along its north side a fence of wire on
## iron posts. In pieces, so that what is far off is not drawn.
func _border() -> void:
	for part in 10:
		var x0 := -500.0 + part * 100.0
		var m := EraMason.new(self, "Rail%d" % part)
		m.seen = Settings.phone_value(190.0, 600.0)
		for i in 10:
			var x := x0 + 5.0 + i * 10.0
			var c := at(Vector2(x, KobaneLand.RAIL_Z))
			m.box("stone", c + Vector3(0, 0.02, 0), Vector3(10.1, 0.50, 3.4), 0.0, false)
			for s: float in [-0.72, 0.72]:
				m.box("rust", c + Vector3(0, 0.40, s), Vector3(10.05, 0.13, 0.07), 0.0, false)
			for k in 8:
				m.box("timber", c + Vector3(-4.4 + k * 1.25, 0.29, 0), Vector3(0.24, 0.12, 2.3), 0.0, false)
		for i in 25:
			var x := x0 + 2.0 + i * 4.0
			if absf(x - GATE.x) < 5.0:
				continue
			var c := at(Vector2(x, KobaneLand.RAIL_Z - 5.0))
			m.box("grey_iron", c + Vector3(0, 1.1, 0), Vector3(0.07, 2.5, 0.07), 0.0, false)
			for h: float in [0.35, 0.8, 1.25, 1.7, 2.15]:
				m.box("iron", c + Vector3(2.0, h, 0), Vector3(4.0, 0.014, 0.014), 0.0, false)
		m.done()
		# nobody gets through it
		for q: Array in ([[x0 + 50.0, 100.0]] if absf(x0 + 50.0 - GATE.x) > 55.0 else [[(x0 + GATE.x - 4.6) * 0.5, GATE.x - 4.6 - x0], [(x0 + 100.0 + GATE.x + 4.6) * 0.5, x0 + 100.0 - GATE.x - 4.6]]):
			solid(self, Vector2(q[0], KobaneLand.RAIL_Z - 5.0), Vector3(q[1], 2.4, 0.3))
	var g := EraMason.new(self, "GatePosts", at(GATE + Vector2(0, -5.0)))
	g.seen = 400.0
	for s: float in [-1.0, 1.0]:
		g.box("cement", Vector3(s * 4.4, 1.5, 0), Vector3(0.7, 3.6, 0.7))
	g.box("coat", Vector3(11.0, 1.3, 9.6), Vector3(5.4, 3.4, 4.0), 0.0, true, Color(0.92, 0.90, 0.80))
	g.box("cement", Vector3(11.0, 3.05, 9.6), Vector3(6.2, 0.16, 4.8), 0.0, false)
	g.box("dark", Vector3(9.4, 1.0, 11.62), Vector3(1.0, 2.1, 0.05), 0.0, false)
	g.box("pane", Vector3(11.8, 1.6, 11.62), Vector3(1.5, 0.9, 0.05), 0.0, false)
	g.done()
	var c := EraMason.new(closed, "GateLeaves", at(GATE + Vector2(0, -5.0)))
	c.seen = 300.0
	for s: float in [-1.0, 1.0]:
		c.box("green_iron", Vector3(s * 2.05, 1.25, 0), Vector3(3.95, 2.3, 0.07))
		for k in 5:
			c.box("grey_iron", Vector3(s * (0.5 + k * 0.78), 1.25, 0.06), Vector3(0.05, 2.3, 0.05), 0.0, false)
	c.done()
	var m := EraMason.new(self, "GateWalls")
	m.seen = Settings.phone_value(130.0, 420.0)
	for w: Array in AT_GATE:
		HandrenWar.loose_wall_of(m, land, w)
	m.done()
	spots.border = at(GATE + Vector2(0, 6.0))
	spots.fence = at(GATE + Vector2(-22.0, 3.4))
	spots.gate_wall = at(Vector2(33.6, -253.4))
	spots.gate_wall_south = at(Vector2(33.4, -244.4))
	spots.gate_back = at(Vector2(20.0, -249.0))


func _hill() -> void:
	var m := EraMason.new(self, "HillWalls")
	m.seen = Settings.phone_value(130.0, 420.0)
	for w: Array in ON_HILL:
		HandrenWar.loose_wall_of(m, land, w)
	# a mast, and a hut of blocks beside it
	var c := at(HILL + Vector2(-14, -6))
	m.done()
	var t := EraMason.new(self, "Mast", c)
	t.seen = 1400.0
	for s: Vector2 in [Vector2(-0.6, -0.5), Vector2(0.6, -0.5), Vector2(0, 0.7)]:
		t.box("iron", Vector3(s.x, 9.0, s.y), Vector3(0.10, 19.0, 0.10), 0.0, false)
	for i in 14:
		t.box("iron", Vector3(0, 0.8 + i * 1.3, -0.5), Vector3(1.2, 0.06, 0.06), 0.0, false)
		t.box("iron", Vector3(0.3, 0.8 + i * 1.3, 0.1), Vector3(0.06, 0.06, 1.3), 0.45, false)
	t.box("block", Vector3(-4.2, 1.0, 0.4), Vector3(3.2, 3.0, 3.0))
	t.box("cement", Vector3(-4.2, 2.58, 0.4), Vector3(3.7, 0.16, 3.5), 0.0, false)
	t._solid(RanyaTown._box(Vector3(1.5, 4.0, 1.5)), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)))
	t.done()
	spots.hill = at(HILL)
	spots.hill_wall = at(Vector2(44, 304.6))
	spots.hill_west = at(Vector2(27, 301.4))
	spots.hill_east = at(Vector2(62, 300.4))
	spots.hill_mast = at(HILL + Vector2(-10.6, -6.0))
	spots.hill_look = at(HILL + Vector2(-2.0, -9.0))
	spots.hill_path = at(Vector2(58, 262))
	spots.hill_foot = at(Vector2(-14, 168))


## Cars, tractors and heaps of bedding before the fence.
func _lines() -> void:
	for q: Array in [["tractor", -8, -250, 0.4], ["loaded_trailer", -13, -248, 0.5], ["laden_car", 4, -247, 2.8], ["laden_car", -28, -249, 0.2], ["tractor", -40, -246, 1.9], ["loaded_trailer", -46, -248, 1.9], ["laden_car", -62, -250, 2.4], ["laden_car", 46, -250, 0.3], ["tractor", 60, -248, 2.9], ["laden_car", -34, -240, 1.2]]:
		thing(leaving, q[0], Vector2(q[1], q[2]), q[3], 1.0, Settings.phone_value(150.0, 400.0))
		solid(leaving, Vector2(q[1], q[2]), Vector3(1.9, 1.6, 4.0), q[3])
	for q: Array in [[-20, -253, 0.2], [-2, -254, 1.4], [-52, -254, 2.5], [12, -252, 0.7], [-70, -253, 1.0]]:
		thing(leaving, "left_behind", Vector2(q[0], q[1]), q[2])


## Two boxes: the one that matters, and one with its cloth over a wall.
func _boxes() -> void:
	for q: Array in [[-70.0, -66.0, 0.5], [-52.0, -69.0, 2.0]]:
		thing(bundle, "dropped_box", Vector2(q[0], q[1]), q[2], 1.1, 240.0)
		solid(bundle, Vector2(q[0], q[1]), Vector3(1.3, 1.0, 1.2), q[2])
	spots.bundle = at(Vector2(-70.0, -64.2))
	spots.bundle_far = at(Vector2(-52.0, -67.4))


func _spent() -> void:
	for q: Array in [["tank_burnt", 98, -57.0, 0.7, Vector3(3.2, 1.9, 6.2)], ["laden_car", 60, -56.4, 1.0, Vector3(1.9, 1.5, 4.0)], ["tyres", 34, -60, 0.4, Vector3(1.5, 0.6, 0.9)], ["tank_burnt", 84, -232, 2.1, Vector3(3.2, 1.9, 6.2)]]:
		thing(spent, q[0], Vector2(q[1], q[2]), q[3], 1.0, 300.0)
		solid(spent, Vector2(q[1], q[2]), q[4], q[3])


func put(state: Dictionary) -> void:
	DimdimCountry._show(leaving, state.get("leaving", false))
	DimdimCountry._show(bundle, state.get("bundle", false))
	DimdimCountry._show(spent, state.get("ruined", false))
	DimdimCountry._show(closed, state.get("closed", true))
