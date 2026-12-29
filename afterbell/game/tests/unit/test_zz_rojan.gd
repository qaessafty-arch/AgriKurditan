extends TestCase
## The Rojan map (Stage 1, docs/ROJAN.md): the land is the same every time
## and stays inside its square; the places are level; the sides are where
## the plan puts them; the streamed ground is solid where it is drawn; the
## scatter stays inside its budget; the scene loads from the title menu's
## item and can be walked and driven across a chunk's edge; and every
## asset it uses carries its source and a CC0 licence.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func test_the_land_is_the_same_every_time_and_inside_bounds() -> void:
	var a := RojanTerrain.new()
	var b := RojanTerrain.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 200:
		var x := rng.randf_range(-RojanTerrain.HALF, RojanTerrain.HALF)
		var z := rng.randf_range(-RojanTerrain.HALF, RojanTerrain.HALF)
		var h := a.height(x, z)
		assert_eq(h, b.height(x, z), "same height at %d,%d" % [x, z])
		assert_between(h, 3.9, 1600.0, "height in range at %d,%d" % [x, z])
	assert_eq(RojanTerrain.SIZE, 6144.0, "6 x 6 km (F113)")


func test_the_edge_is_mountains_not_a_drop() -> void:
	var t := RojanTerrain.new()
	for p: Vector2 in [Vector2(-3060, 0), Vector2(3060, 300), Vector2(0, -3060), Vector2(-500, 3060), Vector2(-2900, 2900)]:
		assert_true(t.height(p.x, p.y) > 250.0, "the border at %s is high ground" % p)


func test_places_are_level_and_on_their_side() -> void:
	var t := RojanTerrain.new()
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var c: Vector2 = pl.at
		var r: float = pl.radius
		var h0 := t.height(c.x, c.y)
		for a in 8:
			var q := c + Vector2.from_angle(a * TAU / 8.0) * r * 0.9
			assert_near(t.height(q.x, q.y), h0, 0.5, "%s is level" % id)
		assert_eq(t.place_at(c), id, "%s is found at its centre" % id)
		assert_true(t.inside(c, 400.0), "%s is inside the walls" % id)
		if pl.side != "contested":
			assert_eq(t.side_at(c), pl.side, "%s lies in %s ground" % [id, pl.side])


func test_the_sides_are_where_the_plan_puts_them() -> void:
	var t := RojanTerrain.new()
	assert_eq(t.side_at(Vector2(-1500, 1200)), "peshmerga", "south-west: Peshmerga")
	assert_eq(t.side_at(Vector2(1400, -1300)), "militia", "north-east: Varn Militia")
	assert_eq(t.side_at(Vector2(1100, 1200)), "wild", "south-east: hunting grounds")
	assert_eq(t.side_at(RojanTerrain.PLACES.river_crossing.at), "contested", "the river crossing is contested")


func test_roads_join_the_places_and_are_level_across() -> void:
	var t := RojanTerrain.new()
	for id: String in ["peshmerga_base", "valley_checkpoint", "river_crossing", "militia_outpost", "militia_stronghold"]:
		assert_true(t.road_distance(RojanTerrain.PLACES[id].at) < 1.0, "the main road reaches %s" % id)
	# across the road, halfway along a stretch, both edges stand level
	var a: Vector2 = RojanTerrain.ROADS[0][1]
	var b: Vector2 = RojanTerrain.PLACES.valley_checkpoint.at
	var mid := (a + b) * 0.5
	var across := (b - a).normalized().orthogonal()
	var l := mid + across * 2.5
	var r := mid - across * 2.5
	assert_near(t.height(l.x, l.y), t.height(r.x, r.y), 0.3, "the road is level across")


## Every road can be walked: never steeper than a player can climb, along it
## or across, but for a step or two (B24).
func test_every_road_can_be_walked() -> void:
	var t := RojanTerrain.new()
	for s: Array in t._road_segments:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var steep := 0
		var n := int(a.distance_to(b) / 3.0)
		for i in n:
			var p := a.lerp(b, float(i) / n)
			if t.river_distance(p) < 14.0:
				continue   # a ford's banks are the river's (B25)
			var g := Vector2(t.height(p.x + 1.0, p.y) - t.height(p.x - 1.0, p.y), t.height(p.x, p.y + 1.0) - t.height(p.x, p.y - 1.0)) * 0.5
			steep += int(g.length() > 0.9)
		assert_true(steep <= 1, "%s to %s: %d of %d too steep" % [a, b, steep, n])


