extends TestCase
## Stage 3 rules without a scene: clock, weather, schedules, quests and the
## save keys for quests and world state.

func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.new_campaign()


func test_clock_advances_and_wraps_days() -> void:
	var t := WorldClock.advance(23.5, 4, 60.0, 16.0)   # one real minute = 1.5 h
	assert_near(float(t.hour), 1.0, 0.001)
	assert_eq(int(t.day), 5, "midnight rolls the day")
	t = WorldClock.advance(10.0, 1, 0.0)
	assert_near(float(t.hour), 10.0, 0.0001)
	assert_true(WorldClock.is_night(22.0))
	assert_true(WorldClock.is_night(3.0))
	assert_false(WorldClock.is_night(12.0))
	assert_eq(WorldClock.phase(6.5), "dawn")
	assert_eq(WorldClock.phase(18.0), "dusk")
	assert_eq(WorldClock.label(9.5), "09:30")


func test_sun_is_bright_at_noon_and_dim_at_night() -> void:
	var noon := WorldClock.sun(12.0)
	var night := WorldClock.sun(0.0)
	assert_false(bool(noon.night))
	assert_true(bool(night.night))
	assert_true(float(noon.energy) > float(night.energy) * 4.0)
	assert_true(float(noon.elevation) > 60.0)


func test_weather_is_deterministic_per_slot() -> void:
	assert_eq(WorldClock.weather_at(3, 8.0), WorldClock.weather_at(3, 11.9), "same six-hour slot")
	var seen := {}
	for d in range(1, 20):
		for h in [1.0, 7.0, 13.0, 19.0]:
			var w := WorldClock.weather_at(d, h)
			assert_true(w in WorldClock.KINDS)
			seen[w] = true
	for k in ["clear", "cloudy", "rain"]:
		assert_true(seen.has(k), "%s occurs" % k)   # (storms, a third of the rain, are tested in test_zz_storm)


func test_schedule_picks_the_latest_entry_and_wraps() -> void:
	var s := [[6.0, Vector2(1, 0)], [12.0, Vector2(2, 0)], [21.0, Vector2(3, 0)]]
	assert_eq(NPC.schedule_spot(s, 6.0), Vector2(1, 0))
	assert_eq(NPC.schedule_spot(s, 13.0), Vector2(2, 0))
	assert_eq(NPC.schedule_spot(s, 23.0), Vector2(3, 0))
	assert_eq(NPC.schedule_spot(s, 2.0), Vector2(3, 0), "before the first entry: last night's spot")
	for id: String in RegionData.region("greece").npcs:
		var sch: Array = RegionData.region("greece").npcs[id].schedule
		assert_true(sch.size() >= 2, "%s has a daily routine" % id)


func test_quest_steps_progress_in_order() -> void:
	var q := QuestLog.new()
	assert_false(q.can_start("q_night_watch"), "needs the grove cleared first")
	assert_true(q.start("q_lost_flock"))
	assert_false(q.start("q_lost_flock"), "no double start")
	assert_eq(q.objective_text("q_lost_flock"), "Drive the hollows from the olive grove (0/4)")
	assert_true(q.notify("kill", "grunt", {"area": "ruins"}).is_empty(), "kills elsewhere do not count")
	assert_true(q.notify("talk", "kleon").is_empty(), "talking early does nothing")
	for i in 3:
		assert_eq(q.notify("kill", "grunt", {"area": "olive_grove"})[0].event, "progress")
	assert_eq(q.notify("kill", "grunt", {"area": "olive_grove"})[0].event, "step")
	assert_eq(q.objective_text("q_lost_flock"), "Tell Kleon the grove is clear")
	assert_eq(q.notify("talk", "kleon")[0].event, "done")
	assert_true(q.is_done("q_lost_flock"))
	assert_true(q.can_start("q_night_watch"))
	q.start("q_night_watch")
	assert_true(q.notify("reach", "watchtower", {"night": false}).is_empty(), "the watch is a night step")
	assert_eq(q.notify("reach", "watchtower", {"night": true})[0].event, "step")


