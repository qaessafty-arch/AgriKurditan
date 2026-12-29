class_name RojanSettlements
extends Node3D
## Rojan's built places and lived-in ground (docs/ROJAN.md, Stage 5):
##
##  - The Old Village: stone and clay-plastered houses with flat earth
##    roofs, terraced round a square with a well, ladders up to the roofs,
##    benches by the doors, storage jars, gas bottles and woodpiles.
##  - The Peshmerga Forward Base: block barracks, an open iron gate,
##    generators, fuel, ammunition and searchlights.
##  - The checkpoint, the militia outpost, Sniper Ridge and the High Pass:
##    guard huts, concrete barriers, fuel drums, tyres, crates, fire pits.
##  - The Varn Stronghold: a walled stone fort with round towers (Poly
##    Haven's modular fort) round the militia's barracks.
##  - The Hunting Lodge: a stone lodge house behind its table.
##  - The wild ground: ruined hamlets and shepherd camps.
##  - A power line on wooden poles along the road from the base.
##
## Houses are built in code (RojanHouse); everything else is a Poly Haven
## scan, baked by tools/bake_rojan_lods.gd. Nothing is placed on a road, a
## soldier's post or another building; the scatter keeps clear of what is
## built here (RojanScatter.keep_clear). Placement is seeded.

## How much of `build` stands, 0..1 (the loading bar).
signal progressed(part: float)

const STRUCT := "res://assets/rojan/structures/%s/%s_game.res"
const PROP := "res://assets/rojan/props/%s/%s_game.res"
## Every mesh the settlements load, started on worker threads before the
## terrain is built (S7, `RojanPreload`). `test_zz_rojan_load` checks that
## the list still covers what `build` loads.
const PRELOAD := [
	"res://assets/rojan/props/wooden_bucket_01/wooden_bucket_01_game.res",
	"res://assets/rojan/structures/stone_fire_pit/stone_fire_pit_game.res",
	"res://assets/rojan/props/painted_wooden_bench/painted_wooden_bench_game.res",
	"res://assets/rojan/props/wooden_ladder/wooden_ladder_game.res",
	"res://assets/rojan/props/planter_pot_clay/planter_pot_clay_game.res",
	"res://assets/rojan/props/ceramic_pot/ceramic_pot_game.res",
	"res://assets/rojan/props/propane_tank/propane_tank_game.res",
	"res://assets/rojan/props/tree_stump_02/tree_stump_02_game.res",
	"res://assets/rojan/structures/large_iron_gate/large_iron_gate_game.res",
	"res://assets/rojan/props/wooden_military_crate/wooden_military_crate_game.res",
	"res://assets/rojan/props/old_military_crate/old_military_crate_game.res",
	"res://assets/rojan/props/ammo_box/ammo_box_game.res",
	"res://assets/rojan/props/Barrel_01/Barrel_01_game.res",
	"res://assets/rojan/props/Barrel_02/Barrel_02_game.res",
	"res://assets/rojan/props/metal_jerrycan_green/metal_jerrycan_green_game.res",
	"res://assets/rojan/props/plastic_jerrycan/plastic_jerrycan_game.res",
	"res://assets/rojan/props/portable_generator/portable_generator_game.res",
	"res://assets/rojan/props/plastic_monobloc_chair_01/plastic_monobloc_chair_01_game.res",
	"res://assets/rojan/props/portable_searchlight/portable_searchlight_game.res",
	"res://assets/rojan/props/wooden_crate_01/wooden_crate_01_game.res",
	"res://assets/rojan/props/vintage_oil_lamp/vintage_oil_lamp_game.res",
	"res://assets/rojan/props/industrial_wall_lamp/industrial_wall_lamp_game.res",
	"res://assets/rojan/structures/concrete_road_barrier_02/concrete_road_barrier_02_game.res",
	"res://assets/rojan/props/brass_pot_01/brass_pot_01_game.res",
	"res://assets/rojan/props/old_tyre/old_tyre_game.res",
	"res://assets/rojan/structures/modular_fort_01/modular_fort_01_piece_tower_round.res",
	"res://assets/rojan/structures/modular_fort_01/modular_fort_01_piece_wall_thick_straight_01.res",
	"res://assets/rojan/structures/modular_fort_01/modular_fort_01_piece_wall_thin_gate_01.res",
	"res://assets/rojan/structures/modular_electricity_poles/modular_electricity_poles_piece_preset_02.res",
]
const FORT := "res://assets/rojan/structures/modular_fort_01/modular_fort_01_piece_%s.res"
const POLE := "res://assets/rojan/structures/modular_electricity_poles/modular_electricity_poles_piece_preset_02.res"
const HAMLETS := 12
const CAMPS := 10
const POLE_EVERY := 48.0
## The parts of `build` the loading bar counts, besides the hamlets.
const PARTS := 17
## The power line runs along the first road from the base to the checkpoint.
const HAMLET_IDS := ["west_terrace", "spring_hamlet", "mill_hamlet", "pasture_hamlet",
	"riverside_hamlet", "south_hamlet", "lodge_hamlet", "north_hamlet", "long_valley_hamlet", "far_hills_hamlet",
	# the settled land (F115)
	"gate_hamlet", "lower_hills_hamlet", "reed_hamlet", "poplar_hamlet", "shepherd_hamlet", "threshing_hamlet", "pass_hamlet",
	"ford_hamlet", "walnut_hamlet", "ridge_hamlet", "bend_hamlet", "wheat_village", "orchard_village", "meadow_village", "scarp_village"]
