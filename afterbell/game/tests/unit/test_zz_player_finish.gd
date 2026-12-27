extends TestCase
## The finished player: strides keep pace with the speed, being downed
## plays a death fall that stays down until revived, and a real drop lands
## with weight.

var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	_root.queue_free()
	await frames(2)


func _open() -> Player:
	TestWorld.floor(_root)
	var p := TestWorld.player(_root, Vector3(0, 0.05, 0))
	await physics_frames(10)
	return p


func test_stride_rate_matches_clip_ground_speed() -> void:
	# the rate times the clip's own ground speed gives the game's speed
	assert_near(PlayerAnimator.stride_rate(4.6) * 6.1, 4.6, 0.05, "jog")
	assert_near(PlayerAnimator.stride_rate(7.2) * 9.2, 7.2, 0.05, "sprint")
	assert_eq(PlayerAnimator.stride_rate(1.8), PlayerAnimator.MAX_RATE, "a walk is capped, not scurried")
	assert_eq(PlayerAnimator.stride_rate(0.0), 1.0, "idle plays at its own pace")
	for s in [0.5, 1.0, 2.5, 3.5, 5.5, 6.5, 8.0, 9.0]:
		var r := PlayerAnimator.stride_rate(s)
		assert_true(r >= 0.6 and r <= PlayerAnimator.MAX_RATE, "rate %.2f in range at %.1f m/s" % [r, s])


func test_downed_falls_and_stays_down_then_revives() -> void:
	var p := await _open()
	var at := p.global_position
	p.stats.health = 1.0
	p.combat._mercy = 0.0
	p._dodge_time = 0.0
	p.move_override = Vector2(0, -1)
	assert_true(p.take_hit(Hit.make(50.0, Hit.Kind.LIGHT, p)), "the final blow lands")
	await physics_frames(2)
	# the AnimationTree changes state on process (idle) frames; under load two
	# physics frames can pass without one, so let the tree catch up
	await frames(2)
	assert_true(p.dead, "the player is down")
	assert_true(p.animator.is_dead(), "the death clip plays")
	await physics_frames(30)
	assert_true(p.dead and p.animator.is_dead(), "and stays down")
	assert_true(Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < 1.0, "no walking while dead")
	p.move_override = Vector2.INF
	p.revive()
	await frames(2)
	assert_false(p.dead, "the scene revives the player")
	assert_false(p.animator.is_dead(), "back to the living tree")
	assert_true(p.input_enabled, "back in control")


func test_a_high_drop_lands_with_weight() -> void:
	var p := await _open()
	var shakes: Array[float] = []
	var cb := func(a: float) -> void: shakes.append(a)
	Events.camera_shake_requested.connect(cb)
	var dust_before := _dust_count()
	p.global_position += Vector3.UP * 7.0
	p.velocity = Vector3.ZERO
	var busy_seen := 0.0
	for f in 120:
		await get_tree().physics_frame
		busy_seen = maxf(busy_seen, p._busy)
		if p.is_on_floor() and f > 10:
			break
	await physics_frames(2)
	Events.camera_shake_requested.disconnect(cb)
	assert_true(shakes.size() > 0 and shakes.max() > 0.1, "the camera jolts (%s)" % [shakes])
	assert_true(_dust_count() > dust_before, "dust puffs where they land")
	assert_true(busy_seen > 0.15, "the knees take it: a short stop (%.2f)" % busy_seen)
	# a small hop makes no fuss
	shakes.clear()
	Events.camera_shake_requested.connect(cb)
	p._land_weight(3.0)
	Events.camera_shake_requested.disconnect(cb)
	assert_eq(shakes.size(), 0, "a hop is quiet")


func _dust_count() -> int:
	var n := 0
	for c in _root.get_children():
		if c is GPUParticles3D:
			n += 1
	return n
