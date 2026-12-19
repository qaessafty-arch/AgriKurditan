extends TestCase
## Phase 2 / Stage 6: physics deaths. Humanoid enemies and the hero fall as
## ragdolls (eleven physical bones) on medium quality and up, pushed by the
## blow; on low, or past the cap, they keep the death clip.

var _q := ""


func before_each() -> void:
	_q = str(Settings.get_value("graphics/quality"))
	Settings.set_value("graphics/quality", "medium", false)
	TestWorld.floor(self)


func after_each() -> void:
	Settings.set_value("graphics/quality", _q, false)
	await frames(2)


func _model(outfit: String, at: Vector3) -> CharacterModel:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var m := CharacterModel.new()
	m.outfit = outfit
	root.add_child(m)
	return m


func test_both_rigs_fall_and_come_to_rest_on_the_ground() -> void:
	for outfit in ["forest", "huntress"]:
		var m := _model(outfit, Vector3(0 if outfit == "forest" else 6, 0, 0))
		await physics_frames(3)
		var r := Ragdoll.fall(m, Vector3(2, 1, 0))
		assert_true(r != null, "%s: a ragdoll" % outfit)
		if r == null:
			continue
		assert_eq(r.bones.size(), Ragdoll.SEGMENTS.size(), "%s: eleven bodies" % outfit)
		var start := r.hips()
		await physics_frames(150)
		var h := r.hips()
		assert_true(h.y < start.y - 0.4, "%s: the hips dropped (%.2f -> %.2f)" % [outfit, start.y, h.y])
		assert_true(h.y > -0.2, "%s: and lie on the floor, not through it (%.2f)" % [outfit, h.y])
		assert_true(h.x > start.x + 0.2, "%s: pushed along the blow (dx %.2f)" % [outfit, h.x - start.x])
		for pb in r.bones:
			assert_true(pb.global_position.y > -0.3, "%s: %s above the floor" % [outfit, pb.name])
		r.stop()
		m.get_parent().queue_free()
	await physics_frames(2)
	assert_eq(Ragdoll.active, 0, "freed bodies leave the count")


func test_low_quality_keeps_the_death_clip() -> void:
	Settings.set_value("graphics/quality", "low", false)
	var m := _model("forest", Vector3.ZERO)
	await physics_frames(2)
	assert_true(Ragdoll.fall(m, Vector3.ZERO) == null, "no ragdoll on low")


func test_at_most_four_fall_at_once() -> void:
	var held: Array[Ragdoll] = []
	for i in Ragdoll.MAX_ACTIVE + 1:
		var m := _model("forest", Vector3(i * 3.0, 0, 8))
		await physics_frames(1)
		var r := Ragdoll.fall(m, Vector3.ZERO)
		if r:
			held.append(r)
	assert_eq(held.size(), Ragdoll.MAX_ACTIVE, "the fifth plays the clip")
	for r in held:
		r.model.get_parent().queue_free()
	await physics_frames(2)
	assert_eq(Ragdoll.active, 0)


func test_an_enemy_dies_as_a_ragdoll() -> void:
	var e := Enemy.new()
	e.archetype = "grunt"
	add_child(e)
	e.global_position = Vector3(0, 0, -10)
	await physics_frames(4)
	var hit := Hit.new()
	hit.amount = 9999.0
	hit.knockback = Vector3(0, 0, -4)
	e.take_hit(hit)
	await physics_frames(2)
	assert_true(e.ragdoll != null, "the grunt falls as a ragdoll")
	await physics_frames(60)
	assert_true(e.ragdoll.hips().z < -10.2, "knocked back along the blow")


func test_the_hero_gets_up_where_the_body_lies() -> void:
	var p := TestWorld.player(self, Vector3(0, 0.05, 12))
	await physics_frames(6)
	p.velocity = Vector3(5, 0, 0)
	p._on_downed()
	assert_true(p.ragdoll != null, "the hero falls as a ragdoll")
	await physics_frames(120)
	var h := p.ragdoll.hips()
	p.revive()
	assert_true(p.ragdoll == null, "ragdoll gone on revive")
	assert_near(p.global_position.x, h.x, 0.05, "stands where the hips lay")
	await physics_frames(10)
	assert_true(p.is_on_floor(), "on the ground")
