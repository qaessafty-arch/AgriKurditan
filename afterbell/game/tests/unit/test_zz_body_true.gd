extends TestCase
## What the owner saw and no test had looked at (2026-12-27): trousers inside
## out, hands and elbows in the air or in the ground, a crouch that hung over
## the floor, a driver's boots under the car, and a car that jumped on every
## screen that does not show just 60 pictures a second.

var p: Player
var floor_body: StaticBody3D
var car: Offroader
var at := {}


func after_each() -> void:
	for n: Node in [p, car, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	car = null
	at.clear()
	await frames(2)


func _on(slope: float, gun: bool) -> void:
	floor_body = StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	(col.shape as BoxShape3D).size = Vector3(60, 1, 60)
	floor_body.add_child(col)
	add_child(floor_body)
	var b := Basis(Vector3.RIGHT, slope)
	floor_body.global_transform = Transform3D(b, Vector3(0, 500, 0) - b.y * 0.5)
	p = Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.global_position = Vector3(0, 500.05, 0)
	if gun:
		RojanKit.rifle_attachment(p.model, "rifle")
	await physics_frames(20)
	p.model.skeleton.skeleton_updated.connect(func() -> void:
		var sk := p.model.skeleton
		for n: String in ["hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "ball_l", "ball_r", "calf_l", "calf_r"]:
			var o := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
			at[n] = (o - Vector3(0, 500, 0)).dot(b.y))        # above the ground


func test_every_piece_of_clothing_is_the_right_way_out() -> void:
	for part: String in ["Jacket", "Coat", "Slacks", "Boots", "Sash", "TrousersL", "TrousersR", "FittedL", "FittedR", "Cap", "Head_hero"]:
		var a := RealMen.arrays(part)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var c := Vector3.ZERO
		for q in v:
			c += q / v.size()
		var volume := 0.0
		var with := 0
		for i in range(0, ix.size(), 3):
			var f := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
			volume += (v[ix[i]] - c).dot(f) / 6.0
			with += 1 if f.dot(n[ix[i]] + n[ix[i + 1]] + n[ix[i + 2]]) > 0.0 else 0
		assert_true(volume > 0.001, "%s looks outwards (%.4f)" % [part, volume])
		assert_true(with > ix.size() / 3 * 0.95, "%s is lit from outside" % part)


func test_lying_down_the_arms_rest_on_the_ground() -> void:
	for slope: float in [0.0, 0.22, -0.22]:
		await _on(slope, false)
		p.low.lie()
		await physics_frames(70)
		for n: String in ["hand_l", "hand_r", "lowerarm_l", "lowerarm_r"]:
			assert_true(at[n] > 0.0 and at[n] < 0.12, "slope %.2f, bare: %s %.2f m over the ground" % [slope, n, at[n]])
		await after_each()


func test_a_rifle_is_held_up_from_the_ground_on_both_elbows() -> void:
	await _on(0.0, true)
	p.low.lie()
	await physics_frames(70)
	for n: String in ["lowerarm_l", "lowerarm_r"]:
		assert_true(at[n] > 0.0 and at[n] < 0.13, "%s %.2f m over the ground" % [n, at[n]])
	assert_true(at.hand_l > 0.2 and at.hand_r > 0.2, "the hands are at the gun")


func test_a_crouch_stands_on_the_floor() -> void:
	await _on(0.0, false)
	p.set_crouch(true)
	await physics_frames(60)
	for n: String in ["ball_l", "ball_r"]:
		assert_true(absf(at[n]) < 0.025, "%s %.3f m over the floor" % [n, at[n]])


func test_the_driver_has_his_boots_in_the_car() -> void:
	await _on(0.0, false)
	for kind: String in ["offroader", "pickup", "wagon", "truck"]:
		car = Car.make(kind) as Offroader
		add_child(car)
		car.global_position = Vector3(3, 501.5, 0)
		await physics_frames(50)
		assert_true(p.enter_vehicle(car), kind)
		await physics_frames(60)
		var sill := car.place(0).origin.y - 500.0 + 0.1
		for n: String in ["ball_l", "ball_r"]:
			assert_true(at[n] > sill, "%s: %s %.2f, the floor %.2f" % [kind, n, at[n], sill])
		assert_true(at.calf_l > at.ball_l + 0.2, "%s: the knee is up" % kind)
		p.exit_vehicle(true)
		car.queue_free()
		await physics_frames(3)
		assert_false((p.model.skeleton.get_node(^"SeatFeet") as SkeletonModifier3D).active, "the legs are his own again")


func test_what_the_physics_moves_is_drawn_between_its_ticks() -> void:
	assert_true(ProjectSettings.get_setting("physics/common/physics_interpolation"), "on for the game")
	assert_false((get_tree().root as Node).is_physics_interpolated(), "off for what is only placed")
	await _on(0.0, false)
	car = Car.make("offroader") as Offroader
	add_child(car)
	car.global_position = Vector3(3, 501, 0)
	await physics_frames(3)
	assert_true(p.is_physics_interpolated() and p.model.is_physics_interpolated() and car.is_physics_interpolated(), "the player and the car")
	assert_false(p.model.skeleton.is_physics_interpolated(), "not the bones, which move every frame")
	# where he is drawn is never further from him than he goes in a tick, and
	# a part of him is drawn with him
	p.global_position += Vector3(100, 0, 0)
	await physics_frames(2)
	assert_true(SmoothStep.at(p).origin.distance_to(p.global_position) < 0.5, "put somewhere else he is there at once")
	assert_true(SmoothStep.at(p.model.skeleton).origin.distance_to(SmoothStep.at(p).origin) < 0.2, "his bones are where he is drawn")


func test_the_map_is_made_without_holding_the_picture() -> void:
	assert_true(BackWork.room() >= 1 and BackWork.room() <= BackWork.MOST, "few jobs at once while playing")
	var order: Array[int] = []
	var jobs: Array[Dictionary] = []
	for i in 12:
		jobs.append(BackWork.add(func() -> void: OS.delay_msec(4); order.append(i), i == 11))
	var busy := jobs.filter(func(j: Dictionary) -> bool: return j.id >= 0).size()
	assert_true(busy <= BackWork.room(), "%d started" % busy)
	BackWork.drop(jobs[10])
	for i in 200:
		if range(12).all(func(k: int) -> bool: return k == 10 or BackWork.done(jobs[k])):
			break
		OS.delay_msec(2)
	for i in 12:
		if i != 10:
			BackWork.finish(jobs[i])
	assert_eq(order.size(), 11, "all but the one that was dropped")
	assert_true(order.find(11) < order.find(8), "the ground goes first")
	var last := BackWork.add(func() -> void: order.append(99))
	BackWork.finish(last)
	assert_true(order.has(99), "one that is waited for is done")


func test_finished_map_work_is_freed() -> void:
	var gone: Array[WeakRef] = []
	for how in 3:
		var mine := {"result": RefCounted.new()}
		gone.append(weakref(mine.result))
		mine.task = BackWork.add(func() -> void: mine.done = true)
		if how == 0:
			BackWork.finish(mine.task)
		elif how == 1:
			BackWork.drop(mine.task)
		else:
			BackWork.hurry = false
			var busy: Array[Dictionary] = []
			for i in BackWork.room():
				busy.append(BackWork.add(func() -> void: OS.delay_msec(20), true))
			BackWork.drop(mine.task)
			for b in busy:
				BackWork.finish(b)
		mine = {}
	for g in gone:
		assert_true(g.get_ref() == null, "what it made is freed with it")


## The bed stands against a wall, on the left or on the right: from the crown
## to the soles a man lies on it and not in the wall (0.15.0zz).
func test_who_lies_on_a_bed_is_not_in_the_wall() -> void:
	for door_x: float in [-2.0, 1.0]:
		for w: float in [5.0, 7.0]:
			var spots := {}
			for s: Array in RojanRooms.places(w, 6.0, door_x, 1.0, false):
				spots[s[0]] = s[1]
			var hips: float = spots.bed.x
			var wall := w * 0.5 - RojanHouse.WALL
			assert_true(hips - 0.82 >= -wall, "head clear of the wall: %.2f, wall %.2f" % [hips - 0.82, -wall])
			assert_true(hips + 0.95 <= wall, "feet clear of the wall: %.2f, wall %.2f" % [hips + 0.95, wall])
