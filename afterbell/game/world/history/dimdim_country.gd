class_name DimdimCountry
extends Node3D
## Round the rock of Dimdim: the village at the foot of the path with its
## fields, orchard, threshing floor and fold; the besiegers' camp on the plain
## to the east with its guns, casting pit, trenches and mine; the road that
## the people were driven along; and what grows between them.

const V := DimdimLand.VILLAGE
const C := DimdimLand.CAMP
## Village houses round V: dx, dz, wide, deep, turned, plan.
const HOUSES := [[-22, -14, 7.0, 5.6, 20, "two_room"], [-6, -20, 6.4, 5.0, 0, "hall"], [12, -18, 6.8, 5.0, -15, "hall"],
	[26, -4, 6.4, 5.2, -80, "hall"], [20, 14, 7.0, 5.2, -150, "hall"], [-26, 6, 6.4, 5.0, 95, "yard"]]
const HUTS := [[-15, -19, 5.8, 4.8, 2.7, 10], [3, -25, 6.0, 4.8, 2.8, 0], [21, -13, 5.4, 4.6, 2.7, -35], [30, 6, 5.6, 4.8, 2.7, -100], [10, 21, 5.8, 4.6, 2.7, 180], [-24, -4, 5.2, 4.6, 2.7, 80]]
## The battery, up the eastern way in reach of the outer tower.
const BATTERY := DimdimLand.BATTERY
const MINE := Vector2(238, 8)
const PIT := C + Vector2(-26, 22)
const PAVILION := C + Vector2(16, -8)

var land: DimdimLand
var green: EraGreen
var siege: Node3D                    ## all that came with the army
var village: Node3D
var wreck: Node3D                    ## what the war left of the village
var spots := {}
var guns: Array[Node3D] = []
var doors: Array = []                ## of the HUTS
var _wear: EraWear


func _init(l: DimdimLand) -> void:
	land = l
	name = "Country"


func build() -> void:
	village = Node3D.new()
	village.name = "Village"
	add_child(village)
	_village()
	await LoadPacer.breathe()
	siege = Node3D.new()
	siege.name = "Siege"
	add_child(siege)
	_camp()
	_works()
	await LoadPacer.breathe()
	green = EraGreen.new(land)
	add_child(green)
	_plants()


## Grass last: it knows where people walk and what stands on the ground.
func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func _thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0) -> Node3D:
	var t := EraThings.make(kind)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


# --- the village ------------------------------------------------------------------

