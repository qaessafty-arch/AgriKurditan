extends TestCase
## The boots on the ground: they stand on a slope instead of in it, turn with
## it, stay as recorded on a level floor, leave a seated body alone, and no
## bare foot hangs under them.

var m: CharacterModel
var an: PlayerAnimator
var floor_body: StaticBody3D
var cam: Camera3D
var balls: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var soles: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]


func after_each() -> void:
	for n: Node in [an, m, floor_body, cam]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _stand(slope: Basis, look := "0", outfit := "peshmerga") -> void:
	floor_body = StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	(col.shape as BoxShape3D).size = Vector3(20, 1, 20)
	floor_body.add_child(col)
	add_child(floor_body)
	floor_body.global_transform = Transform3D(slope, Vector3(0, 500, 0) - slope.y * 0.5)
	cam = Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(0, 501, 4)
	cam.make_current()
	m = CharacterModel.new()
	m.outfit = outfit
	m.outfit_variant = look
	add_child(m)
	m.global_position = Vector3(0, 500, 0)
	an = PlayerAnimator.new()
	add_child(an)
	an.setup(m)
	var sk := m.skeleton
	sk.skeleton_updated.connect(func() -> void:
		for i in 2:
			balls[i] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["ball_l", "ball_r"][i])).origin
			soles[i] = sk.global_basis * sk.get_bone_global_pose(sk.find_bone(["foot_l", "foot_r"][i])).basis)
	await physics_frames(3)


func _walk(speed: float, n := 60) -> void:
	for i in n:
		an.plant_feet = speed > 0.0
		an.update_locomotion(speed, true, 0.0)
		await get_tree().process_frame


func _over(i: int) -> float:
	return (balls[i] - Vector3(0, 500, 0)).dot(floor_body.global_basis.y)


func test_boots_stand_on_a_slope_not_in_it() -> void:
	await _stand(Basis.IDENTITY)
	await _walk(0.0)
	var flat := _over(0)
	var level := soles[0]
	for slope: Basis in [Basis(Vector3.RIGHT, deg_to_rad(-20.0)), Basis(Vector3.RIGHT, deg_to_rad(20.0)), Basis(Vector3.BACK, deg_to_rad(20.0))]:
		floor_body.global_transform = Transform3D(slope, Vector3(0, 500, 0) - slope.y * 0.5)
		await physics_frames(3)
		await _walk(0.0, 90)
		for i in 2:
			assert_near(_over(i), flat, 0.015, "foot %d is on the slope" % i)
		var turned := rad_to_deg((soles[0] * level.inverse()).orthonormalized().get_rotation_quaternion().get_angle())
		assert_true(turned > 14.0 and turned < 27.0, "the sole turns with it (%.0f degrees)" % turned)


func test_a_level_floor_changes_nothing_and_a_seat_is_left_alone() -> void:
	await _stand(Basis.IDENTITY)
	await _walk(0.0)
	assert_near(an.foot_ground._drop, 0.0, 0.004, "the hips stay where they were recorded")
	for l: Dictionary in an.foot_ground._legs:
		assert_near(float(l.up), 0.0, 0.004)
	an.ease_idle(&"Sitting_Idle")
	await _walk(0.0, 60)
	assert_eq(an.foot_ground._w, 0.0, "sitting, the feet are the clip's own")


func test_no_ground_under_a_foot_is_no_pull() -> void:
	await _stand(Basis.IDENTITY)
	floor_body.global_position.y = 480.0
	await physics_frames(3)
	await _walk(0.0)
	assert_near(an.foot_ground._drop, 0.0, 0.001, "over a ledge the hips are not dragged down")


func test_no_bare_foot_under_the_boots() -> void:
	for part: String in ["Hands", "Coat"]:
		var a := RealMen.arrays(part)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var low := INF
		for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			low = minf(low, v[i].y)
		assert_true(low > 0.3, "%s has nothing down at the feet (%.2f m)" % [part, low])
