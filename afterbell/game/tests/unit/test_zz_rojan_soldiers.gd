extends TestCase
## Rojan, Stage 2 (docs/ROJAN.md): the soldiers stand where the plan puts
## them, on their own side's ground; the bot levels get stronger; sight
## stops at ridges; a militia rifleman and a sniper hurt a player in the
## open; the player's rifle hits through its scope, a head shot does more,
## and an ally is never hit; far soldiers sleep; a downed player wakes at
## the base; and the touch HUD shows the rifle's buttons.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)


## Moves the player to open ground at `p` (the river crossing by default,
## far from every squad) with the ground built under it.
func _open_ground(p := Vector2(120.0, 260.0)) -> Vector3:
	var g := rj.terrain.ground(p)
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	rj.player.last_safe_position = g + Vector3.UP * 0.2
	await physics_frames(10)
	return rj.player.global_position


func _soldier(side: String, role: String, level: String, at2: Vector2, look_at: Vector3) -> RojanSoldier:
	var at := rj.terrain.ground(at2)
	var s := RojanSoldier.new().setup(side, role, level, at, look_at - at, 4242)
	rj.add_child(s)
	return s


func test_the_squads_stand_on_their_own_ground() -> void:
	await _load()
	var want := {"peshmerga": 0, "militia": 0}
	for id: String in RojanForces.SQUADS:
		for sq: Array in RojanForces.SQUADS[id]:
			want[sq[0]] += int(sq[3])
	assert_eq(rj.forces.alive("peshmerga"), want.peshmerga, "every Peshmerga post is manned")
	assert_eq(rj.forces.alive("militia"), want.militia, "every militia post is manned")
	for s in rj.forces.soldiers:
		var side := rj.terrain.side_at(Vector2(s.global_position.x, s.global_position.z))
		if s.side == "peshmerga":
			assert_eq(side, "peshmerga", "%s stands in Peshmerga ground" % s.name)
		else:
			assert_true(RojanForces.BEATS.has(s.place) or side in ["militia", "contested"], "%s stands in militia or contested ground (%s)" % [s.name, side])
		assert_near(s.global_position.y, rj.terrain.height(s.global_position.x, s.global_position.z) + s.ground_offset, 0.05, "on the ground (or on a fort tower)")
	assert_true(rj.forces.get_children().any(func(n: Node) -> bool: return n is StaticBody3D), "sandbag posts are built")


func test_bot_levels_get_stronger() -> void:
	var order := ["recruit", "regular", "veteran", "elite"]
	for i in range(1, order.size()):
		var a: Dictionary = RojanSoldier.LEVELS[order[i - 1]]
		var b: Dictionary = RojanSoldier.LEVELS[order[i]]
		assert_true(b.health > a.health and b.spread < a.spread and b.react < a.react and b.sight > a.sight,
			"%s is tougher, steadier, quicker and sees further than %s" % [order[i], order[i - 1]])
	var ridge: Array = RojanForces.SQUADS.high_pass
	assert_eq(ridge[0][2], "elite", "the high pass holds the strongest fighters")


func test_sight_stops_at_a_ridge() -> void:
	var t := RojanTerrain.new()
	RojanSoldier.terrain = t
	var c := Vector2(-60.0, -1480.0)   # the high pass, between peaks
	var low_a := t.ground(c + Vector2(-600, 0)) + Vector3.UP * 1.5
	var low_b := t.ground(c + Vector2(600, 0)) + Vector3.UP * 1.5
	var high_a := low_a + Vector3.UP * 3000.0
	var high_b := low_b + Vector3.UP * 3000.0
	assert_true(RojanSoldier.clear_terrain(high_a, high_b), "nothing rises 3 km up")
	# somewhere on a 1.2 km line through mountains the ground is in the way
	var blocked := false
	for k in 8:
		var a := t.ground(Vector2(-1500 + k * 300, -1700)) + Vector3.UP * 1.5
		var b := t.ground(Vector2(-1500 + k * 300, -500)) + Vector3.UP * 1.5
		if not RojanSoldier.clear_terrain(a, b):
			blocked = true
	assert_true(blocked, "a ridge between two soldiers hides them from each other")


