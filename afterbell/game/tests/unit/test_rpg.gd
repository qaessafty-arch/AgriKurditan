extends TestCase
## Stage 1: attributes, gear, rarity, inventory, save v2 and their effect
## on a real player.

func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.new_campaign()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


# -------------------------------------------------------------- attributes

func test_attribute_math() -> void:
	var d := Attributes.derived({"str": 10, "vit": 5, "dim": 4})
	assert_near(float(d.blade_damage), 0.15, 0.0001, "10 STR = +15% blade damage")
	assert_near(float(d.max_health), 20.0, 0.0001, "5 VIT = +20 health")
	assert_near(float(d.max_energy), 10.0, 0.0001, "4 DIM = +10 energy")
	assert_false(d.has("power_damage"), "no INT, no power damage")
	assert_eq(Attributes.points_for_level(1), 0)
	assert_eq(Attributes.points_for_level(5), 8)
	assert_eq(Attributes.spend_error("str", {"str": 0}, 0), "points")
	assert_eq(Attributes.spend_error("str", {"str": Attributes.MAX_SPENT}, 3), "maxed")
	assert_eq(Attributes.spend_error("luck", {}, 3), "unknown")
	assert_eq(Attributes.spend_error("agi", {}, 1), "")


func test_level_up_grants_attribute_points_and_spending_changes_stats() -> void:
	Campaign.add_xp(Campaign.xp_to_reach(4))
	assert_eq(Campaign.level, 4)
	assert_eq(Campaign.attr_points, 6, "2 per level")
	var before := Campaign.stat("max_health")
	assert_true(Campaign.spend_attribute("vit"))
	assert_near(Campaign.stat("max_health") - before, 4.0, 0.001, "one VIT point = 4 health")
	assert_eq(Campaign.attr_points, 5)
	Campaign.reset_attributes()
	assert_eq(Campaign.attr_points, 6, "reset refunds")
	assert_near(Campaign.stat("max_health"), before, 0.001)


# -------------------------------------------------------------- items

func test_rolls_are_deterministic_and_valid() -> void:
	var a := ItemDB.roll(_rng(7), 5)
	var b := ItemDB.roll(_rng(7), 5)
	assert_eq(a, b, "same seed, same item")
	var r := _rng(99)
	for i in 600:
		var it := ItemDB.roll(r, 1 + i % 12, i % 5 == 0)
		it.uid = 1
		if not ItemDB.is_valid(it):
			fail("rolled item %d is invalid: %s" % [i, it])
			return
		var want := int(ItemDB.rarity(str(it.rarity)).affixes) + 1
		if (it.affixes as Dictionary).size() != want:
			fail("affix count %d != %d" % [(it.affixes as Dictionary).size(), want])
			return


func test_rarity_odds() -> void:
	var r := _rng(3)
	var counts := {}
	for i in 4000:
		var k := ItemDB.roll_rarity(r, 6, false)
		counts[k] = int(counts.get(k, 0)) + 1
	assert_between(float(counts.get("common", 0)) / 4000.0, 0.5, 0.65, "commons dominate ordinary drops")
	assert_eq(int(counts.get("mythic", 0)), 0, "ordinary foes never drop Mythic")
	for i in 500:
		var k := ItemDB.roll_rarity(r, 2, true)
		if ItemDB.rarity_index(k) < 2:
			fail("boss dropped %s" % k)
			return
	var mythic := 0
	for i in 2000:
		if ItemDB.roll_rarity(r, 12, true) == "mythic":
			mythic += 1
	assert_true(mythic > 0, "late Wardens can drop Mythic")


func test_higher_rarity_and_level_are_stronger() -> void:
	assert_true(ItemDB.affix_max("blade_damage", 30, "mythic") > ItemDB.affix_max("blade_damage", 30, "rare"))
	assert_true(ItemDB.affix_max("blade_damage", 30, "common") > ItemDB.affix_max("blade_damage", 3, "common"))


func test_tampered_item_is_rejected() -> void:
	var it := ItemDB.roll(_rng(1), 3, false, "gauntlets", "rare")
	it.uid = 1
	assert_true(ItemDB.is_valid(it))
	var bad := it.duplicate(true)
	bad.affixes.blade_damage = 5.0
	assert_false(ItemDB.is_valid(bad), "impossible value")
	bad = it.duplicate(true)
	bad.rarity = "godly"
	assert_false(ItemDB.is_valid(bad), "unknown rarity")
	bad = it.duplicate(true)
	bad.affixes["max_health"] = 1.0
	bad.affixes["armor"] = 0.01
	assert_false(ItemDB.is_valid(bad), "too many affixes for Rare")


# -------------------------------------------------------------- inventory

func test_inventory_equip_salvage_temper_and_capacity() -> void:
	var inv := Inventory.new()
	var r := _rng(5)
	var a := inv.add(ItemDB.roll(r, 4, false, "helm", "epic"))
	var b := inv.add(ItemDB.roll(r, 4, false, "circlet", "common"))
	assert_true(inv.equip(int(a.uid)))
	assert_eq(inv.equipped_item("head").uid, a.uid)
	assert_true(inv.equip(int(b.uid)), "same slot replaces")
	assert_eq(inv.equipped_item("head").uid, b.uid)
	assert_eq(inv.salvage(int(b.uid)), 1, "common = 1 essence")
	assert_true(inv.equipped_item("head").is_empty(), "salvaging unequips")
	inv.essence = 0
	assert_false(inv.temper(int(a.uid)), "no essence")
	inv.essence = 100
	var hp_before := ItemDB.affix_value(a, "max_health")
	assert_true(inv.temper(int(a.uid)))
	assert_eq(inv.essence, 100 - 16, "epic temper 1 costs 16")
	assert_true(ItemDB.affix_value(inv.find(int(a.uid)), "max_health") >= hp_before, "temper raises values")
	while inv.items.size() < Inventory.CAPACITY:
		inv.add(ItemDB.roll(r, 1))
	assert_true(inv.add(ItemDB.roll(r, 1)).is_empty(), "full bag refuses")


