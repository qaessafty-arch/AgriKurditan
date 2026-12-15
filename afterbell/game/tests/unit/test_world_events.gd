extends TestCase
## Stage 12 offline world events: the schedule rules (pure) and one run of
## each event in the Aegean Isles.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 3


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _greece() -> Dictionary:
	return RegionData.region("greece")


## The first day (from 1) whose schedule has an event of this kind.
func _day_with(id: String, region := {}) -> Dictionary:
	var r := region if not region.is_empty() else _greece()
	for d in range(1, 200):
		for ev: Dictionary in WorldEvents.schedule(r, d):
			if ev.id == id:
				var e := ev.duplicate()
				e.day = d
				return e
	return {}


func test_schedule_is_deterministic_and_varied() -> void:
	var r := _greece()
	assert_eq(WorldEvents.schedule(r, 7), WorldEvents.schedule(r, 7), "same day, same events")
	var incursions := 0
	var stars := 0
	var distinct := {}
	for d in range(1, 201):
		var evs := WorldEvents.schedule(r, d)
		distinct[str(evs)] = true
		var ids := evs.map(func(e: Dictionary) -> String: return e.id)
		assert_eq(ids.has("toll_night"), d % WorldEvents.TOLL_EVERY == 0, "toll on every fifth day (%d)" % d)
		assert_false(ids.has("toll_night") and ids.has("starfall"), "no starfall on a toll night")
		incursions += int(ids.has("incursion"))
		stars += int(ids.has("starfall"))
		for e: Dictionary in evs:
			if e.id == "incursion":
				assert_between(float(e.start), 9.0, 15.0, "incursions start in the day")
	assert_between(incursions / 200.0, 0.45, 0.75, "incursions on about 60 % of days")
	assert_between(stars / 160.0, 0.3, 0.6, "starfall on about 45 % of ordinary nights")
	assert_true(distinct.size() > 20, "days differ")


func test_events_avoid_waystones_and_boss_grounds() -> void:
	for id: String in ["greece", "echo"]:
		var r := RegionData.region(id)
		var wild := WorldEvents.wild_areas(r)
		assert_false(wild.is_empty(), "%s has wild areas" % id)
		for p: Dictionary in r.get("portals", []):
			assert_false(wild.has(p.area), "no events on the waystone")
		if r.has("colossus"):
			assert_false(wild.has(r.colossus.area), "no events on the colossus shore")
		for m: Dictionary in r.get("minibosses", []):
			assert_false(wild.has(m.area), "no events in a miniboss lair")


func test_night_events_run_past_midnight_and_resolve_once() -> void:
	var ev := _day_with("starfall")
	assert_false(ev.is_empty(), "a starfall within 200 days")
	var d := int(ev.day)
	assert_true(WorldEvents.active(_greece(), d, 22.0, "starfall").size() > 0, "running at 22:00")
	var after := WorldEvents.active(_greece(), d + 1, 2.0, "starfall")
	assert_eq(int(after.get("day", 0)), d, "still the same starfall at 02:00 next day")
	assert_true(WorldEvents.active(_greece(), d + 1, 6.0, "starfall").is_empty(), "gone at dawn")
	var flags := {}
	assert_false(WorldEvents.resolved(flags, after))
	WorldEvents.resolve(flags, after)
	assert_true(WorldEvents.resolved(flags, after), "resolved")
	assert_eq(flags.size(), 1, "one key per event kind")


func _open() -> void:
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false


func test_incursion_spawns_and_pays_out_once() -> void:
	var ev := _day_with("incursion")
	await _open()
	var xp0 := Campaign.xp
	var ess0 := Campaign.inventory.essence
	rg.set_time(float(ev.start) + 0.5, int(ev.day))
	rg.update_events()
	assert_eq(rg.event_band.size(), 5, "a band of five")
	assert_true(rg.event_objective().contains(WorldEvents.area_name(ev.area)), "objective names the area")
	assert_eq(rg.event_area(), str(ev.area), "map marks the area")
	for e: Enemy in rg.event_band.duplicate():
		e.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, rg.player))
	await physics_frames(10)
	rg.update_events()
	assert_true(rg.event_band_ev.is_empty(), "band broken")
	assert_true(WorldEvents.resolved(Campaign.world.flags, ev), "outcome saved")
	assert_true(Campaign.inventory.essence >= ess0 + 12, "essence reward")
	assert_true(Campaign.xp > xp0 or Campaign.level > 1, "xp reward")
	rg.update_events()
	assert_true(rg.event_band.is_empty(), "does not come back the same day")


