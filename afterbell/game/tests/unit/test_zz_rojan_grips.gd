extends TestCase
## Hands close round every gun: on its skin, not beside it (GunGrips).

const LAYER := 1 << 20


func _fighter(look := "0") -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = "peshmerga"
	m.outfit_variant = look
	m.distance_lod = false
	add_child(m)
	m.anim_player.play(&"Idle")
	RojanKit.rifle_attachment(m)
	return m


## The bones as the hold leaves them; the skeleton takes them back afterwards.
func _bones(m: CharacterModel, frames := 45) -> Dictionary:
	var out := {}
	var hold := RojanKit.hold_of(m)
	var rifle := hold.get("_rifle") as MeshInstance3D
	var note := func() -> void:
		for i in m.skeleton.get_bone_count():
			out[m.skeleton.get_bone_name(i)] = m.skeleton.get_bone_global_pose(i).origin
		# the gun hangs from the chest
		out["gun"] = m.skeleton.get_bone_global_pose(m.skeleton.find_bone("spine_03")) * rifle.transform
	hold.modification_processed.connect(note)
	for i in frames:
		await get_tree().process_frame
	hold.modification_processed.disconnect(note)
	return out


func test_every_gun_has_both_hands_laid_on_it() -> void:
	for gun in GunModels.ORDER:
		assert_true(GunGrips.HANDS.has(gun), "%s has grips" % gun)
		for s: String in ["r", "l"]:
			var lie: Array = GunGrips.HANDS[gun][s]
			assert_true((lie[1] as Quaternion).is_normalized(), "%s %s: a clean turn" % [gun, s])
			assert_eq((lie[2] as Dictionary).size(), 5, "%s %s: five fingers" % [gun, s])


## Something of the gun lies within `r` of `at`.
func _near(space: PhysicsDirectSpaceState3D, at: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.collision_mask = LAYER
	q.transform = Transform3D(Basis.IDENTITY, at)
	return not space.intersect_shape(q, 1).is_empty()


func test_the_fingers_touch_the_gun_raised_and_at_the_ready() -> void:
	await _all_guns("0")


## Shorter arms hold further back on the fore-end, still on it.
func test_shorter_arms_reach_it_too() -> void:
	await _all_guns("2")


func _all_guns(look: String) -> void:
	var m := _fighter(look)
	var hold := RojanKit.hold_of(m)
	var rifle := hold.get("_rifle") as MeshInstance3D
	hold.aim_dir = m.global_basis.z
	for gun in GunModels.ORDER:
		hold.take(gun)
		var body := StaticBody3D.new()
		body.collision_layer = LAYER
		var cs := CollisionShape3D.new()
		var shape := rifle.mesh.create_trimesh_shape()
		shape.backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
		for raised: bool in [true, false]:
			hold.raised = raised
			var bones: Dictionary = await _bones(m)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var space := body.get_world_3d().direct_space_state
			var to_gun := (bones["gun"] as Transform3D).affine_inverse()
			for s: String in ["r", "l"]:
				if s == "l" and hold.short and not raised:
					continue                    # a pistol held low is in one hand's care
				var lie: Array = GunGrips.HANDS[gun][s]
				var wrist := to_gun * (bones["hand_" + s] as Vector3)
				var what := "%s %s %s" % [look + " " + gun, "right" if s == "r" else "left", "raised" if raised else "ready"]
				var off := wrist - (lie[0] as Vector3)
				if s == "l" and not hold.short:       # it slides along to where the arm reaches
					assert_true(off.x < 0.02 and off.x > -0.12, "%s: %.1f cm along" % [what, off.x * 100.0])
					off.x = 0.0
				assert_true(off.length() < 0.02, "%s: the wrist %.1f cm off" % [what, off.length() * 100.0])
				# the second hand on a pistol closes over the first one's fingers
				var reach := 0.045 if s == "l" and hold.short else 0.025
				for f: String in ["middle", "ring"]:
					var joint := to_gun * (bones["%s_03_%s" % [f, s]] as Vector3)
					assert_true(_near(space, joint, reach), "%s: the %s finger is on it" % [what, f])
		body.free()
	m.queue_free()


## With the guns' own places a man's longer left arm was folded double at the shoulder.
func test_no_arm_is_folded_double() -> void:
	for look: String in ["0", "2"]:                  # a man's arms, a woman's
		var m := _fighter(look)
		var hold := RojanKit.hold_of(m)
		hold.aim_dir = m.global_basis.z
		hold.raised = true
		for gun: String in ["rifle", "automatic", "carbine", "shotgun"]:
			hold.take(gun)
			var b: Dictionary = await _bones(m)
			for s: String in ["l", "r"]:
				var elbow: Vector3 = b["lowerarm_" + s]
				var bend := rad_to_deg((b["upperarm_" + s] as Vector3 - elbow).angle_to(b["hand_" + s] as Vector3 - elbow))
				assert_true(bend > 45.0, "look %s, %s, %s: the elbow is open %.0f degrees" % [look, gun, s, bend])
		m.queue_free()


## A gun changed after a reload left a freed mesh in the list, and the list
## stopped with an error.
func test_the_mesh_list_outlives_what_it_lists() -> void:
	var m := _fighter()
	await get_tree().process_frame
	var extra := MeshInstance3D.new()
	m.skeleton.add_child(extra)
	m.set("_mesh_list", [] as Array[MeshInstance3D])
	assert_true(m.meshes().has(extra), "listed")
	var n := m.meshes().size()
	extra.free()
	assert_eq(m.meshes().size(), n - 1, "and dropped once it is gone")
	m.queue_free()


## Lowered, the butt is at the shoulder: out beside the elbow the arm looked
## cut off from behind (B64).
func test_lowered_the_stock_stays_at_the_shoulder() -> void:
	var m := _fighter()
	var b := await _bones(m)
	var gun: Transform3D = b.gun
	var box := ((RojanKit.hold_of(m).get("_rifle") as MeshInstance3D).mesh as Mesh).get_aabb()
	var butt := gun * Vector3(box.position.x, box.get_center().y, box.get_center().z)
	var shoulder: Vector3 = b.upperarm_r
	assert_true(butt.distance_to(shoulder) < 0.3, "%.2f m from it" % butt.distance_to(shoulder))
	assert_true(butt.x > (b.lowerarm_r as Vector3).x, "inside the elbow, not out past it")
	m.queue_free()
