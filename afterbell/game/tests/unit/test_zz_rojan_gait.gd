extends TestCase
## Slice stage 2: how the player and the soldiers move on Rojan's bodies.
## The planted foot holds the ground at every gait, forwards and backwards;
## modes fade into each other; landings and the rifle go together; soldiers
## step sideways instead of sliding.

var rj: Rojan
var lift := 0.0        ## how high the feet came in the last _slip


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	PlayerAnimator.stride_fit = true
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


## The map's player on a level stone floor high above it.
func _open() -> Player:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	col.shape = box
	body.add_child(col)
	rj.add_child(body)
	body.global_position = Vector3(0, 900, 0)
	await physics_frames(2)
	_place()
	await physics_frames(20)
	return rj.player


func _place() -> void:
	rj.player.global_position = Vector3(0, 900.6, 0)
	rj.player.velocity = Vector3.ZERO
	rj.rig.snap()


## Median speed (m/s) of the ball of a foot over the ground while planted.
func _slip(p: Player, stick: Vector2, sprint := false) -> float:
	_place()
	p.move_override = stick
	p.sprint_toggled = sprint
	await physics_frames(35)
	var sk := p.model.skeleton
	var bones := [sk.find_bone(p.model.bone("ball_l")), sk.find_bone(p.model.bone("ball_r"))]
	var shown := [Vector3.ZERO, Vector3.ZERO]
	var grab := func() -> void:
		for i in 2:
			shown[i] = sk.global_transform * sk.get_bone_global_pose(bones[i]).origin
	sk.skeleton_updated.connect(grab)
	var last := [Vector3.INF, Vector3.INF]
	var tick := Engine.get_physics_frames()
	var pairs: Array[Vector2] = []
	for f in 130:
		await get_tree().physics_frame
		await get_tree().process_frame
		p.stats.stamina = PlayerStats.MAX_STAMINA
		var n := Engine.get_physics_frames() - tick
		tick = Engine.get_physics_frames()
		for i in 2:
			var q: Vector3 = shown[i]
			var l: Vector3 = last[i]
			last[i] = q
			if l != Vector3.INF and n > 0:
				pairs.append(Vector2(q.y, Vector2(q.x - l.x, q.z - l.z).length() * Engine.physics_ticks_per_second / n))
	sk.skeleton_updated.disconnect(grab)
	p.move_override = Vector2.INF
	p.sprint_toggled = false
	pairs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	lift = pairs[-1].x - pairs[0].x
	var s: Array[float] = []
	for i in pairs.size() / 5:
		s.append(pairs[i].y)
	s.sort()
	return s[s.size() / 2]


func test_no_gait_skates() -> void:
	var p := await _open()
	var stick := Vector2(0, -1)
	var gaits := {"walk": [stick * 0.4, false, 0.4], "jog": [stick, false, 0.4], "sprint": [stick, true, 0.8]}
	for g: String in gaits:
		var slip := await _slip(p, gaits[g][0], gaits[g][1])
		print("    %s: planted foot moves %.2f m/s" % [g, slip])
		assert_true(slip < float(gaits[g][2]), "%s holds (%.2f m/s)" % [g, slip])
		assert_true(lift > 0.06, "and the feet do step (%.2f m)" % lift)
	p.set_crouch(true)
	var low := await _slip(p, stick)
	print("    crouch walk: %.2f m/s" % low)
	assert_true(low < 0.4, "crouch walk holds (%.2f m/s)" % low)
	assert_true(lift > 0.03, "and creeps on its feet (%.2f m)" % lift)
	p.set_crouch(false)
	p.firearm._shown = 60.0
	var back := await _slip(p, -stick)
	print("    backing off, rifle up: %.2f m/s" % back)
	var side := await _slip(p, Vector2(1, 0))
	print("    stepping aside, rifle up: %.2f m/s" % side)
	assert_true(side < 0.6, "stepping aside holds (%.2f m/s)" % side)
	assert_true(back < 0.5, "backing off holds (%.2f m/s)" % back)
	assert_true(lift > 0.06, "stepping (%.2f m)" % lift)


