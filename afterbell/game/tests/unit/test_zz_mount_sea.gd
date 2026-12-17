extends TestCase
## The Tide Orca, the sea mount, in a real coastal land (Greece): it rests
## at the surface off the shore, two smoked fish offered from the water
## win it over; ridden it swims along the surface, sprints, breaches out
## of the water, dives with you (your breath runs, and it takes you up for
## air), bites, and lets you off into the sea; once bonded it swims after
## you and comes round to you when left far behind.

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


func _orca() -> Creature:
	for k: Creature in rg.creatures + rg.companions:
		if is_instance_valid(k) and k.species == "tide_orca":
			return k
	return null


## A heading from `from` with deep water for 48 m (Vector3.ZERO if none).
func _open_sea(from: Vector3, c: Creature) -> Vector3:
	for i in 32:
		var a := TAU * float(i) / 32.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var ok := true
		for k in range(1, 13):
			var q := from + d * float(k) * 4.0
			if not c.sea_deep_at(q.x, q.z, 4.0):
				ok = false
				break
		if ok:
			return d
	return Vector3.ZERO


## Look along `d`: the stick held forward (FWD) then swims that way (the
## camera swings in behind a mount, so forward stays forward).
const FWD := Vector2(0, -1)


func _steer(p: Player, d: Vector3) -> void:
	p.camera_yaw = atan2(-d.x, -d.z)
	rg.rig.yaw = p.camera_yaw   # the rig owns the yaw


func _swim_beside(p: Player, c: Creature) -> void:
	var side := c.facing.cross(Vector3.UP).normalized()
	p.global_position = c.global_position + side * 2.6
	p.global_position.y = c.sea_top() - PlayerTraversal.FLOAT_DEPTH
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	for i in 60:
		await physics_frames(1)
		if p.traversal.swimming:
			break


func _tame() -> Creature:
	var c := _orca()
	assert_true(c != null, "a tide orca off Greece")
	if c == null:
		return null
	var p := rg.player
	await _swim_beside(p, c)   # near enough that it is awake
	c._graze_t = 0.05   # due a rest
	for i in 120:
		await physics_frames(1)
		if c.ground_phase == "ground":
			break
	assert_eq(c.ground_phase, "ground", "the orca lay at the surface to rest")
	var fy := func() -> float: return c.sea_top() - float(c.def.ride.float)
	for i in 300:
		await physics_frames(1)
		if Vector2(c.velocity.x, c.velocity.z).length() < 0.3 and absf(c.global_position.y - fy.call()) < 0.3:
			break
	await physics_frames(3)
	assert_eq(c.anim_key, "idle", "lying still")
	assert_true(absf(c.global_position.y - fy.call()) < 0.4, "its back at the surface (%.2f m off)" % (c.global_position.y - fy.call()))
	c._graze_t = 999.0
	await _swim_beside(p, c)   # it drifted while settling
	assert_true(p.traversal.swimming, "you swim out to it")
	var it := c.get_node("Bond") as Interactable
	assert_eq(it.prompt, "Offer smoked fish 0/2", "it would take smoked fish")
	assert_true(it.enabled, "while it rests")
	c._on_bond_used(p)
	assert_near(c.trust, 0.0, 0.01, "an empty hand wins no trust")
	Campaign.satchel.add("smoked_fish", 2)
	for i in 2:
		c._on_bond_used(p)
	assert_true(c.bonded, "two smoked fish and it is yours")
	assert_true(Campaign.world.flags.get(Creature.mount_flag("tide_orca"), false), "saved")
	await physics_frames(2)
	assert_eq(it.prompt, "Ride", "now it offers a ride")
	assert_true(c.get_parent() == rg and rg.companions.has(c) and not rg.creatures.has(c), "the Region keeps it now, not the land")
	return c


func test_wild_tide_orca_lives_off_greece() -> void:
	await _load("greece")
	var n := 0
	for c: Creature in rg.creatures:
		if is_instance_valid(c) and c.species == "tide_orca":
			n += 1
			assert_false(c.bonded, "wild")
			assert_near(float(c.def.aggro), 0.0, 0.01, "and leaves you be unless struck")
			assert_true(c.water == rg.ocean.sea, "it lives in the sea")
			assert_true(c.sea_deep_at(c.global_position.x, c.global_position.z), "in deep water")
			assert_true(absf(c.global_position.y - c.sea_top()) < 2.5, "near the surface")
	assert_eq(n, 1, "one tide orca off Greece")


