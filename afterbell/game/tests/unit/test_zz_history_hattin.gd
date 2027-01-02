extends HistoryCase
## The Horns of Hattin, played from its first step to its last on its own land.


func before_each() -> void:
	chapter_id = "hattin"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else, and what is disputed
## about the day is said to be.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("hattin")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	for page: String in ["fire", "spring", "numbers", "raymond"]:
		assert_eq(c.codex[page].kind, "disputed", page)
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(TwelfthDress.MEN.has(f[0]), "%s in %s" % [f[0], id])


## What was done to the prisoners is part of the day, and is told.
func test_the_archive_does_not_leave_out_the_prisoners() -> void:
	var c := HistoryBook.chapter("hattin")
	assert_true(c.codex.prisoners.text.contains("killed") and c.codex.jerusalem.text.contains("slaves"))
	for page: String in ["prisoners", "jerusalem", "king"]:
		assert_true(c.beats.any(func(b: Dictionary) -> bool: return b.get("page", "") == page), page + " is found on the way")
