extends TestCase
## Rojan, outside stairs to the roof (ROJAN_SLICE.md, S3): a house deep
## enough has a flight of solid, low-stepped treads up its side to the roof.
## Checked with physics rays, so the treads are what the player meets.

var house: Node3D


func after_each() -> void:
	if is_instance_valid(house):
		house.queue_free()
	house = null
	await frames(2)


func _hit(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not house.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func test_some_deep_houses_have_a_stair_to_the_roof() -> void:
	var found := 0
	for seed_value in range(1, 25):
		house = RojanHouse.build("stone", 6.0, 6.5, 3.0, seed_value, "hall")
		add_child(house)
		await physics_frames(2)
		if house.has_meta("stair"):
			found += 1
		house.queue_free()
		house = null
		await frames(1)
	assert_true(found >= 3, "several of 24 deep houses get a stair (got %d)" % found)


func test_the_stair_reaches_the_roof_and_is_solid() -> void:
	var checked := 0
	for seed_value in range(1, 25):
		var root := RojanHouse.build("stone", 6.0, 6.5, 3.0, seed_value, "hall")
		if not root.has_meta("stair"):
			root.free()
			continue
		house = root
		add_child(house)
		await physics_frames(4)
		var top: Vector3 = house.get_meta("stair")
		assert_true(top.y >= 3.0 + 0.35, "the top tread is at roof height (%.2f)" % top.y)
		assert_true(_hit(top + Vector3(0, 2.0, 0), top + Vector3(0, -0.2, 0)), "the top tread is solid to stand on")
		var ground := Vector3(top.x, 0.0, top.z + 4.0)
		assert_true(_hit(ground + Vector3(0, 1.0, 0), ground + Vector3(0, -0.5, 0)), "the flight is solid under its middle")
		house.queue_free()
		house = null
		await frames(2)
		checked += 1
	assert_true(checked >= 3, "checked %d stairs" % checked)


func test_stair_steps_are_low_enough_to_climb() -> void:
	assert_true(RojanHouse.STAIR_RISE <= 0.25, "each rise is at most 0.25 m (%.2f)" % RojanHouse.STAIR_RISE)
