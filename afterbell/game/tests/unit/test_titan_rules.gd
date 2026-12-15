extends TestCase
## Titan rules without a scene: activation reasons, Stability damage, the
## Stone Titan unlock from Chapter 3, and the save key.


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.new_campaign()


func test_activation_reasons_in_priority_order() -> void:
	var u := ["stone"]
	assert_eq(TitanDB.activation_error("stone", u, 100, 100, 0, "", false, true), "", "ready")
	assert_eq(TitanDB.activation_error("frost", ["frost"], 100, 100, 0, "", false, true), "Unknown form", "unimplemented forms never rise")
	assert_eq(TitanDB.activation_error("stone", [], 100, 100, 0, "", false, true), "Locked")
	assert_eq(TitanDB.activation_error("stone", u, 100, 100, 0, "", true, true), "Already a Titan")
	assert_eq(TitanDB.activation_error("stone", u, 100, 100, 0, "Not in the village", false, true), "Not in the village")
	assert_eq(TitanDB.activation_error("stone", u, 100, 100, 41.2, "", false, true), "Recovering 42s")
	assert_eq(TitanDB.activation_error("stone", u, 100, 100, 0, "", false, false), "Need solid ground")
	assert_eq(TitanDB.activation_error("stone", u, 99, 100, 0, "", false, true), "Needs full energy")


func test_stability_takes_armoured_damage() -> void:
	assert_near(TitanDB.stability_damage("stone", 100.0), 65.0, 0.001)


func test_only_implemented_forms_unlock() -> void:
	assert_eq(Campaign.titan_for_chapter(3), "stone")
	assert_eq(Campaign.titan_for_chapter(5), "", "Infernal and Frost are data only")
	assert_eq(Campaign.titan_for_chapter(1), "")


func test_chapter_three_awakens_the_stone_titan() -> void:
	Campaign.complete_chapter(1)
	Campaign.complete_chapter(2)
	assert_true(Campaign.titans.is_empty())
	var out := Campaign.complete_chapter(3)
	assert_eq(Campaign.titans, ["stone"] as Array[String])
	assert_eq(str(out.get("titan", "")), "stone")
	Campaign.complete_chapter(3)
	assert_eq(Campaign.titans.size(), 1, "replaying the chapter grants nothing twice")


func test_later_chapter_select_grants_it_too() -> void:
	Campaign.ensure_rewards_before(5)
	assert_true(Campaign.titans.has("stone"))


func test_save_round_trip_and_validation() -> void:
	Campaign.titans.assign(["stone"])
	var d := Campaign.to_dict()
	var parsed := Campaign.parse_save(JSON.parse_string(JSON.stringify(d)))
	assert_eq(parsed.titans, ["stone"] as Array[String])
	var old := d.duplicate(true)
	old.erase("titans")
	assert_eq((Campaign.parse_save(old).titans as Array).size(), 0, "older saves start with none")
	var bad := d.duplicate(true)
	bad.titans = ["dragon"]
	assert_true(Campaign.parse_save(bad).is_empty(), "unknown forms reject the save")
	bad.titans = ["stone", "stone"]
	assert_true(Campaign.parse_save(bad).is_empty(), "duplicates reject the save")
