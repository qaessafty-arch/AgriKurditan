extends TestCase
## The languages (Lang, LangTable, i18n/words.json).


func before_each() -> void:
	Settings.reset_to_defaults(false)


func after_each() -> void:
	Settings.reset_to_defaults(false)
	Lang.use("en")


func _rows() -> Dictionary:
	return (load(Lang.WORDS) as JSON).data


func test_every_row_is_whole() -> void:
	var slot := RegEx.create_from_string("%[-+0-9.]*[sdf]")
	var mine := RegEx.create_from_string("\\{(\\d)\\}")
	var rows := _rows()
	assert_true(rows.size() > 350, "the menus, the HUD and the missions")
	for english: String in rows:
		var row: Array = rows[english]
		assert_true(row.size() == 3 or row.size() == 1, "three languages, or Sorani alone: " + english)
		for words: String in row:
			assert_true(words.strip_edges() != "", "no empty words: " + english)
			# whatever is filled in appears once, wherever the language wants it
			var used := {}
			for m in mine.search_all(words):
				used[int(m.get_string(1))] = true
			assert_eq(used.size(), slot.search_all(english).size(), "the filled-in parts of: " + english)


func test_a_label_speaks_the_chosen_language() -> void:
	var l := Label.new()
	l.text = "Settings"
	add_child(l)
	Settings.set_value("ui/language", "ckb", false)
	Settings.apply()
	assert_eq(TranslationServer.get_locale(), "ckb")
	assert_eq(l.atr(l.text), "ڕێکخستنەکان")
	Settings.set_value("ui/language", "kmr", false)
	Settings.apply()
	assert_eq(l.atr(l.text), "Mîheng")
	Settings.set_value("ui/language", "auto", false)
	Settings.apply()
	assert_eq(l.atr(l.text), "Settings", "nobody gets a draft without asking")
	l.queue_free()


func test_texts_with_something_filled_in() -> void:
	Lang.use("ckb")
	var place := Lang.words("Sniper Ridge")
	assert_true(place != "Sniper Ridge")
	assert_eq(Lang.words("Sniper Ridge is clear"), str(_rows()["%s is clear"][0]).format([place]))
	assert_eq(Lang.words("Varn Militia left: 7"), str(_rows()["Varn Militia left: %d"][0]).format([7]))
	assert_eq(Lang.words("Settings\nno such row"), Lang.words("Settings") + "\nno such row", "each line its own")
	assert_eq(Lang.words("no such row"), "no such row", "without a row it stays English")
	Lang.use("kmr")
	assert_eq(Lang.words("JUMP"), "BAZDAN", "capitals stay capitals")


func test_pages_start_on_the_side_the_language_does() -> void:
	var c := Control.new()
	add_child(c)
	Lang.page(c)
	assert_false(c.is_layout_rtl())
	for code: String in ["ckb", "ar"]:
		Lang.use(code)
		assert_true(c.is_layout_rtl(), code)
	for code: String in ["kmr", "en"]:
		Lang.use(code)
		assert_false(c.is_layout_rtl(), code)
	c.queue_free()


func test_the_fonts_have_every_letter() -> void:
	var rows := _rows()
	var missing := {}
	for font: Font in [ThemeDB.fallback_font, UITheme.STRONG]:
		for english: String in rows:
			for words: String in rows[english]:
				for i in words.length():
					var ch := words.unicode_at(i)
					if ch != 10 and not font.has_char(ch):
						missing[words[i]] = true
	assert_eq(missing.keys(), [], "letters no font has")


func test_all_the_missions_text_is_in_sorani() -> void:
	Lang.use("ckb")
	var left := []
	for id in QuestsRojan.ORDER:
		var q: Dictionary = QuestsRojan.QUESTS[id]
		var texts: Array = [q.title, q.summary]
		for st: Dictionary in q.steps:
			texts.append(st.text)
		for kind: String in QuestsRojan.LINES[id]:
			_collect(QuestsRojan.LINES[id][kind], texts)
		for t: String in texts:
			if Lang.words(t) == t:
				left.append(t)
	assert_eq(left, [])


