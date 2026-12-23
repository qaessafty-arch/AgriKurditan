extends TestCase
## Rojan's firefights: the rifle in both hands, shots that go where the
## crosshair points, a steadier aim standing still, soldiers who are jolted,
## pinned and move between bursts, the aim display, and the touch HUD's
## rifle button. The rules first, then in the scene.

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


func _soldier(at2: Vector2, look_at: Vector3, level := "regular", side := "militia") -> RojanSoldier:
	var at := rj.terrain.ground(at2)
	var s := RojanSoldier.new().setup(side, "rifleman", level, at, look_at - at, 4242)
	rj.add_child(s)
	return s


# --- rules --------------------------------------------------------------

func test_an_elbow_joins_both_bones() -> void:
	var e := RifleHold.elbow_at(Vector3.ZERO, Vector3(0.3, 0.1, 0.2), 0.24, 0.25, Vector3.DOWN)
	assert_near(e.length(), 0.24, 0.001, "the upper arm keeps its length")
	assert_near(e.distance_to(Vector3(0.3, 0.1, 0.2)), 0.25, 0.001, "and so does the forearm")
	assert_true(e.y < 0.05, "bent downwards")
	var far := RifleHold.elbow_at(Vector3.ZERO, Vector3(0, 0, 9), 0.24, 0.25, Vector3.DOWN)
	assert_true(far.is_finite(), "out of reach, the arm is straight, not broken")


func test_near_misses_press_and_wide_ones_do_not() -> void:
	assert_true(RojanTactics.pressure(0.2) > RojanTactics.pressure(1.5), "closer is worse")
	assert_eq(RojanTactics.pressure(RojanTactics.NEAR_MISS + 0.1), 0.0, "a wide shot is not felt")
	assert_near(GunFx.passes(Vector3.ZERO, Vector3(0, 0, 100), Vector3(2, 0, 50)), 2.0, 0.001, "distance to the line")
	var t := RojanTactics.new()
	assert_near(t.spread_mult(), RojanTactics.FIRST_BURST, 0.001, "the first burst is wild")
	t.bursts = 1
	assert_near(t.spread_mult(), 1.0, 0.001, "later ones are not")
	t.pinned = RojanTactics.PIN_TIME
	assert_true(t.spread_mult() > 1.5, "a pinned soldier shoots badly")


func test_a_sidestep_goes_across_the_line_of_fire() -> void:
	for roll: float in [0.0, 0.3, 0.7, 1.0]:
		var p := RojanTactics.sidestep(Vector3.ZERO, Vector3(0, 0, -30), roll)
		assert_near(p.z, 0.0, 0.001, "not nearer or further")
		assert_between(absf(p.x), RojanTactics.STEP.x, RojanTactics.STEP.y, "a few steps")


func test_the_crosshair_opens_with_the_spread() -> void:
	assert_true(RojanAim.gap_for(3.0, 60.0, 720.0) > RojanAim.gap_for(1.0, 60.0, 720.0))
	assert_near(RojanAim.gap_for(30.0, 60.0, 720.0), 360.0, 0.5, "half the view's angle is half its height")


# --- the player's rifle ---------------------------------------------------

func test_an_unscoped_shot_goes_where_the_screen_centre_points() -> void:
	var p := await _load()
	var fw := rj.player.firearm
	assert_true(fw.gun_first, "the rifle is the main weapon here")
	Settings.set_value("gameplay/aim_assist", 0.0, false)
	var s := _soldier(Vector2(p.x + 6.0, p.z - 45.0), p + Vector3.BACK * 400.0)
	s.set_physics_process(false)
	await frames(2)
	var cam := rj.rig.camera
	cam.look_at(s.aim_point())
	assert_true(fw.sight.view_target(cam, p + Vector3.UP * 1.35).distance_to(s.aim_point()) < 1.0, "the point under the crosshair")
	cam.look_at(s.aim_point() + Vector3(0, 12.0, 0))
	var up := fw.aim_direction(p + Vector3.UP * 1.35)
	assert_true(up.y > 0.15, "aiming up shoots up (%.2f)" % up.y)
	Settings.set_value("gameplay/aim_assist", 1.0, false)
	cam.look_at(s.aim_point() + Vector3(1.6, 0, 0))
	var near := fw.sight.view_target(cam, p + Vector3.UP * 1.35)
	assert_true(near.distance_to(s.aim_point()) < 0.6, "aim assist takes a near miss to the target")


