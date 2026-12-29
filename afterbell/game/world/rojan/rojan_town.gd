class_name RojanTown
extends RefCounted
## Market Town (F77): the one town of the Rojan map, on the plain in the
## south-east where the ways to the lake, the river and the lodge meet. A
## wide square with a covered market in its middle, houses in rings round
## it, taller and closer than a hamlet's, orchards outside. The covered
## market is stone piers with arches, a timber roof open along its ridge,
## and two rows of stalls under it. It is an invented town: no real market
## is copied (docs/CULTURE_SOURCES.md).

const ID := "market_town"
const SQUARE := 25.0
const FIRST := 36              ## the old houses, each its own shape
const HOUSES := 86
## Where the story stands in the streets (quests/saga): no house is built there.
const KEEP := [[Vector2(-70, 40), 7.0], [Vector2(60, -70), 7.0]]
const BAY := 4.2               ## metres from pier to pier
const BAYS := 6
const HALL := 6.4              ## half the hall's width, to the piers
const EAVES := 3.5
const STALLS := [["west_terrace", "mill_hamlet", "spring_hamlet"], ["north_hamlet", "lodge_hamlet", "far_hills_hamlet"], ["pasture_hamlet", "south_hamlet", "riverside_hamlet"], ["long_valley_hamlet", "west_terrace", "pasture_hamlet"]]
const CLOTHS := ["5a2f2a", "333f4c", "7d6638", "4d5540", "5e4650", "a39a84", "384a4c"]


static func build(s: RojanSettlements) -> void:
	var c: Vector2 = RojanTerrain.PLACES[ID].at
	s._rng.seed = hash(ID)
	var first := s.buildings.size()
	var v := RojanVillage.new(s, c, SQUARE)
	v.style = RojanRegions.style(ID).duplicate()
	v.style.rug_key = RojanSurfaces.rug(ID, v.style.rug)
	v.like = ID
	v.share_from = FIRST
	for k: Array in KEEP:
		v.keep.append([c + (k[0] as Vector2), k[1]])
	v.lane_to(RojanTerrain.PLACES.lake_landing.at)
	s.clear.append([c, SQUARE - 1.0])
	await v.houses(HOUSES, Vector2(5.6, 8.8), Vector2(5.0, 7.0), Vector2(3.0, 3.6), 0.85)
	# so many houses round one square: a phone takes their light copies sooner
	if Settings.phone_value(true, false):
		for h: Node3D in s.buildings.slice(first):
			(h.get_node("Mesh") as MeshInstance3D).lod_bias = 0.2
	await LoadPacer.breathe()
	v.surround(6, ID)
	await LoadPacer.breathe()
	s._lay_paths(ID, c, SQUARE - 3.0, first)
	await LoadPacer.breathe()
	var turn := -v.lanes[0]                    # the hall runs along the road in
	s.set_meta("town_turn", turn)
	_hall(s, c, turn)
	_trade(s, c, turn)
	var well := c + Vector2.from_angle(v.lanes[1] + 0.55) * (SQUARE - 7.0)
	s._well(well)
	s.set_meta("town_well", well)      # for whoever carries water (RojanDaily)
	await LoadPacer.breathe()
	s._people(ID, v, first, int(Settings.phone_value(9, 40)))


## Before the `i`th stall, for whoever buys (RojanMarket).
static func front(s: RojanSettlements, i: int) -> Vector2:
	var c: Vector2 = RojanTerrain.PLACES[ID].at
	var side := -1.0 if i % 2 == 0 else 1.0
	var p := _at(s, c, float(s.get_meta("town_turn", 0.0)), (i / 2 * 3 + 0.5) * BAY - BAY * BAYS * 0.5, side * (HALL - 2.5 - 1.25), 0.0)
	return Vector2(p.x, p.z)


## A point of the hall: along its length, across it, up.
static func _at(s: RojanSettlements, c: Vector2, turn: float, along: float, across: float, up: float) -> Vector3:
	var q := Basis(Vector3.UP, turn) * Vector3(along, 0, across)
	return Vector3(c.x + q.x, s.terrain.height(c.x, c.y) + up, c.y + q.z)


