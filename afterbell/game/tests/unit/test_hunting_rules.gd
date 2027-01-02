extends TestCase
## The rules of the wild that need no map: senses by hour and weather, signs,
## what a hunter knows, and the journal in the save.


func test_every_species_is_whole() -> void:
	for sp: String in WildKinds.ALL:
		var d := WildKinds.of(sp)
		for k in ["name", "body", "home", "active", "health", "walk", "run", "sight", "flee", "hears", "nose", "wind_secs", "aim", "hit", "radius", "bleed"]:
			assert_true(d.has(k), "%s has %s" % [sp, k])
		assert_true(ResourceLoader.exists(HerdBody.file_of(str(d.body))), "%s has a body" % sp)
		assert_true(Hunting.READS.has(sp) and RojanTracks.PRINT_OF.has(sp), "%s leaves prints that can be read" % sp)
		assert_true(float(d.run) > float(d.walk), "%s runs faster than it walks" % sp)


func test_hours_and_weather_change_what_they_sense() -> void:
	assert_true(WildKinds.awake("doe", 7.0) and not WildKinds.awake("doe", 13.0), "deer are up at dawn and lie up at noon")
	assert_true(WildKinds.awake("boar", 23.0) and WildKinds.awake("boar", 3.0) and not WildKinds.awake("boar", 12.0), "boar by night")
	assert_true(WildAir.sight("doe", 12.0, "clear") > WildAir.sight("doe", 0.0, "clear"), "a deer sees less at night")
	assert_true(WildAir.sight("wolf", 0.0, "clear") > WildAir.sight("doe", 0.0, "clear"), "a wolf loses less of it")
	assert_true(WildAir.sight("doe", 12.0, "fog") < 0.5, "fog hides a hunter")
	assert_eq(WildAir.noise(0.0, false), 0.0, "standing still makes no noise")
	assert_true(WildAir.noise(6.0, false, "clear") > WildAir.noise(1.5, false, "clear") * 2.0, "running is heard further")
	assert_true(WildAir.noise(1.5, true, "clear") < WildAir.noise(1.5, false, "clear"), "crouched, from nearer")
	assert_true(WildAir.noise(6.0, false, "storm") < WildAir.noise(6.0, false, "clear"), "rain covers steps")
	assert_true(WildAir.wear("deer", "rain") > 3.0 and WildAir.wear("deer", "clear") == 1.0, "rain wears prints")
	assert_true(WildAir.print_in(0.1, 200.0, 300.0, 1.0) > WildAir.print_in(0.1, 200.0, 300.0, 0.0), "snow takes them best")
	assert_eq(WildAir.print_in(0.9, 200.0, 300.0, 0.0), 0.0, "bare rock takes none")


func test_reading_grows_with_skill() -> void:
	var s := {"kind": "deer", "species": "stag", "way": Vector2.UP, "born": 10.0, "ran": true}
	var said := func(skill: int) -> String: return " ".join(Hunting.read(s, 13.0, "autumn", skill))
	assert_false((said.call(0) as String).contains("Stag"), "a beginner sees a hoofed animal")
	assert_true((said.call(1) as String).contains("Stag") and (said.call(1) as String).contains("north"), "a tracker the animal and its way")
	assert_true((said.call(2) as String).contains("3 hours"), "a skilled one the hours")
	assert_true((said.call(3) as String).contains("running"), "a master how it went")


func test_the_journal_rewards_watching_not_killing() -> void:
	var j := HuntJournal.new()
	j.shot(true)
	assert_eq(j.xp, 0.0, "a kill teaches nothing")
	for i in 6:
		j.read_sign("doe", "deer")
	j.watched("doe", 20.0, "drink")
	j.watched("doe", 20.0, "feed")
	assert_eq(j.level("doe"), 2, "two habits and some watching: known")
	j.watched("doe", 20.0, "rest")
	j.watched("doe", 20.0, "run")
	assert_eq(j.level("doe"), 3, "well known")
	assert_true(j.lines("doe").size() > j.lines("fox").size(), "and there is more to say of it")
	assert_true(j.skill() >= 1, "the hunter is a tracker now")
	assert_true(j.place("water", "doe", Vector2(10, 10)) and not j.place("water", "doe", Vector2(20, 10)), "one place is kept once")
	assert_eq(j.settle(), int(HuntJournal.TASKS.drink.pay), "the lodge pays for the water task")
	assert_eq(j.settle(), 0, "once")


func test_the_journal_comes_back_and_bad_ones_are_refused() -> void:
	var j := HuntJournal.new()
	j.read_sign("bear", "bear")
	j.watched("bear", 30.0, "warn")
	j.place("den", "bear", Vector2(-40, 900))
	j.settle()
	var d: Variant = HuntJournal.parse(JSON.parse_string(JSON.stringify(j.to_dict())))
	assert_true(d != null, "its own save is read")
	var k := HuntJournal.new()
	k.from_dict(d)
	assert_eq(k.level("bear"), j.level("bear"))
	assert_eq(k.places.size(), 1)
	assert_eq(k.paid, j.paid)
	assert_true(HuntJournal.parse({}) != null, "an old save has none and starts empty")
	for bad: Variant in [[], {"xp": -1}, {"xp": NAN}, {"species": {"dragon": {"signs": 1, "watched": 1, "did": []}}}, {"species": {"doe": {"signs": 1, "watched": 1, "did": ["dance"]}}},
			{"places": [{"kind": "water", "species": "doe", "x": 1e9, "y": 0}]}, {"counts": {"signs": "many"}}, {"paid": ["gold"]}, {"paid": ["first", "first"]}]:
		assert_true(HuntJournal.parse(bad) == null, "refused: %s" % str(bad))


func test_what_may_be_taken() -> void:
	assert_eq(Hunting.why_not("billy", "autumn"), "", "a billy in autumn")
	assert_true(Hunting.why_not("billy", "spring") != "", "not in spring")
	for sp: String in ["bear", "fox", "nanny", "wolf"]:
		assert_true(Hunting.why_not(sp, "autumn") != "", "%s is left alone" % sp)
		assert_true(Reputation.DEEDS.has(Hunting.wrong(sp, "autumn", false)), "%s costs a name" % sp)
	assert_eq(Hunting.wrong("bear", "autumn", true), "", "but not one that attacked")
