extends TestCase
## The Pegasus, end to end in a real land (Greece): the wild one lands to
## graze, grain wins it over, and then it is a mount: walk, gallop on its
## stamina, take off, climb, glide down, land, kick what is in front, get
## off. Once bonded it follows into other lands and is never wild again.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		if rg.player and rg.player.mount_rider.riding():
			rg.player.mount_rider.force_off()
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _load(id: String) -> void:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	await physics_frames(4)


## Dry, gentle ground with room to run 40 m along +x.
func _open_spot() -> Vector3:
	var b := rg.builder
	var c := rg.player.global_position
	for r in range(6, 160, 6):
		for i in 16:
			var a := TAU * float(i) / 16.0
			var p := Vector2(c.x, c.z) + Vector2(cos(a), sin(a)) * float(r)
			var ok := true
			var h0 := b.height_at(p.x, p.y)
			for k in 9:
				var q := p + Vector2(float(k) * 5.0, 0.0)
				var h := b.height_at(q.x, q.y)
				if h < RegionBuilder.SEA_LEVEL + 0.6 or absf(h - h0) > 4.0:
					ok = false
					break
			if ok:
				return Vector3(p.x, h0, p.y)
	return Vector3.INF


func _pegasus_at(at: Vector3) -> Creature:
	var c := rg._add_creature("pegasus", at + Vector3.UP * 9.0)
	c.home = at
	c._begin_graze()
	return c


func _place_player(at: Vector3) -> void:
	var p := rg.player
	p.global_position = Vector3(at.x, rg.builder.height_at(at.x, at.z) + 0.3, at.z)
	p.reset_physics_interpolation()
	p.camera_yaw = 0.0


func _land_and_tame() -> Creature:
	var at := _open_spot()
	assert_true(at != Vector3.INF, "Greece has open ground")
	if at == Vector3.INF:
		return null
	_place_player(at + Vector3(0, 0, 9))
	var c := _pegasus_at(at)
	for i in 900:
		await physics_frames(1)
		if c.ground_phase == "ground":
			break
	assert_eq(c.ground_phase, "ground", "the pegasus came down to graze")
	assert_true(c.graze_landings > 0, "and counted the landing")
	c._graze_t = 999.0   # hold it there for the test
	rg.player.global_position = c.global_position + c.facing.cross(Vector3.UP) * 2.5 + Vector3.UP * 0.3
	rg.player.reset_physics_interpolation()
	for i in 60:
		await physics_frames(1)
		if rg.player.is_on_floor():
			break
	c._on_bond_used(rg.player)
	assert_near(c.trust, 0.0, 0.01, "an empty hand wins no trust")
	Campaign.satchel.add("grain", 3)
	for i in 3:
		assert_false(c.bonded, "not yet bonded after %d grain" % i)
		c._on_bond_used(rg.player)
	assert_true(c.bonded, "three grain and it trusts you")
	assert_eq(Campaign.satchel.count("grain"), 0, "the grain was eaten")
	assert_true(Campaign.world.flags.get(Creature.mount_flag("pegasus"), false), "the bond is saved")
	assert_false(c.is_in_group(PlayerCombat.COMBATANT_GROUP), "and it is no longer game")
	return c


func test_wild_pegasus_grazes_and_is_tamed() -> void:
	await _load("greece")
	var wild := false
	for c: Creature in rg.creatures:
		if is_instance_valid(c) and c.species == "pegasus":
			wild = true
	assert_true(wild, "a wild pegasus lives in Greece")
	var c := await _land_and_tame()
	if c == null:
		return
	await physics_frames(2)
	var it := c.get_node("Bond") as Interactable
	assert_eq(it.prompt, "Ride", "now it offers a ride")
	assert_true(it.enabled, "while it stands on the ground")