func test_inventory_round_trip_and_bad_equipped_slot() -> void:
	var inv := Inventory.new()
	var r := _rng(11)
	for i in 5:
		inv.add(ItemDB.roll(r, 6))
	inv.equip(int(inv.items[2].uid))
	inv.essence = 37
	var copy := Inventory.new()
	assert_true(copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict()))), "survives JSON")
	assert_eq(copy.items.size(), 5)
	assert_eq(copy.essence, 37)
	assert_eq(copy.equipped, inv.equipped)
	var d := inv.to_dict()
	var wrong := "head" if ItemDB.slot_of(inv.items[2]) != "head" else "feet"
	d.equipped = {wrong: inv.items[2].uid}
	assert_false(Inventory.new().from_dict(d), "item in the wrong slot is rejected")


# -------------------------------------------------------------- campaign

func test_loot_fills_empty_slot_and_counts_in_stats() -> void:
	var it := ItemDB.roll(_rng(2), 6, false, "gauntlets", "rare")
	var before := Campaign.stat("blade_damage")
	var stored := Campaign.loot(it)
	assert_false(stored.is_empty())
	assert_true(Campaign.inventory.is_equipped(int(stored.uid)), "auto-equipped into empty slot")
	assert_near(Campaign.stat("blade_damage") - before, ItemDB.affix_value(stored, "blade_damage"), 0.0001)
	var second := Campaign.loot(ItemDB.roll(_rng(3), 6, false, "bracers", "common"))
	assert_false(Campaign.inventory.is_equipped(int(second.uid)), "occupied slot keeps its item")


func test_gear_attribute_affix_adds_to_attributes() -> void:
	var it := ItemDB.roll(_rng(4), 8, false, "amulet", "common")
	it.affixes["str"] = 3.0
	it.rarity = "uncommon"
	Campaign.loot(it)
	assert_eq(int(Campaign.attribute_totals().str), 3)
	assert_near(Campaign.stat("blade_damage"), 0.045, 0.0001, "3 STR from gear")


func test_save_v2_round_trip_and_v1_migration() -> void:
	Campaign.add_xp(Campaign.xp_to_reach(6))
	Campaign.spend_attribute("int")
	var stored := Campaign.loot(ItemDB.roll(_rng(8), 7, true))
	var d: Dictionary = JSON.parse_string(JSON.stringify(Campaign.to_dict()))
	var v := Campaign.parse_save(d)
	assert_false(v.is_empty(), "v2 save parses")
	assert_eq(int(v.attributes.int), 1)
	assert_eq(int(v.attr_points), 9)
	assert_eq((v.inventory.items as Array).size(), 1)
	assert_eq(int(v.inventory.items[0].uid), int(stored.uid))
	# An edited save claiming more attribute points than the level allows
	var cheat := d.duplicate(true)
	cheat.attr_points = 500
	assert_true(Campaign.parse_save(cheat).is_empty(), "inflated points rejected")
	# Version 1 (before attributes and gear)
	var v1 := d.duplicate(true)
	v1.version = 1
	v1.erase("attributes")
	v1.erase("attr_points")
	v1.erase("inventory")
	var m := Campaign.parse_save(v1)
	assert_false(m.is_empty(), "v1 save still loads")
	assert_eq(int(m.attr_points), Attributes.points_for_level(6), "points granted for the level reached")
	assert_eq((m.inventory.items as Array).size(), 0)


func test_equipped_gear_raises_real_blade_damage() -> void:
	TestWorld.floor(self)
	var p := TestWorld.player(self, Vector3(0, 0.05, 0))
	Campaign.unlock_weapon("veil_blade")
	await physics_frames(3)
	var target := Node3D.new()
	add_child(target)
	target.global_position = Vector3(0, 0, -1.5)
	var a: Dictionary = p.combat.chain()[0]
	var bare := 0.0
	for i in 20:   # take the lowest to ignore random crits
		var h := p.combat.blade_hit(a, target, Vector3.ZERO)
		bare = h.amount if i == 0 else minf(bare, h.amount)
	var it := ItemDB.roll(_rng(9), 9, false, "gauntlets", "epic")
	Campaign.loot(it)
	var geared := INF
	for i in 20:
		geared = minf(geared, p.combat.blade_hit(a, target, Vector3.ZERO).amount)
	var expect := bare * (1.0 + Campaign.stat("blade_damage")) / (1.0 + 0.0)
	assert_true(geared > bare, "gear raised blade damage (%.1f -> %.1f)" % [bare, geared])
	assert_near(geared, expect, 0.01)
	await physics_frames(2)
	assert_near(p.stats.max_health, PlayerStats.MAX_HEALTH + Campaign.stat("max_health"), 0.01, "player picked up gear health")
