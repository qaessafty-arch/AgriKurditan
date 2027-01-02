extends HistoryCase
## The March Uprising, played from its first step to its last on its own land,
## and what is its own: a helicopter that lets nothing fall, a picture with no
## face, and nobody real on show.


func before_each() -> void:
	chapter_id = "march"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else, and what is counted
## differently by different people says so.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("march")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	for page: String in ["first", "cold"]:
		assert_eq(c.codex[page].kind, "disputed", page)
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(f[0] in ["town91", "hills66", "peshmerga91", "iraq91", "amn91"], "%s in %s" % [f[0], id])


## Men who have given themselves up are never fired at in a step of the chapter.
func test_no_step_is_against_prisoners() -> void:
	for b: Dictionary in HistoryBook.chapter("march").beats:
		if b["do"] == "fight":
			for w: Array in b.waves:
				for f: Array in w:
					assert_true(RifleRules.KINDS.has(f[0]), str(f[0]))
					assert_true((RifleRules.KINDS[f[0]].gun as String) != "", "has a rifle in his hands")


func test_the_helicopter_drops_nothing() -> void:
	var c := HistoryBook.chapter("march")
	assert_eq(c.flies, "helicopter")
	var air := EraHelicopter.new()
	air._let_go(-100.0)
	assert_eq(air._bombs.size(), 0)
	assert_true(air.speed <= EraAir.SPEED, "and is slower than the aeroplane")
	air.free()