func _village() -> void:
	for i in HOUSES.size():
		var s: Array = HOUSES[i]
		var h := RojanHouse.build("stone" if i % 2 == 0 else "plaster", s[2], s[3], 2.7, 520 + i * 13, s[5], DimdimFort.CLAY)
		h.name = "VillageHouse%d" % i
		h.position = at(V + Vector2(s[0], s[1]), 0.04)
		h.rotation.y = deg_to_rad(float(s[4]))
		village.add_child(h)
	var m := EraMason.new(village, "VillageHuts")
	for i in HUTS.size():
		var s: Array = HUTS[i]
		doors.append(EraHut.build(m, at(V + Vector2(s[0], s[1])), Vector3(s[2], s[4], s[3]), deg_to_rad(float(s[5])), "plaster" if i % 3 == 1 else "stone", 90 + i))
	# the spring: a stone spout into a long trough
	var f := at(V + Vector2(4, -4))
	m.box("stone", f + Vector3(0, 0.8, -1.3), Vector3(2.8, 1.9, 0.6))
	m.box("wood", f + Vector3(0, 1.0, -0.8), Vector3(0.14, 0.10, 0.7), 0.0, false)
	for e: Array in [[Vector3(0, 0.28, 0.45), Vector3(3.4, 0.56, 0.22)], [Vector3(0, 0.28, -0.75), Vector3(3.4, 0.56, 0.22)], [Vector3(-1.6, 0.28, -0.15), Vector3(0.22, 0.56, 1.4)], [Vector3(1.6, 0.28, -0.15), Vector3(0.22, 0.56, 1.4)]]:
		m.box("stone", f + e[0], e[1])
	var w := DimdimFort.water_sheet(Vector2(1.5, 0.5))
	w.position = f + Vector3(0, 0.46, -0.15)
	village.add_child(w)
	spots.spring = f + Vector3(0, 0, 1.5)
	# the fold: a dry-stone ring for the flock
	var k := V + Vector2(44, -30)
	for i in 22:
		var a := TAU * i / 22.0
		if i in [5, 6]:
			continue
		m.box("stone", at(k + Vector2(cos(a), sin(a)) * 9.0, 0.35), Vector3(0.7, 1.5, 2.65), -a, true)
	spots.fold = at(k)
	# field walls and the threshing floor
	var g := DimdimLand.FIELDS
	for e: Array in [[Vector2(-60, -22), Vector2(60, -26)], [Vector2(-60, 30), Vector2(64, 34)], [Vector2(-60, -22), Vector2(-60, 30)], [Vector2(4, -24), Vector2(6, 32)], [Vector2(64, -26), Vector2(64, 34)]]:
		var a: Vector2 = g + e[0]
		var b: Vector2 = g + e[1]
		var n := int(a.distance_to(b) / 2.4)
		for i in n:
			if i % 17 == 9:
				continue
			var p := a.lerp(b, (i + 0.5) / n)
			m.box("stone", at(p, 0.22), Vector3(0.55, 0.9, 2.5), atan2((b - a).x, (b - a).y), true)
	var t := V + Vector2(-52, 24)
	m.turned("plaster", at(t, -0.27), PackedVector2Array([Vector2(8.0, 0.0), Vector2(7.1, 0.42), Vector2(0.02, 0.45)]), 30, false, false)      # clay beaten flat
	m.done()
	_thing(village, "hay", t + Vector2(9.0, 2.0), 0.4, 1.3)
	_thing(village, "hay", t + Vector2(8.0, -3.5), 1.4, 1.0)
	for i in 6:
		_thing(village, "straw_bundle", t + Vector2(-2.0 + i * 0.7, 1.5 * sin(i * 2.0)), i * 1.0, 1.0, 0.18)
	spots.threshing = at(t)
	for q: Vector2 in [Vector2(-9.4, -3.0), Vector2(-10.2, -0.8), Vector2(-8.8, 1.6)]:      # the year's grain, underground
		_thing(village, "grain_pit", t + q, q.x * 3.0)
	# the open work of the village
	_thing(village, "oven", V + Vector2(-10, -10), 0.6)
	spots.oven = at(V + Vector2(-9.0, -8.4))
	_thing(village, "loom", V + Vector2(-16, -6), 0.9)
	spots.loom = at(V + Vector2(-14.6, -4.8))
	_thing(village, "cradle", V + Vector2(-17.6, -3.2), 0.4)
	_thing(village, "ladle", V + Vector2(-19.45, -9.2), PI * 0.5, 1.0, 0.62)
	_thing(village, "millstone", V + Vector2(-7, -12.4), 0.0)
	_thing(village, "firewood", V + Vector2(-3, -15.4), 0.1)
	_thing(village, "firewood", V + Vector2(16.0, -13.6), 1.2)
	for q: Array in [["water_jar", 6.4, -3.2], ["water_jar", 6.9, -3.9], ["water_jar", 1.6, -2.6], ["big_jar", -20.0, -9.2], ["basin", -8.0, -9.4], ["grain_sack", 13.0, -14.0], ["grain_sack", 13.7, -14.2], ["copper_pot", -11.4, -8.4], ["quilts", -23.0, -9.6]]:
		_thing(village, q[0], V + Vector2(q[1], q[2]), q[1])
	spots.square = at(V + Vector2(2, 6))
	# after the army has been through: doors torn off, roofs down, ash
	wreck = Node3D.new()
	wreck.name = "Wreck"
	add_child(wreck)
	var r := EraMason.new(wreck, "Ruins")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in HOUSES.size():
		var s: Array = HOUSES[i]
		var h := RojanHouse.build("ruin", s[2], s[3], 2.7, 520 + i * 13, "hall", DimdimFort.CLAY)
		h.position = at(V + Vector2(s[0], s[1]), 0.04)
		h.rotation.y = deg_to_rad(float(s[4]))
		wreck.add_child(h)
		for q in 5:
			var p := V + Vector2(s[0], s[1]) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			r.box("dark" if q % 2 else "wood", at(p, 0.35 + 0.1 * q), Vector3(0.2, 0.2, rng.randf_range(2.0, 4.0)), rng.randf() * TAU, false, Color(0.3, 0.27, 0.25), Vector2(rng.randf_range(-0.4, 0.4), 0))
	r.done()
	ruined(false)