func test_tame_ride_sprint_breach_dive_dismount() -> void:
	await _load("greece")
	var c := await _tame()
	if c == null:
		return
	var p := rg.player
	var mr := p.mount_rider
	assert_true(mr.mount_on(c), "you climb on from the water")
	assert_false(p.traversal.swimming, "carried, not swimming")
	await physics_frames(2)
	assert_eq(mr.phase, "sea", "at the surface")
	assert_eq(rg.hud.btn_jump.text, "BREACH", "JUMP reads BREACH")
	assert_eq(rg.hud.btn_dodge.text, "DIVE", "DODGE reads DIVE")
	var d := _open_sea(c.global_position, c)
	assert_true(d != Vector3.ZERO, "open sea ahead")
	if d == Vector3.ZERO:
		return
	_steer(p, d)
	# swim along the surface
	var start := c.global_position
	p.move_override = FWD
	await physics_frames(90)
	assert_true(c.global_position.distance_to(start) > 4.0, "it carries you along (%.1f m)" % c.global_position.distance_to(start))
	assert_true(c.anim_key in ["move", "run"], "swimming (%s)" % c.anim_key)
	assert_true(absf(c.global_position.y - (c.sea_top() - float(c.def.ride.float))) < 0.5, "along the surface")
	assert_false(mr.rider_under(), "your head above the water")
	# sprint
	var st := mr.stamina
	p.sprint_toggled = true
	await physics_frames(90)
	var sp := Vector2(c.velocity.x, c.velocity.z).length()
	assert_true(sp > float(c.def.ride.cruise), "a sprint beats a cruise (%.1f m/s)" % sp)
	assert_eq(c.anim_key, "run", "the full stroke")
	assert_true(mr.stamina < st, "sprinting tires it (%.0f -> %.0f)" % [st, mr.stamina])
	p.sprint_toggled = false
	p.move_override = FWD * 0.3
	await physics_frames(30)
	# breach
	var top := -INF
	var y0 := c.sea_top()
	mr.stamina = float(c.def.ride.stamina)
	mr.jump()
	assert_eq(mr.phase, "breach", "JUMP breaches")
	assert_false(mr.dismount(), "no stepping off mid-air")
	for i in 150:
		await physics_frames(1)
		top = maxf(top, c.global_position.y - y0)
		if mr.phase == "sea":
			break
	assert_eq(mr.phase, "sea", "and back into the sea")
	assert_true(top > 1.0, "clear of the water by %.1f m" % top)
	assert_eq(mr.breaches, 1, "one breach")
	# dive
	p.move_override = Vector2.ZERO
	await physics_frames(20)
	mr.dive_held = true
	for i in 120:
		await physics_frames(1)
		if mr.max_depth > 2.5:
			break
	assert_eq(mr.phase, "deep", "DIVE takes it under")
	assert_eq(mr.dives, 1, "one dive")
	assert_true(mr.max_depth > 2.0, "down %.1f m" % mr.max_depth)
	assert_true(mr.rider_under(), "you with it")
	await physics_frames(2)
	assert_eq(rg.hud.btn_jump.text, "RISE", "JUMP reads RISE under the water")
	var b0 := p.traversal.breath
	await physics_frames(30)
	assert_true(p.traversal.breath < b0, "your breath runs (%.1f -> %.1f)" % [b0, p.traversal.breath])
	# out of breath: it takes you up
	p.traversal.breath = 4.0
	var hp := p.stats.health
	for i in 240:
		await physics_frames(1)
		if mr.phase == "sea":
			break
	assert_eq(mr.phase, "sea", "it took you up for air while you held DIVE")
	assert_true(p.stats.health >= hp - 0.01, "before you drowned")
	mr.dive_held = false
	await physics_frames(30)
	assert_true(p.traversal.breath > 4.0, "breathing again (%.1f)" % p.traversal.breath)
	# off into the sea
	assert_true(mr.dismount(), "off into the water")
	await physics_frames(20)
	assert_false(mr.riding(), "off")
	assert_true(p.traversal.swimming, "swimming")
	assert_eq(rg.hud.btn_jump.text, "JUMP", "the button is JUMP again")


