extends TestCase
## BlinkSolver against hand-built geometry.

var space: PhysicsDirectSpaceState3D


func before_each() -> void:
	await physics_frames(1)


func _solve(from: Vector3, dir: Vector3) -> Dictionary:
	await physics_frames(2)
	var s := BlinkSolver.new(get_viewport().world_3d.direct_space_state, 1)
	return s.solve(from, dir, Blink.RANGE)


func test_open_ground_full_range() -> void:
	TestWorld.floor(self)
	var r: Dictionary = await _solve(Vector3(0, 0, 5), Vector3.FORWARD)
	assert_true(r.ok, "should succeed: %s" % r.get("reason", ""))
	assert_between(r.distance, Blink.RANGE - 0.5, Blink.RANGE, "distance")


func test_wall_stops_blink_in_front() -> void:
	TestWorld.floor(self)
	TestWorld.box(self, Vector3(0, 2, 1), Vector3(10, 4, 0.4))   # wall 4 m ahead
	var r: Dictionary = await _solve(Vector3(0, 0, 5), Vector3.FORWARD)
	assert_true(r.ok)
	assert_true(r.position.z > 1.2 + 0.25, "never passes through the wall (z=%.2f)" % r.position.z)


func test_gap_falls_back_to_nearest_ground() -> void:
	# ground 0..-3, then a chasm; must land before the chasm
	TestWorld.box(self, Vector3(0, -0.5, 3.5), Vector3(10, 1, 5))   # z 1..6
	var r: Dictionary = await _solve(Vector3(0, 0, 5.5), Vector3.FORWARD)
	assert_true(r.ok)
	assert_true(r.position.z >= 1.0, "stays on ground (z=%.2f)" % r.position.z)


func test_crosses_gap_to_platform() -> void:
	TestWorld.box(self, Vector3(0, -0.5, 4), Vector3(10, 1, 4))     # z 2..6 start ledge
	TestWorld.box(self, Vector3(0, -0.5, -3), Vector3(4, 1, 4))     # z -5..-1 platform
	var r: Dictionary = await _solve(Vector3(0, 0, 3), Vector3.FORWARD)
	assert_true(r.ok)
	assert_true(r.position.z < -1.0, "landed on the far platform (z=%.2f)" % r.position.z)


func test_no_ground_fails() -> void:
	TestWorld.box(self, Vector3(0, -0.5, 0), Vector3(1, 1, 1))
	var r: Dictionary = await _solve(Vector3(0, 0, 0), Vector3.FORWARD)
	assert_false(r.ok, "nothing to land on")


func test_low_ceiling_rejected() -> void:
	TestWorld.floor(self)
	# a slab 1 m above the floor everywhere ahead: capsule cannot fit
	TestWorld.box(self, Vector3(0, 1.3, -6), Vector3(10, 0.4, 8.6))
	var r: Dictionary = await _solve(Vector3(0, 0, 5), Vector3.FORWARD)
	if r.ok:
		assert_true(r.position.z > -1.7 + 0.3, "must not end under the slab (z=%.2f)" % r.position.z)


func test_never_lands_under_water() -> void:
	# a floor that runs from dry land at z>=1 into 3 m deep water ahead
	TestWorld.floor(self)
	var sea := WaterVolume.make(Vector3(0, 1.5, -6), Vector3(20, 3, 14), false)   # z -13..1, surface y=3
	add_child(sea)
	await physics_frames(2)
	var s := BlinkSolver.new(get_viewport().world_3d.direct_space_state, 1)
	s.waters = [sea]
	var r: Dictionary = s.solve(Vector3(0, 0, 5), Vector3.FORWARD, Blink.RANGE)
	assert_true(r.ok, "blinks as far as the shore: %s" % r.get("reason", ""))
	assert_true(r.position.z >= 1.0, "stops on dry land, not on the seabed (z=%.2f)" % r.position.z)
	# from the shore straight out to sea there is nowhere to land
	var r2: Dictionary = s.solve(Vector3(0, 0, 1.5), Vector3.FORWARD, Blink.RANGE)
	assert_false(r2.ok and r2.position.z < 1.0, "no landing on the seabed")
	sea.queue_free()
