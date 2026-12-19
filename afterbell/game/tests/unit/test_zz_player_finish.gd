extends TestCase
## Milestone I: the finished player. The planted foot holds the ground at
## walk, jog and sprint; being downed plays a death fall that stays down
## until the scene revives; a real drop lands with weight.

var rg: Region
var _start := Vector3.ZERO


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 3


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _open() -> Player:
	Campaign.world.hour = 11.0
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	rg.weather_override = "clear"
	add_child(rg)
	await physics_frames(10)
	rg.clock_running = false
	_start = rg.player.global_position
	return rg.player


## A flat stone floor high above the village, so every run is measured on
## the same level ground whatever the terrain below.
func _test_floor() -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240, 1, 240)
	col.shape = box
	body.add_child(col)
	rg.add_child(body)
	body.global_position = Vector3(0, 60, 0)
	_start = Vector3(0, 60.6, 0)
	await physics_frames(2)


## Median horizontal speed (m/s) of the ball of a foot while it is on the
## ground, as the player runs along `dir` at full pace for `n` frames.
func _slip(p: Player, dir: Vector2, sprint: bool, n: int) -> float:
	p.global_position = _start
	p.velocity = Vector3.ZERO
	p.move_override = dir
	p.sprint_toggled = sprint
	p.stats.stamina = PlayerStats.MAX_STAMINA
	await physics_frames(30)   # get up to speed
	var sk := p.model.skeleton
	var bones := [sk.find_bone(p.model.bone("ball_l")), sk.find_bone(p.model.bone("ball_r"))]
	var last := [Vector3.INF, Vector3.INF]
	var last_tick := Engine.get_physics_frames()
	var pairs: Array[Vector2] = []   # (height above ground, ground speed)
	var dt := 1.0 / Engine.physics_ticks_per_second
	var space := p.get_world_3d().direct_space_state
	var want := Vector2(p.velocity.x, p.velocity.z).length()
	# the pose as drawn: after the skeleton's modifiers (FootLock), which
	# Godot only exposes while the skeleton announces its update
	var shown := [Vector3.ZERO, Vector3.ZERO]
	var grab := func() -> void:
		for i in 2:
			shown[i] = sk.global_transform * sk.get_bone_global_pose(bones[i]).origin
	sk.skeleton_updated.connect(grab)
	for f in n:
		await get_tree().physics_frame
		await get_tree().process_frame
		p.stats.stamina = PlayerStats.MAX_STAMINA
		var ticks := Engine.get_physics_frames() - last_tick
		last_tick = Engine.get_physics_frames()
		var moving := Vector2(p.velocity.x, p.velocity.z).length() > want * 0.85 and ticks > 0
		for i in 2:
			var q: Vector3 = shown[i]
			var l: Vector3 = last[i]
			last[i] = q
			if l == Vector3.INF or not moving:
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.6, q + Vector3.DOWN * 0.6, 1))
			if not hit.is_empty():
				pairs.append(Vector2(q.y - (hit.position as Vector3).y, Vector2(q.x - l.x, q.z - l.z).length() / (dt * ticks)))
	# planted: the lowest fifth of the ball's heights (a sprint is in the
	# air or on the toe most of the stride; uneven ground makes a fixed
	# height band unreliable)
	pairs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var samples: Array[float] = []
	for i in pairs.size() / 5:
		samples.append(pairs[i].y)
	sk.skeleton_updated.disconnect(grab)
	print("    run at %.2f m/s, %d planted samples" % [want, samples.size()])
	p.move_override = Vector2.INF
	p.sprint_toggled = false
	samples.sort()
	return samples[samples.size() / 2] if samples.size() > 8 else 99.0


func test_stride_rate_matches_clip_ground_speed() -> void:
	# the rate times the clip's own ground speed gives the game's speed
	assert_near(PlayerAnimator.stride_rate(4.6) * 6.1, 4.6, 0.05, "jog")
	assert_near(PlayerAnimator.stride_rate(7.2) * 9.2, 7.2, 0.05, "sprint")
	assert_eq(PlayerAnimator.stride_rate(1.8), PlayerAnimator.MAX_RATE, "a walk is capped, not scurried")
	assert_eq(PlayerAnimator.stride_rate(0.0), 1.0, "idle plays at its own pace")
	for s in [0.5, 1.0, 2.5, 3.5, 5.5, 6.5, 8.0, 9.0]:
		var r := PlayerAnimator.stride_rate(s)
		assert_true(r >= 0.6 and r <= PlayerAnimator.MAX_RATE, "rate %.2f in range at %.1f m/s" % [r, s])


func test_planted_foot_holds_the_ground() -> void:
	var p := await _open()
	await _test_floor()
	var d := Vector2(0, -1)   # any way: each run covers under 20 m of the 240 m floor
	var got := {}
	for fit in [false, true]:
		PlayerAnimator.stride_fit = fit
		got[fit] = [await _slip(p, d * 0.4, false, 150), await _slip(p, d, false, 120), await _slip(p, d, true, 100)]
	PlayerAnimator.stride_fit = true
	var raw: Array = got[false]
	var now: Array = got[true]
	print("    slip m/s at clip pace: walk %.2f  jog %.2f  sprint %.2f" % raw)
	print("    slip m/s fitted:       walk %.2f  jog %.2f  sprint %.2f" % now)
	for i in 3:
		assert_true(float(now[i]) < float(raw[i]), "%s slides less than the clip at its own pace" % ["walk", "jog", "sprint"][i])
	assert_true(float(now[0]) < 0.6, "walk foot holds (%.2f m/s)" % now[0])
	assert_true(float(now[1]) < 0.4, "jog foot holds (%.2f m/s)" % now[1])
	assert_true(float(now[2]) < 0.8, "sprint foot holds (%.2f m/s)" % now[2])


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
	await get_tree().create_timer(2.6, false, true).timeout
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
	for c in rg.get_children():
		if c is GPUParticles3D:
			n += 1
	return n
