class_name RawanduzCountry
extends Node3D
## Round Rawanduz: the square fort on the hill to the north, the army's camp and
## battery on the bench across the great gorge, a village of the hills after the
## raiders have been, and what grows between them (docs/HISTORY.md).
##
## The fort's size and its four towers are from the survey of 1888. Where the
## army stood is not known to us; the village is made up and stands for those
## that were burnt.

const F := RawanduzLand.FORT
const C := RawanduzLand.CAMP
const B := RawanduzLand.BATTERY
const V := RawanduzLand.VILLAGE
const PAVILION := C + Vector2(-8, 4)
const HALF := 17.0                       ## of the fort's side
## Village houses round V: dx, dz, wide, deep, turned.
const HOUSES := [[-16, -9, 6.6, 5.2, 20], [-3, -16, 6.4, 5.0, 0], [12, -12, 6.8, 5.0, -25], [19, 3, 6.2, 5.0, -90], [10, 15, 6.6, 5.0, -165], [-9, 14, 6.4, 5.0, 170], [-20, 5, 6.2, 5.0, 95]]
## The guns, and the powder beside three of them that can be set alight.
const GUNS := [Vector2(2.0, -9.0), Vector2(2.0, -3.0), Vector2(2.0, 3.0), Vector2(2.0, 9.0)]
const POWDER := [Vector2(-4.6, -7.4), Vector2(-5.2, 0.4), Vector2(-4.4, 8.0)]

var land: RawanduzLand
var green: EraGreen
var spots := {}
var guns: Array[Node3D] = []
var siege: Node3D
var _wear: EraWear


func _init(l: RawanduzLand) -> void:
	land = l
	name = "Country"


func build() -> void:
	_fort()
	await LoadPacer.breathe()
	siege = Node3D.new()
	siege.name = "Siege"
	add_child(siege)
	_camp()
	_battery()
	await LoadPacer.breathe()
	_village()
	green = EraGreen.new(land)
	add_child(green)
	_plants()
	spots.bend = at(Vector2(-176, 128))
	spots.gardens = at(Vector2(70, 222))


## Grass last: it knows where people walk and what stands on the ground.
func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 90.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at(p)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


# --- the fort ---------------------------------------------------------------------