func ruined(yes: bool) -> void:
	_show(village, not yes)
	_show(wreck, yes)


static func _show(n: Node3D, yes: bool) -> void:
	n.visible = yes
	for b: Node in n.find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 1 if yes else 0
	n.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


# --- the army ---------------------------------------------------------------------

func _camp() -> void:
	var p := PAVILION
	var pav := _thing(siege, "pavilion", p, -PI * 0.75, 1.35)
	(pav as MeshInstance3D).visibility_range_end = 900.0
	_solid(p, 4.0, 2.6)
	_thing(siege, "banner", p + Vector2(-5.5, 1.5), 0.4)
	_thing(siege, "banner", p + Vector2(-3.5, 6.5), 0.9)
	# rows of soldiers' tents, one MultiMesh
	var spotsl: Array = []
	for row in 4:
		for i in 8:
			var q := C + Vector2(-34 + i * 8.6 + (row % 2) * 2.4, 26 + row * 9.5)
			if q.distance_to(PIT) < 14.0:
				continue
			spotsl.append([q, 0.06 * sin(i * 2.0 + row)])
	for i in 7:
		spotsl.append([C + Vector2(-30 + i * 9.0, -34 - 1.5 * (i % 2)), PI + 0.08 * sin(i)])
	_many("tent", spotsl, 700.0, true)
	for q: Array in [["hearth", -8, 8], ["hearth", 14, 22], ["hearth", -22, 34], ["powder_keg", 28, 6], ["powder_keg", 28.6, 6.6], ["powder_keg", 27.6, 7.0], ["shot_pile", 24, 9], ["shot_pile", 22.6, 10.4], ["hay", 38, -18], ["grain_sack", 20, 2], ["saddle_bag", 21, 3], ["copper_pot", -7.2, 8.8], ["firewood", -11, 9]]:
		_thing(siege, q[0], C + Vector2(q[1], q[2]), float(q[1]))
	# the casting pit: the big guns were poured here in some forty days
	var m := EraMason.new(siege, "CastingPit")
	var c := at(PIT)
	for i in 14:
		var a := TAU * i / 14.0
		if i in [3, 4]:
			continue
		m.box("floor", c + Vector3(cos(a) * 5.2, 0.35, sin(a) * 5.2), Vector3(1.6, 1.1, 2.5), -a, true, Color(0.85, 0.8, 0.75))
	m.ring("plaster", c + Vector3(6.8, 0, -6.4), 1.5, 0.4, 1.7, PI * 0.8, 0.7, 14, Color(0.75, 0.66, 0.58))
	var cone := PackedVector2Array([Vector2(1.75, 1.6), Vector2(1.1, 2.5), Vector2(0.5, 3.1), Vector2(0.42, 3.8)])
	m.turned("plaster", c + Vector3(6.8, 0, -6.4), cone, 16, false, false, Color(0.62, 0.54, 0.48))
	m.done()
	_thing(siege, "casting_mould", PIT + Vector2(-0.8, 0.4))
	_thing(siege, "casting_mould", PIT + Vector2(1.6, -0.6), 0.5)
	_thing(siege, "bronze_ingots", PIT + Vector2(4.0, -8.6), 0.7)
	_thing(siege, "firewood", PIT + Vector2(9.6, -5.0), 0.7)
	_thing(siege, "firewood", PIT + Vector2(9.9, -3.8), 0.8)
	var fresh := _thing(siege, "cannon", PIT + Vector2(-7.4, 5.0), 1.2)
	fresh.position.y += 0.02
	spots.pit = at(PIT + Vector2(-2.0, 7.0))
	spots.camp = at(C)
	spots.pavilion = at(PAVILION + Vector2(-6.5, 4.5))


func _many(kind: String, list: Array, seen: float, solid: bool) -> void:
	var one := EraThings.make(kind)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = list.size()
	for i in list.size():
		var p: Vector2 = list[i][0]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][1]), at(p, -0.03)))
		if solid:
			_solid(p, 1.5, 1.8)
	one.free()
	var mi := MultiMeshInstance3D.new()
	mi.name = kind.to_pascal_case() + "s"
	mi.multimesh = mm
	mi.visibility_range_end = seen
	siege.add_child(mi)