func test_chunks_settle_and_the_ground_is_solid_where_it_is_drawn() -> void:
	var t := RojanTerrain.new()
	var ch := RojanChunks.new().setup(t, Rojan.terrain_material(t))
	add_child(ch)
	var at := t.place_point("valley_checkpoint")
	ch.build_all_now(at)
	assert_eq(ch.chunks.size(), RojanChunks.COUNT * RojanChunks.COUNT, "every chunk drawn")
	assert_true(ch.settled(), "nothing left pending")
	await physics_frames(2)
	var space := ch.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 24:
		# collision reaches at least a chunk beyond the one underfoot
		var x := at.x + rng.randf_range(-240, 240)
		var z := at.z + rng.randf_range(-240, 240)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 2000, z), Vector3(x, -100, z))
		var hit := space.intersect_ray(q)
		assert_false(hit.is_empty(), "solid ground under %d,%d" % [x, z])
		if not hit.is_empty():
			assert_near(hit.position.y, ch.ground_height(x, z), 0.05, "collision matches the drawn ground")
			assert_near(hit.position.y, t.height(x, z), 1.5, "and the land's own height")
	ch.queue_free()


func test_far_chunks_are_coarse_and_near_ones_fine() -> void:
	assert_eq(RojanChunks.step_for(0), 4.0, "under the feet: 4 m")
	assert_eq(RojanChunks.step_for(1), 4.0, "next ring: 4 m")
	assert_eq(RojanChunks.step_for(2), 8.0, "then 8 m")
	assert_eq(RojanChunks.step_for(6), 32.0, "the horizon: 32 m")


func test_the_scatter_is_seeded_and_inside_its_budget() -> void:
	var t := RojanTerrain.new()
	var a := RojanScatter.new().setup(t)
	var b := RojanScatter.new().setup(t)
	add_child(a)
	add_child(b)
	var at := t.ground(Vector2(-700, 600))
	a.build_all_now(at)
	b.build_all_now(at)
	var n := a.instance_count()
	assert_eq(n, b.instance_count(), "the same spot holds the same rocks and plants")
	assert_true(n > 300, "the land is not bare (%d)" % n)
	assert_true(n < 12000, "within a phone's budget (%d)" % n)
	assert_false((a.meshes.boulder as Array).is_empty(), "the boulder scans load")
	# nothing is placed on a road or in a place (the spots each cell keeps:
	# a headless run cannot read MultiMesh transforms back)
	var spots := 0
	var beside := 0
	var weeds := 0
	for c: Vector2i in a.cells:
		for m in (a.cells[c] as Node3D).get_children():
			if m is MultiMeshInstance3D and m.name.begins_with("verge"):
				weeds += (m as MultiMeshInstance3D).multimesh.instance_count
		for p: Vector3 in (a.cells[c] as Node3D).get_meta("spots"):
			var q := Vector2(p.x, p.z)
			var off := t.road_distance(q)
			assert_true(off >= RojanScatter.VERGE.x and RojanScatter.VERGE.x > RojanTerrain.ROAD_HALF, "nothing on a road")
			beside += 1 if off < RojanScatter.VERGE.y else 0
			assert_eq(t.place_at(q), "", "nothing in a place")
			spots += 1
		var lain := (a.cells[c] as Node3D).get_node_or_null("Stones") as MultiMeshInstance3D
		if lain:   # the small stones, held to their own rules (test_zz_rojan_scenery)
			n -= lain.multimesh.instance_count
	assert_eq(spots, n, "a spot for every instance")
	assert_true(weeds > 0, "weeds grow beside the roads")
	assert_eq(beside, weeds, "and nothing but those weeds is that near one")
	a.queue_free()
	b.queue_free()


func test_leaves_without_an_alpha_map_are_left_out() -> void:
	var t := RojanTerrain.new()
	var sc := RojanScatter.new().setup(t)
	for kind: String in RojanScatter.LEAFY:
		for m: Mesh in sc.meshes[kind]:
			assert_true(RojanScatter._cut_out(m), "%s: only meshes with cut-out leaves" % kind)
	sc.free()