func _fort() -> void:
	var c := at(F)
	var m := EraMason.new(self, "Fort", c)
	const TIMBER := RawanduzTown.TIMBER
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * HALF, 1.6, 0), Vector3(1.5, 6.4, HALF * 2.0))
		m.box("stone", Vector3(s * (HALF * 0.5 + 0.95), 1.6, HALF), Vector3(HALF - 1.9, 6.4, 1.5))
		for i in 12:
			m.box("stone", Vector3(s * (HALF + 0.35), 5.3, -HALF + 1.4 + i * 2.85), Vector3(0.6, 1.0, 1.5), 0.0, false)
		for e: float in [-1.0, 1.0]:
			var q := Vector3(s * HALF, -2.6, e * HALF)
			m.turned("stone", q, PackedVector2Array([Vector2(3.9, 0.0), Vector2(3.5, 2.6), Vector2(3.3, 9.6), Vector2(0.02, 9.66)]), 20, false, true)
			for i in 8:
				var a := TAU * i / 8.0
				m.box("stone", q + Vector3(cos(a) * 2.95, 10.1, sin(a) * 2.95), Vector3(0.5, 0.95, 1.35), -a, false)
	m.box("stone", Vector3(0, 1.6, -HALF), Vector3(HALF * 2.0, 6.4, 1.5))
	m.box("stone", Vector3(0, 4.05, HALF), Vector3(3.9, 1.5, 1.5), 0.0, false)
	for i in 11:
		m.box("stone", Vector3(-HALF + 2.0 + i * 3.0, 5.3, -HALF - 0.35), Vector3(1.5, 1.0, 0.6), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box("wood", Vector3(s * 1.75, 1.6, HALF - 1.5), Vector3(0.14, 3.2, 1.7), s * 0.1, true, Color(0.6, 0.53, 0.46))
	# rooms along the north wall, their roof the gunners' walk
	for x: float in [-11.6, -5.8, 0.0, 5.8, 11.6]:
		m.box("stone", Vector3(x, 1.1, -9.9), Vector3(4.4, 4.0, 0.6))
		m.box("dark", Vector3(x + 2.9, 1.0, -10.05), Vector3(1.3, 2.2, 0.3), 0.0, true)
		m.box("stone", Vector3(x + 2.9, 2.65, -9.9), Vector3(1.5, 0.95, 0.6), 0.0, false)
	m.box("roof", Vector3(0, 3.25, -13.0), Vector3(31.6, 0.36, 7.0))
	for i in 16:
		m.box("wood", Vector3(-15.0 + i * 2.0, 3.0, -12.8), Vector3(0.18, 0.18, 7.4), 0.0, false, TIMBER)
	m.stairs("stone", Vector3(-14.9, 0, 0.5), Vector3(-14.9, 3.4, -9.4), 1.8)
	m.done()
	for q: Array in [["field_gun", -7.0, -12.6, PI, 3.43], ["field_gun", 7.0, -12.6, PI, 3.43], ["shot_pile", -4.4, -12.4, 0.0, 3.43], ["shot_pile", 9.6, -12.4, 0.0, 3.43], ["powder_keg", 6.0, 4.0, 0.0, 0.0], ["powder_keg", 6.6, 4.4, 0.0, 0.0], ["arms_rack", 14.6, 4.0, -PI * 0.5, 0.0], ["hearth", 0.0, 2.0, 0.0, 0.0], ["stacked_arms", -5.0, 6.0, 0.0, 0.0], ["big_jar", 13.0, -8.4, 0.0, 0.0], ["big_jar", 13.8, -7.6, 0.0, 0.0], ["sitting_rug", -8.0, 1.0, 0.3, 0.0]]:
		var t := thing(self, q[0], F + Vector2(q[1], q[2]), q[3])
		t.position.y = c.y + float(q[4])
	spots.fort_yard = c + Vector3(0, 0, 9.0)
	spots.fort_gate = at(F + Vector2(0, HALF + 6.0))
	spots.fort_wall = c + Vector3(0, 3.45, -11.4)


# --- the army ---------------------------------------------------------------------

## Round tents in straight rows, the pasha's pavilion in the middle of the front.
func _camp() -> void:
	var pav := thing(siege, "pavilion", PAVILION, PI * 0.5, 1.2, 900.0)
	pav.name = "Pavilion"
	_solid(PAVILION, 3.8, 2.6)
	for q: Array in [["banner", 7.0, -4.0], ["banner", 7.0, 4.5]]:
		thing(siege, q[0], PAVILION + Vector2(q[1], q[2]), 0.4, 1.0, 300.0)
	var tents: Array = []
	for row in 5:
		for i in 8:
			var q := C + Vector2(-36 - row * 1.5 + 0.0, 0) + Vector2(i * 9.0, -40 + row * 18.0)
			if q.distance_to(PAVILION) < 15.0:
				continue
			tents.append([q, (0.0 if row % 2 == 0 else PI) + 0.05 * sin(i * 2.0 + row)])
	_many("bell_tent", tents, 700.0, 2.0)
	spots.camp = at(C + Vector2(16, 0.5))         # in a lane between two rows
	spots.pavilion = at(PAVILION + Vector2(8.0, 0))


func _battery() -> void:
	for i in GUNS.size():
		var p: Vector2 = B + GUNS[i]
		var g := thing(siege, "field_gun", p, PI * 0.5, 1.12, 260.0)
		guns.append(g)
		_solid(p, 0.9, 1.4)
	var baskets: Array = []
	for i in 15:
		var z := -14.0 + i * 2.0
		if absf(fposmod(z + 3.0 + 3.0, 6.0) - 3.0) < 0.9 and absf(z) < 12.0:
			continue
		baskets.append([B + Vector2(5.2, z), i * 0.7])
		baskets.append([B + Vector2(5.4, z + 0.95), i * 1.3])
	_many("gabion", baskets, 260.0, 0.5)
	for i in POWDER.size():
		for k in 4:
			thing(siege, "powder_keg", B + POWDER[i] + Vector2(cos(k * 1.7) * 0.42, sin(k * 1.7) * 0.42), k * 1.0)
		spots["powder_%d" % i] = at(B + POWDER[i] + Vector2(-0.9, 0.2))
	for i in 3:
		thing(siege, "shot_pile", B + Vector2(0.4, -6.0 + i * 6.0))
	spots.battery = at(B + Vector2(-8.0, 0))


func _many(kind: String, list: Array, seen: float, r: float) -> void:
	var one := EraThings.make(kind)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][1]), at(list[i][0], -0.03)))
		_solid(list[i][0], r, 1.6)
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