func test_a_militia_rifleman_hurts_a_player_in_the_open() -> void:
	await _load()
	var p := await _open_ground()
	var hp := rj.player.stats.health
	var s := _soldier("militia", "rifleman", "elite", Vector2(p.x + 35.0, p.z), p)
	await physics_frames(60 * 6)
	assert_true(s.state == RojanSoldier.State.FIGHT, "it fights the player it sees")
	assert_true(s.shots_fired > 0, "it fires (%d rounds)" % s.shots_fired)
	assert_true(rj.player.stats.health < hp or rj.player.stats.is_down(), "and hurts the player (%.0f -> %.0f)" % [hp, rj.player.stats.health])


func test_a_sniper_takes_aim_and_hits_a_player_who_keeps_still() -> void:
	await _load()
	var p := await _open_ground()
	var hp := rj.player.stats.health
	# a spot 180 m off with a clear view of the player over the ground
	RojanSoldier.terrain = rj.terrain
	var spot := Vector2.INF
	for k in 24:
		var q := Vector2(p.x, p.z) + Vector2.from_angle(k * TAU / 24.0) * 180.0
		var eye := rj.terrain.ground(q) + Vector3.UP * 1.0
		if RojanSoldier.clear_terrain(eye, p + Vector3.UP * 1.15):
			spot = q
			break
	assert_true(spot != Vector2.INF, "a sniper's spot with a view")
	var s := _soldier("militia", "sniper", "elite", spot, p)
	var glinted := false
	for i in 60 * 8:
		await physics_frames(1)
		if s._glint.visible:
			glinted = true
	assert_true(glinted, "the scope glints while it aims")
	assert_true(s.shots_fired > 0, "it fires")
	assert_true(rj.player.stats.health < hp or rj.player.stats.is_down(), "and a still target is hit (%.0f -> %.0f)" % [hp, rj.player.stats.health])


func test_the_rifle_scope_zooms_and_hits_far() -> void:
	await _load()
	var p := await _open_ground()
	var fw := rj.player.firearm
	assert_eq(fw.gun.id, "rifle", "Rojan hands over the rifle")
	var s := _soldier("militia", "rifleman", "regular", Vector2(p.x, p.z - 200.0), p + Vector3.BACK * 400.0)
	s.set_physics_process(false)   # a still, unaware target
	fw.set_scoped(true)
	assert_true(fw.scoped, "lock-on works the scope")
	await frames(30)
	assert_true(rj.rig.camera.fov < 25.0, "the view narrows (fov %.1f)" % rj.rig.camera.fov)
	var hp := s.health
	rj.rig.camera.look_at(s.aim_point())
	assert_true(fw.shoot().is_empty(), "not there yet: a round takes time to fly 200 m")
	assert_eq(s.health, hp, "unhurt while it is on its way")
	await physics_frames(40)
	var got := fw.landed
	assert_eq(got.get("target"), s, "the shot goes where the scope looks, 200 m out")
	assert_between(hp - s.health, 40.0, 62.0, "a body shot at range (%.1f)" % (hp - s.health))
	assert_true(s.state in [RojanSoldier.State.ALERT, RojanSoldier.State.FIGHT], "it knows it was shot")
	for i in 90:
		await physics_frames(1)   # the bolt is worked
	var s2 := _soldier("militia", "rifleman", "regular", Vector2(p.x + 20.0, p.z - 150.0), p + Vector3.BACK * 400.0)
	s2.set_physics_process(false)
	await frames(2)
	# 150 m, zeroed at 100: held a little over, as the scope's ticks say
	rj.rig.camera.look_at(s2.head_point() + Vector3.UP * 150.0 * tan(RojanScope.fall_angle(150.0, Bullets.speed_of("rifle"))))
	fw.shoot()
	await physics_frames(30)
	got = fw.landed
	assert_eq(got.get("target"), s2, "a second target")
	assert_true(float(got.get("damage", 0.0)) > 100.0, "a head shot does far more (%.1f)" % float(got.get("damage", 0.0)))
	assert_false(s2.is_alive(), "and drops it")
	fw.set_scoped(false)
	await frames(30)
	assert_true(rj.rig.camera.fov > 40.0, "unscoped, the view widens again")


