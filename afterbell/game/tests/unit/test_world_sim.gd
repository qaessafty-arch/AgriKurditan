extends TestCase
## Rules without a scene: the clock, the weather, quests and the co-op
## world's clock.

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
		assert_true(seen.has(k), "%s occurs" % k)   # (storms, a third of the rain, below)


func test_storms_come_from_rainy_slots() -> void:
	var seen := {}
	for d in range(2, 200):
		for h in [1.0, 7.0, 13.0, 19.0]:
			seen[WorldClock.weather_at(d, h)] = int(seen.get(WorldClock.weather_at(d, h), 0)) + 1
	assert_true(int(seen.get("storm", 0)) > 0, "storms occur")
	assert_true(int(seen.get("storm", 0)) < int(seen.get("rain", 0)), "rarer than plain rain (%s)" % seen)
	assert_eq(WorldClock.weather_at(1, 13.0), "clear", "the first day is still clear")


func test_quest_steps_progress_in_order() -> void:
	var q := QuestLog.new()
	assert_false(q.can_start(QuestsRojan.MEDICINE), "needs the road opened first")
	assert_true(q.start(QuestsRojan.ROAD))
	assert_false(q.start(QuestsRojan.ROAD), "no double start")
	assert_true(q.notify("clear", "militia_outpost").is_empty(), "a later step does not count early")
	assert_eq(q.notify("talk", "commander")[0].event, "step")
	assert_eq(q.objective_text(QuestsRojan.ROAD), "Clear the Militia Outpost")
	assert_true(q.notify("clear", "militia_stronghold").is_empty(), "nor another place")
	assert_eq(q.notify("clear", "militia_outpost")[0].event, "step")
	assert_eq(q.notify("talk", "elder")[0].event, "done")
	assert_true(q.is_done(QuestsRojan.ROAD))
	assert_true(q.can_start(QuestsRojan.MEDICINE), "and opens the next")


func test_quest_log_rejects_bad_saves() -> void:
	var road := QuestsRojan.ROAD
	var q := QuestLog.new()
	q.start(road)
	q.notify("talk", "commander")
	var q2 := QuestLog.new()
	assert_true(q2.from_dict(JSON.parse_string(JSON.stringify(q.to_dict()))), "JSON round trip")
	assert_eq(q2.objective_text(road), q.objective_text(road))
	assert_false(q2.from_dict({"q_fake": {"step": 0, "count": 0, "done": false}}), "unknown quest")
	assert_false(q2.from_dict({road: {"step": 9, "count": 0, "done": false}}), "step out of range")
	assert_false(q2.from_dict({road: {"step": 0, "count": 1, "done": false}}), "count past the step")
	assert_false(q2.from_dict({road: {"step": 0, "count": 0, "done": true}}), "done must be at the end")
	assert_true(q2.from_dict({road: {"step": 3, "count": 0, "done": true}}))
	assert_true(q2.is_done(road))


func test_a_co_op_world_keeps_its_own_clock() -> void:
	var was: String = Campaign.coop_path
	Campaign.coop_path = "user://test_coop_clock.json"
	SafeFile.remove(Campaign.coop_path)
	Campaign.enter_coop()
	assert_eq(Campaign.world, Campaign.default_world(), "a new one starts on the first morning")
	Campaign.world.hour = 21.25
	Campaign.world.day = 4
	Campaign.leave_coop()
	assert_eq(int(Campaign.world.day), 1, "and is not carried out of it")
	Campaign.enter_coop()
	assert_near(float(Campaign.world.hour), 21.25, 0.0001, "the next session goes on from there")
	assert_eq(int(Campaign.world.day), 4)
	SafeFile.remove(Campaign.coop_path)
	Campaign.coop_path = was
	for bad: Variant in [null, [], {}, {"hour": 30.0, "day": 1}, {"hour": 3.0, "day": 0}, {"hour": "9", "day": 1}, {"hour": NAN, "day": 1}]:
		assert_true(Campaign.parse_clock(bad).is_empty(), "refused: %s" % [bad])