static func _hall(s: RojanSettlements, c: Vector2, turn: float) -> void:
	var b := RojanBuilder.new()
	b.tints = {"stone": Color(1.16, 1.1, 1.0)}
	b.frame = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	var solids: Array = []
	var long := BAY * BAYS
	for side: float in [-1.0, 1.0]:
		for i in BAYS + 1:
			var x := i * BAY - long * 0.5
			b.box("stone", Vector3(x, 1.15, side * HALL), Vector3(0.72, 3.1, 0.72))
			b.box("stone", Vector3(x, 2.62, side * HALL), Vector3(0.86, 0.16, 0.86))
			b.box("stone", Vector3(x, 0.06, side * HALL), Vector3(0.92, 0.34, 0.92))
			solids.append([_at(s, c, turn, x, side * HALL, 1.3), Vector3(0.74, 2.9, 0.74), turn])
			if i < BAYS:
				_arch(b, x + BAY * 0.5, side * HALL)
		# the wall over the arches, and the roof's plate on it
		b.box("stone", Vector3(0, EAVES + 0.62, side * HALL), Vector3(long + 0.72, 0.5, 0.6))
		b.box("wood", Vector3(0, EAVES + 0.92, side * HALL), Vector3(long + 1.2, 0.14, 0.4))
	# trusses: a tie beam, two rafters and a post in each bay
	var ridge := EAVES + 3.0
	for i in BAYS + 1:
		var x := i * BAY - long * 0.5
		b.box("wood", Vector3(x, EAVES + 1.02, 0), Vector3(0.2, 0.22, HALL * 2.0 + 0.5))
		b.box("wood", Vector3(x, (EAVES + 1.0 + ridge) * 0.5, 0), Vector3(0.16, ridge - EAVES - 1.0, 0.16))
	var pitch := atan2(ridge - EAVES - 1.0, HALL)
	var run := HALL / cos(pitch)
	for side: float in [-1.0, 1.0]:
		var was := b.frame
		b.frame = was * Transform3D(Basis(Vector3.RIGHT, pitch * side), Vector3(0, EAVES + 1.12, side * HALL))
		for i in BAYS * 2 + 1:
			b.box("wood", Vector3(i * BAY * 0.5 - long * 0.5, 0.06, -side * run * 0.5), Vector3(0.12, 0.14, run))
		# boards and packed earth, stopping short of the ridge: light falls in
		b.box("wood", Vector3(0, 0.16, -side * (run - 1.3) * 0.5 + side * 0.45), Vector3(long + 1.3, 0.05, run - 0.4))
		b.box("roof", Vector3(0, 0.25, -side * (run - 1.3) * 0.5 + side * 0.45), Vector3(long + 1.5, 0.14, run - 0.3))
		b.frame = was
	# worn flags underfoot
	# (laid by hand: no two the same, their joints dark with earth)
	b.box("roof", Vector3(0, -0.03, 0), Vector3(long + 1.4, 0.14, HALL * 2.0 + 1.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("town_flags")
	var wide := long + 1.3
	var deep := HALL * 2.0 + 1.3
	var z := -deep * 0.5
	while z < deep * 0.5 - 0.3:
		var row := minf(rng.randf_range(0.75, 1.15), deep * 0.5 - z)
		var x := -wide * 0.5
		while x < wide * 0.5 - 0.3:
			var one := minf(rng.randf_range(0.9, 1.7), wide * 0.5 - x)
			var grey := rng.randf_range(0.62, 0.9)
			b.tint = Color(grey * 0.86, grey * 0.98, grey * 1.2)      # the clay photo is orange: this makes it stone
			b.box("plaster", Vector3(x + one * 0.5, 0.045 + rng.randf_range(-0.006, 0.006), z + row * 0.5), Vector3(one - 0.035, 0.05, row - 0.035))
			x += one
		z += row
	b.tint = Color.WHITE
	var mi := MeshInstance3D.new()
	mi.name = "CoveredMarket"
	mi.mesh = b.mesh()
	mi.position = _at(s, c, 0.0, 0, 0, 0)
	mi.visibility_range_end = 1400.0
	s.add_child(mi)
	solids.append([_at(s, c, turn, 0, 0, -0.04), Vector3(long + 1.4, 0.2, HALL * 2.0 + 1.4), turn])
	RojanDaily._block(s, solids)


## A round arch between two piers, cut stones side by side.
static func _arch(b: RojanBuilder, x: float, z: float) -> void:
	var r := BAY * 0.5 - 0.36
	var was := b.frame
	var n := 9
	for k in n:
		var a := PI * (k + 0.5) / n
		var p := Vector3(x + cos(a) * (r + 0.2), 2.62 + sin(a) * (r + 0.2) * 0.72, z)
		b.frame = was * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), p)
		b.box("stone", Vector3.ZERO, Vector3((r + 0.2) * PI / n * 1.02, 0.44, 0.62))
	b.frame = was
	# the wall fills in above the haunches
	for k: float in [-1.0, 1.0]:
		b.box("stone", Vector3(x + k * (r - 0.12), 3.55, z), Vector3(0.95, 0.95, 0.52))


