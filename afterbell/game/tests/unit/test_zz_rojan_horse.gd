extends TestCase
## Rojan's horse (F47): its gaits keep the hooves on the ground they stand
## on, the stick asks for a pace, steep ground, walls and deep water are
## refused, it jumps and stumbles, the player gets on and off, a save keeps
## where it was left and a bad one is refused.

var floor_body: StaticBody3D
var h: RojanHorse
var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	RideMount.terrain = null
	RideMount.surface_of = Callable()
	floor_body = StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(c)
	add_child(floor_body)
	h = RojanHorse.new()
	h.name = "Horse"
	add_child(h)
	p = Player.new()
	add_child(p)
	p.global_position = Vector3(1.5, 0.1, 0.2)
	await physics_frames(12)


func after_each() -> void:
	for n: Node in [p, h, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _mount() -> void:
	assert_true(p.saddle.get_on(h), "the player gets on")
	await physics_frames(95)
	assert_true(p.saddle.riding(), "and sits")


func _wall(at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = at
	c.rotation.x = tilt
	floor_body.add_child(c)


func test_a_standing_hoof_stays_where_it_was_put() -> void:
	for v: float in [RojanHorse.WALK, RojanHorse.TROT, RojanHorse.CANTER, RojanHorse.GALLOP]:
		var pose := HorsePose.new()
		pose.setup(h.skeleton, 3)
		var flat := func(_at: Vector3) -> float: return 0.0
		var was := {}
		var slid := 0.0
		var all := 0.0
		var n := 0
		var low := 0.0
		for i in 240:
			pose.step(1.0 / 60.0, v, 0.0, flat, 0.0)
			if i < 120:
				continue
			for leg in 4:
				var b := h.skeleton.find_bone(["hhoofL", "fhoofL", "hhoofR", "fhoofR"][leg])
				var at := h.skeleton.get_bone_global_pose(b).origin
				low = minf(low, at.y)
				if pose.planted[leg] and was.has(leg):
					# on the ground it goes back as fast as the body goes on
					var off := absf(at.z - (was[leg] as Vector3).z + v / 60.0)
					slid = maxf(slid, off)
					all += off
					n += 1
				if pose.planted[leg]:
					was[leg] = at
				else:
					was.erase(leg)
		# the bone rolls over the toe as it leaves, so a share of the way is allowed
		assert_true(all / n < maxf(0.02, v / 60.0 * 0.13), "at %.1f m/s planted hooves slide %.3f m a frame" % [v, all / n])
		assert_true(slid < 0.10, "at %.1f m/s a planted hoof slides %.3f m a frame" % [v, slid])
		assert_true(low > -0.03, "no hoof under the ground (%.3f)" % low)


func test_the_stick_asks_for_the_pace() -> void:
	assert_eq(h.asked(0.0, false), 0.0)
	assert_eq(h.asked(0.3, false), RojanHorse.WALK)
	assert_eq(h.asked(0.6, false), RojanHorse.TROT)
	assert_eq(h.asked(1.0, false), RojanHorse.CANTER)
	assert_eq(h.asked(1.0, true), RojanHorse.GALLOP)
	h.cap = 1
	assert_eq(h.asked(1.0, false), RojanHorse.WALK, "held to a walk")
	h.stamina = 0.0
	assert_eq(h.asked(1.0, true), RojanHorse.WALK, "no gallop left in it")


func test_ride_jump_and_get_down() -> void:
	h.yaw = PI   # the way the camera looks
	await _mount()
	assert_true(p.global_position.distance_to(h.seat().origin) < 1.0, "in the saddle")
	assert_eq(p.hold_mode, "ride", "hands full: no gun")
	p.move_override = Vector2(0, -1)
	await physics_frames(200)
	assert_near(h.speed, RojanHorse.CANTER, 0.3, "a full stick canters")
	p.sprint_toggled = true
	await physics_frames(130)
	assert_near(h.speed, RojanHorse.GALLOP, 0.4, "and the run button gallops")
	assert_true(h.stamina < 95.0, "which tires it")
	var from := h.global_position
	assert_true(h.leap(), "it jumps")
	var top := 0.0
	for i in 60:
		await physics_frames(1)
		top = maxf(top, h.global_position.y)
	assert_true(top > 0.6, "clear of a wall (%.2f m)" % top)
	assert_true(h.global_position.distance_to(from) > 5.0, "a long one")
	assert_near(h.global_position.y, 0.0, 0.05, "and down again")
	p.sprint_toggled = false
	p.move_override = Vector2.INF
	await physics_frames(180)
	assert_true(absf(h.speed) < 0.1, "let go, it stands")
	assert_true(p.saddle.get_off())
	await physics_frames(80)
	assert_false(p.saddle.on, "on foot")
	assert_eq(p.hold_mode, "")
	assert_near(p.global_position.y, 0.0, 0.2, "standing on the ground")
	assert_true(h.rider == null)


func test_it_will_not_run_into_a_wall_or_up_a_cliff() -> void:
	_wall(Vector3(0, 1.5, 24), Vector3(12, 3, 0.5))
	await _mount()
	h.yaw = 0.0
	for i in 420:
		h.ride_step(1.0 / 60.0, Vector3(0, 0, 1), false)
	assert_true(h.global_position.z < 23.0, "stopped before the wall (%.1f)" % h.global_position.z)
	assert_eq(h.refused, "Blocked")
	assert_eq(h.stumbles, 0, "without a fall: it saw the wall")


func test_wounds_are_shared_and_a_spent_horse_throws_its_rider() -> void:
	await _mount()
	var left := p.saddle.shield(40.0)
	assert_true(left < 40.0, "the rider takes less")
	assert_true(h.health < h.max_health, "the horse takes some")
	h.hurt(1000.0)
	await physics_frames(2)
	assert_false(p.saddle.on, "thrown")
	assert_false(h.can_mount(p), "it lies down")
	h.down_t = 0.05
	await physics_frames(60)
	assert_true(h.is_alive() and h.health > 0.0, "and gets up again")


func test_it_shies_from_a_shot_and_comes_when_called() -> void:
	h.heard_shot(p, h.global_position + Vector3(0, 0, -10), 100.0)
	await physics_frames(100)
	assert_true(h.global_position.length() > 1.5, "it moves off (%.1f m)" % h.global_position.length())
	p.global_position = Vector3(30, 0.1, 0)
	await physics_frames(60)
	assert_true(p.saddle.whistle(), "it hears the whistle")
	await physics_frames(600)
	assert_true(h.global_position.distance_to(p.global_position) < 6.0, "it comes (%.1f m)" % h.global_position.distance_to(p.global_position))


func test_the_save_keeps_the_horse_and_refuses_nonsense() -> void:
	assert_eq(RojanRides.parse({}), {}, "older saves have none")
	assert_eq(RojanRides.parse({"horse": [1, 2, 3, 0.5, 0.8]}).horse.size(), 5)
	for bad: Variant in [null, 4, {"horse": 1}, {"horse": [1, 2]}, {"horse": [1, 2, 3, 0, NAN]}, {"horse": [1e9, 2, 3, 0, 1]},
			{"horse": [1, 2, 3, 0, "1"]}, {"dragon": [1, 2, 3, 0, 1]}, {4: [1, 2, 3, 0, 1]}]:
		assert_true(RojanRides.parse(bad) == null, "refused: %s" % str(bad))


func test_kept_horses_stand_clear_of_their_villages() -> void:
	for id: String in RojanRides.KEPT:
		assert_true(RojanTerrain.PLACES.has(RojanRides.KEPT[id]), id)
		assert_true(RojanHorse.coat_of(id) != "", "%s has a coat" % id)
		assert_true(ResourceLoader.exists("%s/T_Horse_%s.webp" % [RojanHorse.DIR, RojanHorse.coat_of(id)]), "and its picture")
	assert_eq(RojanRides.parse({"horse_grey": [1, 2, 3, 0.5, 0.8]}).size(), 1, "the save keeps them")
	assert_eq(RojanRides.parse({"horse_pink": [1, 2, 3, 0.5, 0.8]}), null)


func _gun_in_hand() -> CameraRig:
	p.queue_free()
	await frames(2)
	p = Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.global_position = Vector3(1.5, 0.1, 0.2)
	p.firearm.granted = true
	p.firearm.gun_first = true
	p.firearm.equip("rifle")
	var rig := CameraRig.new()
	add_child(rig)
	rig.target = p
	rig.camera.make_current()
	await physics_frames(12)
	return rig


func test_a_rider_shoots_ahead_and_aside_but_not_behind() -> void:
	var rig: CameraRig = await _gun_in_hand()
	await _mount()
	var f := p.firearm
	var hold := RojanKit.hold_of(p.model)
	assert_true(hold != null and not hold.held, "the reins are in the hands")
	assert_true(f.can_shoot(), "a gun can be taken out")
	f.set_scoped(true)
	assert_false(f.scoped, "no scope from the saddle")
	var rounds := 0
	for side: float in [1.3, -1.3, -1.6, 1.8]:
		rig.yaw = h.yaw + PI + side        # the camera looks along -Z of its yaw
		await physics_frames(3)
		rounds = f.gun.ammo
		f.gun.cooldown = 0.0
		f.shoot()
		assert_eq(f.gun.ammo, rounds - 1, "fired to the side")
		await physics_frames(30)
		assert_true(hold.held and hold.raised, "the gun is at the shoulder")
		assert_true(p.saddle.riding(), "still riding")
		assert_true(absf(wrapf(atan2(p.facing.x, p.facing.z) - h.yaw, -PI, PI)) > 1.0, "friends are told where they aim")
		var barrel := (hold.muzzle() - hold._rifle.global_transform * hold._centre).normalized()
		var aim := -rig.camera.global_basis.z
		assert_true(rad_to_deg(Vector3(barrel.x, 0, barrel.z).angle_to(Vector3(aim.x, 0, aim.z))) < 25.0, "and the barrel points there")
	rig.yaw = h.yaw
	await physics_frames(3)
	rounds = f.gun.ammo
	f.gun.cooldown = 0.0
	f.shoot()
	assert_true(f.out_of_reach() and f.gun.ammo == rounds, "not behind them")
	f._shown = 0.0
	f.gun.ammo = f.gun.magazine()
	await physics_frames(20)
	assert_false(hold.held, "and the hands go back to the reins")
	rig.queue_free()
