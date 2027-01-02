extends TestCase
## The history anthology's rules and save (HistoryRules, HistorySave,
## HistoryBook), and every chapter that is built held to them.

var _path := ""


func before_each() -> void:
	_path = HistorySave.path
	HistorySave.path = "user://test_history.json"
	HistorySave.keeps = true
	SafeFile.remove(HistorySave.path)


func after_each() -> void:
	SafeFile.remove(HistorySave.path)
	HistorySave.path = _path
	HistorySave.keeps = false


func _built() -> Array:
	return HistoryBook.ORDER.map(func(r: Array) -> HistoryChapter: return HistoryBook.chapter(r[0])).filter(func(c: HistoryChapter) -> bool: return c != null)


func test_twelve_chapters_each_with_its_place() -> void:
	assert_eq(HistoryBook.ORDER.size(), 12)
	for r: Array in HistoryBook.ORDER:
		assert_eq(r.size(), 4, str(r[0]))
		var c := HistoryBook.chapter(r[0])
		if c:
			assert_true(c.built(), "%s says it is built" % r[0])
			assert_eq(c.title, r[1])
		else:
			assert_true(HistoryBook.waits_for(r[0]) != "", "%s says what it waits for" % r[0])


func test_no_chapter_has_a_fault() -> void:
	assert_true(_built().size() >= 1)
	for c: HistoryChapter in _built():
		assert_eq(HistoryRules.faults(c), [] as Array[String], c.id)


## A sound that is not there is heard by nobody, and nobody says so.
func test_every_sound_of_a_chapter_is_there() -> void:
	var n := 0
	for r: Array in HistoryBook.ORDER:
		var c := HistoryBook.chapter(r[0])
		if c == null:
			continue
		for id: String in c.states:
			for h: Array in c.states[id].get("heard", []):
				n += 1
				assert_true(ResourceLoader.exists("res://assets/audio/%s.wav" % h[0]), "%s in %s of %s" % [h[0], id, c.id])
	assert_true(n > 10, "and there are some")


func test_a_fault_is_found() -> void:
	var c := HistoryChapter.new()
	c.beats = [{"do": "fly"}, {"do": "talk", "text": "x", "who": "nobody", "lines": [["Shah Abbas", "I speak"]], "state": "s"}]
	c.real_people = ["Shah Abbas"] as Array[String]
	c.states = {"s": {}}
	var f := " / ".join(HistoryRules.faults(c))
	for part: String in ["does nothing known", "nobody is not there", "words given to Shah Abbas", "only behind a film", "no title"]:
		assert_true(f.contains(part), part)


func test_a_chapter_goes_from_its_first_step_to_its_last() -> void:
	for c: HistoryChapter in _built():
		var s := HistoryRules.fresh(c.id)
		var steps := 0
		while not s.told and steps < 200:
			steps += 1
			var b := HistoryRules.beat(c, s)
			if b["do"] in ["gather", "drop"]:
				for i in HistoryRules.asked(b):
					var id: String = b.marks[i].id if b["do"] == "gather" else "stone_%d" % i
					assert_eq(HistoryRules.gather(c, s, id), i == HistoryRules.asked(b) - 1)
					assert_false(HistoryRules.gather(c, s, id), "nothing counts twice")
			HistoryRules.pass_beat(c, s)
		assert_eq(steps, c.beats.size())
		assert_eq(HistoryRules.state_now(c, s), c.aftermath)
		assert_true(c.checkpoints().size() >= 3)


func test_the_goal_says_how_many_and_where() -> void:
	var c := HistoryBook.chapter("dimdim")
	var s := HistoryRules.fresh("dimdim")
	while HistoryRules.beat(c, s)["do"] != "gather":
		HistoryRules.pass_beat(c, s)
	assert_true(HistoryRules.goal_text(c, s).contains("0 of 3"))
	assert_eq(HistoryRules.goals(c, s).size(), 3)
	HistoryRules.gather(c, s, HistoryRules.beat(c, s).marks[1].id)
	assert_true(HistoryRules.goal_text(c, s).contains("1 of 3"))
	assert_eq(HistoryRules.goals(c, s).size(), 2)
	while HistoryRules.beat(c, s)["do"] != "fetch":
		HistoryRules.pass_beat(c, s)
	var from := HistoryRules.goals(c, s)
	s.holding = true
	assert_true(HistoryRules.goals(c, s) != from, "what is taken up is brought elsewhere")


