class_name HattinCamps
extends Node3D
## What people set up or left on the plateau of Hattin (docs/HISTORY.md): the
## muster in spring, the sultan's camp of one night, the Franks' camp without
## water, the camels with the skins, the two springs, and the wall on the
## horns, which was a thousand years old and more already then.
##
## Written down are the places, the red tent on the hill, the camels that
## brought water and arrows up, and the small spring that could not have
## served an army. How the tents stood is made up.

const TIMBER := Color(0.62, 0.52, 0.42)
const CAMP := HattinLand.CAMP
const NIGHT := HattinLand.NIGHT
const FRANKS := HattinLand.FRANKS
const WATER := HattinLand.WATER
const SPRING := HattinLand.SPRING
const WELL := HattinLand.WELL
const HOLLOW := HattinLand.HOLLOW
const TENT := HOLLOW + Vector2(6, 10)
## The old wall round the hollow, broken where carts of stone have been taken.
const RING := [
	[Vector2(168, -14), Vector2(174, -2), Vector2(184, 8), Vector2(197, 12)], [Vector2(206, 12), Vector2(218, 7), Vector2(226, -3)], [Vector2(229, -14), Vector2(229, -30), Vector2(225, -44)],
	[Vector2(222, -58), Vector2(219, -76), Vector2(214, -92)], [Vector2(211, -102), Vector2(206, -120), Vector2(198, -134)], [Vector2(190, -141), Vector2(176, -142), Vector2(167, -134)],
	[Vector2(162, -124), Vector2(161, -108), Vector2(163, -96)], [Vector2(165, -84), Vector2(164, -74)], [Vector2(163, -46), Vector2(163, -34), Vector2(165, -24)]]
## Stones set for a tent's cords, a fold of herdsmen: to stand behind.
const BITS := [Vector2(-372, -172), Vector2(-386, -214), Vector2(-418, -170), Vector2(96, -26), Vector2(112, -66), Vector2(126, -32), Vector2(138, -74), Vector2(84, -60), Vector2(20, -12), Vector2(36, -52)]

var land: HattinLand
var spots := {}
var muster: Node3D
var night: Node3D
var franks: Node3D
var king: Node3D                 ## the red tent, while it stands
var fallen: Node3D               ## and after
var graves: Node3D
var bones: Node3D                ## a year later


func _init(l: HattinLand) -> void:
	land = l
	name = "Camps"


func build() -> void:
	for n: String in ["Muster", "Night", "Franks", "King", "Fallen", "Graves", "Bones"]:
		var g := Node3D.new()
		g.name = n
		add_child(g)
	muster = $Muster
	night = $Night
	franks = $Franks
	king = $King
	fallen = $Fallen
	graves = $Graves
	bones = $Bones
	_muster()
	await LoadPacer.breathe()
	_night()
	_franks()
	_springs()
	await LoadPacer.breathe()
	_horns()
	_after()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 110.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at(p)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


func solid(parent: Node3D, p: Vector2, r: float, high: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = high
	cs.shape = s
	body.position = at(p, high * 0.5)
	body.add_child(cs)
	parent.add_child(body)


## Many of one kind drawn in one go: [[place, turn], ...].
func many(parent: Node3D, kind: String, list: Array, seen: float, r := 0.0, high := 1.6) -> void:
	var one := EraThings.make(kind)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][1]), at(list[i][0], -0.03)))
		if r > 0.0:
			solid(parent, list[i][0], r, high)
	one.free()
	var mi := MultiMeshInstance3D.new()
	mi.name = kind.to_pascal_case() + "s"
	mi.multimesh = mm
	mi.visibility_range_end = seen
	parent.add_child(mi)


func put(state: Dictionary) -> void:
	for q: Array in [[muster, "muster"], [night, "night"], [franks, "franks"], [king, "king"], [fallen, "fallen"], [graves, "graves"], [bones, "bones"]]:
		DimdimCountry._show(q[0], bool(state.get(q[1], false)))


# --- the muster ----------------------------------------------------------------------

