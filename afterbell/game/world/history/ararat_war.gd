class_name AraratWar
extends Node3D
## What the fighting of "The Ararat Uprising" needs (docs/HISTORY.md): walls of
## lava blocks over the pool, on the end of the second lava, round the spring
## under the saddle and across the saddle itself; the aeroplane in the upper
## grass; the border's stones, and the stone for Zilan.
##
## Written down are attacks up the mountain from June 1930, two aeroplanes lost
## in July, fighters and families shut in between the two mountains in
## September, and a part of them that broke out over the border by night. Where
## each of these walls stood is made up, and so is the stone.

const POOL := AraratLand.POOL
const RIDGE := AraratLand.RIDGE
const SPRING := AraratLand.SPRING
const SADDLE := AraratLand.SADDLE
const MEADOW := AraratLand.MEADOW
## Folds and single walls about the pool, toward the way from the east.
const BY_POOL := [
	[Vector2(84, 30), Vector2(90, 27), Vector2(96, 28)], [Vector2(66, 32), Vector2(72, 34), Vector2(77, 33)], [Vector2(100, 14), Vector2(101, 20)], [Vector2(112, 36), Vector2(118, 34)], [Vector2(132, 22), Vector2(137, 19)], [Vector2(124, 52), Vector2(130, 53)], [Vector2(150, 40), Vector2(155, 37)]]
## On the lava's end, looking down east at the way that comes up from the plain.
const ON_LAVA := [
	[Vector2(252, 46), Vector2(254, 52), Vector2(253, 58)], [Vector2(252, 66), Vector2(253, 73), Vector2(250, 79)], [Vector2(250, 88), Vector2(247, 94), Vector2(242, 99)], [Vector2(254, 26), Vector2(256, 33)], [Vector2(238, 64), Vector2(239, 70)], [Vector2(236, 84), Vector2(233, 89)],
	[Vector2(290, 92), Vector2(296, 94)], [Vector2(300, 66), Vector2(305, 64)], [Vector2(296, 122), Vector2(302, 123)], [Vector2(330, 104), Vector2(335, 106)], [Vector2(322, 78), Vector2(326, 76)], [Vector2(288, 40), Vector2(293, 38)]]
## From the upper grass up to the spring, one behind the other.
const TO_SPRING := [
	[Vector2(44, -196), Vector2(50, -198), Vector2(56, -197)], [Vector2(68, -206), Vector2(74, -207)],
	[Vector2(54, -228), Vector2(60, -230), Vector2(66, -229)], [Vector2(80, -236), Vector2(86, -238)], [Vector2(36, -232), Vector2(41, -234)],
	[Vector2(66, -256), Vector2(72, -258), Vector2(78, -257)], [Vector2(92, -262), Vector2(98, -264)], [Vector2(50, -262), Vector2(55, -263)],
	[Vector2(88, -284), Vector2(94, -286), Vector2(100, -285)], [Vector2(112, -286), Vector2(118, -288)], [Vector2(70, -288), Vector2(76, -290)],
	[Vector2(106, -304), Vector2(112, -306)], [Vector2(128, -302), Vector2(134, -304)]]
## Across the saddle, looking down the way they came up.
const ON_SADDLE := [
	[Vector2(30, -396), Vector2(36, -393.5), Vector2(42, -393)], [Vector2(50, -392.5), Vector2(56, -393), Vector2(61, -395)], [Vector2(72, -395), Vector2(78, -393.5), Vector2(84, -395)], [Vector2(94, -399), Vector2(100, -402)], [Vector2(40, -404), Vector2(46, -404.5)], [Vector2(66, -405), Vector2(72, -405.5)], [Vector2(14, -402), Vector2(19, -399)]]
## Blocks one can lie behind in the grass when the aeroplane comes.
const BITS := [Vector2(-96, 44), Vector2(-118, 12), Vector2(-112, -36), Vector2(-134, -70), Vector2(-60, 14), Vector2(-20, 22), Vector2(6, 14), Vector2(34, 40), Vector2(-76, 84), Vector2(-30, 96), Vector2(14, 78), Vector2(-4, -60), Vector2(36, -72), Vector2(4, -104), Vector2(40, -122), Vector2(-12, -128), Vector2(30, -160), Vector2(-16, -166), Vector2(-40, -140), Vector2(52, -148)]
## Lava, where the other chapters have limestone.
const BLACK := Color(0.40, 0.385, 0.38)
const WRECK := Vector2(20, -142)
static var ALL: Array = BY_POOL + ON_LAVA + TO_SPRING + ON_SADDLE + BITS.map(func(p: Vector2) -> Array: return [p])

