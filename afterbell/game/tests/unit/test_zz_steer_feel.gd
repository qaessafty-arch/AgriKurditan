extends TestCase
## The hands on the wheel (F107): a touch at speed is a touch and not full
## lock, the lock is what the tyres can use, a slide is caught, too much gas
## on loose ground lets the back go, and it stands on a hill by itself.

var ground: StaticBody3D
var c: Offroader


func before_each() -> void:
	RideMount.terrain = null
	RideMount.surface_of = Callable()
	Settings.reset_to_defaults(false)


func after_each() -> void:
	Settings.reset_to_defaults(false)
	if is_instance_valid(c):
		if c.driver:
			c.driver.free()
		c.queue_free()
	if is_instance_valid(ground):
		ground.queue_free()
	await frames(2)


func _on(tilt: float, what: StringName, v: float) -> void:
	ground = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	ground.add_child(cs)
	ground.rotation.x = tilt
	add_child(ground)
	c = Car.make("offroader") as Offroader
	c.bench_ground = what
	add_child(c)
	var b := Basis(Vector3.RIGHT, tilt)
	c.global_transform = Transform3D(b, b * Vector3(0, c.ride + 0.05, 0))
	c.driver = Player.new()
	c._starting = 0.0
	await physics_frames(40)
	c.drive.running = true
	c.drive.gear = 3 if v > 5.0 else 1
	c.linear_velocity = -c.global_basis.z * v


func test_the_lock_is_what_the_tyres_can_use() -> void:
	assert_near(SteerFeel.lock(0.0), SteerFeel.LOCK, 0.001)
	assert_true(SteerFeel.lock(22.0, 2.75, 0.4) < SteerFeel.lock(22.0, 2.75, 1.1), "less on snow")
	var last := INF
	for v in 40:
		assert_true(SteerFeel.lock(v) <= last, "never more when faster")
		last = SteerFeel.lock(v)
	assert_true(SteerFeel.lock(14.0, 2.75, 1.1, 0.62, true) > SteerFeel.lock(14.0) + 0.1, "more to throw it round on the handbrake")


func test_a_touch_is_a_touch() -> void:
	var f := SteerFeel.new()
	for i in 9:
		f.step(1.0 / 60.0, 1.0, 22.0, 0.0, 0.1, true)
	assert_between(f.share, 0.2, 0.4, "0.15 s of a key (%.2f)" % f.share)
	for i in 40:
		f.step(1.0 / 60.0, 1.0, 22.0, 0.0, 0.1, true)
	assert_near(f.share, 1.0, 0.001, "held, all of it")
	for i in 16:
		f.step(1.0 / 60.0, 0.0, 22.0, 0.0, 0.1, true)
	assert_near(f.share, 0.0, 0.001, "and it comes back faster than it went")
	assert_near(SteerFeel.curve(1.0), 1.0, 0.001)
	assert_true(SteerFeel.curve(0.5) < 0.42 and SteerFeel.curve(-0.5) > -0.42, "fine in the middle")


func test_the_hands_steer_into_a_slide() -> void:
	var f := SteerFeel.new()
	for i in 30:
		f.step(1.0 / 60.0, 0.0, 15.0, 0.4, 0.2, true)
	assert_true(f.angle > 0.12, "the way it goes (%.2f)" % f.angle)
	var g := SteerFeel.new()
	for i in 30:
		g.step(1.0 / 60.0, 0.0, 15.0, 0.4, 0.2, false)
	assert_eq(g.angle, 0.0, "not without the help")
	for i in 30:
		f.step(1.0 / 60.0, 0.0, 15.0, 0.02, 0.2, true)
	assert_near(f.angle, 0.0, 0.01, "nothing to catch in an ordinary bend")


func test_a_quick_touch_at_speed_does_not_leave_the_lane() -> void:
	await _on(0.0, &"road", 22.0)
	var x := c.global_position.x
	c.drive_input(0.4, 1.0, false)
	await physics_frames(9)
	c.drive_input(0.4, 0.0, false)
	await physics_frames(150)
	var aside := absf(c.global_position.x - x)
	assert_between(aside, 0.5, 9.0, "%.1f m in 2.5 s (18 before)" % aside)
	assert_true(absf(c.angular_velocity.y) < 0.03, "and it runs straight")


func test_it_stands_on_a_hill() -> void:
	await _on(deg_to_rad(14.0), &"road", 0.0)
	c.drive_input(0.0, 0.0, false)
	await physics_frames(30)
	var from := c.global_position
	await physics_frames(240)
	assert_true(c.held_still, "it holds itself")
	assert_true(c.global_position.distance_to(from) < 0.25, "%.2f m in 4 s" % c.global_position.distance_to(from))
	c.drive_input(1.0, 0.0, false)
	await physics_frames(180)
	assert_true(c.forward_speed() > 2.0, "and drives off up it (%.1f)" % c.forward_speed())


func test_a_parked_and_a_rolling_car_are_not_held() -> void:
	await _on(0.0, &"road", 10.0)
	c.drive_input(0.0, 0.0, false)
	await physics_frames(20)
	assert_false(c.held_still, "rolling on")
	assert_true(c.forward_speed() > 7.0)
