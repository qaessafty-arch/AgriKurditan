extends TestCase
## Rojan's off-roader (F47): it changes up and down through its gears, stops,
## goes back, steers less when fast, grips by the ground it stands on, costs
## itself in a crash, floods, opens its door, and keeps Car's own ways.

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
	c = Car.make("offroader") as Offroader
	add_child(c)
	c.global_position = Vector3(0, 0.75, 0)
	p = Player.new()
	add_child(p)
	p.global_position = Vector3(-1.9, 0.1, -0.1)
	await physics_frames(40)


func after_each() -> void:
	Input.action_release(InputActions.SHOOT)
	for n: Node in [p, c, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _sit() -> void:
	assert_true(p.enter_vehicle(c), "the driver gets in")
	await physics_frames(100)
	assert_true(c.drive.running, "and the engine starts")


func test_the_box_changes_up_and_down_and_the_engine_never_overruns() -> void:
	var d := Drivetrain.new()
	assert_eq(d.step(0.016, 1.0, 0.0, false), 0.0, "stopped, it gives nothing")
	d.running = true
	var v := 0.0
	var top := 0.0
	for i in 60 * 30:
		v += (d.step(1.0 / 60.0, 1.0, v, false) - 0.6 * v * v - 300.0) / 1950.0 / 60.0
		top = maxf(top, d.rpm)
	assert_true(d.gear >= 4, "up through the box (gear %d at %.0f m/s)" % [d.gear, v])
	assert_true(top < 4600.0, "within its red line (%.0f)" % top)
	for i in 60 * 40:
		v = maxf(0.0, v - 4.0 / 60.0)
		d.step(1.0 / 60.0, 0.0, v, false)
	assert_eq(d.gear, 1, "and down again")
	assert_true(d.step(1.0, 1.0, 0.0, true) <= 0.0)
	assert_eq(d.gear_name(), "R")
	assert_true(d.step(1.0, 1.0, 0.0, true) < -3000.0, "backwards")


func test_drive_stop_and_go_back() -> void:
	await _sit()
	p.move_override = Vector2(0, -1)
	await physics_frames(360)
	var fast := c.forward_speed()
	assert_true(fast > 14.0, "it gathers way (%.1f m/s)" % fast)
	assert_true(c.drive.gear >= 2)
	p.move_override = Vector2(0, 1)
	var from := c.global_position
	var n := 0
	while c.forward_speed() > 0.7 and n < 400:
		n += 1
		await physics_frames(1)
	var far := c.global_position.distance_to(from)
	assert_between(far, 6.0, 45.0, "stops in %.0f m from %.0f m/s" % [far, fast])
	await physics_frames(120)
	assert_true(c.forward_speed() < -1.5, "then goes back (%.1f)" % c.forward_speed())
	assert_eq(c.drive.gear_name(), "R")
	p.move_override = Vector2.INF
	assert_true(c.global_basis.y.y > 0.98, "level on its wheels")
	assert_eq(c.health, Offroader.HULL, "none the worse")


func test_the_go_button_drives_with_the_stick_left_to_steer() -> void:
	await _sit()
	Input.action_press(InputActions.SHOOT)
	await physics_frames(120)
	assert_true(c.forward_speed() > 3.0, "GO drives (%.1f)" % c.forward_speed())
	assert_false(p.firearm.can_shoot(), "and does not shoot")
	Input.action_release(InputActions.SHOOT)


func test_it_steers_less_when_fast_and_grips_by_the_ground() -> void:
	assert_true(Offroader.steer_limit(0.0) > 0.5)
	assert_true(Offroader.steer_limit(28.0) < 0.1)
	assert_true(Offroader.grip_of(&"road") > Offroader.grip_of(&"dust"))
	assert_true(Offroader.grip_of(&"dust") > Offroader.grip_of(&"mud"))
	assert_true(Offroader.grip_of(&"mud") > Offroader.grip_of(&"snow"))
	assert_true(Offroader.drag_of(&"mud") > Offroader.drag_of(&"road") * 3.0)
	assert_eq(Offroader.grip_of(&"lava"), Offroader.grip_of(&""), "an unknown ground is firm")


func test_a_crash_costs_it_and_a_wreck_will_not_start() -> void:
	var wall := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(20, 4, 1)
	wall.shape = b
	wall.position = Vector3(0, 2, -40)
	floor_body.add_child(wall)
	await _sit()
	p.move_override = Vector2(0, -1)
	await physics_frames(420)
	p.move_override = Vector2.INF
	assert_true(c.knocks > 0, "it hit the wall")
	assert_true(c.health < Offroader.HULL, "and shows it (%.0f)" % c.health)
	c.damage(5000.0)
	await physics_frames(3)
	assert_true(c.dead)
	assert_false(c.drive.running, "it does not run")
	assert_true(p.exit_vehicle(), "but lets its driver out")


func test_the_door_the_lamps_and_the_panel() -> void:
	var said := []
	var hear := func(d: Dictionary) -> void: said.append(d)
	Events.ride_changed.connect(hear)
	p.enter_vehicle(c)
	await physics_frames(20)
	assert_true(absf(c._door[0].rotation.y) > 0.3, "the door stands open")
	await physics_frames(90)
	assert_near(c._door[0].rotation.y, 0.0, 0.02, "and shuts")
	c.set_lamps(true)
	assert_true(c._beam.visible)
	await physics_frames(12)
	var d: Dictionary = said.back()
	for k: String in ["speed", "gear", "health", "chips", "words"]:
		assert_true(d.has(k), "the panel is told of %s" % k)
	assert_true(p.exit_vehicle())
	assert_eq(said.back(), {}, "and is put away")
	assert_false(c.lamps)
	Events.ride_changed.disconnect(hear)


func test_on_its_roof_it_is_set_right() -> void:
	c.global_transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 1.6, 0))
	await physics_frames(360)
	assert_true(c.global_basis.y.y > 0.9, "back on its wheels")


func test_the_pickup_drives_and_looks_as_it_should() -> void:
	c.free()
	c = Car.make("pickup") as Offroader
	add_child(c)
	c.global_position = Vector3(0, 0.75, 0)
	await physics_frames(40)
	assert_eq(c.hud_state(0.0).title, "Pickup")
	c.hurt.flat[2] = true
	c.drive.rpm = c.drive.redline * 0.5
	var told := c.hud_state(10.0)
	assert_near(told.rev, 0.5, 0.01, "the engine's dial")
	assert_true(told.flat[2] and not told.flat[0], "which tyre is flat")
	assert_true(RideHud.dial_end(told.top) >= told.speed)
	c.hurt.flat[2] = false
	assert_true(c._steer != null and c._door[0] != null and c._door[1] != null, "its wheel and door are its own")
	var tris := 0
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	assert_true(tris < 60000, "%d triangles with its wheels" % tris)
	await _sit()
	p.move_override = Vector2(0, -1)
	await physics_frames(240)
	assert_true(c.forward_speed() > 9.0, "it gathers way (%.1f m/s)" % c.forward_speed())
	var seat := c.global_transform.affine_inverse() * p.global_position
	assert_true(absf(seat.x + 0.41) < 0.1, "the driver sits on the left")