func test_ride_walk_gallop_fly_land_dismount() -> void:
	await _load("greece")
	var c := await _land_and_tame()
	if c == null:
		return
	var p := rg.player
	var mr := p.mount_rider
	await physics_frames(4)
	assert_true(mr.mount_on(c), "you climb on")
	assert_true(mr.riding(), "riding")
	assert_eq(p.collision_layer, 0, "the rider does not collide on its own")
	# walk it along the open ground
	var start := c.global_position
	p.move_override = Vector2(1, 0)
	await physics_frames(90)
	var walked := Vector2(c.global_position.x - start.x, c.global_position.z - start.z).length()
	assert_true(walked > 4.0, "it carries you along (%.1f m)" % walked)
	assert_true(p.global_position.distance_to(c.global_position) < 2.6, "you sit on its back")
	# gallop: faster, and it tires
	var st := mr.stamina
	p.sprint_toggled = true
	await physics_frames(150)
	var sp := Vector2(c.velocity.x, c.velocity.z).length()
	assert_true(sp > float(c.def.ride.trot), "a gallop beats a trot (%.1f m/s)" % sp)
	assert_true(mr.stamina < st, "galloping costs its stamina (%.0f -> %.0f)" % [st, mr.stamina])
	p.sprint_toggled = false
	# take off
	mr.jump()
	assert_eq(mr.phase, "takeoff", "JUMP takes off")
	for i in 240:
		await physics_frames(1)
		if mr.phase == "air":
			break
	assert_eq(mr.phase, "air", "and it is flying")
	mr.climb_held = true
	await physics_frames(150)
	mr.climb_held = false
	var g := c._ground(c.global_position.x, c.global_position.z)
	assert_true(c.global_position.y - g > 6.0, "holding RISE climbs (%.1f m up)" % (c.global_position.y - g))
	assert_true(mr.max_height > 6.0, "max height %.1f" % mr.max_height)
	assert_false(mr.dismount(), "no stepping off in the air")
	assert_true(mr.riding(), "still riding")
	# stick pulled back to brake into a slow glide, dive held: it comes down
	# where it is (over land) and lands
	p.move_override = Vector2(-c.facing.x, -c.facing.z)
	mr.dive_held = true
	for i in 900:
		await physics_frames(1)
		if mr.phase == "ground":
			break
	mr.dive_held = false
	p.move_override = Vector2.ZERO
	assert_eq(mr.phase, "ground", "it came down and landed")
	assert_eq(mr.takeoffs, 1, "one takeoff")
	assert_eq(mr.landings, 1, "one landing")
	await physics_frames(10)
	assert_true(mr.dismount(), "off on the ground")
	assert_false(mr.riding(), "not riding")
	assert_true(p.collision_layer != 0, "the rider collides again")
	await physics_frames(20)
	assert_true(p.is_on_floor(), "and stands on the ground")
	assert_true(c.rider == null and c.follow_target == p, "the pegasus keeps near you")


func test_mounted_kick_hits() -> void:
	await _load("greece")
	var c := await _land_and_tame()
	if c == null:
		return
	var mr := rg.player.mount_rider
	var p := rg.player
	await physics_frames(4)
	assert_true(mr.mount_on(c), "mounted")
	await physics_frames(2)
	var at := c.global_position + c.facing * (float(c.def.radius) + 1.4)
	var wolf := rg._add_creature("ash_wolf", at)
	wolf.state = Creature.State.WANDER
	await physics_frames(1)
	wolf.global_position = Vector3(at.x, c._ground(at.x, at.z) + 0.1, at.z)
	var hp := wolf.health
	var n := mr.strike()
	assert_true(n >= 1, "the kick lands (%d)" % n)
	assert_true(wolf.health < hp, "and hurts (%.0f -> %.0f)" % [hp, wolf.health])
	assert_eq(mr.strike(), 0, "not again before it recovers")


func test_bonded_pegasus_follows_into_other_lands() -> void:
	Campaign.world.flags[Creature.mount_flag("pegasus")] = true
	await _load("ash")
	await physics_frames(6)
	assert_eq(rg.companions.size(), 1, "your pegasus came with you to the Kingdom of Ash")
	var c: Creature = rg.companions[0]
	assert_true(c.bonded, "bonded")
	assert_eq(c.get_parent(), rg, "kept by the region, not the land, so it crosses borders")
	assert_true(c.global_position.distance_to(rg.player.global_position) < 12.0, "beside you")
	rg.queue_free()
	await frames(2)
	await _load("greece")
	await physics_frames(6)
	for w: Creature in rg.creatures:
		if is_instance_valid(w):
			assert_true(w.species != "pegasus", "no wild pegasus once yours is tamed")
	assert_eq(rg.companions.size(), 1, "only your own")


## Co-op: a friend's mount is drawn here from what their device sends, as a
## puppet nobody here can strike, feed or ride; they sit in its saddle.
func test_friends_mount_is_drawn_from_their_word() -> void:
	await _load("greece")
	var r := RemotePlayer.new().setup(31, "Friend", 0)
	rg.add_child(r)
	var at := rg.player.global_position + Vector3(6, 0, 0)
	r.set_state(at + Vector3.UP * 1.0, 0.0, 0.0, true, 0.0, 1.0, rg.region_id)
	await frames(2)
	r.set_mount("pegasus", "ground", at, 0.3, 0.0, 0.0, "walk")
	await physics_frames(2)
	var m := r.mount
	assert_true(m != null and is_instance_valid(m), "their pegasus appears")
	assert_true(m.puppet and m.bonded, "a puppet, already bonded")
	assert_false(m.is_in_group(PlayerCombat.COMBATANT_GROUP), "not a target")
	assert_false(m.take_hit(Hit.make(50.0, Hit.Kind.HEAVY, rg.player, Vector3.ZERO)), "our blows pass it by")
	assert_eq(r.animator.mode, "ride", "they sit in its saddle")
	# their device flies it up: ours follows
	var up := at + Vector3(4, 12, 0)
	for i in 30:
		r.set_state(up + Vector3.UP * 1.0, 0.0, 9.0, true, 0.0, 1.0, rg.region_id)
		r.set_mount("pegasus", "air", up, 0.3, -0.2, 0.1, "move")
		await physics_frames(1)
	assert_true(m.global_position.distance_to(up) < 1.5, "it follows them into the air")
	# they get off: still there, they stand up
	r.set_mount("pegasus", "", at, 0.3, 0.0, 0.0, "walk")
	await frames(1)
	assert_eq(r.animator.mode, "ground", "off the saddle")
	assert_true(is_instance_valid(m), "the mount stays by them")
	# no mount any more, or they leave: it goes
	r.set_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0, "")
	await frames(2)
	assert_false(is_instance_valid(m), "gone with no word of it")
	r.set_mount("pegasus", "ground", at, 0.0, 0.0, 0.0, "idle")
	var m2 := r.mount
	r.queue_free()
	await frames(2)
	assert_false(is_instance_valid(m2), "and gone when they leave")


