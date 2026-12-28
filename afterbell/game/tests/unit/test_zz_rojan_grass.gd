extends TestCase
## Rojan, Stage 5b (docs/ROJAN.md): dense grass grows round the player, in
## tufts, on meadows only; a wood's own floor grows under the slice's stands. It keeps off the roads, the places' levelled
## ground, the river and the buildings, stays inside its reach and budget,
## grows the same way on the same ground and follows the player.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)


## Every clump the grass holds, as world positions.
func _clumps(g: RojanGrass) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for mi: MultiMeshInstance3D in g.cells.values():
		if is_instance_valid(mi):
			out.append_array(Array(mi.get_meta("roots", PackedVector3Array())))
	return out


func test_grass_grows_round_the_player() -> void:
	await _load()
	var g := rj.grass
	assert_true(g != null, "the map has grass")
	# the home base is levelled ground: stand on an open meadow
	var meadow := rj.terrain.ground(Vector2(-600.0, 700.0))
	rj.player.global_position = meadow
	g.build_all_now(meadow)
	var n := g.clump_count()
	assert_true(n > 1500, "a meadow is full of clumps (got %d)" % n)
	# budget: blades x triangles stays inside what a phone draws
	var tris := g._mesh.get_faces().size() / 3
	assert_true(n * tris < 1_200_000, "grass stays inside its triangle budget (%d)" % (n * tris))
	var at := rj.player.global_position
	for p: Vector3 in _clumps(g):
		var d := Vector2(p.x, p.z).distance_to(Vector2(at.x, at.z))
		if d > g._radius + RojanGrass.CELL * 1.5:
			assert_true(false, "clump %.0f m out is past the grass's reach" % d)
			return


func test_grass_keeps_off_roads_places_river_and_buildings() -> void:
	await _load()
	var g := rj.grass
	# grow a cell field at every place, so the checks see built ground
	var bad := 0
	var seen := 0
	for id: String in RojanTerrain.PLACES:
		g.build_all_now(rj.terrain.ground(RojanTerrain.PLACES[id].at))
		for p: Vector3 in _clumps(g):
			var q := Vector2(p.x, p.z)
			seen += 1
			if rj.terrain.road_distance(q) < RojanTerrain.ROAD_HALF + 1.0:
				bad += 1
			elif rj.terrain.turf_share(q) <= 0.0:
				bad += 1
			elif rj.terrain.river_distance(q) < 8.0:
				bad += 1
			else:
				for k: Array in rj.settlements.clear:
					if RojanGrass.on_ground_of(k, q):
						bad += 1
						break
	assert_true(seen > 0, "some grass grew round the places")
	assert_eq(bad, 0, "no clump on a road, a place, the river or a building")


func test_grass_grows_the_same_way_and_follows_the_player() -> void:
	await _load()
	var g := rj.grass
	var c := Vector2i(floori(rj.player.global_position.x / RojanGrass.CELL), floori(rj.player.global_position.z / RojanGrass.CELL))
	assert_true(g.cells.has(c), "the player's own cell has grass")
	var first: int = (g.cells[c] as MultiMeshInstance3D).multimesh.instance_count
	# walk far away: the old cells go, new ones grow
	var far := rj.terrain.ground(Vector2(rj.player.global_position.x + 300.0, rj.player.global_position.z))
	g.build_all_now(far)
	assert_false(g.cells.has(c), "cells left behind are dropped")
	var fc := Vector2i(floori(far.x / RojanGrass.CELL), floori(far.z / RojanGrass.CELL))
	assert_true(g.cells.has(fc), "the new ground has its cells")
	# come back: the same cell grows the same clumps
	g.build_all_now(rj.player.global_position)
	await frames(1)
	assert_eq((g.cells[c] as MultiMeshInstance3D).multimesh.instance_count, first, "the same ground grows the same grass")


func test_clump_mesh_is_blades() -> void:
	var m := RojanGrass.clump_mesh(RojanGrass.BLADES, 7)
	var tris := m.get_faces().size() / 3
	assert_eq(tris, RojanGrass.BLADES * 5, "five triangles a blade")
	var a := m.get_aabb()
	assert_true(a.size.y > 0.3 and a.size.y < 1.0, "blades are knee-low (%.2f m)" % a.size.y)


func test_tuft_mesh_is_a_few_light_cards() -> void:
	var m := RojanGrass.tuft_mesh(3, 2, Vector2(0.62, 0.36))
	assert_eq(m.get_faces().size() / 3, 12, "three cards of two rows")
	var a := m.get_aabb()
	assert_between(a.size.y, 0.3, 0.4, "a tuft is as high as asked")
	assert_between(a.position.y, -0.01, 0.01, "and stands on its root")


func test_tufts_stand_on_the_ground() -> void:
	await _load()
	var g := rj.grass
	for at: Vector2 in [Vector2(-1418, -580), Vector2(-1312, -440)]:
		g.build_all_now(rj.terrain.ground(at))
		var worst := 0.0
		for p: Vector3 in _clumps(g) + _clumps(g.meadow):
			worst = maxf(worst, absf(p.y - rj.terrain.height(p.x, p.z)))
		assert_true(worst < 0.05, "no tuft floats or is buried at %s (worst %.2f m)" % [at, worst])