func test_the_save_keeps_the_place_and_refuses_nonsense() -> void:
	var c := HistoryBook.chapter("dimdim")
	var s := HistoryRules.fresh("dimdim")
	for i in 3:
		HistoryRules.pass_beat(c, s)
	assert_true(HistorySave.write("dimdim", s, Vector3(12, 122, -4)))
	var back: Dictionary = HistorySave.read().dimdim
	assert_eq(back.state.beat, 3)
	assert_eq(back.at, Vector3(12, 122, -4))
	assert_true(back.state.pages.has("family"), "pages read stay read")
	for bad: Variant in [null, 4, {"chapter": "dimdim", "beat": -1}, {"chapter": "dimdim", "beat": 900}, {"chapter": "hattin", "beat": 0}, {"chapter": "dimdim", "beat": "x"}]:
		assert_eq(HistoryRules.parse(c, bad), {})
	assert_eq(HistorySave.parse({"version": 1, "chapters": {"dimdim": {"state": s, "at": [1, 2]}, "nowhere": {"state": s, "at": [1, 2, 3]}}}).chapters, {})
	assert_true(HistorySave.forget("dimdim"))
	assert_eq(HistorySave.read(), {})


func test_a_page_unknown_is_not_learned() -> void:
	var c := HistoryBook.chapter("dimdim")
	var s := HistoryRules.fresh("dimdim")
	assert_false(HistoryRules.learn(c, s, "gossip"))
	assert_true(HistoryRules.learn(c, s, "water"))
	assert_false(HistoryRules.learn(c, s, "water"))


func test_disputed_and_invented_are_told_apart() -> void:
	for c: HistoryChapter in _built():
		var kinds := c.codex.values().map(func(p: Dictionary) -> String: return p.kind)
		for k: String in HistoryRules.KINDS:
			assert_true(kinds.has(k), "%s has a page that is %s" % [c.id, k])


func test_going_straight_there_is_off_until_chosen() -> void:
	assert_eq(Settings.SCHEMA[EraScene.QUICK][0], false)


## Every word a built chapter shows, in every language of the game. Figures
## and web addresses stay as they are.
func _words_of(c: HistoryChapter) -> Dictionary:
	var out := {c.summary: true, c.verification: true}
	for s: Array in c.sources:
		out[s[0]] = true
	for film: Array in c.films.values():
		for shot: Dictionary in film:
			for k in ["card", "over", "say"]:
				out[str(shot.get(k, ""))] = true
	var walk := func(lines: Array, me: Callable) -> void:
		for l: Variant in lines:
			if l is Array:
				out[l[0]] = true
				out[l[1]] = true
			else:
				out[l.speaker] = true
				out[l.text] = true
				for o: Dictionary in l.get("choices", []):
					out[o.text] = true
					me.call(o.then, me)
	for b: Dictionary in c.beats:
		for k in ["text", "text_to", "prompt", "prompt_to", "fell"]:
			out[str(b.get(k, ""))] = true
		for t: String in b.get("tips", []) + [b.get("keep", {}).get("warn", ""), b.get("keep", {}).get("gone", "")]:
			out[t] = true
		for m: Dictionary in b.get("burn", []):
			out[m.prompt] = true
		walk.call(b.get("lines", []), walk)
		for m: Dictionary in b.get("marks", []):
			out[str(m.get("prompt", ""))] = true
			walk.call(m.get("lines", []), walk)
	for p: Dictionary in c.codex.values():
		out[p.title] = true
		out[p.text] = true
	return out


func test_every_word_is_in_every_language() -> void:
	var rows: Dictionary = (load(Lang.WORDS) as JSON).data
	var words := {}
	for r: Array in HistoryBook.ORDER:
		for i in [1, 2, 3]:
			words[r[i]] = true
	for c: HistoryChapter in _built():
		words.merge(_words_of(c))
	for t: String in words:
		if t.strip_edges() == "" or t.is_valid_int() or t.contains(".org"):
			continue
		assert_true(rows.has(t) and rows[t].size() == 3 and rows[t].all(func(w: String) -> bool: return w != ""), "no words for: " + t)
