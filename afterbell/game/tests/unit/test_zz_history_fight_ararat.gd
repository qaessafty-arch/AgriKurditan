extends FightCase
## The fights of 1929 and 1930: for a herd, for the end of a stream of lava,
## in high grass by a fallen aeroplane, from wall to wall up to a spring at
## night, and on the saddle before it gets light.


func before_each() -> void:
	super()
	chapter_id = "ararat"


func test_one_machine_gun_at_most_comes_in_an_attack() -> void:
	for b: Dictionary in HistoryBook.chapter("ararat").beats:
		for wave: Array in b.get("waves", []):
			assert_true(wave.filter(func(m: Array) -> bool: return m[0] == "drum").size() <= 1)


func test_whoever_looks_can_hold_the_herd_and_the_lava() -> void:
	await looking_wins(0, 1)


func test_whoever_looks_can_hold_the_grass_and_the_spring() -> void:
	await looking_wins(2, 3)


func test_whoever_looks_can_hold_the_saddle() -> void:
	await looking_wins(4, 4)
