extends TestCase
## Bestiary data, kill records, save key and the pause-menu panel.


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.new_campaign()


func test_entries_cover_foes_wardens_and_regional_giants() -> void:
	var ids: Array = BestiaryDB.entries().map(func(e: Dictionary) -> String: return e.id)
	for f in ["grunt", "caster", "brute", "swarm", "stalker", "sentinel"]:
		assert_true(ids.has(f), "foe %s" % f)
	assert_true(ids.has("talos") and ids.has("the_sphinx") and ids.has("the_curator"), "chapter wardens by name")
	assert_true(ids.has("bronze_watchman") and ids.has("hollow_hound"), "regional giants")
	var unique := {}
	for i in ids:
		unique[i] = true
	assert_eq(unique.size(), ids.size(), "ids are unique")


func test_record_kill_and_save() -> void:
	assert_true(Campaign.record_kill("grunt"), "first defeat is new")
	assert_false(Campaign.record_kill("grunt"))
	assert_eq(int(Campaign.bestiary.grunt), 2)
	var d := Campaign.to_dict()
	var p := Campaign.parse_save(JSON.parse_string(JSON.stringify(d)))
	assert_eq(int(p.bestiary.grunt), 2, "round trip")
	var old := d.duplicate(true)
	old.erase("bestiary")
	assert_true((Campaign.parse_save(old).bestiary as Dictionary).is_empty(), "older saves start empty")
	var bad := d.duplicate(true)
	bad.bestiary = {"grunt": -1}
	assert_true(Campaign.parse_save(bad).is_empty(), "negative counts reject the save")


func test_panel_hides_unmet_entries() -> void:
	Campaign.record_kill("brute")
	var panel := BestiaryPanel.new()
	add_child(panel)
	await frames(1)
	var b := panel.rows["brute"] as Button
	assert_true(b.text.begins_with("Hollow Brute"), "a met foe shows its name (%s)" % b.text)
	assert_eq((panel.rows["stalker"] as Button).text, "???", "an unmet one does not")
	assert_true((panel.rows["talos"] as Button).text.begins_with("◆ ???"), "wardens are marked")
	b.pressed.emit()
	assert_true(panel._detail.text.contains("stagger"), "pressing a row shows its notes")
	panel.queue_free()


func test_pause_menu_opens_and_closes_it() -> void:
	var pm := PauseMenu.new()
	add_child(pm)
	await frames(1)
	pm._open_bestiary()
	await frames(1)
	assert_true(pm.bestiary != null and pm.bestiary.visible, "bestiary open")
	pm.bestiary.closed.emit()
	await frames(1)
	assert_true(pm.bestiary == null, "closed again")
	pm.queue_free()
	await frames(1)