func _solid(p: Vector2, r: float, high: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = high
	cs.shape = s
	body.position = at(p, high * 0.5)
	body.add_child(cs)
	siege.add_child(body)


## The battery on the eastern neck, the covered way up to it, the screens the
## diggers worked behind and the mouth of the mine.
func _works() -> void:
	for i in 3:
		var p := BATTERY + Vector2(0, -7.5 + i * 7.5)
		var g := _thing(siege, "cannon", p, -PI * 0.5, 1.15 if i != 1 else 1.0)
		(g as MeshInstance3D).visibility_range_end = 260.0
		g.position.y -= 0.05
		# the slope would tip it: a bed of beams
		guns.append(g)
		_solid(p, 1.0, 1.6)
	var baskets: Array = []
	for i in 13:
		var z := -13.0 + i * 1.05 * 2.0
		if absf(fposmod(z + 3.75, 7.5) - 3.75) < 0.95 and absf(z) < 11.0:
			continue
		for k in 2:
			baskets.append([BATTERY + Vector2(-3.4 - k * 1.0, z + k * 0.5), 0.0])
	# the covered way zigzags down toward the camp
	var way: Array[Vector2] = [Vector2(268, 15), Vector2(284, 28), Vector2(296, 14), Vector2(316, 36), Vector2(334, 44)]
	for i in way.size() - 1:
		var a := way[i]
		var b := way[i + 1]
		var n := int(a.distance_to(b) / 1.05)
		for k in n:
			baskets.append([a.lerp(b, float(k) / n), k * 0.7])
	_many("gabion", baskets, 260.0, false)
	for i in 5:
		_thing(siege, "wicker_screen", MINE + Vector2(-4.2, -4.6 + i * 2.15), -PI * 0.5 + 0.06 * sin(i * 3.0)).set("visibility_range_end", 220.0)
	_thing(siege, "shot_pile", BATTERY + Vector2(4.2, 3.4))
	_thing(siege, "powder_keg", BATTERY + Vector2(6.0, -4.0))
	_thing(siege, "powder_keg", BATTERY + Vector2(6.6, -3.4))
	# the mine: a timbered hole in the bank
	var m := EraMason.new(siege, "Mine")
	var c := at(MINE + Vector2(-1.0, 0))
	c.y = minf(minf(c.y, land.height(MINE.x + 3.0, MINE.y)), minf(land.height(MINE.x, MINE.y + 3.0), land.height(MINE.x, MINE.y - 3.0))) - 0.1
	for s: float in [-1.0, 1.0]:
		m.box("wood", c + Vector3(-0.4, 0.95, s * 0.95), Vector3(0.22, 2.0, 0.22), 0.0, true, Color(0.7, 0.62, 0.52))
	m.box("wood", c + Vector3(-0.4, 1.98, 0), Vector3(0.26, 0.24, 2.5), 0.0, true, Color(0.7, 0.62, 0.52))
	m.box("dark", c + Vector3(-0.62, 0.95, 0), Vector3(0.12, 1.9, 1.8), 0.0, true)
	m.box("floor", c + Vector3(-1.9, 1.0, 0), Vector3(2.6, 3.0, 5.0), 0.0, true, Color(0.8, 0.76, 0.7), Vector2(0, -0.25))
	for i in 5:
		m.box("floor", c + Vector3(3.0 + i * 0.7, 0.15, 3.0 + 0.8 * sin(i)), Vector3(1.6, 0.9, 1.4), i * 0.9, true, Color(0.75, 0.7, 0.64), Vector2(0.2, 0.15))
	m.done()
	_thing(siege, "pick", MINE + Vector2(1.6, -1.8), 0.3).rotation.x = -0.25
	spots.mine = at(MINE + Vector2(2.5, 0))
	spots.battery = at(BATTERY + Vector2(5, 0))


func army(here: bool) -> void:
	_show(siege, here)


# --- what grows -------------------------------------------------------------------

## Kept clear: roads, houses, camp, the fortress.
func _free(p: Vector2, r: float) -> bool:
	if DimdimLand.on_top(p.x, p.y) or p.distance_to(V) < 38.0 + r or p.distance_to(C) < 58.0 + r:
		return false
	for w: PackedVector3Array in [land.path, land.east_way, land.road]:
		if EraLand.along(w, p.x, p.y).x < 4.5 + r:
			return false
	return absf(p.y - DimdimLand.river_z(p.x)) > 11.0 + r and p.distance_to(BATTERY) > 30.0


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1609
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.6, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	# oaks and scrub on the slopes
	for i in int(3200 * share):
		var p := Vector2(rng.randf_range(-480, 480), rng.randf_range(-480, 480))
		if not _free(p, 1.5):
			continue
		var s := land.slope(p.x, p.y)
		var thick := smoothstep(0.05, 0.14, s) * (1.0 - smoothstep(0.26, 0.34, s))
		var patch := 0.5 + 0.5 * DimdimLand._fine.get_noise_2d(p.x * 0.24 + 90.0, p.y * 0.24)
		if s < 0.30 and rng.randf() < 0.04 + thick * smoothstep(0.36, 0.60, patch) * 0.8:
			list.append(["oak" if rng.randf() < 0.62 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.25), rng.randf() * TAU])
		elif s > 0.10 and s < 0.42 and rng.randf() < 0.22:
			stones.append([["rock_07", "rock_09", "boulder_01"][rng.randi() % 3], at(p), rng.randf_range(0.5, 2.6), rng.randf() * TAU])
	# poplars along the Baranduz
	for i in int(170 * share):
		var x := rng.randf_range(-480, 480)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := Vector2(x, DimdimLand.river_z(x) + side * rng.randf_range(12.5, 23.0))
		if fposmod(x * 0.013, 1.0) < 0.62:
			list.append(["poplar" if rng.randf() < 0.7 else "bush", at(p, -0.1), rng.randf_range(0.8, 1.25), rng.randf() * TAU])
	# the village's own: walnuts, pears, poplars by the road
	for q: Array in [["walnut", -34, -18, 1.0], ["walnut", 34, 22, 1.1], ["walnut", -2, 30, 0.95], ["poplar", -36, 14, 1.1], ["poplar", -39, 18, 1.0], ["poplar", -41, 22, 1.15], ["poplar", 40, -8, 1.0], ["poplar", 43, -4, 1.1], ["maple", 14, 32, 0.9]]:
		list.append([q[0], at(V + Vector2(q[1], q[2]), -0.1), q[3], q[1]])
	for j in 4:
		for i in 7:
			var p := V + Vector2(-60 + i * 7.5, 44 + j * 7.0) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			list.append(["pear", at(p, -0.1), rng.randf_range(0.85, 1.15), rng.randf() * TAU])
	# one old mulberry's place in the fortress, by the pool
	list.append(["walnut", Vector3(14, land.height(14, 8), 8), 0.62, 0.4])
	list.append(["pear", Vector3(98, land.height(98, -13), -13), 1.0, 1.4])
	green.plant(list)
	# fallen rock under the cliffs
	for i in int(210 * share):
		var x := rng.randf_range(-190, 230)
		var south := rng.randf() < 0.5
		var z := (DimdimLand.crest(x).y + rng.randf_range(12, 42)) * (1.0 if south else -1.0)
		if _free(Vector2(x, z), 1.0):
			stones.append([["rock_07", "rock_09", "boulder_01"][rng.randi() % 3], at(Vector2(x, z)), rng.randf_range(1.0, 4.6), rng.randf() * TAU])
	green.rocks(stones)