func army(here: bool) -> void:
	DimdimCountry._show(siege, here)


# --- the village ------------------------------------------------------------------

## Doors broken in, roofs down, black beams; two houses the fire did not reach.
func _village() -> void:
	var m := EraMason.new(self, "Burnt")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1832
	for i in HOUSES.size():
		var s: Array = HOUSES[i]
		var p := V + Vector2(s[0], s[1])
		var whole := i in [2, 6]
		var h := RojanHouse.build("stone" if whole else "ruin", s[2], s[3], 2.7, 832 + i * 7, "hall", RawanduzTown.LOOK)
		h.name = "HillHouse%d" % i
		h.position = at(p, 0.04)
		h.rotation.y = deg_to_rad(float(s[4]))
		add_child(h)
		if whole:
			spots["house_%d" % i] = h.transform * (h.get_meta("door") as Vector3) + (h.basis.z * 1.5)
			continue
		for q in 6:
			var o := p + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-1.8, 1.8))
			m.box("dark" if q % 2 else "wood", at(o, 0.3 + 0.1 * q), Vector3(0.2, 0.2, rng.randf_range(2.0, 4.2)), rng.randf() * TAU, false, Color(0.28, 0.25, 0.23), Vector2(rng.randf_range(-0.45, 0.45), 0))
	# the spring under a mulberry, a stone trough
	var f := at(V + Vector2(-2, 0))
	for e: Array in [[Vector3(0, 0.26, 0.5), Vector3(2.8, 0.52, 0.2)], [Vector3(0, 0.26, -0.5), Vector3(2.8, 0.52, 0.2)], [Vector3(-1.3, 0.26, 0), Vector3(0.2, 0.52, 1.2)], [Vector3(1.3, 0.26, 0), Vector3(0.2, 0.52, 1.2)], [Vector3(0, 0.7, -0.95), Vector3(1.6, 1.4, 0.6)]]:
		m.box("stone", f + e[0], e[1])
	m.done()
	var w := DimdimFort.water_sheet(Vector2(1.2, 0.42))
	w.position = f + Vector3(0, 0.42, 0)
	add_child(w)
	for q: Array in [["quilts", -8.0, 4.0], ["bundle", -4.0, 6.0], ["water_jar", 2.6, 1.6], ["cradle", 5.0, 5.4], ["stone_heap_low", 14.0, -3.0], ["basket", 7.0, -6.0], ["loom", -12.0, -2.0], ["millstone", 3.0, -10.0], ["cart", 13.0, 8.4], ["hay", -14.0, 11.0]]:
		thing(self, q[0], V + Vector2(q[1], q[2]), float(q[1]))
	spots.village = at(V + Vector2(3.0, 4.0))
	spots.village_spring = at(V + Vector2(-2.0, 1.9))
	spots.village_path = at(V + Vector2(34.0, -26.0))
	spots.cradle = at(V + Vector2(4.2, 6.2))


# --- what grows -------------------------------------------------------------------