## People from six countries do not pitch their tents alike: linen ones in
## rings, black ones of goat hair in rows, and the lanes between them.
func _muster() -> void:
	var linen: Array = []
	var black: Array = []
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		if i in [2, 6]:
			continue
		linen.append([CAMP + Vector2(cos(a), sin(a)) * 15.0, -a - PI * 0.5])
	for ring: Array in [[Vector2(-46, 26), 7, 10.5], [Vector2(40, -30), 8, 12.0], [Vector2(50, 34), 7, 11.0], [Vector2(-8, 58), 7, 11.0]]:
		for i in int(ring[1]):
			var a: float = i * TAU / float(ring[1]) + float(ring[2])
			linen.append([CAMP + (ring[0] as Vector2) + Vector2(cos(a), sin(a)) * float(ring[2]), -a - PI * 0.5])
	for row in 3:
		for i in 5:
			black.append([CAMP + Vector2(-58 + i * 11.0 + row * 2.0, -22.0 - row * 12.0), 0.06 * sin(i * 2.0 + row)])
	many(muster, "linen_tent", linen, 420.0, 2.3)
	many(muster, "black_tent", black, 320.0)
	for q: Array in [["stacked_arms", 3.6, -2.0, 0.3], ["lance_rack", -5.4, 2.0, 1.2], ["cooking", 1.0, 3.2, 0.0], ["sitting_rug", -2.0, -1.4, 0.4], ["sitting_rug", 0.6, 5.4, 1.4], ["water_skins", 6.4, 3.0, 0.8], ["baggage", -7.4, -4.6, 0.2], ["arrow_sheaves", 4.8, -4.8, 1.0], ["bread_board", 2.6, 4.4, 0.2], ["firewood", -4.6, 6.4, 0.9], ["copper_pot", 0.0, 4.4, 0.0], ["drums", -9.0, 1.0, 1.6], ["hay", 9.6, -5.4, 0.4], ["hay", 11.0, -3.4, 1.9], ["trough", 13.4, 9.0, 0.5]]:
		thing(muster, q[0], CAMP + Vector2(q[1], q[2]), q[3])
	for q: Array in [[18.0, 1.0], [-19.0, -3.0], [44.0, -34.0], [-44.0, 22.0]]:
		thing(muster, "yellow_banner", CAMP + Vector2(q[0], q[1]), float(q[0]), 1.0, 320.0)
	var camels: Array = []
	for i in 7:
		camels.append([CAMP + Vector2(30.0 + (i % 4) * 4.4, 6.0 + (i / 4) * 5.0), 1.2 + 0.5 * sin(i * 2.0)])
	many(muster, "camel_lying", camels.slice(0, 4), 200.0, 0.9, 1.0)
	many(muster, "camel", camels.slice(4), 200.0, 0.8, 2.0)
	# a rope between posts: the horses
	var m := EraMason.new(muster, "HorseLine")
	m.seen = Settings.phone_value(90.0, 260.0)
	for i in 6:
		m.box("wood", at(CAMP + Vector2(-20.0 + i * 3.4, -12.0), 0.6), Vector3(0.10, 1.3, 0.10), 0.0, true, TIMBER)
		if i:
			m.box("wood", at(CAMP + Vector2(-21.7 + i * 3.4, -12.0), 1.1), Vector3(3.4, 0.03, 0.03), 0.0, false, Color(0.7, 0.62, 0.48))
	m.done()
	spots.camp_edge = at(CAMP + Vector2(-34, 4))
	spots.camp_fire = at(CAMP + Vector2(1.0, 3.2))
	spots.mess = at(CAMP + Vector2(0.6, 0.8))
	spots.horse_line = at(CAMP + Vector2(-12.0, -14.2))
	spots.lances = at(CAMP + Vector2(-4.4, 2.6))
	spots.ring = at(CAMP + Vector2(0, -27))           # trodden flat for practice
	spots.camels = at(CAMP + Vector2(28.0, 3.4))
	spots.sultan_tent = at(CAMP + Vector2(40, -30))