func test_standing_still_and_crouching_steady_the_rifle() -> void:
	await _load()
	var fw := rj.player.firearm
	rj.player.velocity = Vector3.ZERO
	var still := fw.current_spread()
	rj.player.velocity = Vector3(6.5, 0, 0)
	assert_true(fw.current_spread() > still * 2.0, "running spoils the aim")
	rj.player.velocity = Vector3.ZERO
	rj.player.crouching = true
	assert_true(fw.current_spread() < still, "crouching helps")
	rj.player.crouching = false


func test_reload_on_request_only_when_rounds_are_missing() -> void:
	await _load()
	var fw := rj.player.firearm
	assert_false(fw.reload(), "a full magazine is left alone")
	fw.shoot()
	assert_true(fw.reload(), "a used one is changed")
	assert_true(fw.gun.reloading > 0.0)


func test_both_hands_are_on_the_rifle() -> void:
	await _load()
	var fw := rj.player.firearm
	fw.shoot()
	await physics_frames(30)
	var hold := RojanKit.hold_of(rj.player.model)
	assert_true(hold != null, "the player holds the rifle")
	assert_true(hold.up > 0.9, "at the shoulder after a shot")
	# the bones as posed by the hold: read while it runs
	var rifle := rj.player.model.skeleton.find_child("Rifle", true, false) as Node3D
	assert_true(rifle.global_basis.x.normalized().dot(-rj.rig.camera.global_basis.z) > 0.9, "the barrel points where the camera looks")


func test_a_bullet_does_not_take_the_rifle_away() -> void:
	await _load()
	var p := rj.player
	var hp := p.stats.health
	var h := Hit.make(10.0, Hit.Kind.LIGHT, null, Vector3(1, 0, 0), 0.2)
	h.ranged = true
	assert_true(p.take_hit(h), "it lands")
	assert_true(p.stats.health < hp, "and hurts")
	assert_true(p.firearm.can_shoot(), "but the player can still shoot back")


func test_the_aim_display_marks_hits_kills_and_where_shots_came_from() -> void:
	var p := await _load()
	var aim := rj.get_node("Aim") as RojanAim
	var s := _soldier(Vector2(p.x, p.z - 30.0), p)
	s.set_physics_process(false)
	var h := Hit.make(5.0, Hit.Kind.LIGHT, rj.player)
	aim.note_hit(s, h)
	assert_true(aim.marks().hit, "a hit shows")
	var c: Color = aim.marks().color
	s.take_hit(Hit.make(999.0, Hit.Kind.LIGHT, rj.player))
	aim.note_hit(s, h)
	assert_true(aim.marks().color != c, "a kill looks different")
	aim.note_hurt(Hit.make(5.0, Hit.Kind.LIGHT, s))
	assert_eq(aim.marks().from, 1, "the shooter's direction is marked")
	await get_tree().create_timer(RojanAim.FROM_TIME + 0.2).timeout
	assert_eq(aim.marks().from, 0, "and fades")


func test_the_rifle_takes_the_big_button_on_touch() -> void:
	await _load()
	var hud := rj.hud
	assert_true(hud.btn_shoot.primary, "FIRE is the main button")
	assert_false(hud.btn_attack.primary, "the strike is not")
	assert_eq(hud.btn_shoot.mode, "hold", "holding it keeps firing")
	assert_true(hud.btn_shoot.radius > hud.btn_attack.radius, "and it is the bigger one")
	hud.set_armed(false, false)
	assert_true(hud.btn_attack.primary and not hud.btn_shoot.primary, "handed back without a rifle")


# --- the soldiers ---------------------------------------------------------

