class_name ZinarWar
extends Node3D
## What the fighting of "The Sheikh Said Uprising" needs (docs/HISTORY.md): the
## cutting on the road with the inspector's cart in it, the garden walls that
## go up in steps to the ditch before the Mardin gate, the camp between the
## mulberries, and the walls of loose stone in the gap above the village.
##
## Written down are the night attack on all four gates from the sixth to the
## seventh of March, machine guns and mortars on the walls, some who got in by
## the Mardin gate and were thrown out again, and the siege given up within
## days. Where each of these walls stood is made up.

const CUT := ZinarLand.CUT
const GAP := ZinarLand.GAP
const CAMP := ZinarLand.GARDENS
## Rocks fallen and piled by the road, toward the gully the robbers come down.
const BY_ROAD := [
	[Vector2(60, -20), Vector2(65, -22.5), Vector2(70, -22)], [Vector2(79, -21.5), Vector2(85, -20), Vector2(89, -16.5)], [Vector2(70, -5), Vector2(76, -4)], [Vector2(50, -14), Vector2(53, -11)],
	[Vector2(58, -44), Vector2(63, -45.5)], [Vector2(78, -50), Vector2(83, -48.5)], [Vector2(97, -40), Vector2(101, -37)]]
## Garden walls, from the water up to the ditch; every line has gaps.
const TERRACES := [
	[[-384, -366], [-356, -332], [-322, -300], [-290, -270], [-260, -240]],
	[[-376, -352], [-342, -322], [-312, -288], [-278, -258]],
	[[-382, -360], [-350, -336], [-326, -306], [-296, -276]],
	[[-372, -350], [-340, -326], [-316, -296], [-286, -268]],
	[[-366, -344], [-335, -320], [-310, -292]]]
const TERRACE_Z := [186.0, 164.0, 142.0, 121.0, 104.0]
## Across the gap, looking down at the village; more behind them.
const IN_GAP := [
	[Vector2(208, -199), Vector2(213, -196.5), Vector2(219, -196)], [Vector2(224, -195), Vector2(229, -194)], [Vector2(235, -194), Vector2(240, -195), Vector2(246, -197)], [Vector2(254, -201), Vector2(260, -204)],
	[Vector2(218, -208), Vector2(223, -208.5)], [Vector2(238, -208), Vector2(243, -209)], [Vector2(196, -207), Vector2(201, -204)]]
## Field walls above the upper houses.
const OVER_HOUSES := [
	[Vector2(221, -150.5), Vector2(227, -149), Vector2(233, -149.5)], [Vector2(207, -152), Vector2(213, -153)], [Vector2(240, -147.5), Vector2(246, -146)], [Vector2(226, -138), Vector2(231, -137)], [Vector2(246, -136), Vector2(251, -135)]]

var land: ZinarLand
var spots := {}
var cart: Node3D                       ## the inspector's, a wheel off
var camp: Node3D                       ## the riders' fires and what lies about them
var guns: Node3D                       ## what stands at the ditch
var sheds: Node3D                      ## huts of boughs where the families are, high up


func _init(l: ZinarLand) -> void:
	land = l
	name = "War"


func build() -> void:
	cart = _group("Cart")
	camp = _group("Camp")
	guns = _group("Guns")
	sheds = _group("Sheds")
	_walls()
	await LoadPacer.breathe()
	_terraces()
	await LoadPacer.breathe()
	_road()
	_camp()
	_ditch()
	_high()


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
	for set_: Array in [["ByRoad", BY_ROAD], ["InGap", IN_GAP], ["OverHouses", OVER_HOUSES]]:
		var m := EraMason.new(self, set_[0])
		m.seen = Settings.phone_value(120.0, 320.0)
		for w: Array in set_[1]:
			HandrenWar.loose_wall_of(m, land, w)
		m.done()
	spots.cut = at(CUT + Vector2(0.0, -4.0))
	spots.cut_wall = at(Vector2(66.0, -19.6))
	spots.cut_wall_east = at(Vector2(84.0, -17.6))
	spots.gap = at(GAP + Vector2(0.0, -2.0))
	spots.gap_wall = at(Vector2(227.0, -196.4))
	spots.gap_left = at(Vector2(213.0, -198.8))
	spots.gap_right = at(Vector2(240.0, -197.4))
	spots.gap_behind = at(Vector2(231.0, -211.0))


# --- the gardens -----------------------------------------------------------------------------

## The line of wall `row` at `x`: they follow the slope, not a ruler.
static func wall_z(row: int, x: float) -> float:
	return float(TERRACE_Z[row]) + 2.6 * sin(x * 0.055 + row * 1.7) + 1.0 * sin(x * 0.17 + row)