# --- the third of July, after dark ------------------------------------------------------

func _night() -> void:
	var linen: Array = []
	for i in 10:
		linen.append([NIGHT + Vector2(-22.0 + (i % 5) * 11.0, 10.0 + (i / 5) * 13.0) + Vector2(sin(i * 2.0), cos(i * 3.0)) * 1.5, PI + 0.2 * sin(i * 1.7)])
	many(night, "linen_tent", linen, 300.0, 2.3)
	for q: Array in [["drums", -7.0, -3.0, 0.4], ["drums", -4.4, -5.0, 1.0], ["lance_rack", 8.0, -2.0, 0.2], ["arrow_sheaves", 4.0, -6.0, 0.6], ["arrow_sheaves", 5.0, -6.4, 1.5], ["stacked_arms", 12.0, 2.0, 0.0], ["sitting_rug", 0.0, -1.0, 0.2], ["baggage", -14.0, 2.0, 0.9]]:
		thing(night, q[0], NIGHT + Vector2(q[1], q[2]), q[3])
	for q: Array in [[-10.0, 2.0], [14.0, 4.0]]:
		thing(night, "yellow_banner", NIGHT + Vector2(q[0], q[1]), q[0], 1.0, 260.0)
	var down: Array = []
	for i in 6:
		down.append([WATER + Vector2(-5.0 + (i % 3) * 4.6, -3.0 + (i / 3) * 5.4), 0.5 + 0.3 * sin(i * 2.0)])
	many(night, "camel_lying_laden", down.slice(0, 4), 200.0, 0.9, 1.0)
	many(night, "camel_lying", down.slice(4), 200.0, 0.9, 1.0)
	for q: Array in [["water_skins", 1.6, 0.0, 0.4], ["water_skins", -2.4, 1.6, 2.0], ["arrow_sheaves", 6.4, 1.0, 0.9], ["trough", -6.0, 5.0, 0.1]]:
		thing(night, q[0], WATER + Vector2(q[1], q[2]), q[3])
	spots.night_fire = at(NIGHT + Vector2(1.6, -2.6))
	spots.night_mess = at(NIGHT + Vector2(-0.6, -2.2))
	spots.night_edge = at(NIGHT + Vector2(-16, -14))
	spots.drums = at(NIGHT + Vector2(-5.4, -2.6))
	spots.skins = at(WATER + Vector2(0.4, 0.6))
	for i in 3:
		spots["skin_%d" % i] = at(WATER + [Vector2(1.6, 0.9), Vector2(-2.4, 2.5), Vector2(4.6, -2.2)][i])


## Tents that nobody had the strength to pitch straight, and no fire.
func _franks() -> void:
	var tents: Array = []
	for i in 22:
		var a := i * 2.4
		tents.append([FRANKS + Vector2(cos(a), sin(a)) * (7.0 + 7.4 * sqrt(i)), a])
	many(franks, "bell_tent", tents, 420.0, 2.0)
	for q: Array in [["baggage", 3.0, 2.0, 0.4], ["cart", -6.0, 3.0, 1.0], ["cart", 9.0, -5.0, 2.2], ["big_jar", 1.0, -2.0, 0.0], ["big_jar", 1.8, -1.6, 0.5], ["stacked_arms", -3.0, -4.0, 0.0]]:
		thing(franks, q[0], FRANKS + Vector2(q[1], q[2]), q[3])
	spots.franks = at(FRANKS + Vector2(4, 4))


# --- water ------------------------------------------------------------------------------