func test_forest_floor_grows_only_in_the_slice() -> void:
	await _load()
	var g := rj.grass
	var deep: Vector2 = RojanForest.STANDS[1][0]
	assert_true(RojanForest.in_slice(deep), "the slice's wood")
	assert_true(g._floor_at(deep, 0.1) > 0.5, "ferns and litter where the canopy shades the turf out")
	assert_eq(g._floor_at(deep, 0.9), 0.0, "with bare ground between them")
	assert_eq(g._floor_at(Vector2(-600.0, 700.0), 0.1), 0.0, "none on an open meadow")
	assert_eq(g.meadow._floor_at(deep, 0.1), 0.0, "and none from the tall meadow grass")
	# the floor's plants keep off the footpath and the road as the turf does
	g.build_all_now(rj.terrain.ground(deep))
	for p: Vector3 in _clumps(g):
		var q := Vector2(p.x, p.z)
		if RojanTrails.distance(q) < 0.6 or rj.terrain.road_distance(q) < RojanTerrain.ROAD_HALF + 1.0:
			assert_true(false, "a tuft on the path at %s" % q)
			return


func test_fallen_branches_lie_only_in_the_slice() -> void:
	await _load()
	assert_eq(RojanScatter.KINDS.keys().slice(-4), ["branch", "log", "verge", "nettle"], "each placed after what is older, so nothing older moves")
	for w: Array in [[RojanForest.STANDS[1][0], true], [Vector2(-600.0, 700.0), false]]:
		rj.scatter.build_all_now(rj.terrain.ground(w[0]))
		var n := 0
		for cell: Node3D in rj.scatter.cells.values():
			for mi: MultiMeshInstance3D in cell.find_children("*", "MultiMeshInstance3D", true, false):
				if mi.multimesh.mesh.resource_path.contains("dry_branches"):
					n += mi.multimesh.instance_count
		assert_eq(n > 0, w[1], "branches at %s: %d" % [w[0], n])


## The ground was drawn green round every place, with not a blade on it.
func test_grass_thins_out_toward_a_place_not_at_a_line() -> void:
	var t := RojanTerrain.new()
	var c: Vector2 = RojanTerrain.PLACES.river_crossing.at
	assert_eq(t.turf_share(c), 0.0, "beaten ground in the middle")
	var some := t.turf_share(c + Vector2(22.0, 0.0))
	assert_true(some > 0.2 and some < 0.95, "some of it nearer the edge (%.2f)" % some)
	assert_eq(t.turf_share(c + Vector2(40.0, 0.0)), 1.0, "all of it outside")


func test_grass_grows_up_to_a_house_and_not_into_it() -> void:
	# a house 10 x 6 m, turned a quarter: its long side lies along z
	var k := [Vector2(100, 100), 9.0, Vector2(5, 3), PI / 2.0]
	assert_true(RojanGrass.on_ground_of(k, Vector2(100, 104.8)), "under the house")
	assert_false(RojanGrass.on_ground_of(k, Vector2(104.0, 100)), "a metre from its long wall")
	assert_false(RojanGrass.on_ground_of(k, Vector2(100, 106.0)), "a metre from its end")
	assert_true(RojanGrass.on_ground_of([Vector2.ZERO, 3.0], Vector2(2.9, 0)), "a plain circle stays a circle")


func test_the_old_village_street_is_green_to_the_walls() -> void:
	await _load()
	var g := rj.grass
	var at: Vector2 = RojanTerrain.PLACES["old_village"].at
	var near := 0
	var ring := 0
	g.build_all_now(rj.terrain.ground(at + Vector2(0, 40)))
	for p: Vector3 in _clumps(g):
		var q := Vector2(p.x, p.z)
		for k: Array in rj.settlements.clear:
			if k.size() > 2 and q.distance_to(k[0]) < float(k[1]):
				ring += 1
	assert_true(ring > 40, "grass grows in what was a bare ring round each house (%d)" % ring)


## The leaf litter is drawn from above; it once stood upright on the grass
## cards and read as a black star on the ground.
func test_fallen_leaves_lie_on_the_ground() -> void:
	var code := RojanGrass.TUFTS
	var lie := code.find("VERTEX = vec3(UV.x * 0.62 - 0.31, 0.03,")
	assert_true(lie > code.find("VERTEX.x += sway"), "laid flat after everything that lifts or bends a card")
	assert_true(code.rfind("tile > 9.5 && tile < 10.5", lie) > 0, "only the litter")


## From above a sod is turf, not a star (F107): its cards stand apart, no two
## the same way, at the cost of the mound it took the place of.
func test_a_sod_has_no_middle_all_its_blades_come_from() -> void:
	var m := RojanGrass.sod_mesh(6, 1)
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(v.size(), (RojanGrass.mound_mesh(6, 1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), "as many triangles")
	var feet: Array[Vector3] = []
	var ways: Array[float] = []
	for c in 6:
		var a := v[c * 6]
		var b := v[c * 6 + 5]
		feet.append((a + b) * 0.5)
		ways.append(fposmod(atan2(b.z - a.z, b.x - a.x), PI))
	var apart := 0
	for i in 6:
		for j in range(i + 1, 6):
			if feet[i].distance_to(feet[j]) > 0.15:
				apart += 1
	assert_true(apart >= 12, "%d of 15 pairs stand apart" % apart)
	ways.sort()
	assert_true(ways[5] - ways[0] > 1.0, "turned every way")
