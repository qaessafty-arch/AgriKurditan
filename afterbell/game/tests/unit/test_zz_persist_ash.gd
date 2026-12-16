extends TestCase
## M2.6: everything the Kingdom of Ash and its vault remember survives a
## save, a fresh start and a load.


func test_ash_progress_round_trip() -> void:
	Campaign.new_campaign()
	var q := Campaign.quests
	var n_crown := (QuestDB.quest("q_ash_crown").steps as Array).size()
	q.states["q_ash_crown"] = {"step": n_crown, "count": 0, "done": true}
	assert_true(q.start("q_ash_vault"), "vault quest opens after the crown")
	q.states["q_ash_vault"].step = 2          # past the lever gate, at the king
	Campaign.world.flags["vault:gate"] = true
	Campaign.world.flags["vault:knights"] = true
	Campaign.world.flags["portal:waystone_echo"] = true
	Campaign.world.hour = 17.5
	Campaign.world.day = 4
	Campaign.satchel.add("salve", 3)
	Campaign.satchel.add("coal", 5)
	Campaign.add_xp(500)
	var lvl := Campaign.level
	assert_true(Campaign.save_to_disk(), "saved")

	Campaign.new_campaign()
	assert_false(Campaign.quests.is_started("q_ash_vault"), "a fresh start forgets")
	assert_true(Campaign.load_from_disk(), "loaded")

	assert_true(Campaign.quests.is_done("q_ash_crown"), "crown quest done")
	assert_true(Campaign.quests.is_active("q_ash_vault"), "vault quest active")
	assert_eq(int(Campaign.quests.states["q_ash_vault"].step), 2, "vault step kept")
	for f in ["vault:gate", "vault:knights", "portal:waystone_echo"]:
		assert_true(bool(Campaign.world.flags.get(f, false)), "%s kept" % f)
	assert_near(float(Campaign.world.hour), 17.5, 0.01, "hour kept")
	assert_eq(int(Campaign.world.day), 4, "day kept")
	assert_eq(Campaign.satchel.count("salve"), 3, "salves kept")
	assert_eq(Campaign.satchel.count("coal"), 5, "coal kept")
	assert_eq(Campaign.level, lvl, "level kept")
	Campaign.new_campaign()
	Campaign.delete_save()
