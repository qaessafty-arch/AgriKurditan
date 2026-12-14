extends TestCase
## Player speeds, modes and stamina in an empty physics world.

var player: Player


func before_each() -> void:
	player = Player.new()
	add_child(player)
	await physics_frames(2)


func after_each() -> void:
	player.queue_free()


func _distance_after(v: Vector2, n: int, run := false) -> float:
	player.run_override = run
	var start := player.global_position
	player.input_override = v
	await physics_frames(n)
	player.input_override = Vector2.ZERO
	return player.global_position.distance_to(start)


func test_walk_speed() -> void:
	var d: float = await _distance_after(Vector2.RIGHT, 60)
	# one second: accel phase then ~150 px/s
	assert_between(d, Player.WALK_SPEED * 0.85, Player.WALK_SPEED * 1.01, "walk distance")
	assert_eq(player.mode_name(), "walk")


func test_run_is_faster_and_uses_stamina() -> void:
	var d: float = await _distance_after(Vector2.RIGHT, 60, true)
	assert_between(d, Player.RUN_SPEED * 0.8, Player.RUN_SPEED * 1.01, "run distance")
	assert_true(player.stamina.value < 85.0, "stamina drained: %.1f" % player.stamina.value)


func test_sneak_is_slower() -> void:
	player.toggle_sneak()
	var d: float = await _distance_after(Vector2.DOWN, 60)
	assert_eq(player.mode_name(), "sneak")
	assert_between(d, Player.SNEAK_SPEED * 0.8, Player.SNEAK_SPEED * 1.01, "sneak distance")


func test_diagonal_not_faster() -> void:
	var d: float = await _distance_after(Vector2(1, 1), 60)
	assert_true(d <= Player.WALK_SPEED * 1.01, "diagonal %.1f" % d)


func test_exhaustion_drops_to_walk() -> void:
	player.stamina.value = 3.0
	await _distance_after(Vector2.LEFT, 30, true)
	assert_true(player.stamina.exhausted, "exhausted")
	player.run_override = true
	player.input_override = Vector2.LEFT
	await physics_frames(5)
	assert_eq(player.mode_name(), "walk", "cannot keep running when exhausted")


func test_stops_with_friction() -> void:
	await _distance_after(Vector2.RIGHT, 30)
	await physics_frames(12)
	assert_near(player.velocity.length(), 0.0, 0.5, "stopped")


func test_animation_follows_movement() -> void:
	player.input_override = Vector2.LEFT
	await physics_frames(10)
	assert_eq(player.rig.anim, "walk")
	assert_eq(player.rig.direction, "side")
	assert_true(player.rig.flip, "faces left")
	player.input_override = Vector2.UP
	await physics_frames(10)
	assert_eq(player.rig.direction, "up")
	player.input_override = Vector2.ZERO
	await physics_frames(20)
	assert_eq(player.rig.anim, "idle")


func test_keyboard_input_drives_player() -> void:
	Input.action_press(InputActions.MOVE_DOWN)
	await physics_frames(30)
	Input.action_release(InputActions.MOVE_DOWN)
	assert_true(player.global_position.y > 40.0, "moved down via InputMap: %.1f" % player.global_position.y)
