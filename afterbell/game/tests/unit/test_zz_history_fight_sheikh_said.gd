extends FightCase
## The fights of 1925: bolt rifles again, up a slope of garden walls, back down
## to a bridge, in a gap under an aeroplane and in a burnt village at night.
## What the rifles are is asked in test_zz_history_fight_handren.


func before_each() -> void:
	super()
	chapter_id = "sheikh_said"


func test_one_machine_gun_at_most_comes_in_an_attack() -> void:
	for b: Dictionary in HistoryBook.chapter("sheikh_said").beats:
		for wave: Array in b.get("waves", []):
			assert_true(wave.filter(func(m: Array) -> bool: return m[0] == "drum").size() <= 1)


func test_the_bout_with_hesen_is_with_sticks() -> void:
	await _open()
	var f := await _go(0)
	assert_true(f.beat.get("spar", false))
	assert_false(era.player.firearm.owned(), "no rifle between brothers")
	await _leave()
	await _shut()


func test_whoever_looks_can_win_up_to_the_ditch() -> void:
	await looking_wins(0, 2)


func test_whoever_looks_can_hold_the_bridge_and_the_gap() -> void:
	await looking_wins(3, 4)


func test_whoever_looks_can_win_the_burnt_village() -> void:
	await looking_wins(5, 5)
