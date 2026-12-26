extends TestCase
## Recorded movement for the people of Rojan (Gaits) and feet that stay where
## they stand (FeetRest).


func _person(outfit: String, look := 0) -> Array:
	var m := CharacterModel.new()
	m.outfit = outfit
	m.outfit_variant = str(look)
	m.distance_lod = false
	add_child(m)
	var a := PlayerAnimator.new()
	add_child(a)
	a.setup(m, true)
	if a.feet_rest:
		a.feet_rest.modification_processed.connect(_look.bind(m))
	return [m, a]


## The feet as they are drawn: a skeleton's changes by its modifiers can only
## be read while they are applied.
var _seen := {}


func _look(m: CharacterModel) -> void:
	for b in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		_seen[b] = m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone(b)).origin


func _foot(_m: CharacterModel, s: String) -> Vector3:
	return _seen["foot_" + s]


func test_every_gait_is_one_cycle_in_one_second() -> void:
	var p := _person("peshmerga")
	var lib := (p[0] as CharacterModel).anim_library()
	for points: Array in [Gaits.MEN, Gaits.WOMEN]:
		for q: Array in points.slice(1):
			assert_true(lib.has_animation(q[1]), "%s is there" % q[1])
			assert_near(lib.get_animation(q[1]).length, 1.0, 0.001, "%s keeps step with the others" % q[1])
	assert_true(lib.has_animation(Gaits.FIST), "closed fingers for a gun")
	(p[0] as Node).queue_free()
	(p[1] as Node).queue_free()


func test_steps_come_as_often_as_a_persons() -> void:
	# cycles a second: a walk near 1, a run near 1.4 to 1.8, never slow motion
	assert_near(Gaits.rate(1.35, Gaits.MEN), 0.87, 0.1, "walk")
	assert_true(Gaits.rate(4.6, Gaits.MEN) > 1.35, "a jog is quick on its feet (%.2f)" % Gaits.rate(4.6, Gaits.MEN))
	assert_true(Gaits.rate(7.2, Gaits.MEN) < 1.9, "a sprint does not patter (%.2f)" % Gaits.rate(7.2, Gaits.MEN))
	var was := 0.0
	for i in range(8, 73):
		var r := Gaits.rate(i * 0.1, Gaits.MEN)
		assert_true(r >= was - 0.02, "quicker with the pace")
		was = r


func test_the_storys_people_keep_their_own_clips() -> void:
	var p := _person("ranger")
	assert_true((p[1] as PlayerAnimator).gaits.is_empty() and (p[1] as PlayerAnimator).feet_rest == null, "nothing changed for them")
	(p[0] as Node).queue_free()
	(p[1] as Node).queue_free()


func test_feet_do_not_skate_at_any_pace() -> void:
	var p := _person("militia")
	var m: CharacterModel = p[0]
	var a: PlayerAnimator = p[1]
	for v: float in [1.4, 2.0, 3.3, 4.6, 7.2]:
		var slid := 0.0
		var n := 0
		var was := {}
		for i in 150:
			m.position.z += v / 60.0
			a.plant_feet = true
			a.update_locomotion(v, true, 0.0)
			await get_tree().process_frame
			if i < 60:
				continue
			var low := "l" if _foot(m, "l").y < _foot(m, "r").y else "r"
			var b: Vector3 = _seen["ball_" + low]
			if was.has(low) and b.y < 0.06:
				slid += Vector2(b.x - was[low].x, b.z - was[low].z).length()
				n += 1
			was = {low: b}
		assert_true(n > 10, "%.1f m/s: a foot is down (%d)" % [v, n])
		assert_true(slid / maxi(n, 1) * 60.0 < v * 0.25, "%.1f m/s: the foot that is down stays (%.2f m/s)" % [v, slid / maxi(n, 1) * 60.0])
	m.queue_free()
	a.queue_free()


func test_a_body_turning_on_the_spot_steps_round() -> void:
	var p := _person("peshmerga")
	var m: CharacterModel = p[0]
	var a: PlayerAnimator = p[1]
	for i in 40:
		a.update_locomotion(0.0, true, 0.0)
		await get_tree().process_frame
	var both := 0
	var lifted := {}
	var was := [_foot(m, "l"), _foot(m, "r")]
	var ground := maxf(was[0].y, was[1].y)
	for i in 100:
		m.rotation.y += deg_to_rad(1.8)
		a.update_locomotion(0.0, true, 0.0)
		await get_tree().process_frame
		var now := [_foot(m, "l"), _foot(m, "r")]
		both += int(now[0].distance_to(was[0]) > 0.004 and now[1].distance_to(was[1]) > 0.004)
		for k in 2:
			if now[k].y > ground + 0.03:
				lifted[k] = true
		was = now
	assert_eq(lifted.size(), 2, "both feet were lifted")
	assert_true(both < 10, "one at a time (%d of 100 frames both moved)" % both)
	for i in 60:
		a.update_locomotion(0.0, true, 0.0)
		await get_tree().process_frame
	assert_false(a.feet_rest.stepping(), "and stands again")
	m.queue_free()
	a.queue_free()


func test_a_person_moved_across_the_map_does_not_leave_the_feet_behind() -> void:
	var p := _person("villager")
	var m: CharacterModel = p[0]
	var a: PlayerAnimator = p[1]
	for i in 20:
		a.update_locomotion(0.0, true, 0.0)
		await get_tree().process_frame
	m.position = Vector3(50, 3, 20)
	for i in 3:
		a.update_locomotion(0.0, true, 0.0)
		await get_tree().process_frame
	assert_true(_foot(m, "l").distance_to(m.position) < 0.5, "the feet came along")
	m.queue_free()
	a.queue_free()
