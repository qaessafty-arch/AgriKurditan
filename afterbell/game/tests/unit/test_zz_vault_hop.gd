extends TestCase
## Phase 2: vaulting over low obstacles (not the vault rooms in test_zz_vault). JUMP while running at a low obstacle hops over it (a
## fence) or up onto it (a deep crate); a tall wall or a knee-high kerb is
## left to climbing and the ordinary jump.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	p = TestWorld.player(self, Vector3(0, 0.05, 10))
	await physics_frames(6)


## A run north (-Z) at whatever stands 1 m ahead, pressing JUMP close to it.
func _run_and_jump() -> void:
	p.facing = Vector3(0, 0, -1)
	p.camera_yaw = 0.0
	p.move_override = Vector2(0, -1)
	await physics_frames(4)
	p.request_jump()


func test_hops_over_a_fence() -> void:
	TestWorld.box(self, Vector3(0, 0.5, 9.0), Vector3(4, 1.0, 0.25))   # 1 m high, thin
	await physics_frames(2)
	var path: Dictionary = p.traversal.vault_path(Vector3(0, 0, -1))
	assert_false(path.is_empty(), "a fence ahead is vaultable")
	assert_near(float(path.top), 1.0, 0.05, "top found at 1 m")
	assert_false(bool(path.onto), "thin: over, not onto")
	var onto_seen: Array[bool] = []
	p.vaulted.connect(func(o: bool) -> void: onto_seen.append(o))
	await _run_and_jump()
	await physics_frames(2)
	assert_true(p.traversal.vaulting, "vaulting")
	var peak := 0.0
	for i in 40:
		await physics_frames(1)
		peak = maxf(peak, p.global_position.y)
	assert_false(p.traversal.vaulting, "done")
	assert_true(p.global_position.z < 8.6, "landed past the fence (z=%.2f)" % p.global_position.z)
	assert_true(peak > 1.0, "the arc cleared the top (peak %.2f)" % peak)
	await physics_frames(20)
	assert_true(p.is_on_floor(), "on the ground again")
	assert_true(p.global_position.y < 0.3, "back down on the far side")
	assert_eq(onto_seen, [false] as Array[bool], "signal: over")


func test_climbs_onto_a_deep_crate() -> void:
	TestWorld.box(self, Vector3(0, 0.45, 7.5), Vector3(3, 0.9, 3))   # 0.9 m high, 3 m deep
	await physics_frames(2)
	var path: Dictionary = p.traversal.vault_path(Vector3(0, 0, -1))
	assert_false(path.is_empty(), "a crate ahead is vaultable")
	assert_true(bool(path.onto), "deep: lands on top")
	await _run_and_jump()
	await physics_frames(50)
	assert_false(p.traversal.vaulting)
	assert_true(p.global_position.y > 0.8, "standing on the crate (y=%.2f)" % p.global_position.y)


func test_no_vault_over_tall_walls_or_kerbs() -> void:
	TestWorld.box(self, Vector3(0, 1.25, 9.0), Vector3(4, 2.5, 0.25))   # 2.5 m wall
	TestWorld.box(self, Vector3(6, 0.15, 9.0), Vector3(4, 0.3, 0.25))   # 0.3 m kerb
	await physics_frames(2)
	assert_true(p.traversal.vault_path(Vector3(0, 0, -1)).is_empty(), "too tall")
	p.global_position = Vector3(6, 0.05, 10)
	await physics_frames(3)
	assert_true(p.traversal.vault_path(Vector3(0, 0, -1)).is_empty(), "too low: just a step")
	assert_true(p.traversal.vault_path(Vector3(1, 0, 0)).is_empty(), "nothing ahead")


func test_no_vault_into_a_low_ceiling() -> void:
	TestWorld.box(self, Vector3(0, 0.5, 9.0), Vector3(4, 1.0, 0.25))
	TestWorld.box(self, Vector3(0, 1.9, 9.0), Vector3(4, 0.2, 1.0))   # a beam just over it
	await physics_frames(2)
	assert_true(p.traversal.vault_path(Vector3(0, 0, -1)).is_empty(), "no room over the top")


func test_standing_jump_still_jumps() -> void:
	TestWorld.box(self, Vector3(0, 0.5, 9.0), Vector3(4, 1.0, 0.25))
	await physics_frames(2)
	p.move_override = Vector2.ZERO
	p.request_jump()
	await physics_frames(8)
	assert_false(p.traversal.vaulting, "no stick, no vault")
	assert_true(p.global_position.y > 0.4, "an ordinary jump")