var land: AraratLand
var spots := {}
var wreck: Node3D
var army: Node3D                       ## what the soldiers set down by the spring
var border: Node3D                     ## the other country's post behind the stones
var stone: Node3D                      ## for Zilan, much later


func _init(l: AraratLand) -> void:
	land = l
	name = "War"


func build() -> void:
	wreck = _group("Wreck")
	army = _group("Army")
	border = _group("Border")
	stone = _group("Stone")
	_walls()
	await LoadPacer.breathe()
	_meadow()
	_spring()
	_border()
	_stone()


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


func _walls() -> void:
	for set_: Array in [["ByPool", BY_POOL], ["OnLava", ON_LAVA], ["ToSpring", TO_SPRING], ["OnSaddle", ON_SADDLE]]:
		var m := EraMason.new(self, set_[0])
		m.seen = Settings.phone_value(120.0, 320.0)
		for w: Array in set_[1]:
			HandrenWar.loose_wall_of(m, land, w, 0.98, BLACK)
		m.done()
	var m := EraMason.new(self, "Bits")
	m.seen = Settings.phone_value(110.0, 260.0)
	for i in BITS.size():
		var p: Vector2 = BITS[i]
		var way := Vector2.from_angle(0.7 * sin(i * 2.1)) * (1.1 + 0.4 * sin(i * 1.3))
		HandrenWar.loose_wall_of(m, land, [p - way, p + way], 0.88 + 0.12 * sin(i * 3.7), BLACK)
	m.done()
	spots.pool_wall = at(Vector2(89.5, 24.6))
	spots.pool_left = at(Vector2(71.0, 31.4))
	spots.lava_wall = at(Vector2(249.6, 70.0))
	spots.lava_left = at(Vector2(250.6, 51.0))
	spots.lava_right = at(Vector2(244.0, 90.0))
	spots.lava_back = at(Vector2(226.0, 60.0))
	spots.first_wall = at(Vector2(50.0, -194.0))
	spots.saddle_wall = at(Vector2(56.0, -395.6))
	spots.saddle_left = at(Vector2(37.0, -396.4))
	spots.saddle_right = at(Vector2(78.0, -396.4))


# --- the upper grass, and what came down in it ------------------------------------------

func _meadow() -> void:
	var c := WRECK
	var b := EraThings.make("biplane", 900.0)
	b.mesh = fallen(b.mesh)
	b.position = at(c, 0.62)
	b.basis = Basis(Vector3.UP, 1.1) * Basis(Vector3.BACK, -0.13) * Basis(Vector3.RIGHT, 0.16)
	wreck.add_child(b)
	solid(wreck, c, Vector3(1.6, 2.2, 8.0), 1.1)
	spots.wreck = at(c + Vector2(-1.6, 4.2))
	spots.wreck_side = at(c + Vector2(3.4, 3.4))
	spots.meadow = at(MEADOW + Vector2(-14.0, 10.0))
	spots.meadow_low = at(Vector2(18.0, -104.0))


# --- the spring under the saddle -----------------------------------------------------------

func _spring() -> void:
	var m := EraMason.new(self, "SpringStones")
	m.seen = Settings.phone_value(120.0, 300.0)
	for i in 9:
		var a := PI + i * PI / 8.0
		m.box("stone", at(SPRING + Vector2(cos(a) * 1.5, -1.0 + sin(a) * 1.1), 0.18), Vector3(0.62, 0.5 + 0.1 * sin(i * 2.0), 0.5), -a + 0.2 * sin(i * 3.0), i % 2 == 0, BLACK)
	m.done()
	for q: Array in [[Vector2(12, -8), 0.3], [Vector2(19, -3), -0.4], [Vector2(-9, -12), 0.9]]:
		thing(army, "bell_tent", SPRING + q[0], q[1], 1.0, 260.0)
		solid(army, SPRING + q[0], Vector3(3.2, 2.2, 3.2), q[1])
	for q: Array in [["stacked_arms", Vector2(6.0, -4.0), 0.3], ["crates", Vector2(7.6, 2.0), 0.4], ["cooking", Vector2(2.0, -7.0), 0.6], ["cartridge_box", Vector2(5.4, 1.0), 0.2], ["firewood", Vector2(-4.4, -6.0), 0.0]]:
		thing(army, q[0], SPRING + q[1], q[2])
	spots.spring = at(SPRING + Vector2(-0.4, 1.6))
	spots.spring_side = at(SPRING + Vector2(-5.0, 3.0))