func _springs() -> void:
	var m := EraMason.new(self, "Springs")
	m.seen = Settings.phone_value(110.0, 300.0)
	# Tur'an: a crack in the rock and a basin somebody cut for goats
	var s := at(SPRING)
	for r: Array in [["boulder_01", -2.4, -3.4, 5.0, 0.4], ["rock_09", 1.6, -4.0, 5.6, 2.2], ["rock_07", 4.6, -2.2, 3.0, 1.1], ["rock_09", -5.4, -1.6, 3.0, 0.6]]:
		_rock(self, r[0], SPRING + Vector2(r[1], r[2]), r[3], r[4])
	_basin(m, s + Vector3(0, 0, -0.8), Vector2(2.4, 1.0))
	# Hattin's: strong, in a bed of its own, with a wall the village built
	var w := at(WELL)
	for r: Array in [["rock_09", -3.0, -4.4, 6.0, 1.9], ["boulder_01", 2.6, -4.8, 6.4, 0.2], ["rock_07", 6.4, -3.0, 3.4, 2.7]]:
		_rock(self, r[0], WELL + Vector2(r[1], r[2]), r[3], r[4])
	_basin(m, w + Vector3(0, 0, -1.2), Vector2(4.2, 1.5))
	_basin(m, w + Vector3(0.6, -0.1, 2.2), Vector2(3.0, 0.9))
	HandrenWar.loose_wall_of(m, land, [WELL + Vector2(-7, 2), WELL + Vector2(-8.5, 8), WELL + Vector2(-6, 13)], 1.0)
	for i in BITS.size():
		var p: Vector2 = BITS[i]
		var way := Vector2.from_angle(0.9 * sin(i * 2.1)) * (1.3 + 0.4 * sin(i * 1.3))
		HandrenWar.loose_wall_of(m, land, [p - way, p + way], 0.80 + 0.10 * sin(i * 3.7))
	m.done()
	spots.spring = s + Vector3(0.2, 0, 1.0)
	spots.spring_mouth = at(SPRING + Vector2(14, 12))
	spots.well = w + Vector3(-0.4, 0, 0.6)
	spots.well_path = at(WELL + Vector2(-6, 16))


func _basin(m: EraMason, c: Vector3, size: Vector2) -> void:
	var x := size.x * 0.5
	var z := size.y * 0.5
	for e: Array in [[Vector3(0, 0.18, z), Vector3(size.x + 0.5, 0.5, 0.26)], [Vector3(0, 0.18, -z), Vector3(size.x + 0.5, 0.5, 0.26)], [Vector3(-x, 0.18, 0), Vector3(0.26, 0.5, size.y)], [Vector3(x, 0.18, 0), Vector3(0.26, 0.5, size.y)]]:
		m.box("stone", c + e[0], e[1])
	var w := DimdimFort.water_sheet(Vector2(x, z))
	w.position = c + Vector3(0, 0.32, 0)
	add_child(w)


func _rock(parent: Node3D, asset: String, p: Vector2, size: float, turn: float) -> void:
	var mesh: Mesh = load(EraMason.ROCK % [asset, asset])
	var a := mesh.get_aabb()
	var s := size / maxf(a.size.x, a.size.z)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.basis = Basis(Vector3.UP, turn).scaled(Vector3.ONE * s)
	mi.position = at(p, -(a.position.y + a.size.y * 0.14) * s)
	parent.add_child(mi)
	mi.create_trimesh_collision()


# --- the horns ---------------------------------------------------------------------------

