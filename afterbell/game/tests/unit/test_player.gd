extends TestCase
## Player movement through the real Player node.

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


func test_falling_out_respawns_at_safe_ground() -> void:
	await physics_frames(20)   # let it record safe ground
	var safe := p.last_safe_position
	p.global_position = Vector3(30, -20, 30)
	await physics_frames(3)
	assert_true(p.global_position.distance_to(safe) < 0.5, "respawned at safe ground")
	assert_true(p.stats.health < 100.0, "fall costs health")
