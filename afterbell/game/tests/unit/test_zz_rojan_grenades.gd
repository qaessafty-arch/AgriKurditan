extends TestCase
## Grenades and going round in pairs (Rojan): a lob lands where it was
## meant; the blast hurts less the further off and not through a wall; the
## player throws by the grenade button and carries only so many; a militia
## rifleman throws at an enemy who hides, men run from one that has landed,
## one of a pair goes round; and the host refuses throws nobody could make.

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
	var g := rj.terrain.ground(Vector2(120.0, 260.0))   # open, far from every squad
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(10)
	return rj.player.global_position


func _soldier(at2: Vector2, look_at: Vector3, seed_value := 4242, level := "regular") -> RojanSoldier:
	var at := rj.terrain.ground(at2)
	var s := RojanSoldier.new().setup("militia", "rifleman", level, at, look_at - at, seed_value)
	s.place = "test_post"
	rj.add_child(s)
	return s


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	rj.add_child(b)
	b.global_position = at
	return b


func test_a_lob_lands_where_it_was_meant() -> void:
	for d: float in [6.0, 14.0, 24.0]:
		var from := Vector3(0, 1.8, 0)
		var to := Vector3(d, 0.0, d * 0.2)
		var v := Grenade.lob(from, to)
		assert_true(v.length() <= Grenade.MAX_SPEED + 0.01, "no harder than an arm throws")
		var p := from
		while p.y > 0.0:
			p += v * 0.005
			v.y -= Grenade.FALL * 0.005
		assert_true(p.distance_to(to) < 0.4, "%.0f m: lands %.2f m off" % [d, p.distance_to(to)])
	assert_near(Grenade.lob(Vector3.ZERO, Vector3(200, 0, 0)).length(), Grenade.MAX_SPEED, 0.01, "too far: as hard as it goes")


func test_the_blast_fades_and_stops_at_a_wall() -> void:
	assert_eq(Grenade.force_at(1.0), 1.0, "square on")
	assert_true(Grenade.force_at(4.0) > Grenade.force_at(6.0) and Grenade.force_at(6.0) > 0.0, "less further off")
	assert_eq(Grenade.force_at(Grenade.REACH), 0.0, "and then nothing")
	var p := await _load()
	var near := _soldier(Vector2(p.x + 3.0, p.z - 30.0), p)
	var walled := _soldier(Vector2(p.x - 3.0, p.z - 30.0), p, 77)
	for s: RojanSoldier in [near, walled]:
		s.set_physics_process(false)
	var at := rj.terrain.ground(Vector2(p.x, p.z - 30.0))
	_wall(at + Vector3(-1.5, 1.0, 0.0), Vector3(0.3, 5.0, 8.0))
	await physics_frames(2)
	var g := Grenade.launch(rj, at + Vector3.UP * 0.3, Vector3.ZERO, rj.player, func() -> Array: return [near, walled])
	g.fuse = 0.2
	await physics_frames(20)
	assert_true(near.health < near.max_health - 50.0, "the one beside it is hurt (%.0f)" % near.health)
	assert_eq(walled.health, walled.max_health, "the one behind a wall is not")
	assert_false(is_instance_valid(g), "it is gone")


func test_the_grenade_button_throws_and_they_run_out() -> void:
	var p := await _load()
	assert_true(rj.hud.btn_grenade.icon_name == "grenade" and rj.hud.btn_grenade.badge == str(RojanGrenades.CARRIED), "the button shows a grenade and how many")
	var s := _soldier(Vector2(p.x, p.z - 17.0), p + Vector3.BACK * 400.0)
	s.set_physics_process(false)
	rj.player.facing = Vector3.FORWARD
	rj.rig.camera.look_at(s.global_position + Vector3.UP * 0.4)
	var press := InputEventAction.new()
	press.action = InputActions.GRENADE
	press.pressed = true
	Input.parse_input_event(press)
	await physics_frames(6)
	assert_true(rj.grenades.throwing(), "the button starts a throw")
	assert_true(RojanKit.hold_of(rj.player.model).tossing(), "and the arm goes with it")
	assert_true(rj.player.firearm.shoot().is_empty(), "no shot meanwhile")
	await physics_frames(60)
	assert_eq(rj.grenades.left, RojanGrenades.CARRIED - 1, "one less")
	assert_eq(get_tree().get_nodes_in_group(Grenade.GROUP).size(), 1, "it is in the air or on the ground")
	await physics_frames(60 * 4)
	assert_true(s.health < s.max_health, "and it went off by the soldier (%.0f left)" % s.health)
	press.pressed = false
	Input.parse_input_event(press)
	rj.grenades.left = 0
	assert_false(rj.grenades.throw_one(), "none left, no throw")


