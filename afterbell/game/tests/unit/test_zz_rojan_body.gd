extends TestCase
## What rounds and running do to a body in Rojan: the chest thrown by a hit
## and turned by the side that was struck, a struck leg, the gun out of a
## dead man's hands, the rifle carried up at a sprint and the bolt worked.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func _load() -> Vector3:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var g := rj.terrain.ground(Vector2(120.0, 260.0))
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(10)
	return rj.player.global_position


func _round(amount: float, at: Vector3) -> Hit:
	var h := Hit.make(amount, Hit.Kind.LIGHT, rj.player, Vector3(0, 0, -2))
	h.point = at
	h.ranged = true
	return h


func test_a_hit_throws_the_chest_and_a_leg_hit_slows() -> void:
	var p := await _load()
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", rj.terrain.ground(Vector2(p.x, p.z - 12.0)), Vector3.BACK, 4242)
	rj.add_child(s)
	await physics_frames(20)
	var side := s.model.global_basis.x * 0.18
	s.take_hit(_round(20.0, s.aim_point() + side))
	assert_true(s.hold._twist != 0.0, "turned by the side it was struck")
	var one := signf(s.hold._twist)
	await physics_frames(6)
	assert_true(s.hold._reel.lean.length() > 0.02, "thrown (%.3f)" % s.hold._reel.lean.length())
	assert_eq(s._limp, 0.0, "a chest hit is no limp")
	side = s.model.global_basis.x * 0.18
	s.take_hit(_round(5.0, s.aim_point() - side))
	assert_true(signf(s.hold._twist) == -one, "the other side turns the other way")
	s.take_hit(_round(5.0, s.global_position + Vector3.UP * 0.3))
	assert_true(s._limp > 1.0, "a leg hit slows")
	await physics_frames(90)
	assert_true(s.hold._reel.lean.length() < 0.01, "and stands straight again")


func test_the_dead_drop_their_guns() -> void:
	var p := await _load()
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", rj.terrain.ground(Vector2(p.x, p.z - 12.0)), Vector3.BACK, 4242)
	rj.add_child(s)
	await physics_frames(20)
	s.take_hit(_round(999.0, s.aim_point()))
	var g := rj.find_child("FallenGun*", true, false) as GunDrop
	assert_true(g != null, "a gun falls")
	await physics_frames(120)
	assert_near(g.global_position.y, rj.terrain.height(g.global_position.x, g.global_position.z), 0.4, "to the ground")


func test_the_player_drops_the_gun_when_down_and_has_it_again() -> void:
	await _load()
	var hold := RojanKit.hold_of(rj.player.model)
	assert_true(hold._rifle.visible)
	rj.player.take_hit(Hit.make(9999.0, Hit.Kind.HEAVY, null))
	await physics_frames(5)
	assert_false(hold._rifle.visible, "out of the hands")
	assert_true(get_tree().root.find_child("FallenGun*", true, false) != null, "and on the ground")
	rj.player.stats.heal_full()
	rj.player.revive()
	await physics_frames(5)
	assert_true(hold._rifle.visible, "in hand again")


func test_a_sprint_carries_the_rifle_up_and_a_shot_works_the_bolt() -> void:
	await _load()
	var hold := RojanKit.hold_of(rj.player.model)
	assert_true(hold._run == 0.0, "standing")
	rj.player.sprint_toggled = true
	Input.action_press(InputActions.MOVE_FORWARD)
	await physics_frames(70)
	assert_true(hold._run > 0.9, "carried up at a sprint (pace %.1f)" % hold._pace)
	Input.action_release(InputActions.MOVE_FORWARD)
	rj.player.sprint_toggled = false
	await physics_frames(60)
	assert_true(hold._run < 0.1, "and lowered again")
	rj.player.firearm.shoot()
	await physics_frames(20)
	assert_between(hold._bolt_t, 0.1, 0.6, "the bolt is being worked")
	await physics_frames(60)
	assert_eq(hold._bolt_t, 1.0, "and is home")
	assert_true(rj.has_node("Casings") or rj.find_child("Casings", true, false) != null or get_tree().current_scene.has_node("Casings"), "its case is out")


func test_a_hit_on_a_far_enemy_is_counted_when_it_lands() -> void:
	var p := await _load()
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", rj.terrain.ground(Vector2(p.x, p.z - 90.0)), Vector3.BACK, 4242)
	rj.add_child(s)
	s.set_physics_process(false)
	await physics_frames(5)
	rj.player.firearm.set_scoped(true)
	await frames(30)
	rj.rig.camera.look_at(s.aim_point())
	var aim := rj.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is RojanAim)[0] as RojanAim
	rj.player.firearm.shoot()
	assert_eq(aim.counter.hits, 0, "nothing yet")
	await physics_frames(20)
	assert_eq(aim.counter.hits, 1, "one hit")
	assert_true(aim.counter.total > 30.0, "its damage shown (%.0f)" % aim.counter.total)
	rj.player.firearm.set_scoped(false)


func test_the_host_allows_for_a_round_s_flight() -> void:
	await _load()
	var rn := RojanNet.new()
	var r := RemotePlayer.new().setup(7, "Friend", 0, "peshmerga")
	rj.add_child(r)
	r.global_position = rj.player.global_position
	rn._trail[7] = [[Time.get_ticks_msec() / 1000.0 - 0.5, r.global_position + Vector3(3, 0, 0)],
		[Time.get_ticks_msec() / 1000.0 - 5.0, r.global_position + Vector3(90, 0, 0)]]
	var stood := rn._stood(r)
	assert_eq(stood.size(), 2, "where it stood half a second ago counts, not five seconds ago")
	assert_near(stood[1].distance_to(r.global_position), 3.0, 0.01)
	rn.free()


func test_leaving_the_map_lets_go_of_its_ground() -> void:
	await _load()
	assert_true(RojanSoldier.terrain != null)
	rj.queue_free()
	await frames(3)
	assert_true(RojanSoldier.terrain == null, "soldiers' ground")
	assert_true(RojanAnimal.terrain == null, "animals' ground")


func test_aim_turns_smoothly_between_directions_a_hair_apart() -> void:
	var a := Vector3(-0.727449, 0.02, 0.68).normalized()
	for by: float in [1e-7, 1e-4, 0.3, 3.0]:
		var b := (a + Vector3(by, by, 0.0)).normalized()
		var d := RojanSoldier.turned(a, b, 0.13)
		assert_near(d.length(), 1.0, 0.0001, "a direction still")
		assert_true(d.dot(b) >= a.dot(b) - 0.000001, "no further from it")
	assert_eq(RojanSoldier.turned(a, -a, 0.1), -a, "right behind: at once")
