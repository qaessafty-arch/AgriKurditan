extends FightCase
## The fights of 1991, with an automatic rifle in the hands: up a street of
## market tables, at a ditch before the town, through a wall into a house of
## many doors, and at a pass while people cross it.


func before_each() -> void:
	super()
	chapter_id = "march"


func test_one_machine_gun_at_most_comes_in_an_attack() -> void:
	for b: Dictionary in HistoryBook.chapter("march").beats:
		for wave: Array in b.get("waves", []):
			assert_true(wave.filter(func(m: Array) -> bool: return m[0] == "machine_gunner").size() <= 1)


## The machine gunner and the marksman far down the slope are not hunted for:
## with nobody else left they go, and the pass is held.
func test_the_last_ones_far_off_go() -> void:
	await _open()
	var f := await _go(3, 3)
	f.won.disconnect(era.story._fight_won)
	while f.wave < f.waves().size():
		await physics_frames(10)
	for o: EraFighter in f.foes.duplicate():
		o.leave(o.global_position)
	f.foes.clear()
	f.foes.append(f._make("machine_gunner", ["iraq91", "1", ""], era.stage.settled(era.player.global_position + Vector3(0, 0, 50)), &"foe"))
	await physics_frames(int(60 * (EraFight.ALONE - 2.0)))
	assert_false(f.over, "not at once")
	await physics_frames(60 * 4)
	assert_true(f.over and f.foes.is_empty(), "and then it is over")
	await _leave()
	await _shut()


func test_whoever_looks_can_win_the_street() -> void:
	await looking_wins(0, 0)


func test_whoever_looks_can_hold_the_road() -> void:
	await looking_wins(1, 1)


func test_whoever_looks_can_get_into_the_red_house() -> void:
	await looking_wins(2, 2)


func test_whoever_looks_can_hold_the_pass() -> void:
	await looking_wins(3, 3)
