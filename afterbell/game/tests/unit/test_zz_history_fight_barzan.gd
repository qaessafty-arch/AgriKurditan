extends FightCase
## Barzan's fights: bolt rifles on every side, one machine gun to a company,
## and an aeroplane over two of them. What the rifles are is asked in
## test_zz_history_fight_handren; here, that each can be won by somebody who
## looks, and that the bout with Reşo is one of sticks.


func before_each() -> void:
	super()
	chapter_id = "barzan"


func test_the_men_of_1932_carry_rifles_of_their_time() -> void:
	for kind: String in ["askar", "corporal", "raider", "comrade"]:
		var n := RifleRules.numbers(kind)
		assert_eq(n.gun, "old_rifle", kind)
		assert_eq(n.burst, 1, "%s works a bolt by hand" % kind)
	assert_true(RifleRules.numbers("drum").stays, "the machine gun is carried, set down and left there")


func test_one_machine_gun_at_most_comes_in_an_attack() -> void:
	for b: Dictionary in HistoryBook.chapter("barzan").beats:
		for wave: Array in b.get("waves", []):
			assert_true(wave.filter(func(m: Array) -> bool: return m[0] == "drum").size() <= 1)


func test_the_bout_with_reso_is_with_sticks() -> void:
	await _open()
	var f := await _go(4)
	assert_true(f.beat.get("spar", false))
	assert_false(era.player.firearm.owned(), "no rifle between friends")
	await _leave()
	await _shut()


func test_whoever_looks_can_win_the_fights_on_the_ground() -> void:
	await looking_wins(0, 2)


func test_whoever_looks_can_win_the_fights_under_the_aeroplane() -> void:
	await looking_wins(3, 5)


## Out of range and behind a stone he took the cave, and nobody could see who.
func test_whoever_takes_what_is_held_stands_there_in_the_open() -> void:
	await _open()
	var f := await _go(3)
	var n := 0
	while f.foes.is_empty() and n < 600:
		n += 1
		await get_tree().physics_frame
	var o := f.foes[0] as EraRifle
	o.goes_to = o.global_position
	o.low = true
	o.rounds = 3
	o._sees = false
	o._next = 0.0
	o._cowed = 0.0
	o.state = EraFighter.Is.WAIT
	o._wait()
	assert_false(o.low)
	await _leave()
	await _shut()
