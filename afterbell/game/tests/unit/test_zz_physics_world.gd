extends TestCase
## The physics-driven world (Living World stage 8): plants bend away from
## bodies and blasts (shader globals), the player pushes loose props, hits
## shove and break them into splinters, blasts throw them (once per hit),
## a giant's footfall jolts them, they float and splash in water, lock-on
## and soft aim ignore them, footprints appear only on soft ground, a region
## knows its sand, ash and mud and places props, and a swimmer leaves a wake.

var _root: Node3D
var rg: Region


class SandWest:
	extends RefCounted
	## Soft sand west of x = 0, stone east of it.
	func ground_surface(pos: Vector3) -> StringName:
		return &"sand" if pos.x < 0.0 else &""


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _floor(size := 60.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size, 1, size)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_root.add_child(body)


func _crate(at: Vector3, kind := "crate") -> PhysicsProp:
	var p := PhysicsProp.make(kind)
	_root.add_child(p)
	p.global_position = at
	return p


func _player(at: Vector3) -> Player:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = at
	return p


func _flat_speed(p: PhysicsProp) -> float:
	return Vector2(p.linear_velocity.x, p.linear_velocity.z).length()


func test_bodies_and_blasts_feed_the_foliage_shader() -> void:
	var p := _player(Vector3(2, 0, 3))
	await frames(2)
	var src := Reactions.sources()
	assert_true(src.size() >= 1, "the player is a source")
	assert_near((src[0][0] as Vector3).x, 2.0, 0.01, "at the player")
	var s0: Vector4 = Reactions.written[&"bend_s0"]
	assert_near(s0.x, 1.0, 0.001, "body strength reaches the shader")
	Reactions.blast(Vector3(5, 0, 5), 4.0)
	await frames(3)
	var s1: Vector4 = Reactions.written[&"bend_s1"]
	assert_true(s1.x > 0.5, "a fresh blast flattens at full strength (%.2f)" % s1.x)
	var p4: Vector4 = Reactions.written[&"bend_p4"]
	assert_near(p4.x, 5.0, 0.01, "at the blast")
	for i in 6:
		Reactions.blast(Vector3(i, 0, 0), 3.0)
	assert_eq(Reactions._blasts.size(), Reactions.BLAST_SLOTS, "no more blasts kept than the shader has slots")
	await get_tree().create_timer(1.2).timeout
	s1 = Reactions.written[&"bend_s1"]
	assert_near(s1.x + s1.y + s1.z + s1.w, 0.0, 0.001, "blasts spring back and are dropped")
	assert_true(ProjectSettings.has_setting("shader_globals/bend_p7") and ProjectSettings.has_setting("shader_globals/bend_s1"),
		"every global the shader reads is declared")
	p.queue_free()


func test_foliage_bends_grass_more_than_trees() -> void:
	assert_true(Foliage.bend_for("Grass_Common_Short") > Foliage.bend_for("CommonTree_1"), "grass parts more than a tree")
	assert_eq(Foliage.bend_for("Rock_Medium_1"), 0.0, "rocks do not bend")
	var m := Foliage.mesh("Grass_Common_Short")
	assert_true(m != null, "grass mesh loads")
	var sm := m.surface_get_material(0) as ShaderMaterial
	assert_near(float(sm.get_shader_parameter("bend")), Foliage.bend_for("Grass_Common_Short"), 0.001, "the material carries it")


func test_player_pushes_a_crate() -> void:
	_floor()
	var c := _crate(Vector3(0, 0, -1.6))
	var p := _player(Vector3(0, 0.05, 0))
	await physics_frames(10)
	var z0 := c.global_position.z
	p.move_override = Vector2(0, -1)
	await physics_frames(120)
	p.move_override = Vector2.INF
	assert_true(c.global_position.z < z0 - 0.6, "walking into it slides it along (%.2f -> %.2f)" % [z0, c.global_position.z])
	assert_true(p.global_position.z < -0.4, "and the player follows it")


