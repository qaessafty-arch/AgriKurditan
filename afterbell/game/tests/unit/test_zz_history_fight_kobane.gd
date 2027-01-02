extends FightCase
## The five fights of Kobanê: a hill at dusk, a street hung with cloths, a box
## that fell between two sides, the gate, and a row of houses from inside.


func before_each() -> void:
	super()
	chapter_id = "kobane"


func test_one_machine_gun_at_most_comes_in_an_attack() -> void:
	for b: Dictionary in HistoryBook.chapter("kobane").beats:
		for wave: Array in b.get("waves", []):
			assert_true(wave.filter(func(m: Array) -> bool: return m[0] == "machine_gunner").size() <= 1)


func test_whoever_looks_can_hold_mishtenur() -> void:
	await looking_wins(0, 0)


func test_whoever_looks_can_hold_the_eastern_street() -> void:
	await looking_wins(1, 1)


func test_whoever_looks_can_keep_the_box() -> void:
	await looking_wins(2, 2)


func test_whoever_looks_can_hold_the_gate() -> void:
	await looking_wins(3, 3)


func test_whoever_looks_can_go_from_room_to_room() -> void:
	await looking_wins(4, 4)