func test_incursion_scatters_when_time_runs_out() -> void:
	var ev := _day_with("incursion")
	await _open()
	rg.set_time(float(ev.start) + 0.5, int(ev.day))
	rg.update_events()
	assert_eq(rg.event_band.size(), 5)
	var ess0 := Campaign.inventory.essence
	rg.set_time(float(ev.end) + 0.5, int(ev.day))
	rg.update_events()
	assert_true(rg.event_band_ev.is_empty(), "event over")
	assert_eq(Campaign.inventory.essence, ess0, "no reward")
	assert_true(WorldEvents.resolved(Campaign.world.flags, ev), "lost counts as resolved")


func test_starfall_claim_and_toll_night() -> void:
	var ev := _day_with("starfall")
	await _open()
	rg.set_time(22.0, int(ev.day))
	rg.update_events()
	assert_true(is_instance_valid(rg.event_star), "a star lies on the ground")
	var ess0 := Campaign.inventory.essence
	rg.event_star.interacted.emit(rg.player)
	await physics_frames(2)
	assert_false(is_instance_valid(rg.event_star), "claimed")
	assert_true(Campaign.inventory.essence >= ess0 + 20, "star reward")
	rg.update_events()
	assert_true(rg.event_star_ev.is_empty(), "not again tonight")
	# Toll night: camp hollows spawned during it are tougher and richer.
	rg.set_time(22.0, WorldEvents.TOLL_EVERY * 2)
	rg.update_events()
	assert_false(rg.toll_ev.is_empty(), "toll night running")
	var e := rg._spawn_enemy("grunt", rg.player.global_position + Vector3(30, 0, 0))
	var plain := Enemy.new().setup("grunt", ChapterData.difficulty(3), Color.WHITE)
	assert_near(e.max_health, plain.max_health * WorldEvents.TOLL_HEALTH, 0.01, "tougher")
	assert_eq(e.xp, int(plain.xp * WorldEvents.TOLL_XP), "worth double")
	plain.free()
	e.queue_free()
	rg.set_time(8.0, WorldEvents.TOLL_EVERY * 2 + 1)
	rg.update_events()
	assert_true(rg.toll_ev.is_empty(), "over at dawn")


func test_camps_stream_with_distance() -> void:
	await _open()
	rg.set_time(11.0, 1)
	var grove := -1
	for i in rg.camps.size():
		if rg.camps[i].def.area == "olive_grove":
			grove = i
	assert_true(grove >= 0, "grove camp exists")
	var far := rg.builder.area_center("sea_gate")
	rg.player.global_position = far + Vector3.UP * 0.5
	await physics_frames(2)
	rg._update_camps()
	assert_true(rg.camps[grove].enemies.is_empty(), "no grove hollows from across the island")
	var near := rg.builder.area_center("olive_grove") + Vector3(0, 0.5, 20)
	rg.player.global_position = near
	await physics_frames(2)
	rg._update_camps()
	assert_eq(rg.camps[grove].enemies.size(), 4, "they gather as the player nears")
	for e: Enemy in rg.camps[grove].enemies:
		e.state = Enemy.State.IDLE
	rg.player.global_position = far + Vector3.UP * 0.5
	await physics_frames(2)
	rg._update_camps()
	assert_true(rg.camps[grove].enemies.is_empty(), "idle hollows leave once the player is far")
	assert_false(Campaign.world.flags.has("camp_%d_cleared" % grove), "leaving is not clearing")
