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


## A tap on "use" just before the feet are down was lost without a word.
func test_a_use_just_before_landing_counts_once() -> void:
	var it := Interactable.create("Use", 1.0)
	add_child(it)
	it.global_position = p.global_position + p.facing * 0.8
	var used := [0]
	it.interacted.connect(func(_who: Player) -> void: used[0] += 1)
	await physics_frames(6)
	var tap := InputEventAction.new()
	tap.action = InputActions.INTERACT
	tap.pressed = true
	p.global_position.y += 1.0
	await physics_frames(12)
	assert_false(p.is_on_floor(), "still falling")
	p._unhandled_input(tap)
	assert_eq(used[0], 0, "not in the air")
	await physics_frames(30)
	assert_eq(used[0], 1, "used on landing, once")
	p.global_position.y += 4.0
	await physics_frames(12)
	p._unhandled_input(tap)
	await physics_frames(90)
	assert_eq(used[0], 1, "a tap high up is forgotten")
	it.queue_free()