func test_it_will_not_beach_itself() -> void:
	await _load("greece")
	var c := await _tame()
	if c == null:
		return
	var p := rg.player
	var mr := p.mount_rider
	assert_true(mr.mount_on(c), "mounted")
	# head for the nearest shore
	var best := Vector3.ZERO
	var best_r := INF
	for i in 32:
		var a := TAU * float(i) / 32.0
		var dd := Vector3(cos(a), 0.0, sin(a))
		var r := 4.0
		while r < 80.0:
			var q := c.global_position + dd * r
			if not c.sea_deep_at(q.x, q.z):
				break
			r += 2.0
		if r < 80.0 and r > 12.0 and r < best_r:
			best_r = r
			best = dd
	assert_true(best != Vector3.ZERO, "a shore within reach")
	if best == Vector3.ZERO:
		return
	_steer(p, best)
	var start := c.global_position
	p.move_override = FWD
	p.sprint_toggled = true
	var bed := -INF
	var lift := 0.0
	for i in 600:
		await physics_frames(1)
		bed = maxf(bed, rg.builder.height_at(c.global_position.x, c.global_position.z))
		lift = maxf(lift, c.global_position.y - (c.sea_top() - float(c.def.ride.float)))
	assert_true(c.global_position.distance_to(start) > 8.0, "it swam for the shore (%.0f m)" % c.global_position.distance_to(start))
	assert_true(Vector2(c.velocity.x, c.velocity.z).length() < 0.5, "and stopped")
	assert_true(bed < RegionBuilder.SEA_LEVEL - 2.0, "never over the shallows (bed at most %.1f m)" % bed)
	assert_true(lift < 0.3, "never run up onto the beach (lifted %.2f m)" % lift)


func test_bite_hits() -> void:
	await _load("greece")
	var c := await _tame()
	if c == null:
		return
	var mr := rg.player.mount_rider
	assert_true(mr.mount_on(c), "mounted")
	await physics_frames(2)
	var at := c.global_position + c.facing * (float(c.def.radius) + 1.6)
	var prey := rg._add_creature("reef_piranha", at)
	await physics_frames(1)
	prey.water = rg.ocean.sea
	prey.global_position = at
	var hp := prey.health
	assert_true(mr.strike() >= 1, "the bite lands")
	assert_eq(prey.species, "reef_piranha", "a reef piranha")
	assert_true(prey.health < hp, "and hurts (%.0f -> %.0f)" % [hp, prey.health])
	assert_eq(c.anim_key, "attack", "with its attack clip")


func test_bonded_tide_orca_swims_after_you() -> void:
	Campaign.world.flags[Creature.mount_flag("tide_orca")] = true
	await _load("greece")
	await physics_frames(6)
	var c := _orca()
	assert_true(c != null, "your tide orca came with you")
	if c == null:
		return
	assert_true(c.bonded, "bonded")
	assert_true(c.water == rg.ocean.sea, "in the sea")
	var p := rg.player
	# you swim out 25 m off it: it swims to you
	var d := _open_sea(c.global_position, c)
	assert_true(d != Vector3.ZERO, "open sea")
	if d == Vector3.ZERO:
		return
	var at := c.global_position + d * 25.0
	p.global_position = Vector3(at.x, c.sea_top() - PlayerTraversal.FLOAT_DEPTH, at.z)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	await physics_frames(10)
	assert_true(p.traversal.swimming, "you are swimming")
	var d0 := c.global_position.distance_to(p.global_position)
	for i in 480:
		await physics_frames(1)
		if c.global_position.distance_to(p.global_position) < 6.5:
			break
	var d1 := c.global_position.distance_to(p.global_position)
	assert_true(d1 < 7.0, "it swam to you (%.0f m -> %.0f m)" % [d0, d1])
	assert_true(c.wakes_made > 0, "leaving a wake")
	# left far behind at sea: it comes round to you
	var far := rg.sea_near(c.global_position + d * 120.0, 4.0)
	if far == Vector3.INF or far.distance_to(c.global_position) < 95.0:
		far = rg.sea_spot(Vector2(c.global_position.x, c.global_position.z) * -1.0, 4.0)
	assert_true(far != Vector3.INF and far.distance_to(c.global_position) > 90.0, "open sea far off")
	if far == Vector3.INF:
		return
	p.global_position = Vector3(far.x, c.sea_top() - PlayerTraversal.FLOAT_DEPTH, far.z)
	p.reset_physics_interpolation()
	await physics_frames(6)
	var cu := c.catch_ups
	for i in 120:
		await physics_frames(1)
		if c.catch_ups != cu:
			break
	assert_eq(c.catch_ups, cu + 1, "it came round to you")
	assert_true(c.global_position.distance_to(p.global_position) < 10.0, "and swims near you")
	# and it came up in open water, not on the beach
	assert_true(c.sea_deep_at(c.global_position.x, c.global_position.z), "in deep water")
