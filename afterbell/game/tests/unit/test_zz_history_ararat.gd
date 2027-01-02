extends HistoryCase
## The Ararat Uprising, played from its first step to its last on its own land,
## and what is its own: a tent and two bells, black lava, and a stone that is
## only there for whoever wants to go to it.


func before_each() -> void:
	chapter_id = "ararat"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else, and no page or line
## gives a number for Zilan that only one side says.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("ararat")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	for page: String in ["numbers", "zilan"]:
		assert_eq(c.codex[page].kind, "disputed", page)
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(ThirtiesDress.MEN.has(f[0]), "%s in %s" % [f[0], id])


## The stone for Zilan is offered and not asked: who goes straight up to the
## old place has lost nothing of the story but that.
func test_the_stone_is_only_for_whoever_goes_there() -> void:
	var c := HistoryBook.chapter("ararat")
	for i in c.beats.size():
		if c.beats[i].has("ends"):
			var s := HistoryRules.fresh("ararat")
			s.beat = i
			assert_eq(HistoryRules.goals(c, s).size(), 2)
			assert_false(HistoryRules.gather(c, s, "stone"), "the stone alone does not end it")
			s.got = []
			assert_true(HistoryRules.gather(c, s, "home"), "the old place does")
			return
	assert_true(false, "there is no such walk")


## Both bells are heard in the story's last film and in its first.
func test_both_bells_come_home() -> void:
	var c := HistoryBook.chapter("ararat")
	for page: String in ["mountain", "tent", "border", "stone"]:
		assert_true(c.codex.has(page), page)
	assert_true(c.states.has("return") and c.states.has("again"))
