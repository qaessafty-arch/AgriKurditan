extends TestCase
## End-to-end: the Greece open region. Talk to villagers, take and finish
## quests in the running scene, break urns that stay broken across a
## reload, see camps and NPCs follow the clock. Named zz so it runs late.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 3


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _open() -> void:
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false


## Runs the scene, skipping dialogue and keeping the player alive, until
## `done` returns true or time runs out.
func _pump(seconds: float, done: Callable) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		var box: DialogueBox = rg.hud.dialogue
		if box.is_open():
			box._next()
		rg.player.stats.heal(10000.0)
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _talk_to(id: String) -> void:
	var n: NPC = rg.npcs[id]
	n.talk.use(rg.player)
	await _pump(5.0, func() -> bool: return not rg._talking)


## Camps only exist near the player (Region.CAMP_SPAWN_RADIUS).
func _near_grove() -> void:
	rg.player.global_position = rg.builder.area_center("olive_grove") + Vector3(20, 0.5, 0)
	rg._update_camps()


func test_region_builds_with_npcs_camps_and_ground() -> void:
	await _open()
	assert_eq(rg.npcs.size(), 4)
	assert_true(rg.player.global_position.y > RegionBuilder.SEA_LEVEL, "spawn is on land")
	await physics_frames(20)
	assert_true(rg.player.is_on_floor(), "player stands on the terrain collision")
	assert_eq(rg.urns.size(), 6)
	assert_true(rg.camps[0].enemies.is_empty(), "camps far from the player are not spawned")
	_near_grove()
	var grove: Array = rg.camps[0].enemies
	assert_eq(grove.size(), 4, "the olive grove camp is occupied in the day")
	assert_true(rg.camps[2].enemies.is_empty(), "the watchtower casters only come at night")
	assert_eq((rg.npcs.ione as NPC)._marker.text, "!", "Ione has a quest to give")


func test_npcs_follow_their_schedules() -> void:
	await _open()
	rg.set_time(9.0)
	var k: NPC = rg.npcs.kleon
	var day_spot := NPC.schedule_spot(k.schedule, 9.0)
	assert_near(Vector2(k.global_position.x, k.global_position.z).distance_to(day_spot), 0.0, 0.05, "Kleon starts in the fields")
	Campaign.world.hour = 18.2
	rg._apply_time()
	var evening := NPC.schedule_spot(k.schedule, 18.2)
	assert_true(k.is_walking(), "Kleon sets off home at six")
	var before := Vector2(k.global_position.x, k.global_position.z).distance_to(evening)
	var from := k.global_position
	await physics_frames(60)
	assert_true(k.global_position.distance_to(from) > 1.0, "he walks (%.1f m in a second)" % k.global_position.distance_to(from))
	# The route may start sideways, round a slope, so "closer" is asked of
	# the walk as a whole, not of its first second (B18).
	var closer := func() -> bool:
		return Vector2(k.global_position.x, k.global_position.z).distance_to(evening) < before - 5.0
	assert_true(await _pump(12.0, closer), "and gets nearer his evening spot, %.1f m away" % before)


func test_main_quest_talk_reach_and_gate() -> void:
	await _open()
	await _talk_to("ione")
	assert_true(Campaign.quests.is_active("q_talos_gate"), "Ione gives the main quest")
	assert_eq(Campaign.quests.objective_text("q_talos_gate"), "Find the sea gate on the eastern cliffs")
	assert_false(rg.gate.enabled, "the gate is not usable yet")
	rg.player.global_position = rg.builder.area_center("sea_gate") + Vector3.UP * 0.3
	assert_true(await _pump(4.0, func() -> bool: return Campaign.quests.is_done("q_talos_gate")), "reaching the gate completes it")
	assert_true(await _pump(2.0, func() -> bool: return rg.gate.enabled), "the gate opens")
	assert_true(Campaign.xp > 0, "quest XP granted")


func test_olive_grove_quest_in_the_running_scene() -> void:
	await _open()
	await _talk_to("kleon")
	assert_true(Campaign.quests.is_active("q_lost_flock"))
	var bag := Campaign.inventory.items.size()
	_near_grove()
	for e: Enemy in rg.camps[0].enemies.duplicate():
		e.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, rg.player))
	assert_true(await _pump(4.0, func() -> bool: return Campaign.quests.current_step("q_lost_flock").get("type", "") == "talk"), "four grove kills advance the quest")
	assert_true(Campaign.world.flags.has("camp_0_cleared"), "the camp's clearing time is recorded")
	await _talk_to("kleon")
	assert_true(Campaign.quests.is_done("q_lost_flock"))
	assert_true(Campaign.inventory.items.size() > bag, "quest reward item in the bag")
	assert_eq((rg.npcs.doros as NPC)._marker.text, "!", "Doros now offers the night watch")
	# the grove stays clear until its respawn time has passed
	_near_grove()
	assert_true(rg.camps[0].enemies.is_empty())
	rg.set_time(fmod(rg.hour() + 7.0, 24.0), rg.day() + (1 if rg.hour() + 7.0 >= 24.0 else 0))
	assert_eq(rg.camps[0].enemies.size(), 4, "hollows return after six hours")