func test_the_player_never_hits_a_peshmerga_ally() -> void:
	await _load()
	var p := await _open_ground()
	var ally := _soldier("peshmerga", "rifleman", "regular", Vector2(p.x, p.z - 30.0), p)
	ally.set_physics_process(false)
	rj.player.firearm.set_scoped(true)
	await frames(20)
	rj.rig.camera.look_at(ally.aim_point())
	var hp := ally.health
	rj.player.firearm.shoot()
	await physics_frames(30)
	assert_true(rj.player.firearm.landed.is_empty(), "the shot passes an ally by")
	assert_eq(ally.health, hp, "unhurt")


func test_far_soldiers_sleep_and_near_ones_wake() -> void:
	await _load()
	await physics_frames(40)
	var f := rj.player.global_position
	for s in rj.forces.soldiers:
		var d := Vector2(s.global_position.x - f.x, s.global_position.z - f.z).length()
		if d > RojanForces.ACTIVE + 20.0:
			assert_false(s.can_process(), "%s, %.0f m off, sleeps" % [s.name, d])
		elif d < RojanForces.ACTIVE - 20.0:
			assert_true(s.can_process(), "%s, %.0f m off, is awake" % [s.name, d])


func test_a_downed_player_wakes_at_the_base() -> void:
	await _load()
	await _open_ground()
	var h := Hit.make(9999.0, Hit.Kind.HEAVY, null)
	rj.player.take_hit(h)
	await physics_frames(10)
	assert_true(rj.player.stats.is_down(), "down")
	await get_tree().create_timer(3.0).timeout
	await physics_frames(5)
	var base: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	var p := rj.player.global_position
	assert_false(rj.player.stats.is_down(), "back on their feet")
	assert_true(Vector2(p.x, p.z).distance_to(base) < 60.0, "at the base")
	assert_true(rj.player.input_enabled, "in control again")


func test_a_place_is_cleared_when_its_last_fighter_falls() -> void:
	await _load()
	var cleared: Array[String] = []
	rj.forces.place_cleared.connect(func(id: String) -> void: cleared.append(id))
	var start := rj.forces.alive("militia")
	for s in rj.forces.soldiers:
		if s.place == "sniper_ridge":
			s.take_hit(Hit.make(9999.0, Hit.Kind.HEAVY, null))
	assert_eq(cleared, ["sniper_ridge"] as Array[String], "the ridge is reported cleared once")
	assert_eq(rj.forces.alive("militia"), start - 3, "three fewer fighters")
	assert_false(rj.hud.objective_label.text.contains("fighters left"), "a mission's step stands alone: one thing at a time")
	var was := [rj.mission, rj.hosts]
	rj.mission = null
	rj.hosts = null
	rj._update_objective()
	assert_true(rj.hud.objective_label.text.contains(str(start - 3)), "with no step to do it counts what is left")
	rj.mission = was[0]
	rj.hosts = was[1]


func test_the_touch_hud_shows_the_rifle_buttons() -> void:
	await _load()
	var touch := Settings.touch_controls_visible()
	assert_eq(rj.hud.btn_shoot.visible, touch, "the shoot button (touch: %s)" % touch)
	assert_eq(rj.hud.btn_lock.visible, touch, "the scope button")


func test_only_the_rifle_has_a_scope() -> void:
	for k: String in Firearm.KINDS:
		assert_true(Firearm.MAX_RANGE >= float(Firearm.KINDS[k].range), "MAX_RANGE covers %s" % k)
	assert_true(Firearm.new("rifle").scope_zoom() > 1.0 and Firearm.new("sidearm").scope_zoom() == 1.0, "only the rifle has a scope")
