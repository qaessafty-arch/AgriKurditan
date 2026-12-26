extends TestCase
## Rojan, Stage 5a (docs/ROJAN.md): the map's places are built up with
## houses, a stone fort, a base and camps. Every house stands off the roads
## and clear of the soldiers' posts; houses are solid; the fort has its four
## towers and the stronghold's snipers stand on them; the rocks and bushes
## keep out of what was built; the power line runs from the base.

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
	await physics_frames(30)


func test_places_are_built_up() -> void:
	await _load()
	var s := rj.settlements
	assert_true(s.buildings.size() >= 40, "at least 40 houses, huts and ruins (got %d)" % s.buildings.size())
	assert_true(s.props.size() >= 120, "at least 120 props (got %d)" % s.props.size())
	assert_true(s.fort != null, "the stronghold has a fort")
	# a building near the village, the base, the checkpoint and the outpost
	for id in ["old_village", "peshmerga_base", "valley_checkpoint", "militia_outpost"]:
		if not RojanTerrain.PLACES.has(id):
			continue
		var c: Vector2 = RojanTerrain.PLACES[id].at
		var near := 0
		for b in s.buildings:
			if Vector2(b.position.x, b.position.z).distance_to(c) < 160.0:
				near += 1
		assert_true(near >= 1, "%s has buildings (got %d)" % [id, near])


func test_houses_stay_off_roads_and_posts() -> void:
	await _load()
	var s := rj.settlements
	for b in s.buildings:
		var p := Vector2(b.position.x, b.position.z)
		assert_true(rj.terrain.road_distance(p) > 3.0, "%s stands off the road (%.1f m)" % [b.name, rj.terrain.road_distance(p)])
		for so in rj.forces.soldiers:
			if so.place == "militia_stronghold":
				continue
			var d := Vector2(so.post.x, so.post.z).distance_to(p)
			assert_true(d > 2.5, "%s is clear of %s's post (%.1f m)" % [b.name, so.name, d])


func test_houses_are_solid() -> void:
	await _load()
	var s := rj.settlements
	var b: Node3D = null
	for x in s.buildings:
		if x.get_meta("kind", "") != "ruin":
			b = x
			break
	assert_true(b != null, "a whole house to test")
	var bodies := b.find_children("*", "StaticBody3D", true, false)
	assert_true(bodies.size() >= 1, "%s has a collision body" % b.name)
	rj.chunks.build_all_now(b.global_position)
	await physics_frames(4)
	var space := rj.get_world_3d().direct_space_state
	var from := b.global_position + Vector3.UP * 30.0
	var q := PhysicsRayQueryParameters3D.create(from, b.global_position + Vector3.DOWN * 5.0, 1)
	var hit := space.intersect_ray(q)
	assert_true(not hit.is_empty(), "a ray from above hits something")
	assert_true(hit.position.y > b.global_position.y + 1.0, "it hits the roof, not the floor (%.1f over the sill)" % (hit.position.y - b.global_position.y))


func test_fort_towers_hold_the_snipers() -> void:
	await _load()
	await physics_frames(10)
	var s := rj.settlements
	assert_eq(s.towers.size(), 4, "four towers")
	var on := 0
	for so in rj.forces.soldiers:
		if so.place == "militia_stronghold" and so.role == "sniper":
			assert_true(so.ground_offset > 5.0, "%s stands up on a tower (%.1f m)" % [so.name, so.ground_offset])
			on += 1
	assert_true(on >= 1, "the stronghold has snipers on its towers")


func test_scatter_keeps_clear_of_buildings() -> void:
	await _load()
	var s := rj.settlements
	assert_true(rj.scatter.keep_clear.size() == s.clear.size(), "scatter shares the settlements' clear list")
	await rj.scatter.build_all_now(s.buildings[0].position)
	var near := s.buildings.filter(func(b: Node3D) -> bool: return b.position.distance_to(s.buildings[0].position) < 80.0 and b.has_meta("size"))
	var seen := 0
	for c: Node3D in rj.scatter.cells.values():
		for q: Vector3 in c.get_meta("spots"):
			seen += 1
			for b: Node3D in near:
				var size: Vector3 = b.get_meta("size")
				var at := b.to_local(q)
				assert_false(absf(at.x) < size.x * 0.5 and absf(at.z) < size.y * 0.5, "nothing grows or lies in %s" % b.name)
	assert_true(seen > 100 and near.size() > 2, "there is growth round the houses (%d by %d)" % [seen, near.size()])


func test_power_line_from_base() -> void:
	await _load()
	var poles := 0
	for mmi in rj.settlements.poles:
		if mmi.multimesh.mesh.resource_path.contains("electricity_poles"):
			poles += mmi.multimesh.instance_count
	assert_true(poles >= 5, "poles along the road from the base (got %d)" % poles)


func test_river_has_water() -> void:
	await _load()
	var rv := rj.river
	assert_true(rv.pieces.size() >= 10, "the river is laid in pieces (got %d)" % rv.pieces.size())
	assert_true(rv.length > 3000.0, "most of the river has water (%.0f m)" % rv.length)
	var at := Vector2(-260.0, 120.0)
	var w := rv.surface_at(at)
	assert_true(not is_nan(w), "a point on the river has a surface")
	assert_between(w - rj.terrain.height(at.x, at.y), 0.3, 1.5, "the water stands in its carved bed, wading deep")
	assert_true(is_nan(rv.surface_at(at + Vector2(0, 60))), "60 m off the river is dry")
	assert_true(rj.player.get_parent() != null and rv.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"the water has no collision: it is waded through")


func test_minimap_is_rojans() -> void:
	await _load()
	var m := rj.hud.minimap
	assert_true(m is RojanMinimap, "the HUD's corner map is Rojan's")
	assert_true(m.visible, "it is shown")
	assert_true((m as RojanMinimap).land.get_width() == RojanMinimap.GRID, "the land picture is baked")
	await physics_frames(2)
	var p := Vector2(rj.player.global_position.x, rj.player.global_position.z)
	assert_true(m.player_pos.distance_to(p) < 1.0, "it follows the player")
	var base: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	assert_true(m.to_map(p).distance_to(m.size * 0.5) < 0.5, "the player is at its centre")
	assert_true(m.to_map(base + Vector2(RojanMinimap.MAP_RANGE, 0)).x > m.to_map(base).x, "east is to the right")


func test_things_by_the_doors_leave_the_doorway_free() -> void:
	await _load()
	var things := 0
	for hs: Node3D in rj.settlements.buildings:
		if not hs.has_meta("door"):
			continue
		var door: Vector3 = hs.get_meta("door")
		for n in hs.get_children():
			if not RojanDoorstep.paths().any(func(p: String) -> bool: return p.get_file().begins_with(str(n.name))):
				continue
			things += 1
			var q: Vector3 = (n as Node3D).position
			assert_true(absf(q.x - door.x) > 0.8, "%s is beside the door of %s" % [n.name, hs.name])
			assert_true(q.z > door.z, "and outside")
	assert_true(things > 40, "the villages have things at their doors (%d)" % things)
