extends TestCase
## Transformation milestone C: hollows keep their outfit texture readable,
## with the rim, telegraph and dissolve in the same single-pass material,
## and melee or lunge windups draw a cone matching the hit test.

var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child(_root)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 1, 40)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_root.add_child(floor_body)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	await frames(2)


func _enemy(kind := "grunt") -> Enemy:
	var e := Enemy.new()
	e.archetype = kind
	_root.add_child(e)
	return e


func _meshes(e: Enemy) -> Array:
	return e.model.skeleton.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)


func test_outfit_stays_textured_in_one_pass() -> void:
	var e := _enemy()
	await physics_frames(2)
	var ms := _meshes(e)
	assert_true(ms.size() > 0, "model meshes")
	for mi: MeshInstance3D in ms:
		assert_true(mi.material_override == null, "no whole-body override")
		assert_true(mi.material_overlay == null, "no second pass")
		var sk := mi.get_active_material(0) as ShaderMaterial
		assert_true(sk != null and sk.shader == Enemy.SKIN_SHADER, "skin shader on %s" % mi.name)
		if bool(sk.get_shader_parameter("has_tex")):
			assert_true(sk.get_shader_parameter("albedo_tex") != null, "outfit texture kept")
	assert_true(e._skins.size() <= 4, "one material per texture (%d)" % e._skins.size())


func test_look_parameters_reach_the_outfit() -> void:
	var e := _enemy()
	await physics_frames(2)
	e.mat.set_shader_parameter("charge", 0.7)
	e.mat.set_shader_parameter("dissolve", 0.4)
	await physics_frames(2)
	for sk in e._skins:
		assert_near(float(sk.get_shader_parameter("charge")), 0.7, 0.001, "charge synced")
		assert_near(float(sk.get_shader_parameter("dissolve")), 0.4, 0.001, "dissolve synced")


func test_melee_windup_draws_matching_cone() -> void:
	var e := _enemy("grunt")
	await physics_frames(1)
	var atk: Dictionary = Enemy.ARCHETYPES.grunt.attacks[0]
	e._start_attack(atk, null)
	var cones: Array = _root.find_children("*", "Telegraph", true, false).filter(func(t: Telegraph) -> bool: return t.arc_deg > 0.0)
	assert_eq(cones.size(), 1, "one cone")
	var t: Telegraph = cones[0]
	assert_near(t.arc_deg, float(atk.arc), 0.01, "arc matches the hit arc")
	assert_near(t.radius, float(atk.reach) * float(e._def.scale) ** 0.5 + 0.35, 0.01, "reach matches the hit test")
	e.facing = Vector3(1, 0, 0)
	await physics_frames(3)
	assert_near(t.rotation.y, PI * 0.5, 0.05, "cone turns with the enemy")
	await get_tree().create_timer(float(atk.windup) + 0.6).timeout
	assert_false(is_instance_valid(t), "cone gone after the strike")


func test_slam_still_uses_ring() -> void:
	var e := _enemy("brute")
	await physics_frames(1)
	var slam: Dictionary = Enemy.ARCHETYPES.brute.attacks[0]
	assert_eq(slam.kind, "slam", "brute's first attack is the slam")
	e._start_attack(slam, null)
	var rings: Array = _root.find_children("*", "Telegraph", true, false).filter(func(t: Telegraph) -> bool: return t.arc_deg == 0.0)
	assert_eq(rings.size(), 1, "slam ring")
