extends TestCase
## Transformation milestone E: characters are one merged skinned mesh with
## a surface per material and distance LODs; far characters drop their
## shadow and animate at a third of the rate.


func _model(merge := true, hood := false) -> CharacterModel:
	var c := CharacterModel.new()
	c.merge = merge
	c.hood_up = hood
	c.distance_lod = false
	add_child(c)
	return c


func _meshes(c: CharacterModel) -> Array:
	return c.skeleton.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)


func _tris(c: CharacterModel) -> int:
	var t := 0
	for mi: MeshInstance3D in _meshes(c):
		if not mi.visible:
			continue
		for s in mi.mesh.get_surface_count():
			t += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t


func test_parts_merge_into_one_mesh_per_material() -> void:
	var split := _model(false)
	var merged := _model(true)
	await frames(1)
	var ms := _meshes(merged)
	assert_eq(ms.size(), 1, "one mesh instance")
	var mi: MeshInstance3D = ms[0]
	assert_between(mi.mesh.get_surface_count(), 2, 6, "a surface per material")
	assert_true(_meshes(split).size() >= 10, "unmerged model has the separate parts")
	assert_eq(_tris(merged), _tris(split), "no visible triangle lost or added")
	split.queue_free()
	merged.queue_free()


func test_binds_point_at_real_bones() -> void:
	var c := _model()
	await frames(1)
	var mi: MeshInstance3D = _meshes(c)[0]
	var n := mi.skin.get_bind_count()
	for b in n:
		assert_true(c.skeleton.find_bone(mi.skin.get_bind_name(b)) >= 0, "bind %d names a bone" % b)
	for s in mi.mesh.get_surface_count():
		var bones: PackedInt32Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_BONES]
		var top := 0
		for i in bones.size():
			top = maxi(top, bones[i])
		assert_true(top < n, "surface %d bone indices inside the skin" % s)
	c.queue_free()


func test_same_look_shares_the_mesh_and_has_lods() -> void:
	var a := _model(true, true)
	var b := _model(true, true)
	await frames(1)
	var ma: MeshInstance3D = _meshes(a)[0]
	var mb: MeshInstance3D = _meshes(b)[0]
	assert_true(ma.mesh == mb.mesh, "cached mesh reused")
	var lods := a.merged_lod_counts()
	assert_eq(lods.size(), ma.mesh.get_surface_count(), "lod info per surface")
	var with_lods := 0
	for l in lods:
		if l > 0:
			with_lods += 1
	assert_true(with_lods >= 1, "LODs generated (%s)" % [lods])
	a.queue_free()
	b.queue_free()


func test_far_characters_drop_shadow_and_throttle() -> void:
	var c := _model()
	var anim := PlayerAnimator.new()
	add_child(anim)
	anim.setup(c)
	await frames(1)
	var mi: MeshInstance3D = _meshes(c)[0]
	c.apply_distance(5.0)
	assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "near casts shadow")
	assert_false(c.far, "near animates every frame")
	c.apply_distance(c.shadow_range + 1.0)
	assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "far drops shadow")
	assert_true(c.far, "far is throttled")
	assert_eq(anim.tree.callback_mode_process, AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "manual advance")
	c.apply_distance(3.0)
	assert_eq(anim.tree.callback_mode_process, AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE, "back to every frame")
	assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "shadow back")
	anim.queue_free()
	c.queue_free()


func test_throttled_animation_still_advances() -> void:
	var c := _model()
	c.distance_lod = true
	var anim := PlayerAnimator.new()
	add_child(anim)
	anim.setup(c)
	await frames(1)
	c.apply_distance(c.throttle_range + 5.0)
	c._lod_t = 999.0
	var bone := c.skeleton.find_bone("upperarm_l")
	anim.play_action(&"Roll")
	var before := c.skeleton.get_bone_pose_rotation(bone)
	await frames(12)
	var after := c.skeleton.get_bone_pose_rotation(bone)
	assert_false(before.is_equal_approx(after), "pose still changes when throttled")
	anim.queue_free()
	c.queue_free()
