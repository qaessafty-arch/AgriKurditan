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

