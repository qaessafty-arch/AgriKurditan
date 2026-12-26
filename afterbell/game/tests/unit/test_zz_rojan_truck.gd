extends TestCase
## The cargo truck (F47): it stands on its own bigger wheels, drives, climbs
## and stops with its own engine and weight, seats its people on the seat and
## the benches, and its bed is open.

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
	c = Car.make("truck") as Offroader
	add_child(c)
	c.global_position = Vector3(0, 0.95, 0)
	p = Player.new()
	add_child(p)
	p.global_position = Vector3(-2.1, 0.1, -0.1)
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


func test_it_stands_level_on_its_wheels_within_its_triangles() -> void:
	assert_near(c.global_position.y, c.ride, 0.06, "at its height")
	assert_true(c.global_basis.y.y > 0.999, "level")
	for w in c.wheels:
		assert_true(w.is_in_contact(), "every wheel on the ground")
	var tris := 0
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	assert_true(tris < 75000, "%d triangles with its wheels" % tris)


func test_it_pulls_away_slower_than_the_off_roader_and_stops() -> void:
	await _sit()
	assert_eq(c.hud_state(0.0).title, "Truck")
	p.move_override = Vector2(0, -1)
	await physics_frames(300)
	var v := c.forward_speed()
	assert_between(v, 7.0, 20.0, "gathers way (%.1f m/s)" % v)
	p.move_override = Vector2(0, 1)
	var from := c.global_position
	for i in 420:
		await physics_frames(1)
		if c.forward_speed() < 0.7:
			break
	assert_true(c.forward_speed() < 0.7, "brakes (%.1f m/s)" % c.forward_speed())
	assert_true(c.global_position.distance_to(from) < 45.0, "within %.0f m" % c.global_position.distance_to(from))
	assert_true(c.global_basis.y.y > 0.98, "upright")


func test_it_climbs_the_steepest_road_there_is() -> void:
	await _sit()
	c.freeze = true
	floor_body.global_rotation.x = atan(0.62)      # up ahead, as steep as a road may be
	c.global_transform = Transform3D(Basis(Vector3.RIGHT, atan(0.62)), Vector3(0, 1.1, 0))
	c.linear_velocity = Vector3.ZERO
	await physics_frames(3)
	c.freeze = false
	p.move_override = Vector2(0, -1)
	await physics_frames(360)
	assert_true(c.global_position.y > 2.5, "it climbs (%.1f m up at %.1f m/s)" % [c.global_position.y, c.forward_speed()])


func test_it_does_not_turn_over_in_a_hard_turn() -> void:
	await _sit()
	p.move_override = Vector2(0, -1)
	await physics_frames(420)
	p.move_override = Vector2(1, -1).normalized()
	var least := 1.0
	for i in 240:
		await physics_frames(1)
		least = minf(least, c.global_basis.y.y)
	assert_true(least > 0.9, "leans no further than %.2f" % least)


func test_people_sit_inside_it_and_the_bed_is_open() -> void:
	for n in 4:
		var at := c.global_transform.affine_inverse() * c.place(n).origin
		assert_true(absf(at.x) < 0.9 and at.z > -0.5 and at.z < 3.0, "place %d within it (%s)" % [n, at])
	var space := c.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(c.global_transform * Vector3(0, 3.0, 2.0), c.global_transform * Vector3(0, -0.5, 2.0))
	var hit := space.intersect_ray(q)
	assert_eq(hit.get("collider"), c)
	assert_near((hit.position as Vector3).y, 1.18, 0.12, "the bed's floor, not a lid")
	assert_true(RemoteRide.fits("truck", "drive") and not RemoteRide.fits("truck", "air"), "co-op knows it")
	assert_true(RojanRides.PARKED.has("truck"), "one is parked on the map")
