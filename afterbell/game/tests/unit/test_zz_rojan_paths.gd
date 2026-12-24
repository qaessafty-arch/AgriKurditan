extends TestCase
## Rojan, S3 ground work and room things (docs/ROJAN_SLICE.md): stone
## paths from the doors to the square, landings with steps in front of
## doors that stand above the ground, a woven rug and a lamp in each house.

var rj: Rojan
var house: Node3D


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	if is_instance_valid(house):
		house.queue_free()
	house = null
	get_tree().paused = false
	await frames(2)


func test_a_path_runs_from_end_to_end_in_even_steps() -> void:
	var a := Vector2(10, 20)
	var b := Vector2(40, -5)
	var s := RojanPaths.stones(a, b, 5)
	assert_true(s.size() >= int(a.distance_to(b) / RojanPaths.STEP) * 0.8, "most stones are there (got %d)" % s.size())
	assert_true((s[0][0] as Vector2).distance_to(a) < 0.2, "it starts at the door")
	assert_true((s[s.size() - 1][0] as Vector2).distance_to(b) < 0.2, "it ends at the square")
	for i in range(1, s.size()):
		var gap := (s[i][0] as Vector2).distance_to(s[i - 1][0])
		assert_true(gap < RojanPaths.STEP * 3.0, "no long break in the path (%.2f m)" % gap)
	assert_eq(RojanPaths.stones(a, b, 5), s, "the same seed lays the same path")
	assert_true(RojanPaths.stones(a, a + Vector2(0.3, 0), 5).is_empty(), "no path where the door is at the square")


func test_a_house_has_a_rug_and_a_lamp_and_a_ruin_has_neither() -> void:
	house = RojanHouse.build("stone", 6.0, 5.0, 3.0, 11, "hall")
	add_child(house)
	var mesh: ArrayMesh = (house.get_node("Rug") as MeshInstance3D).mesh
	var rug := false
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) in [RojanSurfaces.material("carpet"), RojanSurfaces.material("carpet2")]:
			rug = true
	assert_true(rug, "the room has a rug")
	var img := RojanSurfaces.carpet_image(RojanSurfaces.CARPETS["carpet"])
	assert_eq(img.get_size(), Vector2i(64, 96), "one rug texture")
	assert_true(img.get_pixel(1, 1) != img.get_pixel(32, 48), "the border differs from the field")
	if Settings.quality_at_least("medium"):
		var lamp := house.get_node_or_null("Lamp") as OmniLight3D
		assert_true(lamp != null, "the house has a lamp")
		assert_eq(lamp.light_cull_mask, RojanHouse.LIGHT_LAYER, "the lamp lights the houses only")
		assert_true(absf(lamp.position.x) < 3.0 and absf(lamp.position.z) < 2.5 and lamp.position.y < 3.0, "the lamp is inside")
		assert_false(lamp.shadow_enabled, "no shadow cost")
	house.queue_free()
	house = RojanHouse.build("ruin", 6.0, 5.0, 3.0, 11, "hall")
	add_child(house)
	assert_true(house.get_node_or_null("Lamp") == null, "a ruin has no lamp")


func test_village_paths_and_landings_in_the_world() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)
	var s := rj.settlements
	var paths := s.get_node_or_null("Paths_old_village")
	assert_true(paths != null, "the village has paths")
	assert_true(int(paths.get_meta("stones")) >= 100, "the paths have stones (got %d)" % int(paths.get_meta("stones")))
	for id: String in RojanSettlements.HAMLET_IDS:
		assert_true(s.get_node_or_null("Paths_" + id) != null, "%s has paths" % id)
	# every lived-in door that stands above the ground can be stepped up to:
	# just in front of the door there is something to stand on near the sill
	var space := rj.get_world_3d().direct_space_state
	var checked := 0
	for hs in s.buildings:
		var k: String = hs.get_meta("kind", "")
		if (k != "stone" and k != "plaster") or hs.has_meta("gate"):
			continue
		var face := hs.rotation.y
		var fwd := Vector2(sin(face), cos(face))
		var door3: Vector3 = hs.transform * (hs.get_meta("door") as Vector3)
		var out := Vector2(door3.x, door3.z) + fwd * RojanPaths.LANDING
		var sill := hs.position.y
		if sill - rj.terrain.height(out.x, out.y) < 0.4:
			continue
		var p := Vector2(door3.x, door3.z) + fwd * 0.8
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, sill + 1.5, p.y), Vector3(p.x, sill - 3.0, p.y))
		var hit := space.intersect_ray(q)
		assert_false(hit.is_empty(), "%s: ground in front of the door" % hs.name)
		if not hit.is_empty():
			assert_true(absf((hit.position as Vector3).y - sill) < 0.3, "%s: a landing at the sill (%.2f vs %.2f)" % [hs.name, (hit.position as Vector3).y, sill])
		checked += 1
	print("  doors above the ground checked: %d" % checked)