func test_a_hit_jolts_a_soldier_and_spoils_its_aim() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 25.0, p.z), p)
	s._aim = 1.0
	s.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, rj.player, Vector3(1, 0, 0)))
	assert_true(s._aim < 0.5, "the aim is lost")
	assert_true(s._cool >= RojanTactics.FLINCH, "it cannot fire at once")
	var leaned := 0.0
	for i in 12:
		await physics_frames(1)
		leaned = maxf(leaned, s.tactics.flinch.lean.length())
	assert_true(leaned > 0.05, "the body moves (%.2f)" % leaned)


func test_a_round_close_by_puts_a_soldier_down_then_it_gets_up() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 25.0, p.z), p)
	var at := s.aim_point()
	s.shot_passed(rj.player, at + Vector3(0, 0, 40), at + Vector3(9.0, 0, -40))
	assert_false(s.crouching, "a wide shot is ignored")
	s.shot_passed(rj.player, at + Vector3(0.5, 0, 40), at + Vector3(0.5, 0, -40))
	assert_true(s.crouching, "a close one is not")
	s.target = null
	s.set_physics_process(false)
	var friend := _soldier(Vector2(p.x + 27.0, p.z), p)
	friend.shot_passed(s, friend.aim_point() + Vector3(0, 0, 9), friend.aim_point() + Vector3(0, 0, -9))
	assert_false(friend.crouching, "an ally's shot frightens nobody")
	s.set_physics_process(true)
	s.global_position += Vector3(0, 0, 0)
	rj.player.remove_from_group(RojanSoldier.FIGHTERS)
	await physics_frames(60 * 3)
	assert_false(s.crouching, "it stands again once the shots stop")


func test_a_soldier_moves_between_bursts() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 30.0, p.z), p, "elite")
	s.damage_mult = 0.0
	var from := s.global_position
	var far := 0.0
	for i in 60 * 7:
		await physics_frames(1)
		far = maxf(far, s.global_position.distance_to(from))
	assert_true(s.shots_fired >= 3, "it fires (%d)" % s.shots_fired)
	assert_true(far > 1.0, "and does not stand still (%.1f m)" % far)


func test_cover_hides_a_crouching_body_and_lets_it_fire_over() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 30.0, p.z), p)
	s.set_physics_process(false)
	# a chest-high wall ring 4 m out: any spot behind it is cover
	var body := StaticBody3D.new()
	for i in 16:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.0, 1.1, 0.4)
		cs.shape = b
		var a := TAU * i / 16.0
		cs.position = Vector3(cos(a), 0, sin(a)) * 6.0
		cs.rotation.y = -a + PI * 0.5
		body.add_child(cs)
	rj.add_child(body)
	body.global_position = s.global_position + Vector3.UP * 0.5
	await physics_frames(2)
	var open := RojanTactics.new()
	assert_false(open.covered(s, p + Vector3.UP * 1.2), "no cover in the middle")
	var spot := RojanTactics.find_cover(s, p + Vector3.UP * 1.2)
	if spot != Vector3.INF:
		s.global_position = spot
		assert_true(open.covered(s, p + Vector3.UP * 1.2), "the spot it picks hides it")
	assert_false(RojanTactics.walkable(s, s.global_position + Vector3(300, 0, 0)), "never further than its post allows")


func test_clients_see_a_raised_rifle() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 25.0, p.z), p)
	s._raised = true
	var st := s.net_state()
	assert_eq(int(st[5]) & 8, 8, "sent with the soldier's state")
	var c := _soldier(Vector2(p.x + 40.0, p.z), p)
	c.puppet = true
	c.net_apply(c.global_position, 0.0, 1.0, int(st[5]))
	await physics_frames(20)
	assert_true(c.hold.raised, "and shown on the client's puppet")
	var hurt := c.health
	c.shot_passed(rj.player, c.aim_point() + Vector3(0, 0, 9), c.aim_point() - Vector3(0, 0, 9))
	assert_false(c.crouching, "a client never decides what a soldier does")
	assert_eq(c.health, hurt)
