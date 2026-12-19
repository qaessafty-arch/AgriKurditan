extends TestCase
## Milestone H: the Stone Titan's body is built from the nature kit's
## rocks on the player's bones under a rock skin, and it walks heavily:
## every footfall shakes the camera and kicks up dust.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 4
	Campaign.titans.assign(["stone"])


func after_each() -> void:
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	Input.action_release(InputActions.MOVE_FORWARD)
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _rise() -> TitanController:
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false
	rg.player.teleport_to(rg.builder.ground(Vector2(-40, 20)) + Vector3.UP * 0.3)
	await physics_frames(12)
	rg.player.stats.add_energy(rg.player.stats.max_energy)
	var t := rg.player.titan
	assert_true(t.activate(), "the Titan rises")
	await physics_frames(int(TitanDB.RISE_TIME * 60.0) + 10)
	t.time_left = 600.0
	return t


func test_body_is_kit_rocks_on_the_bones() -> void:
	var t := await _rise()
	assert_eq(t.state, TitanController.State.TITAN)
	assert_true(TitanController.rock_meshes().size() == 3, "three kit rock meshes")
	assert_eq(t._armor.size(), 1, "one stone body")
	var body := t._armor[0] as MeshInstance3D
	assert_true(t.rock_pieces >= 20, "made of many rocks (%d)" % t.rock_pieces)
	assert_eq(body.mesh.get_surface_count(), 2, "drawn as two surfaces: stone and molten seams")
	assert_true(body.skin != null and body.skin.get_bind_count() >= 15, "skinned to the bones (%d binds)" % body.skin.get_bind_count())
	assert_true(body.get_node(body.skeleton) is Skeleton3D, "on the player's skeleton")
	var fmt: int = body.mesh.surface_get_format(0)
	assert_true(fmt & Mesh.ARRAY_FORMAT_BONES and fmt & Mesh.ARRAY_FORMAT_TANGENT, "with bone weights and tangents for the normal map")
	# A rock on the right hand follows the hand: the bound vertex, posed,
	# sits near the hand bone.
	var sk := t.player.model.skeleton
	var hb := sk.find_bone(t.player.model.bone("hand_r"))
	var hand := sk.global_transform * sk.get_bone_global_pose(hb)
	var nearest := 1e9
	var verts: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
	var hand_bind := -1
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) == StringName(t.player.model.bone("hand_r")):
			hand_bind = i
	for v in verts.size():
		if bones[v * 4] == hand_bind:
			var posed := sk.global_transform * sk.get_bone_global_pose(hb) * body.skin.get_bind_pose(hand_bind) * verts[v]
			nearest = minf(nearest, posed.distance_to(hand.origin))
	assert_true(nearest < 0.6 * t.scale_factor(), "the fist rock rides the hand (%.2f m)" % nearest)
	var merged: MeshInstance3D = t.player.model.meshes()[0]
	var skin := merged.material_overlay as StandardMaterial3D
	assert_true(skin != null and skin.normal_enabled and skin.normal_texture != null, "a normal-mapped rock skin over the body")
	t.request_revert("manual")
	await physics_frames(int(TitanDB.REVERT_TIME * 60.0) + 10)
	assert_eq(t._armor.size(), 0, "the rocks fall away on reverting")
	assert_true(merged.material_overlay == null, "and the skin with them")


func test_heavy_footfalls_shake_and_raise_dust() -> void:
	var t := await _rise()
	var shakes := [0]
	var cb := func(_a: float) -> void: shakes[0] += 1
	Events.camera_shake_requested.connect(cb)
	Input.action_press(InputActions.MOVE_FORWARD)
	var dust_seen := false
	for i in 150:
		await get_tree().physics_frame
		for c in rg.get_children():
			if c is GPUParticles3D and (c as GPUParticles3D).process_material is ParticleProcessMaterial \
					and ((c as GPUParticles3D).process_material as ParticleProcessMaterial).emission_shape == ParticleProcessMaterial.EMISSION_SHAPE_RING:
				dust_seen = true
	Input.action_release(InputActions.MOVE_FORWARD)
	Events.camera_shake_requested.disconnect(cb)
	assert_true(t.footfalls >= 2, "walking lands footfalls (%d in 2.5 s)" % t.footfalls)
	assert_true(shakes[0] >= t.footfalls, "each one shakes the camera")
	assert_true(dust_seen, "and kicks up a ring of dust")
	await physics_frames(30)   # the stride winding down may still land one
	var before := t.footfalls
	await physics_frames(60)
	assert_eq(t.footfalls, before, "standing still lands none")