func test_urns_stay_broken_across_a_reload() -> void:
	await _open()
	await _talk_to("thalia")
	assert_true(Campaign.quests.is_active("q_bronze"))
	var u: Breakable = rg.urns[0]
	var id := u.id
	u.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, rg.player))
	assert_true(await _pump(3.0, func() -> bool: return int(Campaign.quests.states.q_bronze.count) == 1), "urn gives bronze")
	assert_true(Campaign.is_destroyed(id))
	assert_true(Campaign.save_to_disk())
	rg.queue_free()
	await frames(2)
	Campaign.new_campaign()
	assert_true(Campaign.load_from_disk())
	await _open()
	assert_eq(rg.urns.size(), 5, "the broken urn is not rebuilt")
	for x: Breakable in rg.urns:
		assert_true(x.id != id)


func test_night_watch_needs_the_night() -> void:
	await _open()
	Campaign.quests.start("q_lost_flock")
	Campaign.quests.states.q_lost_flock = {"step": 2, "count": 0, "done": true}
	await _talk_to("doros")
	assert_true(Campaign.quests.is_active("q_night_watch"))
	rg.set_time(12.0)
	rg.player.global_position = rg.builder.area_center("watchtower") + Vector3(0, 0.3, -2.0)
	await _pump(1.0, func() -> bool: return false)
	assert_eq(int(Campaign.quests.states.q_night_watch.step), 0, "daylight visit does not count")
	rg.player.global_position = rg.builder.spawn
	await physics_frames(3)
	rg.set_time(22.0)
	assert_eq(rg.camps[2].enemies.size(), 2, "casters arrive at night")
	for e: Enemy in rg.camps[2].enemies:
		e.process_mode = Node.PROCESS_MODE_DISABLED
	rg.player.global_position = rg.builder.area_center("watchtower") + Vector3(0, 0.3, -2.0)
	assert_true(await _pump(3.0, func() -> bool: return int(Campaign.quests.states.q_night_watch.step) == 1), "night visit counts")
	for e: Enemy in rg.camps[2].enemies.duplicate():
		e.process_mode = Node.PROCESS_MODE_INHERIT
		e.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, rg.player))
	assert_true(await _pump(3.0, func() -> bool: return int(Campaign.quests.states.q_night_watch.step) == 2), "both casters down")
	await _talk_to("doros")
	assert_true(Campaign.quests.is_done("q_night_watch"))


func test_rest_skips_to_night_and_back() -> void:
	await _open()
	rg.set_time(10.0, 2)
	rg.rest.use(rg.player)
	assert_true(await _pump(4.0, func() -> bool: return rg.is_night()), "resting by day waits for nightfall")
	await _pump(1.0, func() -> bool: return rg.player.input_enabled)
	rg.rest.use(rg.player)
	assert_true(await _pump(4.0, func() -> bool: return not rg.is_night()), "resting at night waits for morning")
	assert_eq(rg.day(), 3, "a new day")


## B15: waking at the shrine is a long jump. It must be announced (warped),
## or a co-op host's MoveGuard cuts it and refuses the player's uses and
## pickups for seconds afterwards.
func test_waking_at_the_shrine_is_an_announced_jump() -> void:
	await _open()
	var p := rg.player
	p.global_position = rg.builder.spawn + Vector3(30.0, 2.0, 0.0)
	await physics_frames(2)
	var to := [Vector3.INF]
	p.warped.connect(func(at: Vector3) -> void: to[0] = at)
	rg._on_player_downed()
	var woke := await _pump(6.0, func() -> bool: return p.input_enabled and p.global_position.distance_to(rg.builder.spawn) < 1.5)
	assert_true(woke, "back on their feet at the shrine")
	assert_true(to[0].distance_to(rg.builder.spawn) < 0.01, "the jump to the shrine was announced (%s)" % to[0])


## TD1: the host's correction to no health downs a client as a blow would.
func test_a_host_correction_to_nothing_downs_the_player() -> void:
	await _open()
	var nw := NetWorld.new()
	nw.region = rg
	var p := rg.player
	var downs := [0]
	p.combat.downed.connect(func() -> void: downs[0] += 1)
	nw.on_health_fix(0.5)
	assert_near(p.stats.health, p.stats.max_health * 0.5, 0.01, "half, as the host says")
	nw.on_health_fix(0.9)
	assert_near(p.stats.health, p.stats.max_health * 0.5, 0.01, "a correction never heals")
	nw.on_health_fix(0.0)
	assert_true(p.stats.is_down(), "none: down")
	assert_eq(downs[0], 1, "downed once, as a blow would")
	nw.free()