func _free(p: Vector2, r: float) -> bool:
	if land.on_spur(p.x, p.y) and p.y < 190.0:
		return false
	if p.distance_to(V) < 30.0 + r or p.distance_to(C) < 60.0 + r or p.distance_to(F) < 27.0 + r or p.distance_to(B) < 18.0 + r:
		return false
	for w: PackedVector3Array in [land.gorge_road, land.fort_road, land.east_road, land.zigzag, land.streets[0]]:
		if EraLand.along(w, p.x, p.y).x < 4.0 + r:
			return false
	return EraLand.along(land.great, p.x, p.y).x > 13.0 + r and EraLand.along(land.lesser, p.x, p.y).x > 8.0 + r


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1836
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.55, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	for i in int(3400 * share):
		var p := Vector2(rng.randf_range(-490, 490), rng.randf_range(-490, 490))
		if not _free(p, 1.5):
			continue
		var s := land.slope(p.x, p.y)
		var patch := 0.5 + 0.5 * RawanduzLand._fine.get_noise_2d(p.x * 0.24 + 90.0, p.y * 0.24)
		if s < 0.34 and rng.randf() < 0.05 + smoothstep(0.40, 0.64, patch) * 0.6:
			list.append(["oak" if rng.randf() < 0.7 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.25), rng.randf() * TAU])
		elif s > 0.08 and s < 0.55 and rng.randf() < 0.28:
			stones.append([["rock_07", "rock_09", "boulder_01"][rng.randi() % 3], at(p), rng.randf_range(0.5, 2.8), rng.randf() * TAU])
	# the gardens above the town: mulberry, walnut, pear, poplar along the water channel
	for i in int(120 * share):
		var p := Vector2(rng.randf_range(-40, 130), rng.randf_range(194, 300))
		if land.on_spur(p.x, p.y) and EraLand.along(land.streets[0], p.x, p.y).x > 4.0 and land.slope(p.x, p.y) < 0.3 and minf(EraLand.along(land.great, p.x, p.y).x, EraLand.along(land.lesser, p.x, p.y).x) > 34.0:
			list.append([["pear", "walnut", "maple", "poplar"][rng.randi() % 4], at(p, -0.1), rng.randf_range(0.8, 1.15), rng.randf() * TAU])
	for q: Vector2 in [Vector2(2, 100), Vector2(48, 96), Vector2(-30, 112), Vector2(62, 132), Vector2(-34, 150), Vector2(60, 60), Vector2(24, 158), V + Vector2(-5, -3)]:
		list.append(["walnut" if q.x > 20 else "pear", at(q, -0.1), 0.9, q.x])
	# willows and poplars where the gorge opens
	for i in int(120 * share):
		var k := rng.randf()
		var a := land.great[13].lerp(land.great[17], k)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector2(a.x, a.z + side * rng.randf_range(16.0, 30.0))
		if absf(p.x) < 490.0 and land.slope(p.x, p.y) < 0.3:
			list.append(["poplar" if rng.randf() < 0.7 else "bush", at(p, -0.1), rng.randf_range(0.8, 1.2), rng.randf() * TAU])
	green.plant(list)
	# fallen rock in the beds of both gorges
	for i in int(260 * share):
		var line := land.great if rng.randf() < 0.7 else land.lesser
		var j := rng.randi() % (line.size() - 1)
		var a := line[j].lerp(line[j + 1], rng.randf())
		var p := Vector2(a.x + rng.randf_range(-13, 13), a.z + rng.randf_range(-13, 13))
		if absf(p.x) < 490.0 and absf(p.y) < 490.0 and land.slope(p.x, p.y) < 0.45:
			stones.append([["rock_07", "rock_09", "boulder_01"][rng.randi() % 3], at(p, -0.2), rng.randf_range(0.8, 3.6), rng.randf() * TAU])
	green.rocks(stones)


func _walked(p: Vector2) -> bool:
	if land.on_spur(p.x, p.y) and p.y < 260.0 and p.y > -150.0:
		return true
	for q: Array in [[V, 60.0], [C, 70.0], [B, 34.0], [F, 34.0]]:
		if p.distance_to(q[0]) < float(q[1]):
			return true
	for w: PackedVector3Array in [land.gorge_road, land.fort_road]:
		if EraLand.along(w, p.x, p.y).x < 26.0:
			return true
	return false


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	var trodden := _wear.much(p, 0) * 1.7
	var foot := _wear.much(p, 1)
	if land.on_spur(p.x, p.y) and p.y < 186.0:
		return clampf((0.08 if foot < 0.1 else 0.24 * (1.0 - foot * 0.7)) - trodden * 0.3, 0.0, 1.0)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 0.9) - trodden * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.2, 0.34, land.slope(p.x, p.y)))


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