const OLD_HAMLETS := 10              ## the first of them, whose houses each have a shape of their own
const HAMLET_HOUSES := 11
const NEW_HAMLET_HOUSES := 13
const VILLAGE_HOUSES := 30
## Where the crops of the settled land's farming places lie, as an angle from the middle
const FARMS := {"wheat_village": PI, "orchard_village": -0.6, "meadow_village": 1.9, "threshing_hamlet": PI, "poplar_hamlet": PI, "gate_hamlet": 0.0, "reed_hamlet": PI, "bend_hamlet": 2.6}
const POWER_FROM := "peshmerga_base"
const POWER_TO := "valley_checkpoint"
## Fort layout: towers at the corners of a square this many metres from
## the centre, curtain walls between them.
const FORT_HALF := 34.0

## The power line's poles, one MultiMesh per 256 m stretch (S7).
var poles: Array[MultiMeshInstance3D] = []
var terrain: RojanTerrain
var forces: RojanForces
var buildings: Array[Node3D] = []    ## every house, hut and ruin
var props: Array[Node3D] = []
var fort: Node3D
var citadel: Node3D                  ## the hill citadel's walls (S4)
var towers: Array[Vector3] = []      ## the fort's tower tops (snipers stand there)
var camps: Array = []                ## the shepherds': [hut, fire]
var landmarks: RojanLandmarks
var pool := RojanHousePool.new()     ## the shapes the settled land's houses share
var clear: Array = []                ## [Vector2 centre, radius] kept free of scatter
var _meshes := {}
var _parts := 0
var _rng := RandomNumberGenerator.new()


func build(t: RojanTerrain, f: RojanForces) -> void:
	terrain = t
	forces = f
	_rng.seed = hash("rojan_settlements")
	await _village()
	_part_done()
	await LoadPacer.look()
	_base()
	_part_done()
	await LoadPacer.breathe()
	_checkpoint("valley_checkpoint")
	_part_done()
	await LoadPacer.breathe()
	_outpost("militia_outpost", 2)
	_outpost("high_pass", 1)
	_ridge()
	_part_done()
	await LoadPacer.breathe()
	_stronghold()
	_part_done()
	await LoadPacer.look()
	_lodge()
	_part_done()
	await LoadPacer.breathe()
	_wild()
	_part_done()
	await LoadPacer.breathe()
	_power_line()
	_part_done()
	await LoadPacer.breathe()
	for id in HAMLET_IDS:
		await _hamlet(id)
		_part_done()
		await LoadPacer.breathe()
	RojanOutposts.build(self)
	_part_done()
	await LoadPacer.breathe()
	await RojanTown.build(self)
	_part_done()
	await LoadPacer.breathe()
	for id: String in RojanTowns.IDS:
		await RojanTowns.build(self, id)
		_part_done()
		await LoadPacer.breathe()
	RojanShore.build(self)
	_part_done()
	await LoadPacer.breathe()
	await _citadel()
	_part_done()
	await LoadPacer.breathe()
	_landings()
	_part_done()
	await LoadPacer.breathe()
	if SagaSave.on:
		SagaVillage.build(self)
	# camps last: they keep clear of every building and post before them
	RojanCamp.base(self)
	RojanCamp.post(self, "militia_outpost", 3, RojanForces.FRONT)
	RojanCamp.post(self, "high_pass", 2, RojanForces.FRONT)
	RojanCamp.post(self, "valley_checkpoint", 2, RojanTerrain.PLACES.militia_outpost.at)
	RojanDaily.market(self)
	# the race's course is kept open, in co-op too: everyone has the same land
	var gates := RaceRules.course(terrain)
	for i in gates.size():
		var a: Vector2 = gates[i].at
		var b: Vector2 = gates[(i + 1) % gates.size()].at
		for k in ceili(a.distance_to(b) / 6.0):
			clear.append([a.lerp(b, k * 6.0 / a.distance_to(b)), 6.5])
	landmarks = RojanLandmarks.build(self, camps)
	RojanTowns.travellers(self)
	_part_done()
	await LoadPacer.breathe()
	add_child(RojanEdges.build(terrain, buildings))
	_part_done()
	await LoadPacer.breathe()
	RojanLite.patch_props(self, props)
	RojanFarHouses.merge(self, buildings)


## One more part of `build` stands.
func _part_done() -> void:
	_parts += 1
	progressed.emit(minf(1.0, float(_parts) / (PARTS + HAMLET_IDS.size())))


# --- helpers ------------------------------------------------------------

func _mesh(path: String) -> Mesh:
	if not _meshes.has(path):
		var m: Mesh = RojanPreload.fetch(path)
		_meshes[path] = Settings.phone_value(RojanLite.quarter(m), m) if Settings.as_phone else m
	return _meshes[path]