func test_quest_log_rejects_bad_saves() -> void:
	var q := QuestLog.new()
	q.start("q_bronze")
	q.notify("collect", "old_bronze")
	var d := q.to_dict()
	var q2 := QuestLog.new()
	assert_true(q2.from_dict(JSON.parse_string(JSON.stringify(d))), "JSON round trip")
	assert_eq(q2.objective_text("q_bronze"), "Break urns in the ruins for old bronze (1/3)")
	assert_false(q2.from_dict({"q_fake": {"step": 0, "count": 0, "done": false}}), "unknown quest")
	assert_false(q2.from_dict({"q_bronze": {"step": 5, "count": 0, "done": false}}), "step out of range")
	assert_false(q2.from_dict({"q_bronze": {"step": 0, "count": 3, "done": false}}), "count past the step")
	assert_false(q2.from_dict({"q_bronze": {"step": 0, "count": 0, "done": true}}), "done must be at the end")
	assert_true(q2.from_dict({"q_bronze": {"step": 2, "count": 0, "done": true}}))
	assert_true(q2.is_done("q_bronze"))


func test_world_and_quests_survive_a_save_round_trip() -> void:
	Campaign.quests.start("q_bronze")
	Campaign.quests.notify("collect", "old_bronze")
	Campaign.world.hour = 21.25
	Campaign.world.day = 4
	Campaign.destroy_prop("greece_urn_2")
	Campaign.world.flags["camp_0_cleared"] = 70.0
	assert_true(Campaign.save_to_disk())
	Campaign.new_campaign()
	assert_false(Campaign.is_destroyed("greece_urn_2"))
	assert_true(Campaign.load_from_disk())
	assert_near(float(Campaign.world.hour), 21.25, 0.0001)
	assert_eq(int(Campaign.world.day), 4)
	assert_true(Campaign.is_destroyed("greece_urn_2"), "broken props stay broken")
	assert_near(float(Campaign.world.flags.camp_0_cleared), 70.0, 0.0001)
	assert_eq(int(Campaign.quests.states.q_bronze.count), 1)


func test_saves_without_world_keys_still_load() -> void:
	var d := Campaign.to_dict()
	d.erase("quests")
	d.erase("world")
	var v := Campaign.parse_save(d)
	assert_false(v.is_empty(), "older version 2 saves stay valid")
	assert_eq(int(v.world.day), 1)
	d = Campaign.to_dict()
	d.world = {"hour": 30.0, "day": 1}
	assert_true(Campaign.parse_save(d).is_empty(), "hour out of range")
	d.world = {"hour": 3.0, "day": 0}
	assert_true(Campaign.parse_save(d).is_empty(), "day must start at 1")


func test_terrain_height_matches_layout() -> void:
	var b := RegionBuilder.new(RegionData.region("greece"))
	assert_near(b.height_at(0, 0), RegionBuilder.SETTLE_HEIGHT, 0.05, "settlement is level")
	assert_true(b.height_at(140, 140) < RegionBuilder.SEA_LEVEL, "corners are sea")
	for id: String in RegionData.region("greece").areas:
		var c := b.area_center(id)
		assert_true(c.y > RegionBuilder.SEA_LEVEL + 0.5, "%s is above the sea" % id)
		assert_eq(b.area_at(c), id)
	assert_eq(b.area_at(Vector3(0, 0, 0)), "")


func test_chapter_select_offers_the_region_once_unlocked() -> void:
	Campaign.unlocked_chapter = 2
	var sel := ChapterSelect.new()
	add_child(sel)
	await frames(1)
	var b := sel.find_child("Region_greece", true, false) as Button
	assert_true(b != null, "the region has an entry")
	assert_true(b.disabled, "locked before Chapter Three")
	sel.queue_free()
	Campaign.unlocked_chapter = 3
	sel = ChapterSelect.new()
	add_child(sel)
	await frames(1)
	b = sel.find_child("Region_greece", true, false) as Button
	assert_false(b.disabled, "open from Chapter Three")
	var picked := [""]
	sel.region_chosen.connect(func(id: String) -> void: picked[0] = id)
	b.pressed.emit()
	assert_eq(picked[0], "greece")
	sel.queue_free()
