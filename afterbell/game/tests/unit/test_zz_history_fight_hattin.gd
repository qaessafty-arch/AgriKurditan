extends FightCase
## The fights of Hattin: long shields, a crossbow that says nothing, riders in
## mail. What a blow, a shield and a guard are is asked in
## test_zz_history_fight; here, what is this chapter's own.


func before_each() -> void:
	super()
	chapter_id = "hattin"


func test_nobody_fights_with_what_was_not_yet_made() -> void:
	for b: Dictionary in HistoryBook.chapter("hattin").beats:
		for wave: Array in b.get("waves", []):
			for m: Array in wave:
				var n: Dictionary = DuelRules.KINDS[m[0]]
				assert_true(n.hand in ["levelled_spear", "straight_sword", "crossbow", "practice_stick"], "%s has a %s" % [m[0], n.hand])


func test_mail_stands_light_blows_and_a_crossbow_is_silent_and_slow() -> void:
	for kind: String in ["charger", "knight", "baron"]:
		assert_true(DuelRules.KINDS[kind].steady, kind)
	var bow: Dictionary = DuelRules.KINDS.crossbowman
	assert_true(bow.has("quiet"))
	assert_true(bow.load > DuelRules.KINDS.gunner.load, "spanning it takes longer than loading a matchlock")


func test_whoever_looks_can_win_the_bout_and_the_spring() -> void:
	await looking_wins(0, 2)


func test_whoever_looks_can_hold_the_water_and_the_line() -> void:
	await looking_wins(2, 4)


func test_whoever_looks_can_come_to_the_tent() -> void:
	await looking_wins(4, 5)