## Grass is drawn where people come near: the village, the path, the road, the riverside.
func _walked(p: Vector2) -> bool:
	if DimdimLand.on_top(p.x, p.y) and p.x > -128.0 and p.x < 156.0:
		return true
	if p.distance_to(V) < 95.0 or p.distance_to(DimdimLand.FIELDS) < 75.0:
		return true
	for w: PackedVector3Array in [land.path, land.east_way, land.road]:
		if EraLand.along(w, p.x, p.y).x < 30.0:
			return true
	return absf(p.y - DimdimLand.river_z(p.x)) < 28.0 and absf(p.x) < 160.0


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	# in the yards it is left at the foot of walls and where nobody goes
	var trodden := _wear.much(p, 0) * 1.7
	var foot := _wear.much(p, 1)
	if DimdimLand.on_top(p.x, p.y):
		return clampf((0.10 if foot < 0.1 else 0.26 * (1.0 - foot * 0.7)) - trodden * 0.3, 0.0, 1.0)
	if p.distance_to(V) < 40.0:
		return clampf(maxf(0.20, 1.0 - c.g * 1.2) - trodden * 0.5, 0.0, 1.0)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.3), 0.0, 1.0) * (1.0 - smoothstep(0.18, 0.3, land.slope(p.x, p.y)))


## Season: dryness, dormant, snow, scorch, leaves, turn, bloom.
func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