## A scanned prop on the ground at p (x, z), turned by yaw.
func prop(asset: String, p: Vector2, yaw := 0.0, solid := false, lift := 0.0, kind := "props") -> MeshInstance3D:
	var path := (PROP if kind == "props" else STRUCT) % [asset, asset]
	var mesh := _mesh(path)
	var mi := MeshInstance3D.new()
	mi.name = asset
	mi.set_meta("asset", asset)      # a second one of a kind gets another name
	mi.mesh = mesh
	var a := mesh.get_aabb()
	if asset == "stone_fire_pit":
		lift -= 0.25     # the scan is a bowl: its ring of stones lies on the ground
	mi.position = Vector3(p.x, terrain.height(p.x, p.y) - a.position.y + lift - 0.02, p.y)
	mi.rotation.y = yaw
	mi.visibility_range_end = float(Settings.phone_value(80.0, 220.0)) if a.size.length() < 2.5 else 600.0
	if a.size.length() < 2.5 and Settings.phone_value(true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solid:
		_box_body(mi, a)
	add_child(mi)
	props.append(mi)
	if asset == "stone_fire_pit":
		RojanFire.light_at(self, Vector3(p.x, terrain.height(p.x, p.y) + 0.02, p.y), 1.55)
	return mi


func _box_body(mi: Node3D, a: AABB) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = a.size
	cs.shape = shape
	cs.position = a.get_center()
	body.add_child(cs)
	mi.add_child(body)


## A building (RojanHouse) at p facing `face` (the door looks that way).
func house(kind: String, p: Vector2, face: float, w: float, d: float, h: float, plan := "hall", style := {}, one := {}) -> Node3D:
	if plan == "yard" and not _level_yard(p, face, d):
		plan = "hall"    # a yard on a slope would stand up on its own walls
	var own_seed := _rng.randi()
	if not one.is_empty():
		kind = one.kind
		h = one.h
	var hs := RojanHouse.build(kind, w, d, h, own_seed, plan, style) if one.is_empty() else pool.take(one, plan, style)
	# the sill sits at the highest ground under the footprint, so the
	# plinth fills the slope below instead of the floor sinking into it
	var top := -INF
	for c: Vector2 in [Vector2(-w, -d), Vector2(w, -d), Vector2(-w, d), Vector2(w, d), Vector2.ZERO]:
		var q := p + (c * 0.5).rotated(-face)
		top = maxf(top, terrain.height(q.x, q.y))
	hs.position = Vector3(p.x, top, p.y)
	hs.rotation.y = face
	hs.name = "%s_%d" % [kind.capitalize(), buildings.size()]
	hs.set_meta("kind", kind)
	add_child(hs)
	buildings.append(hs)
	clear.append([p, maxf(w, d) * 0.75 + 1.5, Vector2(w, d) * 0.5, face])   # and its outline, for the grass
	if plan == "yard":
		# the yard reaches out in front of the door
		clear.append([p + Vector2(sin(face), cos(face)) * (d * 0.5 + 2.5), 5.0])
	hs.set_meta("plan", plan)
	hs.set_meta("size", Vector3(w, d, h))
	return hs


## The hill citadel (S4): RojanCitadel's walls, towers and gate on the
## levelled hilltop, the gate looking down at the Old Village; houses
## inside round a yard, a larger house at the back; a stone path from the
## gate down to the village square. Built last, on a seed of its own.
func _citadel() -> void:
	var id := "hill_citadel"
	var c: Vector2 = RojanTerrain.PLACES[id].at
	var village: Vector2 = RojanTerrain.PLACES.old_village.at
	_rng.seed = hash(id)
	var toward := (village - c).normalized()
	var ct := RojanCitadel.build(toward, hash(id))
	ct.position = Vector3(c.x, terrain.height(c.x, c.y), c.y)
	add_child(ct)
	citadel = ct
	clear.append([c, RojanCitadel.RADIUS + RojanCitadel.TOWER_R + 2.0])
	var first := buildings.size()
	_well(c)
	# the larger house at the back, facing the gate across the yard
	var back := c - toward * 16.0
	var hs := house("stone", back, RojanSettlements._face(back, c), 9.0, 6.5, 3.6, "two_room")
	_house_life(hs, 9.0, 6.5)
	# houses along the inside of the walls, their doors to the yard
	var n := 0
	for attempt in 80:
		if n >= 6:
			break
		var a := toward.angle() + _rng.randf_range(0.7, TAU - 0.7)
		var p := c + Vector2.from_angle(a) * _rng.randf_range(17.0, 19.5)
		var w := _rng.randf_range(4.5, 6.0)
		var d := _rng.randf_range(4.0, 5.0)
		var free := true
		for i in range(first, buildings.size()):
			var o := buildings[i]
			if Vector2(o.position.x, o.position.z).distance_to(p) < maxf(w, d) * 0.6 + 4.0:
				free = false
		if not free:
			continue
		var kind := "stone" if _rng.randf() < 0.7 else "plaster"
		var h := house(kind, p, RojanSettlements._face(p, c), w, d, _rng.randf_range(2.7, 3.1), "hall")
		if _rng.randf() < 0.6:
			_house_life(h, w, d)
		n += 1
		await LoadPacer.breathe()
	_lay_paths(id, c, 3.0, first)
	# the road down: stones from the gate to the edge of the village square
	var gate3: Vector3 = ct.transform * (ct.get_meta("gate") as Vector3)
	var paths := RojanPaths.new(terrain)
	# a ramp from the gate down over the hill's bank, then the stones
	var edge: Vector2 = c + toward * float(RojanTerrain.PLACES[id].radius)
	paths.path(Vector2(gate3.x, gate3.z) + toward * 1.5, edge, hash([id, "gate"]))
	var out := paths.ramp(edge, toward, 4.2, 0.36)
	var skip: Array = []
	for b in buildings:
		var bs: Vector3 = b.get_meta("size", Vector3(4, 4, 3))
		skip.append([Vector2(b.position.x, b.position.z), maxf(bs.x, bs.y) * 0.6])
	paths.path(out, village + (out - village).normalized() * 11.0, hash([id, "road"]), skip)
	var road := paths.finish()
	if road:
		road.set_meta("ramp_foot", out)
		road.name = "Paths_citadel_road"
		add_child(road)


## A landing with steps in front of every other lived-in house whose door
## stands above the ground (the huts and the lodge), so every door can be
## walked up to. One mesh and body for all of them.
func _landings() -> void:
	var paths := RojanPaths.new(terrain)
	for hs in buildings:
		var k: String = hs.get_meta("kind", "")
		if (k != "stone" and k != "plaster") or hs.has_meta("landed") or hs.has_meta("gate"):
			continue
		var door3 := hs.transform * (hs.get_meta("door") as Vector3)
		paths.landing(Vector2(door3.x, door3.z), hs.rotation.y, hs.position.y, 1.8)
		hs.set_meta("landed", true)
	var node := paths.finish()
	if node:
		node.name = "Paths_landings"
		add_child(node)


## Stone paths from the doors (or yard gates) of the houses built since
## `first` to the edge of the square at c, radius `square`, with a landing
## and steps in front of a door that stands above the ground (S3). One
## mesh and body per settlement; seeded by the settlement's id.
func _lay_paths(id: String, c: Vector2, square: float, first: int) -> void:
	var paths := RojanPaths.new(terrain)
	var homes: Array[Node3D] = []
	for i in range(first, buildings.size()):
		var k: String = buildings[i].get_meta("kind", "")
		if k == "stone" or k == "plaster":
			homes.append(buildings[i])
	var n := 0
	for hs in homes:
		var size: Vector3 = hs.get_meta("size")
		var face := hs.rotation.y
		var local: Vector3 = hs.get_meta("gate") if hs.has_meta("gate") else hs.get_meta("door")
		var door3 := hs.transform * local
		var start := Vector2(door3.x, door3.z)
		if not hs.has_meta("gate"):
			start = paths.landing(start, face, hs.position.y, 1.8)
		hs.set_meta("landed", true)
		var to := c + (start - c).normalized() * square
		# other houses are stepped round: their stones are left out
		var skip: Array = []
		for other in homes:
			if other != hs:
				var os: Vector3 = other.get_meta("size")
				skip.append([Vector2(other.position.x, other.position.z), maxf(os.x, os.y) * 0.6])
		paths.path(start + (to - start).normalized() * 0.4, to, hash([id, n]), skip)
		n += 1
	var node := paths.finish()
	if node:
		node.name = "Paths_%s" % id
		add_child(node)


## True when the ground where a yard would be is level with the sill
## (within 0.4 m), so the yard floor sits on the land.
func _level_yard(p: Vector2, face: float, d: float) -> bool:
	var fwd := Vector2(sin(face), cos(face))
	var side := Vector2(fwd.y, -fwd.x)
	var sill := terrain.height(p.x, p.y)
	for a: float in [1.5, 3.0, 4.0]:
		for sv: float in [-3.0, 0.0, 3.0]:
			var q: Vector2 = p + fwd * (d * 0.5 + a) + side * sv
			if absf(terrain.height(q.x, q.y) - sill) > 0.4:
				return false
	return true


## The plan of a village house at p, chosen from its place so that moving
## or re-building the village keeps each house's plan.
static func plan_for(p: Vector2, d: float) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = hash(p)
	var x := r.randf()
	if x < 0.35 and d >= 5.5:
		return "two_room"
	if x < 0.6:
		return "yard"
	return "hall"


## True when a footprint of radius r at p is off the roads, clear of the
## soldiers' posts and of what is already built.
func is_free(p: Vector2, r: float) -> bool:
	if terrain.road_distance(p) < r + 4.0 or not terrain.inside(p, 60.0):
		return false
	for c: Array in clear:
		if p.distance_to(c[0]) < r + float(c[1]):
			return false
	if forces:
		for s in forces.soldiers:
			if Vector2(s.post.x, s.post.z).distance_to(p) < r + 3.5:
				return false
	return true


func _slope(p: Vector2) -> float:
	return 1.0 - terrain.normal(p.x, p.y, 3.0).y


## Facing toward `to` (a door looking at it).
static func _face(from: Vector2, to: Vector2) -> float:
	var d := to - from
	return atan2(d.x, d.y)


# --- the Old Village ----------------------------------------------------

func _village() -> void:
	var id := "old_village"
	var c: Vector2 = RojanTerrain.PLACES[id].at
	var r: float = RojanTerrain.PLACES[id].radius
	var first := buildings.size()
	# the square: a well and a fire pit, kept open
	_well(c + Vector2(4, -3))
	prop("stone_fire_pit", c + Vector2(-6, 5), 0.0, false, 0.0, "structures")
	clear.append([c, 11.0])
	var v := RojanVillage.new(self, c, 11.0)
	v.lane_to(RojanTerrain.PLACES.hill_citadel.at)
	await v.houses(26, Vector2(5.0, 8.5), Vector2(4.5, 7.0), Vector2(2.8, 3.4), 1.0)
	# a few fallen houses at the edge of the village
	var n := 0
	for attempt in 60:
		if n >= 4:
			break
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(r + 5.0, r + 50.0)
		if is_free(p, 4.0) and _slope(p) < 0.3 and v.off_lane(p) > 7.0 and RojanTrails.distance(p) > 6.0:
			house("ruin", p, _rng.randf() * TAU, _rng.randf_range(4.5, 7.0), _rng.randf_range(4.0, 6.0), 3.0)
			n += 1
	await LoadPacer.breathe()
	v.field_side = PI        # west, towards the wood
	v.surround(6, id)
	await LoadPacer.breathe()
	_lay_paths(id, c, 11.0, first)
	await LoadPacer.breathe()
	_people(id, v, first, 12)


## A civilian hamlet: a small village round a well and a fire, some with a
## ruin at the edge. Each has its own seed, so the places built before it
## keep their layout.
func _hamlet(id: String) -> void:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	var r: float = RojanTerrain.PLACES[id].radius
	_rng.seed = hash(id)
	var first := buildings.size()
	_well(c + Vector2(-2, 2))
	prop("stone_fire_pit", c + Vector2(4, -4), 0.0, false, 0.0, "structures")
	clear.append([c, 6.0])
	var v := RojanVillage.new(self, c, 8.0)
	v.style = RojanRegions.style(id).duplicate()
	if v.style.has("rug"):
		v.style.rug_key = RojanSurfaces.rug(RojanRegions.root(id), v.style.rug)
	var settled := HAMLET_IDS.find(id) >= OLD_HAMLETS
	var village := id.ends_with("_village")
	if settled:
		v.like = RojanRegions.root(id)
		v.share_from = 0
		v.field_side = FARMS.get(id, NAN)
	await v.houses((VILLAGE_HOUSES if village else NEW_HAMLET_HOUSES) if settled else HAMLET_HOUSES,
		Vector2(4.5, 7.0), Vector2(4.0, 6.0), Vector2(2.8, 3.2), 0.4 if settled else 0.6)
	for attempt in 40:
		if _rng.randf() < 0.5:
			break
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(r + 10.0, r + 40.0)
		if is_free(p, 4.0) and _slope(p) < 0.3 and v.off_lane(p) > 7.0 and RojanTrails.distance(p) > 6.0:
			house("ruin", p, _rng.randf() * TAU, _rng.randf_range(4.5, 6.5), _rng.randf_range(4.0, 5.5), 3.0, "hall", v.style)
			break
	await LoadPacer.breathe()
	v.surround(4 if village else 3, id)
	await LoadPacer.breathe()
	_lay_paths(id, c, 8.0, first)
	await LoadPacer.breathe()
	_people(id, v, first, int(Settings.phone_value(9, 20) if village else Settings.phone_value(7, 12)))


## The villagers (RojanFolk): some walk the lanes, some stand at a door or
## by the well. Fewer on the low preset.
func _people(id: String, v: RojanVillage, first: int, count: int, met: Array = []) -> void:
	var spots: Array = met.duplicate()
	var c := v.at
	spots.append([c + Vector2(5.7, -2.2) if count > 5 else c + Vector2(-0.4, 2.6), -2.0, &"Idle_Talking"])
	var doors := PackedVector2Array()
	var talk: Array = []        # people met in the street, two and two
	for i in range(first, buildings.size()):
		var hs := buildings[i]
		if not hs.has_meta("door") or hs.has_meta("gate") or hs.get_meta("kind") == "ruin":
			continue
		var dp := hs.transform * (hs.get_meta("door") as Vector3)
		doors.append(Vector2(dp.x, dp.z))
		if i % 3 != 0:
			if i % 3 == 1:
				var out := Vector2(sin(hs.rotation.y), cos(hs.rotation.y))
				var mid := Vector2(dp.x, dp.z) + out * 3.4 - out.orthogonal() * 0.9
				talk.append([mid - out.orthogonal() * 0.55, atan2(out.orthogonal().x, out.orthogonal().y), &"Idle_Talking"])
				talk.append([mid + out.orthogonal() * 0.55, atan2(-out.orthogonal().x, -out.orthogonal().y), &"Idle"])
			continue
		var fwd := Vector2(sin(hs.rotation.y), cos(hs.rotation.y))
		var d3 := hs.transform * (hs.get_meta("door") as Vector3)
		spots.append([Vector2(d3.x, d3.z) + fwd * 2.6 + fwd.orthogonal() * 1.2, hs.rotation.y + 0.4, &"Idle"])
	spots.append_array(talk)      # last: a phone's fewer people are at the doors
	var folk := RojanFolk.new().setup(terrain, c, int(Settings.quality_value(ceili(count * 0.4), count, count)), v.walks(), spots, doors)
	folk.name = "Folk_%s" % id
	folk.dress = RojanRegions.dress(id)
	var day := RojanDaily.new(self, v, id, first, doors)
	folk.jobs = day.jobs
	folk.table = day.table
	add_child(folk)


## A village house's things: a ladder up to the roof, a bench by the
## door, jars, a gas bottle, a woodpile.
func _house_life(hs: Node3D, w: float, d: float) -> void:
	var at := Vector2(hs.position.x, hs.position.z)
	var face := hs.rotation.y
	var fwd := Vector2(sin(face), cos(face))
	var side := Vector2(fwd.y, -fwd.x)
	var front := at + fwd * (d * 0.5 + 0.7)
	var before := props.size()
	if _rng.randf() < 0.75:
		var lp := at + side * (w * 0.5 - 0.6) + fwd * (d * 0.5 + 0.35)
		var l := prop("wooden_ladder", lp, face + PI * 0.5)
		l.rotation.x = -0.22   # leaning on the wall
	if _rng.randf() < 0.6:
		prop("painted_wooden_bench", front - side * (w * 0.25), face)
	for i in _rng.randi_range(0, 3):
		var jar := ["ceramic_pot", "planter_pot_clay", "wooden_bucket_01"][_rng.randi() % 3] as String
		prop(jar, front + side * _rng.randf_range(0.8, w * 0.45) + fwd * _rng.randf_range(-0.2, 0.6), _rng.randf() * TAU)
	if _rng.randf() < 0.35:
		prop("propane_tank", at - side * (w * 0.5 + 0.4), _rng.randf() * TAU)
	if _rng.randf() < 0.3:
		prop("tree_stump_02", at - fwd * (d * 0.5 + 2.0), _rng.randf() * TAU)
	RojanDoorstep.furnish(hs, w, d, terrain, props.slice(before))


## A village well.
func _well(p: Vector2) -> void:
	add_child(RojanDoorstep.well(p, terrain))
	clear.append([p, 2.4])


# --- military places ----------------------------------------------------

func _base() -> void:
	var c: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	# block barracks along the back (west) side, doors facing the yard
	for i in 3:
		var p := c + Vector2(-30.0, -24.0 + i * 16.0)
		if is_free(p, 6.0):
			house("block", p, PI * 0.5, 12.0, 6.0, 3.0)
	# the gate, swung open on the east side where the road comes in
	for s: float in [-1.0, 1.0]:
		var g := prop("large_iron_gate", c + Vector2(40.0, s * 5.2), PI * 0.5 + s * 1.2, false, 0.0, "structures")
		g.name = "Gate"
	_supply(c + Vector2(-14.0, 22.0), 1.0, true)
	_supply(c + Vector2(10.0, -26.0), -1.0, true)
	prop("portable_generator", c + Vector2(-22.0, 18.0), 0.3, true)
	for i in 4:
		prop("plastic_monobloc_chair_01", c + Vector2(-20.0 + i * 1.1, 4.0 + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(-0.6, 0.6))
	prop("portable_searchlight", c + Vector2(36.0, 36.0), PI * 0.25, false, 1.0)
	prop("wooden_crate_01", c + Vector2(36.0, 36.4), 0.0)


## A heap of supplies: crates, ammunition, fuel drums and cans.
func _supply(p: Vector2, turn: float, military: bool) -> void:
	var yaw := turn * 0.4
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(fwd.y, -fwd.x)
	if military:
		prop("wooden_military_crate", p, yaw, true)
		prop("wooden_military_crate", p, yaw + 0.05, false, 0.47)
		prop("old_military_crate", p + side * 1.6, yaw + 0.3, true)
		for i in 3:
			prop("ammo_box", p + side * (-1.2) + fwd * (i * 0.3 - 0.3), yaw + PI * 0.5)
	for i in 3:
		prop(["Barrel_01", "Barrel_02"][i % 2] as String, p - fwd * 2.2 + side * (i * 0.65 - 0.65), _rng.randf() * TAU, true)
	for i in 2:
		prop("metal_jerrycan_green", p + fwd * 1.5 + side * (i * 0.45), yaw + _rng.randf_range(-0.2, 0.2))
	prop("plastic_jerrycan", p + fwd * 1.6 - side * 0.8, _rng.randf() * TAU)
	clear.append([p, 4.0])


func _checkpoint(id: String) -> void:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	# barriers staggered along the road, far enough apart for a car to weave
	# through; a guard hut beside it
	var dir := Vector2(-180, 300) - c
	dir = dir.normalized()
	var across := Vector2(dir.y, -dir.x)
	for i in 4:
		var along := i * 11.0 - 16.5
		# the road bends here: each half follows its own way
		var way := dir if along > 0.0 else (c - Vector2(-900, 640)).normalized()
		var over := Vector2(way.y, -way.x)
		var p := c + way * along + over * (3.1 if i % 2 == 0 else -3.1)
		prop("concrete_road_barrier_02", p, atan2(over.x, over.y) + PI * 0.5, true, 0.0, "structures")
	for k in 12:
		var hp := c + across * _rng.randf_range(9.0, 14.0) * (1.0 if k % 2 == 0 else -1.0) + dir * _rng.randf_range(-6, 6)
		if is_free(hp, 3.5):
			house("block", hp, _face(hp, c), 4.0, 3.5, 2.6)
			break
	prop("Barrel_02", c + across * 5.0 + dir * 7.0, 0.0, true)
	prop("Barrel_01", c + across * 5.6 + dir * 7.4, 0.0, true)
	prop("plastic_monobloc_chair_01", c - across * 6.0, 1.0)
	prop("portable_searchlight", c + across * 5.0 + dir * 7.0, 0.0, false, 0.88)
	clear.append([c, 9.0])


## A militia camp: stone huts, barriers, a fire pit, tyres and supplies.
## `road`: where its road comes in from; without one it watches the base.
func _outpost(id: String, huts: int, road := Vector2(-1300.0, 900.0)) -> void:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	var r: float = RojanTerrain.PLACES[id].radius
	var n := 0
	for attempt in 120:
		if n >= huts:
			break
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, r * 0.8)
		if is_free(p, 3.5) and _slope(p) < 0.3:
			house("stone", p, _face(p, c), _rng.randf_range(4.0, 5.5), _rng.randf_range(3.5, 4.5), 2.6)
			n += 1
	prop("stone_fire_pit", c, 0.0, false, 0.0, "structures")
	prop("brass_pot_01", c + Vector2(0.2, 0.1), 0.0, false, 0.2)
	clear.append([c, 3.0])
	for i in 4:
		var p := c + Vector2.from_angle(i * TAU / 4.0 + 0.4) * 2.6
		prop("old_tyre", p, _rng.randf() * TAU, false, 0.0).rotation.x = PI * 0.5 if i % 2 == 0 else 0.0
	for attempt in 40:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(8.0, r * 0.7)
		if is_free(p, 3.0):
			_supply(p, _rng.randf_range(-1, 1), true)
			break
	var toward := (road - c).normalized()
	for i in 3:
		var p := c + toward * (r * 0.95) + Vector2(toward.y, -toward.x) * (i * 4.5 - 4.5)
		if is_free(p, 1.0):
			prop("concrete_road_barrier_02", p, atan2(toward.x, toward.y), true, 0.0, "structures")
	prop("portable_generator", c + Vector2(4.0, -4.0), 1.2, true)


func _ridge() -> void:
	var c: Vector2 = RojanTerrain.PLACES.sniper_ridge.at
	prop("old_military_crate", c + Vector2(2.0, -3.0), 0.4, true)
	prop("ammo_box", c + Vector2(2.6, -1.8), 0.1)
	prop("ammo_box", c + Vector2(2.9, -1.9), 0.2)
	prop("metal_jerrycan_green", c + Vector2(-2.0, -2.5), 0.0)


# --- the Varn Stronghold ------------------------------------------------

func _stronghold() -> void:
	var c: Vector2 = RojanTerrain.PLACES.militia_stronghold.at
	var y := terrain.height(c.x, c.y)
	fort = Node3D.new()
	fort.name = "Fort"
	fort.position = Vector3(c.x, y, c.y)
	add_child(fort)
	var tower := _mesh(FORT % "tower_round")
	var wall := _mesh(FORT % "wall_thick_straight_01")
	var gate := _mesh(FORT % "wall_thin_gate_01")
	var seg := wall.get_aabb().size.z
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var cp: Vector2 = corners[k] * FORT_HALF
		_fort_piece(tower, Vector3(cp.x, 0, cp.y), 0.0)
		towers.append(fort.position + Vector3(cp.x, tower.get_aabb().end.y, cp.y))
		# the curtain wall to the next tower
		var np: Vector2 = corners[(k + 1) % 4] * FORT_HALF
		var along := (np - cp)
		var length := along.length() - tower.get_aabb().size.x * 0.8
		var count := int(ceil(length / seg))
		var yaw := atan2(along.x, along.y)
		for i in count:
			var t := (i + 0.5) / count
			var p := cp.lerp(np, 0.5) + along.normalized() * (t - 0.5) * count * seg
			# the gate in the wall that faces the Peshmerga (south-west)
			var is_gate := k == 3 and i == count / 2
			_fort_piece(gate if is_gate else wall, Vector3(p.x, 0, p.y), yaw)
	clear.append([c, FORT_HALF + 12.0])
	# inside: barracks, supplies, a generator and lights
	for i in 2:
		var p := c + Vector2(-12.0 + i * 24.0, 12.0)
		house("block", p, PI, 10.0, 6.0, 3.0)
	_supply(c + Vector2(10.0, -10.0), 0.5, true)
	_supply(c + Vector2(-12.0, -14.0), -0.5, true)
	prop("portable_generator", c + Vector2(0.0, 20.0), 0.0, true)
	prop("stone_fire_pit", c + Vector2(-2.0, -2.0), 0.0, false, 0.0, "structures")


## Puts the stronghold's snipers on the fort's towers: each stands on the
## tower's top, found by a ray (call once the fort's bodies are in the
## physics world).
func man_towers() -> int:
	if forces == null or fort == null:
		return 0
	var space := get_world_3d().direct_space_state
	var k := 0
	for s in forces.soldiers:
		if not is_instance_valid(s):
			continue   # already dead in the save
		if s.place != "militia_stronghold" or s.role != "sniper" or k >= towers.size():
			continue
		var top: Vector3 = towers[k]
		var c := Vector2(fort.position.x, fort.position.z)
		var out := (Vector2(top.x, top.z) - c).normalized()
		var at := top + Vector3(out.x, 0, out.y) * 3.0
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 20.0, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var y: float = hit.position.y
		s.ground_offset = y - terrain.height(at.x, at.z)
		s.post = Vector3(at.x, terrain.height(at.x, at.z), at.z)
		s.global_position = Vector3(at.x, y, at.z)
		k += 1
	return k


func _fort_piece(mesh: Mesh, at: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at - Vector3(0, 1.0, 0)   # footed a metre into the ground
	mi.rotation.y = yaw
	mi.visibility_range_end = 1800.0
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	mi.add_child(body)
	fort.add_child(mi)


# --- the lodge and the wild ground --------------------------------------

func _lodge() -> void:
	var c: Vector2 = RojanTerrain.PLACES.hunting_lodge.at
	var p := c + Vector2(0.0, -10.0)
	house("stone", p, 0.0, 9.0, 6.0, 3.2)
	prop("wooden_ladder", p + Vector2(3.9, 3.4), PI * 0.5).rotation.x = -0.22
	prop("tree_stump_02", c + Vector2(-6.0, -5.0), 0.3)
	clear.append([c, 9.0])


## Ruined hamlets and shepherd camps across the open ground.
func _wild() -> void:
	var made := 0
	for attempt in 600:
		if made >= HAMLETS:
			break
		var p := Vector2(_rng.randf_range(-1750, 1750), _rng.randf_range(-1750, 1750))
		if not _wild_ok(p, 20.0):
			continue
		var n := _rng.randi_range(2, 4)
		for i in n:
			var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 16.0)
			if is_free(q, 4.0) and _slope(q) < 0.3:
				house("ruin", q, _rng.randf() * TAU, _rng.randf_range(4.0, 7.5), _rng.randf_range(4.0, 6.0), 3.0)
		made += 1
	made = 0
	for attempt in 600:
		if made >= CAMPS:
			break
		var p := Vector2(_rng.randf_range(-1750, 1750), _rng.randf_range(-1750, 1750))
		if not _wild_ok(p, 8.0):
			continue
		house("stone", p, _rng.randf() * TAU, 3.6, 3.2, 2.3)
		var fire := p + Vector2.from_angle(_rng.randf() * TAU) * 5.0
		prop("stone_fire_pit", fire, 0.0, false, 0.0, "structures")
		prop("brass_pot_01", fire + Vector2(0.1, 0.0), 0.0, false, 0.2)
		prop("plastic_jerrycan", fire + Vector2(1.4, 0.6), _rng.randf() * TAU)
		prop("tree_stump_02", fire + Vector2(-1.8, 0.8), _rng.randf() * TAU)
		clear.append([fire, 2.5])
		camps.append([p, fire])
		made += 1


func _wild_ok(p: Vector2, r: float, far := 1700.0, apart := 150.0) -> bool:
	if p.length() > far or _slope(p) > 0.22 or terrain.river_distance(p) < 30.0:
		return false
	for id: String in RojanTerrain.PLACES:
		if p.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + apart:
			return false
	return is_free(p, r)


## Wooden poles along the road from the base to the checkpoint, 8 m to
## one side of it.
func _power_line() -> void:
	var mesh := _mesh(POLE)
	var a: Vector2 = RojanTerrain.PLACES[POWER_FROM].at
	var road: Array = RojanTerrain.ROADS[0]
	var pts: Array[Vector2] = [a]
	for i in range(1, road.size()):
		var q: Variant = road[i]
		var v: Vector2 = RojanTerrain.PLACES[q].at if q is String else q
		pts.append(v)
		if q is String and q == POWER_TO:
			break
	var left := 0.0
	var groups := {}                 # 256 m cell -> pole transforms
	for i in pts.size() - 1:
		var s0 := pts[i]
		var s1 := pts[i + 1]
		var dir := (s1 - s0).normalized()
		var side := Vector2(dir.y, -dir.x) * 8.0
		var length := s0.distance_to(s1)
		var t := left
		while t < length:
			var p := s0 + dir * t + side
			if terrain.place_at(p) == "" and terrain.road_distance(p) > 5.0:
				var cell := Vector2i(floori(p.x / 256.0), floori(p.y / 256.0))
				if not groups.has(cell):
					groups[cell] = []
				(groups[cell] as Array).append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y) + PI * 0.5),
					Vector3(p.x, terrain.height(p.x, p.y) - 0.6, p.y)))
				clear.append([p, 1.5])
			t += POLE_EVERY
		left = t - length
	# the poles of each 256 m stretch share one MultiMesh: a draw call per
	# surface per stretch, not per pole (S7; a pole has 13 surfaces)
	for cell: Vector2i in groups:
		var xs: Array = groups[cell]
		var origin: Vector3 = (xs[0] as Transform3D).origin
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xs.size()
		for i in xs.size():
			var x: Transform3D = xs[i]
			mm.set_instance_transform(i, Transform3D(x.basis, x.origin - origin))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Poles"
		mmi.multimesh = mm
		mmi.position = origin
		mmi.visibility_range_end = 700.0 + 256.0
		add_child(mmi)
		poles.append(mmi)