# --- where the other country begins ----------------------------------------------------------

func _border() -> void:
	var c := AraratLand.STONES
	var m := EraMason.new(self, "Cairn")
	m.seen = Settings.phone_value(200.0, 600.0)
	for i in 5:
		m.box("stone", at(c + Vector2(-2.0, -4.0), 0.2 + i * 0.42), Vector3(1.5 - i * 0.24, 0.46, 1.4 - i * 0.22), i * 0.7, i < 3, BLACK)
	m.done()
	thing(border, "bell_tent", c + Vector2(26, -8), 0.4, 1.0, 260.0)
	solid(border, c + Vector2(26, -8), Vector3(3.2, 2.2, 3.2), 0.4)
	thing(border, "firewood", c + Vector2(20, -3), 0.2)
	spots.border = at(c)
	spots.saddle = at(SADDLE)
	spots.saddle_behind = at(SADDLE + Vector2(26.0, -10.0))


## A stone somebody has set up, and smaller ones that others have laid to it.
func _stone() -> void:
	var c := AraratLand.STONE
	var m := EraMason.new(stone, "Zilan")
	m.seen = Settings.phone_value(160.0, 500.0)
	m.box("stone", at(c + Vector2(0, -1.0), 0.80), Vector3(1.0, 1.75, 0.34), 0.08, true, Color(0.62, 0.62, 0.64))
	for i in 24:
		var a := i * 2.4
		var r := 0.9 + 0.28 * sqrt(float(i))
		m.box("stone", at(c + Vector2(cos(a) * r, sin(a) * r * 0.8), 0.06), Vector3(0.20 + 0.06 * sin(i * 1.7), 0.16, 0.18), a, false, BLACK)
	m.done()
	spots.stone = at(c + Vector2(0.0, 1.8))


func put(state: Dictionary) -> void:
	DimdimCountry._show(wreck, state.get("wreck", false))
	DimdimCountry._show(army, state.get("army", false))
	DimdimCountry._show(border, state.get("border", false))
	DimdimCountry._show(stone, state.get("stone", false))


## The aeroplane as it lies there: on its belly with the wheels under it, the
## wings of one side folded at the struts, the tail out of line, nobody in it.
static func fallen(whole: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in whole.get_surface_count():
		var a := whole.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for k in v.size():
			var p := v[k]
			for hole: float in [0.18, -1.05]:                  # who sat in them is out
				if p.y > 0.6 and p.y < 1.2 and Vector2(p.x, p.z - hole).length() < 0.30:
					p.y = 0.40
			if p.y < -0.72:                                    # the wheels, pushed back and up
				p = Vector3(p.x * 1.25, -0.72 + (p.y + 0.72) * 0.12, p.z - 0.9)
			var bend := clampf((-2.3 - p.x) / 1.6, 0.0, 1.0)
			if bend > 0.0:
				var way := Basis(Vector3.BACK, 0.62 * bend) * Basis(Vector3.UP, 0.34 * bend)
				p = way * (p - Vector3(-2.3, 0.2, 0)) + Vector3(-2.3, 0.2, 0)
				n[k] = way * n[k]
			var back := clampf((-2.8 - p.z) / 1.0, 0.0, 1.0)
			if back > 0.0:
				var way := Basis(Vector3.UP, 0.30 * back) * Basis(Vector3.BACK, -0.22 * back)
				p = way * (p - Vector3(0, 0.1, -2.8)) + Vector3(0, 0.1, -2.8)
				n[k] = way * n[k]
			v[k] = p
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, whole.surface_get_material(i))
	return out