func _terraces() -> void:
	for row in TERRACES.size():
		var m := EraMason.new(self, "Terrace%d" % row)
		m.seen = Settings.phone_value(110.0, 320.0)
		for piece: Array in TERRACES[row]:
			var line: Array = []
			var n := maxi(1, roundi((piece[1] - piece[0]) / 6.0))
			for k in n + 1:
				var x := lerpf(piece[0], piece[1], float(k) / n)
				line.append(Vector2(x, wall_z(row, x)))
			HandrenWar.loose_wall_of(m, land, line, 1.0 if row < 4 else 1.1)
		m.done()
	spots.wall_0 = at(Vector2(-320.0, wall_z(0, -320.0) + 1.7))
	spots.wall_1 = at(Vector2(-332.0, wall_z(1, -332.0) + 1.7))
	spots.wall_2 = at(Vector2(-316.0, wall_z(2, -316.0) + 1.7))
	spots.wall_3 = at(Vector2(-333.0, wall_z(3, -333.0) + 1.7))
	spots.wall_4 = at(Vector2(-327.0, wall_z(4, -327.0) + 1.7))
	spots.garden_way = at(Vector2(-272.0, wall_z(0, -272.0) + 8.0))


# --- the road ------------------------------------------------------------------------------------

func _road() -> void:
	var c := thing(cart, "cart", CUT + Vector2(1.0, 0.6), 1.25, 1.0, 200.0)
	c.rotation.z = 0.13                      # down on one side
	solid(cart, CUT + Vector2(1.0, 0.6), Vector3(1.5, 1.1, 2.6), 1.25)
	for q: Array in [["cart_wheel", 3.1, 2.3, 0.3], ["crates", -1.4, 2.2, 0.4], ["bundle", 0.2, 2.6, 1.0], ["bundle", -2.6, 1.0, 0.2]]:
		thing(cart, q[0], CUT + Vector2(q[1], q[2]), q[3])
	spots.cart = at(CUT + Vector2(-1.2, 1.0))
	spots.cart_side = at(CUT + Vector2(2.6, 2.6))


# --- the camp --------------------------------------------------------------------------------------

func _camp() -> void:
	for q: Array in [["bundle", -4.0, 2.4, 0.3], ["bundle", -3.2, 3.2, 1.2], ["rifles_leaning", 4.2, -2.2, 0.4], ["rifles_leaning", 12.6, 5.0, 1.9], ["sitting_rug", 1.6, 2.2, 0.3], ["cooking", 0.8, -1.4, 0.0], ["copper_pot", 8.2, 7.6, 0.0], ["firewood", -5.4, -2.6, 0.4], ["saddle_bag", 5.6, 3.4, 0.9], ["grain_sack", -12.0, 5.2, 0.1], ["grain_sack", -12.8, 4.4, 1.1], ["bread_bundle", 2.4, 3.0, 0.0], ["tether", 20.0, 4.0, 0.2], ["hay", 21.5, 7.0, 0.0], ["log_seat", -1.8, -3.0, 0.7], ["log_seat", 9.4, 10.6, 2.2]]:
		thing(camp, q[0], CAMP + Vector2(q[1], q[2]), q[3])
	spots.camp = at(CAMP)
	spots.camp_fire = at(CAMP + Vector2(0.0, 0.0))
	spots.camp_far_fire = at(CAMP + Vector2(9.0, 8.4))
	spots.camp_edge = at(CAMP + Vector2(-8.0, -2.0))
	spots.horses = at(CAMP + Vector2(20.0, 2.0))


# --- before the gate --------------------------------------------------------------------------------

func _ditch() -> void:
	var y := 89.0
	for q: Array in [[-344.0, 0.3], [-337.0, 0.0], [-322.0, -0.1], [-315.0, -0.3]]:
		thing(guns, "sack_wall", Vector2(q[0], y + absf(float(q[0]) + 330.0) * 0.06), q[1], 1.0, 220.0)
		solid(guns, Vector2(q[0], y + absf(float(q[0]) + 330.0) * 0.06), Vector3(2.6, 1.0, 0.8), q[1])
	for q: Array in [["cartridge_box", -337.4, 87.4, 0.3], ["crates", -323.4, 86.6, 0.2], ["cartridge_box", -321.0, 87.2, 1.4]]:
		thing(guns, q[0], Vector2(q[1], q[2]), q[3])
	spots.ditch = at(Vector2(-330.0, 96.0))
	spots.before_gate = at(Vector2(-330.0, 84.0))


# --- up where the snow lies ---------------------------------------------------------------------------

func _high() -> void:
	var h := ZinarLand.HIGH
	for q: Array in [["black_tent", -9.0, -3.0, 0.4], ["black_tent", 9.0, -5.0, -0.5]]:
		thing(sheds, q[0], h + Vector2(q[1], q[2]), q[3], 1.0, 260.0)
	for q: Array in [["quilts", -4.0, -1.6, 0.3], ["bundle", 4.0, -1.0, 0.2], ["cradle", -3.0, 0.6, 1.2], ["copper_pot", 1.6, 0.8, 0.0], ["firewood", 3.6, 3.0, 0.5], ["grain_sack", 5.0, 0.4, 0.8]]:
		thing(sheds, q[0], h + Vector2(q[1], q[2]), q[3])
	spots.high = at(h + Vector2(0.0, 4.0))
	spots.high_fire = at(h)
	spots.high_edge = at(h + Vector2(4.0, 12.0))


func put(state: Dictionary) -> void:
	DimdimCountry._show(cart, state.get("cart", false))
	DimdimCountry._show(camp, state.get("camp", false))
	DimdimCountry._show(guns, state.get("guns", false))
	DimdimCountry._show(sheds, state.get("high", false))
