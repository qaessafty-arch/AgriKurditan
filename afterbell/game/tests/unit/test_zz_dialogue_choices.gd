extends TestCase
## Test dialogue choices: the box waits for a pick, inserts the option's
## reply, and what was chosen is kept with the quest and in its save.

var _box: DialogueBox


func before_each() -> void:
	Campaign.new_campaign()
	_box = DialogueBox.new()
	add_child(_box)


func after_each() -> void:
	if is_instance_valid(_box):
		_box.queue_free()
	Campaign.new_campaign()
	await frames(2)


func _choice_lines() -> Array:
	return [["Kleon", "Hello."],
		{"speaker": "Kleon", "text": "Take it?", "choices": [
			{"id": "take", "text": "Take", "then": [["Kleon", "Good."]]},
			{"id": "refuse", "text": "Refuse",
				"then": [["Kleon", "Fair."], ["", "I left it."]]}]},
		["Kleon", "Bye."]]


func test_pick_inserts_reply_and_blocks_advance() -> void:
	var got: Array = []
	_box.chose.connect(func(o: Dictionary) -> void: got.append(o.id))
	_box.play(_choice_lines())
	assert_false(_box.has_choices(), "plain line first")
	_box._cooldown = 0.0
	_box._text.visible_characters = -1
	_box.advance()
	assert_true(_box.has_choices(), "choice line opens options")
	assert_eq(_box._choices.get_child_count(), 2)
	_box._cooldown = 0.0
	_box._text.visible_characters = -1
	_box.advance()
	assert_true(_box.has_choices(), "advance cannot skip a choice")
	_box.pick(1)
	assert_eq(got, ["refuse"], "chose emitted")
	assert_eq(_box.picked, ["refuse"])
	assert_eq(_box._text.text, "Fair.", "the reply follows")
	assert_eq(_box.lines.size(), 5, "both reply lines inserted")
	assert_eq(String(_box.lines[4][1]), "Bye.", "the rest of the talk is kept")
	assert_eq(_box._speaker.text, "Kleon")
	var lines := _choice_lines()
	assert_eq((lines[1].choices[1].then as Array).size(), 2, "source lines not changed")


func test_a_choice_is_kept_with_its_quest() -> void:
	var q := QuestsRojan.ROAD
	var ql := QuestLog.new()
	assert_eq(ql.choose(q, RojanChapter.SPARE), [], "not before the quest has begun")
	ql.start(q)
	assert_eq(ql.choose(q, RojanChapter.SPARE), [], "it only records: the step stays")
	assert_true(ql.is_active(q))
	assert_eq(ql.outcome(q), RojanChapter.SPARE)


func test_outcome_and_failure_survive_save() -> void:
	var ql := QuestLog.new()
	ql.start(QuestsRojan.ROAD)
	ql.choose(QuestsRojan.ROAD, "rest")
	ql.fail(QuestsRojan.FORT)
	var d := ql.to_dict()
	var back := QuestLog.new()
	assert_true(back.from_dict(d))
	assert_true(back.is_failed(QuestsRojan.FORT))
	assert_eq(back.outcome(QuestsRojan.ROAD), "rest")
	d[QuestsRojan.ROAD]["outcome"] = 5
	assert_false(QuestLog.new().from_dict(d), "bad outcome type rejected")