func _collect(lines: Array, into: Array) -> void:
	for l: Variant in lines:
		if l is Array:
			into.append_array(l)
			continue
		for key: String in ["speaker", "text"]:
			if (l as Dictionary).has(key):
				into.append(l[key])
		_collect((l as Dictionary).get("choices", []), into)
		_collect((l as Dictionary).get("then", []), into)


func test_the_plate_fits_the_words_that_are_shown() -> void:
	var hud := HUD.new()
	add_child(hud)
	var l := hud.objective_label
	l.text = "Speak with the elder in the Old Village"
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	for code: String in ["en", "ckb", "kmr", "ar"]:
		Lang.use(code)
		hud.fit_plate(l, 2000.0)
		var shown := font.get_string_size(Lang.words(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		assert_near(l.size.x, ceilf(shown) + 28.0, 6.0, code)
	hud.queue_free()


func test_what_villagers_and_recruits_say_is_in_sorani() -> void:
	Lang.use("ckb")
	var left := []
	var texts: Array = []
	for id: String in HostsRojan.GREET:
		texts.append(HostsRojan.GREET[id][1])
		texts.append(HostsRojan.MEAL[id])
	for role: String in HostsRojan.VILLAGER:
		texts.append_array(HostsRojan.VILLAGER[role])
	for id: String in RecruitsRojan.PEOPLE:
		texts.append_array([RecruitsRojan.PEOPLE[id].come, RecruitsRojan.PEOPLE[id].joined])
	for t: String in texts:
		if Lang.words(t) == t:
			left.append(t)
	assert_eq(left, [], "still in English")


func test_the_game_closes_cleanly_in_every_language() -> void:
	# a language left in the engine at the end crashed it there: a second copy
	# of the game, with a folder of its own, is started and closed in each
	var home := ProjectSettings.globalize_path("user://closing")
	for code: String in ["en", "ckb", "kmr", "ar"]:
		var out := []
		var line := "XDG_DATA_HOME='%s' '%s' --headless --path '%s' res://tests/tools/closing.tscn -- --lang=%s" % [home, OS.get_executable_path(), ProjectSettings.globalize_path("res://"), code]
		if OS.get_name() != "Linux":
			return
		assert_eq(OS.execute("sh", ["-c", line], out, true), 0, code)


func test_the_hunt_is_told_in_every_language() -> void:
	for code: String in ["ckb", "kmr", "ar"]:
		Lang.use(code)
		for line: String in ["Hunt: carrying nothing; 0 handed in at the lodge.", "Hunt: carrying 2 hares; 3 handed in at the lodge."]:
			var said := tr(line)
			assert_true(said != line and not said.contains("Hunt") and not said.contains("carrying"), "%s: %s" % [code, said])


func test_the_storys_chapters_and_the_new_missions_are_in_every_language() -> void:
	var texts: Array = ["What Remains", "Buy", "Sell", "Lie down", "Owner code", "dinars"]
	for c: Dictionary in SagaRules.chapters():
		texts.append(c.title)
		for b: Dictionary in c.beats:
			texts.append(b.text)
	for id in QuestsEcho.ORDER:
		var q: Dictionary = QuestsEcho.QUESTS[id]
		texts.append_array([q.title, q.summary])
		for st: Dictionary in q.steps:
			texts.append(st.text)
	texts.append_array(HudModes.PARTS.values() + HudModes.NAMES.values() + HudModes.CHOICE_NAMES.values())
	for code: String in ["ckb", "kmr", "ar"]:
		Lang.use(code)
		var left := texts.filter(func(t: String) -> bool:
			var shown := t % [1, 3] if t.count("%d") == 2 else t
			return Lang.words(shown) == shown)
		assert_eq(left, [], code)