func test_a_hidden_player_gets_a_grenade() -> void:
	var p := await _load()
	RojanManoeuvre._thrown.clear()
	var s := _soldier(Vector2(p.x, p.z - 20.0), p)
	s.target = rj.player
	s.last_seen = p + Vector3.UP
	s.state = RojanSoldier.State.FIGHT
	# a wall over head height between them, nearer the player
	_wall(p + Vector3(0, 0.4, -4.0), Vector3(30.0, 3.4, 0.4))
	var got := [false]
	s.threw.connect(func(_s: RojanSoldier, _f: Vector3, _v: Vector3) -> void: got[0] = true)
	var hp := rj.player.stats.health
	for i in 60 * 12:
		await physics_frames(1)
		s.unseen = maxf(s.unseen, 0.5) if not s.sees(rj.player) else 0.0
		if got[0]:
			break
	assert_true(got[0], "it throws one over")
	assert_eq(s.manoeuvre.grenades, 0, "its only one")
	var lived := false
	for i in 60 * 5:
		await physics_frames(1)
		lived = lived or not get_tree().get_nodes_in_group(Grenade.GROUP).is_empty()
	assert_true(lived and get_tree().get_nodes_in_group(Grenade.GROUP).is_empty(), "which flew and went off (health %.0f -> %.0f)" % [hp, rj.player.stats.health])


func test_soldiers_run_from_one_that_has_landed() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x, p.z - 60.0), p + Vector3.BACK * 400.0)
	await physics_frames(2)
	var g := Grenade.launch(rj, s.global_position + Vector3(1.5, 0.3, 0.0), Vector3.ZERO, rj.player, func() -> Array: return [s])
	var from := g.global_position
	await physics_frames(int(60 * (Grenade.FUSE - 0.1)))
	assert_true(s.global_position.distance_to(from) > 5.0, "it got %.1f m away" % s.global_position.distance_to(from))


func test_one_of_a_pair_goes_round_while_the_other_covers() -> void:
	var p := await _load()
	var a := _soldier(Vector2(p.x - 4.0, p.z - 50.0), p, 11)
	var b := _soldier(Vector2(p.x + 4.0, p.z - 50.0), p, 12)
	var lone := RojanManoeuvre.partners(a)
	assert_true(lone.is_empty(), "nobody to go with before the fight")
	rj.player.stats.max_health = 5000.0
	rj.player.stats.health = 5000.0
	var went: RojanSoldier = null
	var both := false
	for i in 60 * 14:
		await physics_frames(1)
		if a.manoeuvre.flanking() and b.manoeuvre.flanking():
			both = true
		if went == null:
			went = a if a.manoeuvre.flanking() else (b if b.manoeuvre.flanking() else null)
	assert_true(went != null, "one of them goes round")
	assert_false(both, "never both")
	if went == null:
		return
	var other := b if went == a else a
	var d0 := Vector3(0, 0, -1)
	var now := went.global_position - p
	assert_true(rad_to_deg(Vector3(now.x, 0, now.z).angle_to(d0)) > 25.0, "it is well to the side (%.0f degrees)" % rad_to_deg(Vector3(now.x, 0, now.z).angle_to(d0)))
	assert_true(other.shots_fired > 0, "while the other fired")


func test_the_host_counts_a_friends_grenades() -> void:
	var peer := {}
	var t := 100.0
	for i in RojanGrenades.CARRIED:
		assert_true(Net.grenade_allowed(peer, t), "number %d" % (i + 1))
		assert_false(Net.grenade_allowed(peer, t + 0.1), "not two in one throw")
		t += 1.5
	assert_false(Net.grenade_allowed(peer, t), "no more than are carried")
	assert_true(Net.grenade_allowed(peer, t + RojanGrenades.REFILL + 1.0), "another once it is given back")
	assert_false(Net.grenade_allowed(peer, t + RojanGrenades.REFILL + 3.0), "one, not a new set")
