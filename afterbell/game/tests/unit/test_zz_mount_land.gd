extends TestCase
## The Dire Wolf, the land mount, in a real land (the Oak Hills): it lies
## down to rest, three river fish win it over; ridden it walks and gallops
## with the clip matched to its pace, leaps, bites; once bonded it runs
## after you and comes round to you when left far behind.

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
				if h < RegionBuilder.SEA_LEVEL + 0.6 or absf(h - h0) > 3.0:
					ok = false
					break
			if ok:
				return Vector3(p.x, h0, p.y)
	return Vector3.INF


func _tame() -> Creature:
	var at := _open_spot()
	assert_true(at != Vector3.INF, "the Oak Hills have open ground")
	if at == Vector3.INF:
		return null
	var p := rg.player
	var c := rg._add_creature("dire_wolf", at)
	await physics_frames(5)
	c._graze_t = 0.05   # due a rest
	for i in 120:
		await physics_frames(1)
		if c.ground_phase == "ground":
			break
	assert_eq(c.ground_phase, "ground", "the dire wolf lay down to rest")
	await physics_frames(3)
	assert_eq(c.anim_key in ["eat", "idle_b"], true, "eating or head low (%s)" % c.anim_key)
	c._graze_t = 999.0
	p.global_position = c.global_position + c.facing.cross(Vector3.UP) * 2.5 + Vector3.UP * 0.3
	p.reset_physics_interpolation()
	p.camera_yaw = 0.0
	for i in 60:
		await physics_frames(1)
		if p.is_on_floor():
			break
	var it := c.get_node("Bond") as Interactable
	assert_eq(it.prompt, "Offer river fish 0/3", "it would take fish")
	assert_true(it.enabled, "while it rests")
	c._on_bond_used(p)
	assert_near(c.trust, 0.0, 0.01, "an empty hand wins no trust")
	Campaign.satchel.add("river_fish", 3)
	for i in 3:
		c._on_bond_used(p)
	assert_true(c.bonded, "three fish and it is yours")
	assert_true(Campaign.world.flags.get(Creature.mount_flag("dire_wolf"), false), "saved")
	await physics_frames(2)
	assert_eq(it.prompt, "Ride", "now it offers a ride")
	return c


func test_wild_dire_wolf_lives_in_the_oak_hills() -> void:
	await _load("oakhills")
	var n := 0
	for c: Creature in rg.creatures:
		if is_instance_valid(c) and c.species == "dire_wolf":
			n += 1
			assert_false(c.bonded, "wild")
			assert_near(float(c.def.aggro), 0.0, 0.01, "and leaves you be unless struck")
	assert_eq(n, 1, "one dire wolf in the Oak Hills")


func test_tame_ride_gallop_leap_dismount() -> void:
	await _load("oakhills")
	var c := await _tame()
	if c == null:
		return
	var p := rg.player
	var mr := p.mount_rider
	assert_true(mr.mount_on(c), "you climb on")
	await physics_frames(2)
	assert_eq(rg.hud.btn_jump.text, "LEAP", "JUMP reads LEAP on a land mount")
	assert_eq(c.anim_key, "idle", "standing, it idles")
	# walk
	var start := c.global_position
	p.move_override = Vector2(0.4, 0)
	await physics_frames(60)
	assert_eq(c.anim_key, "walk", "a walk at a walk")
	assert_true(c.global_position.distance_to(start) > 1.5, "and it carries you")
	# gallop
	var st := mr.stamina
	p.move_override = Vector2(1, 0)
	p.sprint_toggled = true
	await physics_frames(120)
	var sp := Vector2(c.velocity.x, c.velocity.z).length()
	assert_true(sp > float(c.def.ride.trot), "a gallop beats a trot (%.1f m/s)" % sp)
	assert_eq(c.anim_key, "run", "the gallop clip")
	assert_true(c.anim.speed_scale > 0.6 and c.anim.speed_scale < 1.3, "played near its own pace (%.2f)" % c.anim.speed_scale)
	assert_true(mr.stamina < st, "galloping tires it (%.0f -> %.0f)" % [st, mr.stamina])
	p.sprint_toggled = false
	# leap
	var top := 0.0
	var y0 := c.global_position.y
	mr.jump()
	assert_eq(mr.phase, "leap", "JUMP leaps")
	assert_eq(c.anim_key, "leap", "the jump clip")
	assert_false(mr.dismount(), "no stepping off mid-leap")
	for i in 120:
		await physics_frames(1)
		top = maxf(top, c.global_position.y - y0)
		if mr.phase == "ground":
			break
	assert_eq(mr.phase, "ground", "and comes down on its feet")
	assert_true(top > 0.9, "rising %.1f m" % top)
	assert_eq(mr.leaps, 1, "one leap")
	assert_eq(mr.takeoffs, 0, "a wolf does not fly")
	# stop and get off
	p.move_override = Vector2.ZERO
	await physics_frames(60)
	assert_true(mr.dismount(), "off on the ground")
	await physics_frames(20)
	assert_true(p.is_on_floor(), "standing")
	assert_eq(rg.hud.btn_jump.text, "JUMP", "the button is JUMP again")