func test_hits_shove_then_break_into_splinters() -> void:
	_floor()
	var c := _crate(Vector3(0, 0, 0))
	await physics_frames(10)
	var src := Node3D.new()
	_root.add_child(src)
	src.global_position = Vector3(-2, 0, 0)
	var broke := [false]
	c.broken.connect(func(_p: PhysicsProp) -> void: broke[0] = true)
	var debris0 := PhysicsProp.debris_alive()
	assert_true(c.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, src, Vector3(4, 0, 0))), "a hit lands")
	await physics_frames(2)
	assert_true(c.linear_velocity.x > 0.5, "and knocks it away from the hitter (%.2f)" % c.linear_velocity.x)
	assert_true(c.is_alive(), "one light hit does not break a crate")
	c.take_hit(Hit.make(10.0, Hit.Kind.HEAVY, src, Vector3(8, 0, 0)))
	c.take_hit(Hit.make(12.0, Hit.Kind.HEAVY, src, Vector3(8, 0, 0)))
	assert_true(broke[0], "enough damage breaks it")
	assert_false(c.is_in_group(PlayerCombat.COMBATANT_GROUP), "a broken crate is no longer a target")
	assert_true(PhysicsProp.debris_alive() > debris0, "it leaves splinters")
	await physics_frames(20)
	var flying := false
	for n in _root.get_children():
		if n is RigidBody3D and not n is PhysicsProp and (n as RigidBody3D).linear_velocity.length() > 0.2:
			flying = true
	assert_true(flying, "the splinters are real bodies that fly")
	await get_tree().create_timer(5.5).timeout
	assert_eq(PhysicsProp.debris_alive(), debris0, "and they clear away")


func test_blast_throws_props_once_per_hit() -> void:
	_floor()
	var near := _crate(Vector3(1.5, 0, 0))
	var far := _crate(Vector3(4.0, 0, 0))
	var out := _crate(Vector3(9.0, 0, 0))
	await physics_frames(10)
	Reactions.blast(Vector3.ZERO, 6.0, 6.0)
	await physics_frames(2)
	assert_true(near.linear_velocity.x > far.linear_velocity.x, "closer props fly faster")
	assert_true(far.linear_velocity.x > 0.2, "outward")
	assert_true(near.linear_velocity.y > 0.0, "and up a little")
	assert_near(_flat_speed(out), 0.0, 0.05, "out of reach: untouched")
	# struck by a hit this frame: the blast that comes with it does not add
	var a := _crate(Vector3(-3, 0, 6))
	var b := _crate(Vector3(3, 0, 6))
	await physics_frames(10)
	var src := Node3D.new()
	_root.add_child(src)
	src.global_position = Vector3(0, 0, 6)
	a.take_hit(Hit.make(1.0, Hit.Kind.PULSE, src, Vector3(-6, 0, 0)))
	b.take_hit(Hit.make(1.0, Hit.Kind.PULSE, src, Vector3(6, 0, 0)))
	Reactions.blast(a.global_position + Vector3(1, 0, 0), 3.0, 6.0)   # reaches a only
	await physics_frames(1)
	assert_near(_flat_speed(a), _flat_speed(b), 0.15, "the hit's push counts once")


func test_giant_footfall_jolts_props_nearby() -> void:
	_floor()
	var near := _crate(Vector3(2, 0, 0))
	var far := _crate(Vector3(12, 0, 0))
	await physics_frames(10)
	Reactions.footfall(Vector3.ZERO, 1.0)
	await physics_frames(2)
	assert_true(near.linear_velocity.y > 0.5, "a crate near the foot hops (%.2f)" % near.linear_velocity.y)
	assert_near(far.linear_velocity.length(), 0.0, 0.05, "one far away does not")


func test_props_float_and_splash() -> void:
	# a pool: floor 8 m down, water to y = 0
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 1, 40)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -8.5, 0)
	_root.add_child(body)
	var w := WaterVolume.make(Vector3(0, -4, 0), Vector3(30, 8, 30), false)
	_root.add_child(w)
	var splashes := WaterFx.splashes
	var c := _crate(Vector3(0, 3, 0), "barrel")
	await physics_frames(60)
	assert_true(c.in_water(), "the barrel is in the water")
	assert_true(WaterFx.splashes > splashes, "and splashed going in")
	await physics_frames(240)
	assert_between(c.global_position.y, -1.0, 0.3, "it floats at the surface (y %.2f)" % c.global_position.y)
	assert_true(c.linear_velocity.length() < 1.0, "bobbing, not sinking or flying")


