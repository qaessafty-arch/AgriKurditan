extends TestCase
## Test dialogue choices: the box waits for a pick, inserts the option's
## reply, and the choice's effects branch quests, set flags and change
## rewards; outcomes survive a save.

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
			{"id": "refuse", "text": "Refuse", "effects": {"flag": "test_flag"},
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


func test_choose_step_ends_quest_with_outcome_rewards() -> void:
	var ql := Campaign.quests
	ql.states["q_hollow_hound"] = {"step": 1, "count": 0, "done": false}
	assert_eq(String(ql.current_step("q_hollow_hound").type), "choose")
	assert_eq(ql.notify("talk", "maren"), [], "talking does not skip the choice")
	var ev := DialogueEffects.apply({"effects": {"decide": ["q_hollow_hound", "keep"], "flag": "hound_bell"}})
	assert_eq(ev, [{"id": "q_hollow_hound", "event": "done"}])
	assert_true(ql.is_done("q_hollow_hound"))
	assert_false(ql.is_failed("q_hollow_hound"))
	assert_eq(ql.outcome("q_hollow_hound"), "keep")
	assert_true(bool(Campaign.world.flags.get("hound_bell", false)), "flag set")
	var r := QuestDB.rewards("q_hollow_hound", "keep")
	assert_eq(int(r.xp), 360)
	assert_eq(String(r.item), "", "keeping the bell gives no item")
	assert_eq(String(QuestDB.rewards("q_hollow_hound").item), "epic", "base reward unchanged")


func test_unknown_option_and_record_only() -> void:
	var ql := Campaign.quests
	ql.states["q_hollow_hound"] = {"step": 1, "count": 0, "done": false}
	assert_eq(ql.choose("q_hollow_hound", "nonsense"), [], "unknown option does nothing")
	assert_true(ql.is_active("q_hollow_hound"))
	ql.start("q_talos_gate")
	assert_eq(ql.choose("q_talos_gate", "kind"), [], "no choose step: only recorded")
	assert_eq(ql.outcome("q_talos_gate"), "kind")
	assert_true(ql.is_active("q_talos_gate"))
	assert_eq(ql.choose("q_missing", "x"), [], "unstarted quest ignored")


func test_fail_start_and_clear_flag_effects() -> void:
	var ql := Campaign.quests
	Campaign.world.flags["old"] = true
	var ev := DialogueEffects.apply({"effects": {"start": "q_talos_gate", "clear_flag": "old"}})
	assert_eq(ev, [{"id": "q_talos_gate", "event": "started"}])
	assert_false(Campaign.world.flags.has("old"))
	ev = DialogueEffects.apply({"effects": {"fail": "q_talos_gate"}})
	assert_eq(ev, [{"id": "q_talos_gate", "event": "failed"}])
	assert_true(ql.is_failed("q_talos_gate"))
	assert_false(ql.is_active("q_talos_gate"), "a failed quest leaves the log")
	assert_eq(DialogueEffects.apply({}), [], "no effects")


func test_outcome_and_failure_survive_save() -> void:
	var ql := Campaign.quests
	ql.start("q_talos_gate")
	ql.fail("q_talos_gate")
	ql.states["q_hollow_hound"] = {"step": 1, "count": 0, "done": false}
	ql.choose("q_hollow_hound", "rest")
	var d := ql.to_dict()
	var back := QuestLog.new()
	assert_true(back.from_dict(d))
	assert_true(back.is_failed("q_talos_gate"))
	assert_eq(back.outcome("q_hollow_hound"), "rest")
	d["q_hollow_hound"]["outcome"] = 5
	assert_false(QuestLog.new().from_dict(d), "bad outcome type rejected")
