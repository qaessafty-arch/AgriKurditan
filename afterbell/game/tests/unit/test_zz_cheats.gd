extends TestCase
## Test cheats: codes toggle and run, and each toggle bends the system it
## names (damage, energy, cooldowns, one-hit kills, power unlocks).

var _root: Node3D


func before_each() -> void:
	Campaign.new_campaign()
	Cheats.enter("RESET")
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	Cheats.enter("RESET")
	if is_instance_valid(_root):
		_root.queue_free()
	Campaign.new_campaign()
	await frames(2)


func test_codes_toggle_and_ignore_case() -> void:
	assert_eq(Cheats.enter("nonsense"), "", "unknown code")
	assert_true(Cheats.enter(" god mode ").begins_with("God mode ON"), "spaces and case ignored")
	assert_true(Cheats.god)
	Cheats.enter("GODMODE")
	assert_false(Cheats.god, "second entry turns it off")
	Cheats.enter("TESTER")
	assert_true(Cheats.god and Cheats.boundless and Cheats.no_cooldown, "tester pack")
	Cheats.enter("RESET")
	assert_false(Cheats.any_on(), "reset turns all off")


func test_god_and_boundless_on_stats() -> void:
	var stats := PlayerStats.new()
	_root.add_child(stats)
	Cheats.god = true
	stats.damage(500.0, true)
	assert_near(stats.health, stats.max_health, 0.01, "no damage in god mode")
	Cheats.god = false
	Cheats.boundless = true
	assert_true(stats.spend_energy(500.0), "boundless pays any cost")
	assert_near(stats.energy, stats.max_energy, 0.01, "energy stays full")
	stats.drain_stamina(500.0)
	assert_false(stats.exhausted, "no exhaustion")


func test_all_powers_unlocks_everything() -> void:
	Cheats.enter("ALLPOWERS")
	for id: String in Arsenal.POWERS:
		assert_true(Campaign.has_power(id), "power " + id)
	for id: String in Arsenal.WEAPONS:
		assert_true(Campaign.weapons.has(id), "blade " + id)
	assert_true(Campaign.titans.has("stone"), "stone titan")
	assert_false(Campaign.titans.has("void"), "unbuilt forms stay locked")


func test_try_power_equips_into_slot() -> void:
	assert_true(Cheats.try_power("storm_call", "a"), "equips")
	assert_eq(Campaign.slot_a, "storm_call")
	assert_true(Cheats.try_power("afterbell_toll", "a"), "ultimate goes to its own slot")
	assert_eq(Campaign.ultimate, "afterbell_toll")
	assert_eq(Campaign.slot_a, "storm_call", "slot A unchanged")


func test_level_up_and_chapters() -> void:
	var lvl := Campaign.level
	Cheats.enter("LEVELUP")
	assert_eq(Campaign.level, lvl + 5, "five levels")
	Cheats.enter("ALLCHAPTERS")
	assert_eq(Campaign.unlocked_chapter, ChapterData.COUNT)


func test_one_hit_kills_through_guard() -> void:
	var player := Node3D.new()
	player.add_to_group(&"player")
	_root.add_child(player)
	var e := Enemy.new()
	e.archetype = "grunt"
	_root.add_child(e)
	await physics_frames(1)
	var other := Node3D.new()
	_root.add_child(other)
	Cheats.one_hit = true
	e.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, other))
	assert_true(e.health > 0.0, "only the player's hits kill")
	e.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, player))
	assert_near(e.health, 0.0, 0.001, "one hit kills")



## The mount codes tame a mount as a real bond does, in a real land: the
## wild Pegasus there is bonded where it stands; the Tide Orca (none
## bonded yet) is called to you at sea; a second entry adds no second one.
func test_mount_codes_tame_and_call_them() -> void:
	Region.region_override = "greece"
	var rg: Region = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	await physics_frames(4)
	var p := rg.player
	var wild: Creature = null
	for c: Creature in rg.creatures:
		if is_instance_valid(c) and c.species == "pegasus":
			wild = c
	assert_true(wild != null, "a wild pegasus lives in Greece")
	var msg := Cheats.enter("PEGASUS", p)
	assert_true(msg.ends_with("It is with you"), "pegasus: " + msg)
	assert_true(wild.bonded, "the wild one is bonded where it stands")
	assert_true(rg.companions.has(wild), "and the region keeps it")
	assert_true(Campaign.world.flags.get(Creature.mount_flag("pegasus"), false), "the bond is saved")
	assert_near(float(Campaign.world.flags.get(Creature.mount_flag("pegasus") + "_trust", 0.0)), 100.0, 0.01, "full trust")
	Cheats.enter("PEGASUS", p)
	var pegasi := 0
	for c: Creature in rg.companions:
		if is_instance_valid(c) and c.species == "pegasus":
			pegasi += 1
	assert_eq(pegasi, 1, "a second entry does not add a second pegasus")
	Cheats.enter("MOUNTS", p)
	var orcas := 0
	for c: Creature in rg.companions:
		if is_instance_valid(c) and c.species == "tide_orca":
			orcas += 1
			assert_true(c.bonded and c.water == rg.ocean.sea, "a bonded orca in the sea")
	assert_eq(orcas, 1, "all mounts called: one tide orca")
	assert_true(Campaign.world.flags.get(Creature.mount_flag("dire_wolf"), false), "the dire wolf is tamed")
	# out of the land: the code only tames, and says so
	assert_eq(Cheats.tame_mount("dire_wolf", null), "Dire Wolf tamed. It will be with you in the next land", "no player, no summon")
	assert_eq(Cheats.enter("NOTAMOUNT", p), "", "unknown codes stay unknown")
	Region.region_override = ""
	rg.queue_free()
	await frames(2)
	Campaign.new_campaign()


func test_cheats_menu_only_in_debug_builds_and_never_in_co_op() -> void:
	# TD3: the test runner is a debug build, so the panel is offered offline;
	# a release export (OS.is_debug_build() false) never offers it
	assert_true(OS.is_debug_build(), "tests run on a debug build")
	assert_true(PauseMenu.cheats_allowed(), "offered offline in a debug build")
	var was := Net.mode
	Net.mode = Net.Mode.HOST
	assert_false(PauseMenu.cheats_allowed(), "never offered while hosting co-op")
	Net.mode = Net.Mode.CLIENT
	assert_false(PauseMenu.cheats_allowed(), "never offered as a co-op client")
	Net.mode = was
