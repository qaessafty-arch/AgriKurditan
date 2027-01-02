extends HistoryCase
## Kobanê, played from its first step to its last on its own land, and what is
## its own: nobody who fell there speaks, no sign of any side, and the town
## after the siege is not the one before it.


func before_each() -> void:
	chapter_id = "kobane"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("kobane")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	assert_eq(c.codex["bread"].kind, "disputed")
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(f[0] in ["town91", "hills66", "heval14", "peshmerga14"], "%s in %s" % [f[0], id])


## What was done to people in June 2015 and in the villages is told in the
## archive, and no step shows it or asks for it.
func test_killings_are_told_and_not_shown() -> void:
	var c := HistoryBook.chapter("kobane")
	for page: String in ["who", "june"]:
		assert_eq(c.codex[page].kind, "documented", page)
		assert_true((c.codex[page].text as String).contains("shown"), page + " says so")
	for id: String in c.states:
		for who: Array in (c.states[id].get("people", {}) as Dictionary).values():
			assert_false(str(who).contains("daesh14"), id)


func test_the_east_falls_and_the_west_stands() -> void:
	var place := KobanePlace.new()
	add_child(place)
	await place.build()
	place.put({})
	assert_true(place.town.whole.visible and not place.town.gutted.visible, "before")
	place.put({"ruined": true, "baking": true})
	assert_true(place.town.gutted.visible and not place.town.whole.visible, "after")
	assert_true(place.town.baking.visible and not place.town.shut.visible, "and the old oven works")
	place.queue_free()
	await frames(3)
