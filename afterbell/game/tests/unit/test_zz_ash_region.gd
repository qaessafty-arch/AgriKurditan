extends TestCase
## Test the Kingdom of Ash: its data hangs together (every quest target
## exists), the region builds with its six villagers, cistern water and
## climb faces, gather spots and caches; clues and dig spots follow the
## quest log; first talks offer a choice; and the new foes set up.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _load() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)


func test_data_is_consistent() -> void:
	var d := RegionData.region("ash")
	assert_false(d.is_empty())
	assert_true(RegionData.is_unlocked("ash"), "the prologue is open from the start")
	assert_true(DimensionStyles.has(&"ash"))
	assert_eq(d.npcs.size(), 6, "six villagers")
	var clue_targets := {}
	for c: Array in d.clues:
		clue_targets[str(c[1])] = int(clue_targets.get(str(c[1]), 0)) + 1
	var dig_targets := {}
	for g: Array in d.digs:
		dig_targets[str(g[1])] = true
	for g: Array in d.gather:
		assert_eq(String(Satchel.item(str(g[1])).get("kind", "")), "material", "%s gathers a material" % g[0])
	var ash_ids := QuestDB.in_region("ash")
	assert_eq(ash_ids.size(), 6, "two main quests (the seal, the vault) and four side quests")
	# the vault's own steps: its lever gate and its king (scenes/region/ash_vault.gd)
	var vault_steps := {"examine": "vault_gate", "kill": "ash_king"}
	var mains := 0
	for qid: String in ash_ids:
		var q := QuestDB.quest(qid)
		mains += 1 if q.get("main", false) else 0
		assert_true(d.npcs.has(str(q.giver)), "%s giver lives in Ash" % qid)
		assert_false(QuestDB.lines(qid, "offer").is_empty(), "%s has an offer" % qid)
		for s: Dictionary in q.steps:
			if vault_steps.get(str(s.type), "") == str(s.target):
				continue
			match str(s.type):
				"talk", "choose":
					assert_true(d.npcs.has(str(s.target)), "%s talks to a villager" % qid)
					if s.type == "choose":
						assert_false(QuestDB.lines(qid, "choose").is_empty(), "%s has choice lines" % qid)
				"reach":
					assert_true(d.areas.has(str(s.target)), "%s reaches an area" % qid)
				"kill":
					assert_true(Enemy.ARCHETYPES.has(str(s.target)), "%s kills a known foe" % qid)
					assert_true(d.areas.has(str(s.get("area", ""))), "%s fights in an area" % qid)
				"collect":
					assert_eq(str(s.target), str(d.urn_item), "%s collects from urns" % qid)
				"examine":
					assert_true(int(clue_targets.get(str(s.target), 0)) >= int(s.count), "%s has enough clues" % qid)
				"dig":
					assert_true(dig_targets.has(str(s.target)), "%s has a dig spot" % qid)
				_:
					assert_true(false, "%s unknown step %s" % [qid, s.type])
	assert_eq(mains, 2)
	for k: String in ["ash_hound", "cinder_knight", "ember_wisp"]:
		assert_true(BestiaryDB.FOES.has(k), "%s in the bestiary" % k)


func test_region_builds() -> void:
	await _load()
	assert_eq(rg.region_id, "ash")
	assert_eq(rg.npcs.size(), 6)
	assert_eq(rg.features.waters.size(), 1, "the cistern")
	assert_eq(rg.features.climbs.size(), 2, "keep wall and cistern wall")
	assert_eq(rg.features.gatherables.size(), RegionData.region("ash").gather.size())
	assert_eq(rg.features.caches.size(), 1)
	assert_eq(rg.wayfinder.shrines.size(), 2)
	assert_true(rg.hud.minimap.visible)
	# the cistern holds swimmable water above the ground
	var w: WaterVolume = rg.features.waters[0]
	assert_near(w.surface - rg.builder.height_at(-26, 32), 3.0, 0.05)


func test_clues_and_digs_follow_quests() -> void:
	await _load()
	var ql := Campaign.quests
	for id: String in rg.features.clues:
		assert_false((rg.features.clues[id] as Interactable).enabled, "no clue before the quest")
	ql.start("q_ash_well")
	rg._refresh_markers()
	var well: Array[String] = []
	for id: String in rg.features.clues:
		var it: Interactable = rg.features.clues[id]
		var mine := str(it.get_meta("target")) == "well_clue"
		assert_eq(it.enabled, mine, "clue %s lit only for its own quest" % id)
		if mine:
			well.append(id)
	assert_eq(well.size(), 3)
	for id: String in well:
		var it: Interactable = rg.features.clues[id]
		it.use(rg.player)
		while rg.hud.dialogue.is_open():
			rg.hud.dialogue.advance()
			await frames(1)
		await frames(2)
	assert_eq(str(ql.current_step("q_ash_well").type), "talk", "three clues move the quest on")
	var dig: Interactable = rg.features.digs["barrow_cache"].it
	assert_false(dig.enabled, "no dig spot before the map")
	ql.start("q_ash_barrow")
	ql.notify("reach", "barrow_hill", {})
	rg._refresh_markers()
	assert_true(dig.enabled, "dig spot shows for the dig step")
	dig.use(rg.player)
	await frames(3)
	assert_eq(str(ql.current_step("q_ash_barrow").type), "choose")
	assert_false(dig.enabled, "dug")


func test_first_talk_offers_a_choice_then_idle_changes() -> void:
	await _load()
	var pip: NPC = rg.npcs["pip"]
	rg._talk(pip)
	await frames(2)
	assert_true(rg.hud.dialogue.is_open())
	var key := "talked:ash:pip"
	assert_true(bool(Campaign.world.flags.get(key, false)), "first talk recorded")
	assert_true(RegionData.region("ash").npcs.pip.idle_if.has("ash_deserter_reported"))


func test_new_foes_set_up() -> void:
	for k: String in ["ash_hound", "cinder_knight", "ember_wisp"]:
		var e := Enemy.new().setup(k, 1.0, Color.ORANGE)
		add_child(e)
		await frames(1)
		assert_eq(e.archetype, k)
		assert_true(e.is_alive())
		e.queue_free()