func test_bite_hits() -> void:
	await _load("oakhills")
	var c := await _tame()
	if c == null:
		return
	var mr := rg.player.mount_rider
	assert_true(mr.mount_on(c), "mounted")
	await physics_frames(2)
	var at := c.global_position + c.facing * (float(c.def.radius) + 1.3)
	var prey := rg._add_creature("ash_wolf", at)
	await physics_frames(1)
	prey.global_position = Vector3(at.x, c._ground(at.x, at.z) + 0.1, at.z)
	var hp := prey.health
	assert_true(mr.strike() >= 1, "the bite lands")
	assert_true(prey.health < hp, "and hurts (%.0f -> %.0f)" % [hp, prey.health])
	assert_eq(c.anim_key, "attack", "with its attack clip")


func test_bonded_dire_wolf_runs_after_you() -> void:
	Campaign.world.flags[Creature.mount_flag("dire_wolf")] = true
	await _load("ash")
	await physics_frames(6)
	var c: Creature = null
	for k: Creature in rg.companions:
		if k.species == "dire_wolf":
			c = k
	assert_true(c != null, "your dire wolf came with you to the Kingdom of Ash")
	if c == null:
		return
	assert_eq(c.ground_phase, "ground", "on its feet")
	var p := rg.player
	# you are 20 m off: it runs to you on foot
	var near := _dry_ring(c.global_position, 18.0, 30.0)
	assert_true(near != Vector3.INF, "dry ground 20 m off")
	if near == Vector3.INF:
		return
	_put(p, near)
	var d0 := c.global_position.distance_to(p.global_position)
	var flew := false
	for i in 480:
		await physics_frames(1)
		flew = flew or c.ground_phase in ["up", "fly", "down"]
		if c.global_position.distance_to(p.global_position) < 6.0:
			break
	var d1 := c.global_position.distance_to(p.global_position)
	assert_true(d1 < 7.0, "it ran to you (%.0f m -> %.0f m)" % [d0, d1])
	assert_false(flew, "on its feet (leaps at most), never flying")
	print("dire wolf follow: hops %d, catch-ups %d" % [c.hops, c.catch_ups])
	# left far behind (a fast travel): it comes round to you
	var far := _dry_ring(c.global_position, 90.0, 160.0)
	assert_true(far != Vector3.INF, "dry ground far off")
	if far == Vector3.INF:
		return
	_put(p, far)
	var cu := c.catch_ups
	for i in 180:
		await physics_frames(1)
		if c.catch_ups != cu:
			break
	assert_eq(c.catch_ups, cu + 1, "it came round to you")
	assert_true(c.global_position.distance_to(p.global_position) < 10.0, "and stands near you")
	assert_true(c.global_position.y > RegionBuilder.SEA_LEVEL, "on dry land")


func _put(p: Player, at: Vector3) -> void:
	p.global_position = at + Vector3.UP * 0.3
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


## Dry ground between r0 and r1 from `from`, with open ground around it.
func _dry_ring(from: Vector3, r0: float, r1: float) -> Vector3:
	var b := rg.builder
	var r := r0
	while r <= r1:
		for i in 24:
			var a := TAU * float(i) / 24.0
			var x := from.x + cos(a) * r
			var z := from.z + sin(a) * r
			var h := b.height_at(x, z)
			if h < RegionBuilder.SEA_LEVEL + 0.8:
				continue
			var at := rg.companions[0]._open_ground_near(Vector3(x, h, z), 0.0, 2.0) if not rg.companions.is_empty() else Vector3(x, h, z)
			if at.y > RegionBuilder.SEA_LEVEL + 0.5 and Vector2(at.x - x, at.z - z).length() < 3.0:
				return at
		r += 4.0
	return Vector3.INF


func test_bonded_dire_wolf_leaps_up_a_ledge() -> void:
	Campaign.world.flags[Creature.mount_flag("dire_wolf")] = true
	await _load("oakhills")
	await physics_frames(6)
	var c: Creature = null
	for k: Creature in rg.companions:
		if k.species == "dire_wolf":
			c = k
	assert_true(c != null, "your dire wolf is with you")
	if c == null:
		return
	var at := _open_spot()
	if at == Vector3.INF:
		return
	# a 1.6 m stone shelf 10 m on, you standing on it
	var shelf := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 1.6, 8)
	cs.shape = box
	shelf.add_child(cs)
	rg.add_child(shelf)
	var top := rg.builder.height_at(at.x + 14.0, at.z) + 1.6
	shelf.global_position = Vector3(at.x + 14.0, top - 0.8, at.z)
	var p := rg.player
	c.global_position = Vector3(at.x, at.y + 0.05, at.z)
	c.velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	_put(p, Vector3(at.x + 15.5, top, at.z))
	for i in 480:
		await physics_frames(1)
		if c.global_position.y > top - 0.3 and c.global_position.distance_to(p.global_position) < 6.0:
			break
	assert_true(c.hops >= 1, "it leapt (%d)" % c.hops)
	assert_true(c.global_position.y > top - 0.3, "up onto the shelf (%.1f of %.1f)" % [c.global_position.y, top])
	assert_eq(c.catch_ups, 0, "by its own legs")
