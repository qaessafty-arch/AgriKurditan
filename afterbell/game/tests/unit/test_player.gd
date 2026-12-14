extends TestCase
## Player movement and Blink through the real Player node.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	p = TestWorld.player(self, Vector3(0, 0.05, 10))
	await physics_frames(6)


func test_walks_forward_relative_to_camera() -> void:
	p.move_override = Vector2(0, -1)
	await physics_frames(60)
	assert_true(p.global_position.z < 7.0, "moved north (z=%.2f)" % p.global_position.z)
	assert_near(p.global_position.x, 0.0, 0.05, "no drift")
	p.camera_yaw = PI * 0.5   # camera turned left: stick-up now means -X
	var x0 := p.global_position.x
	await physics_frames(40)
	assert_true(p.global_position.x < x0 - 1.0, "follows camera yaw")


func test_jump_and_land() -> void:
	assert_true(p.is_on_floor())
	p.request_jump()
	await physics_frames(10)
	assert_true(p.global_position.y > 0.5, "in the air")
	await physics_frames(60)
	assert_true(p.is_on_floor(), "landed again")


func test_blink_moves_costs_and_cools_down() -> void:
	p.facing = Vector3.FORWARD
	var z0 := p.global_position.z
	assert_true(p.blink.try_activate(), "first blink works")
	assert_true(p.global_position.z < z0 - 5.0, "teleported forward")
	assert_near(p.stats.energy, 80.0, 0.5, "energy spent")
	assert_false(p.blink.try_activate(), "second blink blocked by cooldown")
	await get_tree().create_timer(Blink.new().cooldown + 0.15, false, true).timeout
	assert_true(p.blink.try_activate(), "available after cooldown")


func test_blink_fails_without_energy() -> void:
	p.stats.energy = 5.0
	p.stats._energy_wait = 99.0
	var reasons: Array[String] = []
	p.blink.failed.connect(func(r: String) -> void: reasons.append(r))
	assert_false(p.blink.try_activate())
	assert_eq(reasons, ["energy"] as Array[String])


func test_one_air_blink_per_jump() -> void:
	p.request_jump()
	await physics_frames(8)
	assert_false(p.is_on_floor())
	assert_true(p.blink.try_activate(), "air blink")
	p.blink.cooldown_left = 0.0
	var reasons: Array[String] = []
	p.blink.failed.connect(func(r: String) -> void: reasons.append(r))
	if not p.is_on_floor():
		assert_false(p.blink.try_activate(), "no second air blink")
		assert_eq(reasons, ["air"] as Array[String])


func test_falling_out_respawns_at_safe_ground() -> void:
	await physics_frames(20)   # let it record safe ground
	var safe := p.last_safe_position
	p.global_position = Vector3(30, -20, 30)
	await physics_frames(3)
	assert_true(p.global_position.distance_to(safe) < 0.5, "respawned at safe ground")
	assert_true(p.stats.health < 100.0, "fall costs health")
