extends TestCase
## The long family 4x4 (asked for by players): its own shape with no name on
## it, three rows of seats inside, driven, damaged and shared as the others are.

var floor_body: StaticBody3D
var c: Offroader
var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	RideMount.terrain = null
	RideMount.surface_of = Callable()
	floor_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(cs)
	add_child(floor_body)
	c = Car.make("wagon") as Offroader
	add_child(c)
	c.global_position = Vector3(0, 0.75, 0)
	p = Player.new()
	add_child(p)
	p.global_position = Vector3(-1.9, 0.1, -0.1)
	await physics_frames(60)


func after_each() -> void:
	for n: Node in [p, c, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _sit() -> void:
	assert_true(p.enter_vehicle(c), "the driver gets in")
	await physics_frames(100)
	assert_true(c.drive.running, "and the engine starts")


func test_it_stands_level_and_is_longer_than_the_off_roader() -> void:
	assert_near(c.global_position.y, c.ride, 0.06, "at its height")
	assert_true(c.global_basis.y.y > 0.999, "level")
	for w in c.wheels:
		assert_true(w.is_in_contact(), "every wheel on the ground")
	var long := {}
	var tris := 0
	for kind: String in ["wagon", "offroader"]:
		var m := (load(Offroader.DIR % [kind, kind]) as PackedScene).instantiate() as Node3D
		var b := (m.find_child("Body", true, false) as MeshInstance3D).mesh.get_aabb()
		long[kind] = b.size
		m.free()
	assert_true(long.wagon.z > long.offroader.z + 0.3, "%.2f m long, the off-roader %.2f" % [long.wagon.z, long.offroader.z])
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	assert_true(tris < 60000, "%d triangles with its wheels" % tris)
	assert_true(c._steer != null and c._door[0] != null and c._door[1] != null, "its wheel and door are its own")


func test_it_carries_no_makers_name() -> void:
	for text: String in [str(Car.KINDS.wagon.name), FileAccess.get_file_as_string("res://assets/vehicles/wagon/SOURCE.txt")]:
		for word: String in ["nissan", "patrol"]:
			assert_false(text.to_lower().contains(word), word)


func test_it_drives_stops_and_keeps_its_wheels_down_in_a_turn() -> void:
	await _sit()
	assert_eq(c.hud_state(0.0).title, "Family 4x4")
	p.move_override = Vector2(0, -1)
	await physics_frames(360)
	assert_true(c.forward_speed() > 12.0, "it gathers way (%.1f m/s)" % c.forward_speed())
	p.move_override = Vector2(1, -1).normalized()
	var least := 1.0
	for i in 240:
		await physics_frames(1)
		least = minf(least, c.global_basis.y.y)
	assert_true(least > 0.9, "leans no further than %.2f" % least)
	p.move_override = Vector2(0, 1)
	var from := c.global_position
	for i in 420:
		await physics_frames(1)
		if c.forward_speed() < 0.7:
			break
	assert_true(c.forward_speed() < 0.7 and c.global_position.distance_to(from) < 45.0, "stops in %.0f m" % c.global_position.distance_to(from))


func test_it_climbs_the_steepest_road_there_is() -> void:
	await _sit()
	c.freeze = true
	floor_body.global_rotation.x = atan(0.62)
	c.global_transform = Transform3D(Basis(Vector3.RIGHT, atan(0.62)), Vector3(0, 0.9, 0))
	c.linear_velocity = Vector3.ZERO
	await physics_frames(3)
	c.freeze = false
	p.move_override = Vector2(0, -1)
	await physics_frames(360)
	assert_true(c.global_position.y > 2.5, "it climbs (%.1f m up)" % c.global_position.y)


func test_its_solid_shape_is_its_drawn_one() -> void:
	var space := c.get_world_3d().direct_space_state
	for at: Array in [[Vector3(0, 0, 1.2), 1.94, "the roof"], [Vector3(0, 0, -1.6), 1.18, "the bonnet"]]:
		var top: Vector3 = Vector3(at[0].x, 4.0, at[0].z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 4.0))
		assert_eq(hit.get("collider"), c, at[2])
		assert_near((hit.position as Vector3).y, at[1], 0.12, at[2])
	for z: float in [-3.4, 3.6]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 4, z), Vector3(0, 0.3, z)))
		assert_true(hit.get("collider") != c, "nothing beyond its ends")


func test_four_sit_inside_and_friends_see_it() -> void:
	for n in 4:
		var at := c.global_transform.affine_inverse() * c.place(n).origin
		assert_true(absf(at.x) < 0.6 and at.z > -0.5 and at.z < 1.6, "place %d within the cabin (%s)" % [n, at])
		assert_true(c.in_cab(n), "place %d has a seat" % n)
	assert_true(RemoteRide.fits("wagon", "drive") and not RemoteRide.fits("wagon", "air"), "co-op knows it")
	assert_false(RemoteRide.fits("wagon2", "drive"), "and nothing it was not told of")


func test_a_save_from_before_it_still_loads_and_a_bad_one_does_not() -> void:
	assert_eq(RojanRides.parse({"pickup": [1.0, 2.0, 3.0, 0.0, 1.0]}).keys(), ["pickup"], "an older save, without it")
	assert_true(RojanRides.parse({"wagon": [1.0, 2.0, 3.0, 0.0, 0.5]}) is Dictionary, "with it")
	for bad: Variant in [[1.0, 2.0], "here", [INF, 0.0, 0.0, 0.0, 1.0], [1.0, 2.0, 3.0, 0.0, 7.0]]:
		assert_eq(RojanRides.parse({"wagon": bad}), null, "refused: %s" % [bad])
