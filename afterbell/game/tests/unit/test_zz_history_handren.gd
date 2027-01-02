extends HistoryCase
## Mount Handren, played from its first step to its last on its own land, and
## what is its own: tins to shoot at, stones that roll, rounds that run out.


func before_each() -> void:
	chapter_id = "handren"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("handren")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	assert_eq(c.codex.leaders.kind, "disputed")
	assert_eq(c.codex.numbers.kind, "disputed")
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(f[0] in ["hills66", "town66", "peshmerga66", "iraq66", "iraq66_officer"], "%s in %s" % [f[0], id])