func test_backing_off_faces_the_aim() -> void:
	var p := await _open()
	p.firearm._shown = 60.0
	rj.rig.yaw = 0.0
	p.move_override = Vector2(0, 1)   # towards the camera
	await physics_frames(50)
	var v := Vector3(p.velocity.x, 0, p.velocity.z)
	assert_true(v.normalized().dot(p.facing) < -0.9, "moves away from where it faces")
	assert_true(v.length() <= Footwork.BACK_SPEED + 0.05 and v.length() > 1.5, "at a backward walk (%.1f m/s)" % v.length())
	assert_true(float(p.animator.tree.get("parameters/loco_speed/scale")) < 0.0, "the stride runs backwards")
	p.firearm._shown = 0.0
	await physics_frames(50)
	assert_true(Vector3(p.velocity.x, 0, p.velocity.z).normalized().dot(p.facing) > 0.9, "rifle down, it turns and runs")
	p.move_override = Vector2.INF


func test_legs_follow_and_the_chest_aims() -> void:
	var aim := Vector3(0, 0, 1)
	assert_near(Footwork.legs(Vector3(0, 0, 2), aim).yaw, 0.0, 0.001, "ahead")
	var side := Footwork.legs(Vector3(2, 0, 0), aim)
	assert_near(side.yaw, Footwork.HIPS, 0.001, "aside: hips as far as the chest can answer")
	assert_true(Footwork.HIPS <= RifleHold.TURN, "so the rifle stays on its mark")
	assert_false(side.back)
	var back := Footwork.legs(Vector3(0.3, 0, -2), aim)
	assert_true(back.back, "away: backwards")
	assert_true(absf(back.yaw) < 0.3, "still facing its aim")
	assert_false(Footwork.legs(Vector3.ZERO, aim).back, "standing is not backing")


func test_crouching_fades_and_landing_keeps_the_rifle() -> void:
	var p := await _open()
	var sk := p.model.skeleton
	var head := sk.find_bone(p.model.bone("Head"))
	var h := func() -> float: return (sk.global_transform * sk.get_bone_global_pose(head)).origin.y - p.global_position.y
	await physics_frames(30)
	var last: float = h.call()
	var tall := last
	var worst := 0.0
	p.set_crouch(true)
	for i in 40:
		await physics_frames(1)
		var now: float = h.call()
		worst = maxf(worst, absf(now - last))
		last = now
	assert_true(tall - last > 0.25, "it gets low (%.2f m)" % (tall - last))
	assert_true(worst < (tall - last) * 0.4, "without a snap (%.2f m in a frame)" % worst)
	p.set_crouch(false)
	await physics_frames(30)
	p.request_jump()
	var held := true
	for i in 70:
		await physics_frames(1)
		held = held and p.animator.hands_free()
	assert_true(held, "both hands stay on the rifle through a jump")
	p.animator.current_action = &""
	p.animator.on_land(5.0, 0.0)
	assert_eq(p.animator.current_action, &"Jump_Land", "a standing hop bends the knees")
	p.animator.stop_action()
	p.animator.current_action = &""
	p.animator.on_land(5.0, 4.0)
	assert_eq(p.animator.current_action, &"", "a running one runs on")


func test_a_soldier_steps_sideways() -> void:
	await _open()
	var at := rj.terrain.ground(Vector2(120, 260))
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", at, Vector3(0, 0, 1), 5)
	rj.add_child(s)
	s.set_physics_process(false)
	for i in 40:
		s._step_legs(Vector3(2, 0, 0), 1.0 / 60.0)
	assert_near(s.model.rotation.y, Footwork.HIPS, 0.1, "hips to the side")
	assert_near(s.facing.z, 1.0, 0.001, "eyes on the enemy")