func test_the_title_menu_opens_rojan() -> void:
	var items := TitleScreen.menu_items()
	assert_true(items.has("rojan"), "Rojan is on the title screen")
	assert_true(ResourceLoader.exists(Rojan.SCENE_PATH), "its scene exists")


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)


func test_the_scene_starts_at_the_peshmerga_base() -> void:
	await _load()
	var base: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	var p := rj.player.global_position
	assert_true(Vector2(p.x, p.z).distance_to(base) < 60.0, "the player starts at the base")
	assert_near(p.y, rj.terrain.height(p.x, p.z), 0.6, "standing on the ground")
	assert_eq(rj.side, "peshmerga", "in Peshmerga ground")
	assert_true(rj.car != null and rj.car.is_inside_tree(), "a car waits at the base")
	assert_true(rj.rig.camera.far >= 5000.0, "the far mountains are in view")


func test_walking_over_a_chunk_edge_keeps_the_feet_on_the_ground() -> void:
	await _load()
	# the nearest chunk edge west of the base, walked across from 6 m east of it
	var pl := rj.player
	var edge_x: float = floor((pl.global_position.x + RojanTerrain.HALF) / RojanChunks.CHUNK) * RojanChunks.CHUNK - RojanTerrain.HALF
	var z := pl.global_position.z
	pl.teleport_to(rj.terrain.ground(Vector2(edge_x + 6.0, z)) + Vector3.UP * 0.2)
	pl.facing = Vector3(-1, 0, 0)
	rj.rig.yaw = PI * 0.5
	await physics_frames(10)
	pl.move_override = Vector2(0, -1)
	await physics_frames(240)
	pl.move_override = Vector2.INF
	var p := pl.global_position
	assert_true(p.x < edge_x - 3.0, "walked over the edge (%.1f vs %.1f)" % [p.x, edge_x])
	assert_near(p.y, rj.terrain.height(p.x, p.z), 0.8, "still on the ground")


func test_driving_keeps_the_ground_streaming_under_the_car() -> void:
	await _load()
	var car := rj.car
	rj.player.teleport_to(car.global_transform * Vector3(-2.0, 0, -0.2))
	await physics_frames(2)
	assert_true(rj.player.enter_vehicle(car), "the driver gets in")
	rj.player.move_override = Vector2(0, -1)
	await physics_frames(360)
	rj.player.move_override = Vector2.INF
	var p := car.global_position
	assert_true(Vector2(p.x, p.z).distance_to(Vector2(rj.terrain.place_point("peshmerga_base").x, rj.terrain.place_point("peshmerga_base").z)) > 20.0, "the car moved off")
	assert_near(p.y, rj.terrain.height(p.x, p.z), 2.0, "on the ground, not through it")
	assert_eq(rj.chunks.focus, car, "the ground streams round the car")
	rj.player.exit_vehicle()


func test_every_asset_has_a_source_and_a_cc0_licence() -> void:
	var root := "res://assets/rojan"
	var n := 0
	for kind in DirAccess.get_directories_at(root):
		for asset in DirAccess.get_directories_at(root + "/" + kind):
			var src := "%s/%s/%s/SOURCE.txt" % [root, kind, asset]
			assert_true(FileAccess.file_exists(src), "%s has SOURCE.txt" % asset)
			var text := FileAccess.get_file_as_string(src)
			n += 1
			if text.contains("Modelled for this game"):
				# the project's own work: how it was made stands in for a page
				assert_true(text.contains("tools/gun_models") and text.contains("the project's own"), "%s says how it was made and whose it is" % asset)
				continue
			if text.contains("Taken in this game"):
				assert_true(text.contains("tools/look_tour.sh") and text.contains("the project's own"), "%s says how it was taken and whose it is" % asset)
				continue
			assert_true(text.contains("CC0 1.0"), "%s is CC0" % asset)
			if text.contains("this project's own script"):
				# drawn, not downloaded: the script stands in for a page, and must be there
				var script := "tools/assets/build_%s.py" % asset
				assert_true(text.contains(script) and FileAccess.file_exists(ProjectSettings.globalize_path("res://") + "../" + script), "%s names the script that draws it" % asset)
				continue
			var page: String = {"animals": "opengameart.org/content/", "painted": "https://quaternius.com"}[kind] if kind in ["animals", "painted"] else "polyhaven.com/a/" + asset
			assert_true(text.contains(page), "%s names its page" % asset)
	assert_true(n >= 20, "the assets are all accounted for (%d)" % n)