func test_lock_on_and_soft_aim_ignore_props() -> void:
	_floor()
	var c := _crate(Vector3(0, 0, -3))
	await physics_frames(2)
	var cands := PlayerCombat.candidates_for(get_tree(), &"player")
	var mine := cands.filter(func(d: Dictionary) -> bool: return d.id == c)
	assert_eq(mine.size(), 1, "player attacks can reach a crate")
	assert_eq(CombatResolver.pick_lock_target(Vector3.ZERO, Vector3.FORWARD, 20.0, mine), -1, "but never lock on to it")
	var f := Vector3(0.3, 0, -1).normalized()
	assert_true(CombatResolver.soft_aim(Vector3.ZERO, f, 6.0, 90.0, mine).is_equal_approx(f), "nor soft-aim at it")


func test_footprints_only_on_soft_ground() -> void:
	_floor()
	var ground := SandWest.new()
	Reactions.surface_source = ground
	var p := _player(Vector3(-12, 0.05, 0))
	var seen := []
	p.stepped.connect(func(_at: Vector3, s: StringName) -> void: seen.append(s))
	await physics_frames(10)
	p.move_override = Vector2(1, 0)    # east, across the line at x = 0
	await physics_frames(300)
	p.move_override = Vector2.INF
	assert_true(p.global_position.x > 3.0, "walked from sand onto stone (x %.1f)" % p.global_position.x)
	assert_true(p.steps >= 8, "footsteps by distance (%d)" % p.steps)
	var prints := Reactions.footprints()
	var on_sand := seen.count(&"sand")
	assert_true(on_sand >= 3, "steps on the sand (%d)" % on_sand)
	assert_eq(prints.count, on_sand, "a print for each step on sand, none on stone")
	for i in prints.multimesh.visible_instance_count:
		assert_true(prints.multimesh.get_instance_transform(i).origin.x < 0.5, "every print lies on the sand")


func test_region_knows_its_ground_and_places_props() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	assert_true(Reactions.surface_source == rg, "the region answers for its ground")
	var b := rg.builder
	# beach sand, the burned fields, mud on plain earth in the rain
	var sand := Vector3.ZERO
	var ash := Vector3.ZERO
	var earth := Vector3.ZERO
	for i in 400:
		var a := i * 0.7
		var r := 8.0 + (i % 40) * 1.4
		var p2 := Vector2(cos(a), sin(a)) * r
		var g := b.ground(p2)
		var k := b.ground_kind(g, 0.0)
		if k == &"sand" and sand == Vector3.ZERO:
			sand = g
		elif k == &"ash" and ash == Vector3.ZERO:
			ash = g
		elif k == &"" and earth == Vector3.ZERO and b.path_distance(p2) > 3.0 and not b.is_burned(p2) \
				and b.sand_weight(p2.x, p2.y) < 0.2 and b.ground_kind(g, 1.0) == &"mud":
			earth = g
	assert_true(sand != Vector3.ZERO, "the beach is sand")
	assert_true(ash != Vector3.ZERO, "the burned land is ash")
	assert_true(earth != Vector3.ZERO, "plain earth turns to mud in the rain")
	assert_eq(b.ground_kind(earth + Vector3.UP * 2.0, 1.0), &"", "not on a floor above the ground")
	# loose props, resting on the ground
	await physics_frames(90)
	assert_true(rg.props.size() >= 4, "props are placed (%d)" % rg.props.size())
	for pr in rg.props:
		var g := b.height_at(pr.global_position.x, pr.global_position.z)
		assert_true(pr.global_position.y > g - 0.3, "%s rests on the ground, not through it" % pr.name)


func test_swimmer_leaves_a_wake() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	rg.player.global_position = Vector3(0, -1.2, 76)
	await physics_frames(8)
	assert_true(rg.player.traversal.swimming, "swimming")
	var w0: int = rg.ocean.wakes
	rg.player.move_override = Vector2(1, 0)
	await physics_frames(150)
	rg.player.move_override = Vector2.INF
	assert_true(rg.ocean.wakes >= w0 + 2, "swimming along leaves a wake (%d beats)" % (rg.ocean.wakes - w0))