## The host's snapshot of wildlife leaves our own mount out: it goes to the
## others as ours, so it is never drawn twice or ridden off by the host.
func test_own_mount_is_not_wildlife() -> void:
	Campaign.world.flags[Creature.mount_flag("pegasus")] = true
	await _load("greece")
	await physics_frames(6)
	assert_eq(rg.companions.size(), 1, "our pegasus is here")
	var nw := NetWorld.new().setup(rg)
	rg.add_child(nw)
	await frames(1)
	var snap := nw.creature_snapshot()
	for e: Array in snap:
		assert_true(str(e[1]) != "pegasus", "the snapshot holds no pegasus")
	assert_true(snap.size() > 0, "but the wildlife is there (%d)" % snap.size())
	assert_eq(nw.own_mount(), rg.companions[0], "it goes out as ours instead")
	nw.queue_free()
	await frames(1)


## With a second companion out, the one we sit on is the one the others see
## (the co-op smoke test once sent the idle one, so the host never saw the
## client fly).
func test_own_mount_is_the_one_we_ride() -> void:
	Campaign.world.flags[Creature.mount_flag("pegasus")] = true
	await _load("greece")
	await physics_frames(6)
	var second := rg.summon_companion("pegasus")
	assert_eq(rg.companions.size(), 2, "two pegasi out")
	var nw := NetWorld.new().setup(rg)
	rg.add_child(nw)
	await frames(1)
	assert_eq(nw.own_mount(), rg.companions[0], "on foot, the first one goes out")
	rg.player.mount_rider.mount = second
	assert_eq(nw.own_mount(), second, "in the saddle, the one we ride")
	rg.player.mount_rider.mount = null
	nw.queue_free()
	await frames(1)


## A ridden mount leans its weight on a loose crate in its way and shoves
## it aside, instead of stopping dead against it (seed 1 once parked a
## crate on the test's track and the pegasus stood still against it).
func test_ridden_mount_shoves_a_crate_aside() -> void:
	await _load("greece")
	var c := await _land_and_tame()
	if c == null:
		return
	var p := rg.player
	await physics_frames(4)
	assert_true(p.mount_rider.mount_on(c), "you climb on")
	await physics_frames(10)
	var crate := PhysicsProp.make("crate")
	rg.add_child(crate)
	# straight ahead of the mount, so it rides on without turning first (a
	# turn from where it happened to face carried it into the scenery)
	var lane := Vector3(c.facing.x, 0.0, c.facing.z).normalized()
	var at := c.global_position + lane * 3.0
	crate.global_position = Vector3(at.x, rg.builder.height_at(at.x, at.z) + 0.05, at.z)
	await physics_frames(20)
	var crate_at := crate.global_position
	var start := c.global_position
	# steer along the lane every frame: the stick is camera-relative, and the
	# camera swings round behind the mount as it moves
	for k in 90:
		var d := lane.rotated(Vector3.UP, -p.camera_yaw)
		p.move_override = Vector2(d.x, d.z)
		await physics_frames(1)
	p.move_override = Vector2.INF
	assert_true(crate.global_position.distance_to(crate_at) > 0.5, "the crate was shoved (%.2f m)" % crate.global_position.distance_to(crate_at))
	var went := (c.global_position - start).dot(lane)
	assert_true(went > 4.0, "and the mount kept going (%.1f m)" % went)


## A landing that drifts off the shore over deep water lifts back into the
## air, instead of following the bed down and touching down under the sea
## (the co-op smoke test once landed its pegasus 4.6 m under water, and it
## beat straight back up, so the rider could not get off).
func test_landing_over_deep_water_lifts_off_again() -> void:
	await _load("greece")
	var c := await _land_and_tame()
	if c == null:
		return
	var mr := rg.player.mount_rider
	await physics_frames(4)
	assert_true(mr.mount_on(c), "mounted")
	var p := rg.player.global_position
	var sea := rg.sea_spot(Vector2(p.x, p.z), 4.0)
	assert_true(sea != Vector3.INF, "deep water in this land")
	if sea == Vector3.INF:
		return
	c.global_position = Vector3(sea.x, RegionBuilder.SEA_LEVEL + 1.0, sea.z)
	c.reset_physics_interpolation()
	mr.phase = "landing"
	mr._t = 0.0
	var lowest := INF
	for i in 90:
		await physics_frames(1)
		lowest = minf(lowest, c.global_position.y)
	assert_true(mr.phase != "ground", "it did not touch down at sea (%s)" % mr.phase)
	assert_true(lowest > RegionBuilder.SEA_LEVEL - 0.9, "nor dived to the bed (lowest %.1f m)" % lowest)