func _horns() -> void:
	var m := EraMason.new(self, "OldWall")
	m.seen = Settings.phone_value(260.0, 620.0)
	for i in RING.size():
		HandrenWar.loose_wall_of(m, land, RING[i], 1.15 + 0.35 * sin(i * 2.3))
	m.done()
	var red := thing(king, "red_tent", TENT, PI * 0.9, 1.0, 900.0)
	red.name = "RedTent"
	solid(king, TENT, 3.2, 2.2)
	for q: Array in [["baggage", -5.6, 1.0, 0.3], ["stacked_arms", 4.8, 3.6, 0.7]]:
		thing(king, q[0], TENT + Vector2(q[1], q[2]), q[3])
	# after it has come down: red cloth over its broken pole
	var f := EraMason.new(fallen, "RedCloth")
	f.seen = Settings.phone_value(120.0, 400.0)
	for i in 9:
		var a := i * 0.7
		f.box("red_cloth", at(TENT + Vector2(cos(a), sin(a)) * (0.5 + 0.28 * i), 0.10 + 0.05 * sin(i * 2.0)), Vector3(2.4, 0.05, 1.5), a * 1.3, false, Color(1.3, 1.3, 1.3), Vector2(0.10 * sin(i * 1.7), 0.10 * cos(i * 2.3)))
	f.box("wood", at(TENT, 0.34), Vector3(0.11, 0.11, 3.9), 0.7, false, TIMBER, Vector2(0.12, 0))
	f.done()
	for q: Array in [["baggage", -5.6, 1.0, 0.3], ["long_shield", 2.0, 3.0, 0.3], ["long_shield", -2.6, 4.2, 1.8], ["straight_sword", 1.4, 4.6, 0.9], ["shield", 4.4, 0.6, 0.0]]:
		thing(fallen, q[0], TENT + Vector2(q[1], q[2]), q[3])
	spots.line = at(HattinLand.LINE)
	spots.line_back = at(HattinLand.LINE + Vector2(-26, 8))
	spots.slope_foot = at(Vector2(84, -48))
	spots.slope_mid = at(Vector2(126, -50))
	spots.gap = at(Vector2(160, -60))                # where the wall is open to the west
	spots.hollow = at(HOLLOW)
	spots.tent = at(TENT + Vector2(-4.6, 3.0))
	spots.south_horn = at(HattinLand.SOUTH_HORN)
	spots.north_horn = at(HattinLand.NORTH_HORN)
	spots.graves = at(Vector2(30, -96))


## A row of graves with a stone at head and foot, by those who won; and a year
## later what lies on the slope, and the new courses laid where the tent was.
## Of what lies there only long bones, ribs and iron are shown.
func _after() -> void:
	var m := EraMason.new(graves, "Stones")
	m.seen = Settings.phone_value(90.0, 240.0)
	var g: Vector2 = Vector2(30, -96)
	for i in 7:
		var p := g + Vector2(-3.0 - i * 2.3, -3.4 + 0.5 * sin(i * 2.0))
		for k in 7:
			m.box("stone", at(p + Vector2(0.0, -0.9 + k * 0.3), 0.06), Vector3(0.62 + 0.10 * sin(k * 2.0 + i), 0.24, 0.30), 0.2 * sin(k * 1.7 + i), false, Color.WHITE * (0.9 + 0.1 * sin(k + i * 2.0)))
		m.box("stone", at(p + Vector2(0.0, -1.3), 0.22), Vector3(0.36, 0.62, 0.15), 0.1, false)
		m.box("stone", at(p + Vector2(0.0, 1.3), 0.16), Vector3(0.30, 0.44, 0.13), -0.1, false)
	m.done()
	var b := EraMason.new(bones, "NewCourses")
	b.seen = Settings.phone_value(140.0, 420.0)
	for i in 22:
		if i in [9, 10]:
			continue                          # the door
		var a := i * TAU / 22.0
		for c in 2 + (i * 5) % 2:
			b.box("stone", at(TENT + Vector2(cos(a), sin(a)) * 5.2, 0.16 + c * 0.40), Vector3(0.66, 0.39, 1.48), -a, c == 0, Color(1.06, 1.03, 0.98))
	b.done()
	for q: Array in [["stone_heap_low", -8.0, 3.0, 0.4], ["log_seat", -7.2, -3.2, 1.4]]:
		thing(bones, q[0], TENT + Vector2(q[1], q[2]), q[3])
	var heaps: Array = []
	for i in 30:
		var t := i / 29.0
		heaps.append([Vector2(lerpf(92.0, 158.0, t) + 5.0 * sin(i * 2.1), -50.0 + 24.0 * sin(i * 1.3) * (1.0 - 0.5 * t)), i * 1.9])
	many(bones, "old_bones", heaps, 130.0)
	for i in 6:
		thing(bones, ["long_shield", "straight_sword", "shield"][i % 3], Vector2(104 + i * 9.0, -38.0 - 22.0 * absf(sin(i * 2.0))), i * 1.1, 1.0, 60.0)