## Two rows of stalls facing the middle way, their sellers and buyers.
static func _trade(s: RojanSettlements, c: Vector2, turn: float) -> void:
	var w := RojanWares.new(hash("town_wares"))
	var jobs: Array[RojanRound] = []
	var solids: Array = []
	var deck := 0.06
	var buys: Array = []
	for side: float in [-1.0, 1.0]:
		var face := turn + (0.0 if side < 0.0 else PI)
		for i in BAYS:
			var x := (i + 0.5) * BAY - BAY * BAYS * 0.5
			var at := _at(s, c, turn, x, side * (HALL - 2.5), deck)
			var basis := Basis(Vector3.UP, face)
			w.wood.box("wood", at + Vector3.UP * 0.74, Vector3(2.9, 0.06, 1.05), face)
			for q: Vector3 in [Vector3(-1.3, 0.36, 0.42), Vector3(1.3, 0.36, 0.42), Vector3(1.3, 0.36, -0.42), Vector3(-1.3, 0.36, -0.42)]:
				w.wood.box("wood", at + basis * q, Vector3(0.09, 0.72, 0.09), face)
			solids.append([at + Vector3.UP * 0.4, Vector3(2.9, 0.8, 1.05), face])
			if i % 3 == 1:
				_cloth_stall(w, at, basis, face, hash([i, side]))
			else:
				for k in 3:
					w.tray(STALLS[(i + (2 if side > 0.0 else 0)) % STALLS.size()][k], at + basis * Vector3((k - 1) * 0.94, 0.77, 0.03), Vector2(0.86, 0.86), face)
			# sacks and baskets of more behind it
			for k in 3:
				var q := at + basis * Vector3((k - 1) * 0.8 + 0.2, 0.0, -1.75)
				w.turned(q, [[0.20, 0.0], [0.27, 0.10], [0.25, 0.38], [0.21, 0.50], [0.25, 0.56], [0.19, 0.50], [0.0, 0.47]], Color("6b5b42") * (0.8 + 0.12 * k), 10)
				w._mound(q + Vector3.UP * 0.45, 0.19, 0.10, [Color("8c7a58"), Color("6e4a34"), Color("7f684a")][(i + k) % 3])
			var behind := at + basis * Vector3(0.1, 0, -1.0)
			jobs.append(RojanRound.new("seller", [RojanRound.stop(Vector2(behind.x, behind.z), face, &"Idle_Talking" if i % 2 == 0 else &"Idle", &"" if i % 2 == 0 else &"PickUp_Table", 9.0, deck)]))
			var front := at + basis * Vector3(0.5, 0, 1.05)
			buys.append(RojanRound.stop(Vector2(front.x, front.z), face + PI, &"Idle", &"PickUp_Table", 7.0, deck))
	jobs.append(RojanRound.new("buyer", buys.slice(0, BAYS)))
	jobs.append(RojanRound.new("buyer", buys.slice(BAYS)))
	jobs.append(RojanRound.new("buyer", [buys[4], buys[1]]))
	# lamps hang from the tie beams
	for i in range(1, BAYS):
		var p := _at(s, c, turn, i * BAY - BAY * BAYS * 0.5, 0.0, EAVES + 0.92)
		w._bar(p, p + Vector3.DOWN * 0.75, 0.008, RojanWares.SOOT)
		w.turned(p + Vector3.DOWN * 1.05, [[0.05, 0.0], [0.1, 0.05], [0.1, 0.2], [0.04, 0.3]], RojanWares.METAL, 8)
	var goods := w.node("Town_goods")
	s.add_child(goods)
	RojanDaily._block(s, solids)
	var folk := RojanFolk.new().setup(s.terrain, c, int(Settings.quality_value(5, Settings.phone_value(5, 10), jobs.size())), [], [])
	folk.name = "Town_market_folk"
	folk.roofed = true
	# sellers and buyers mixed, so a phone's fewer people are some of each
	var mixed: Array[RojanRound] = []
	for i in range(BAYS * 2):
		if i % 4 == 0 and mixed.size() < jobs.size() and i / 4 < 3:
			mixed.append(jobs[BAYS * 2 + i / 4])
		mixed.append(jobs[(i * 5) % (BAYS * 2)])
	folk.jobs = mixed
	folk.goods = goods
	s.add_child(folk)
	var talk := Interactable.create("Talk", 2.0)
	talk.name = "TownTalk"
	folk.add_child(talk)
	talk.position = Vector3(0, s.terrain.height(c.x, c.y), 0)


## Folded cloth in dyed stacks, and two lengths hung up behind.
static func _cloth_stall(w: RojanWares, at: Vector3, basis: Basis, face: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in 7:
		var x := (k - 3) * 0.4
		for j in rng.randi_range(2, 5):
			w.slab(at + basis * Vector3(x, 0.80 + j * 0.055, rng.randf_range(-0.05, 0.05)), Vector3(0.34, 0.05, 0.62), face + rng.randf_range(-0.05, 0.05), Color(CLOTHS[rng.randi() % CLOTHS.size()]) * rng.randf_range(0.85, 1.05))
	for k: float in [-0.75, 0.75]:
		var col := Color(CLOTHS[rng.randi() % CLOTHS.size()])
		var top := at + basis * Vector3(k, 2.35, -1.55)
		w.awning(top + basis * Vector3(-0.6, 0, 0), top + basis * Vector3(0.6, 0, 0), top + basis * Vector3(0.58, -1.6, 0.06), top + basis * Vector3(-0.58, -1.6, 0.06), col)
		w._bar(top + basis * Vector3(-0.7, 0.02, 0), top + basis * Vector3(0.7, 0.02, 0), 0.02, RojanWares.SOOT)
