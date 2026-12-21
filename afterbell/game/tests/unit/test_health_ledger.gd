extends TestCase
## TD1: the co-op host's record of each friend's health (HealthLedger).



func _hit_share(amount: float, level: int) -> float:
	return amount * (1.0 - HealthLedger.ARMOR_CAP) / HealthLedger.max_health_for(level)


func test_a_client_that_ignores_hits_still_goes_down() -> void:
	var g := HealthLedger.new()
	var t := 0.0
	g.report(2, 1.0, t)
	var share := _hit_share(60.0, 1)
	var hits := 0
	while g.health(2) > 0.0 and hits < 100:
		t += 1.0   # one blow a second, past the mercy window
		g.sent(2, 60.0, 1, t)
		g.report(2, 1.0, t + HealthLedger.GRACE + 0.01)   # the cheat: always full
		t += HealthLedger.GRACE + 0.01
		hits += 1
	assert_eq(g.health(2), 0.0, "the host downs them")
	# the most a cheat can win back is what an honest player could: regeneration
	# and the heal budget (a potion's worth, refilled over time)
	var cycle := 1.0 + HealthLedger.GRACE + 0.01
	var back := (HealthLedger.REGEN + HealthLedger.HEAL_BURST / HealthLedger.HEAL_REFILL_TIME) * cycle
	var bound := ceili((1.0 + HealthLedger.HEAL_BURST) / (share - back)) + 1
	assert_true(hits <= bound, "within the hits armour cannot stop, regen and potions counted (%d of %d)" % [hits, bound])
	assert_eq(g.report(2, 1.0, t + 0.5), 0.0, "and a report of full health right away changes nothing")


func test_an_honest_client_pays_its_own_damage() -> void:
	var g := HealthLedger.new()
	g.report(3, 1.0, 0.0)
	g.sent(3, 30.0, 1, 1.0)
	assert_near(g.report(3, 0.85, 1.2), 0.85, 0.0001, "its own drop is taken")
	assert_near(g.report(3, 0.85, 3.0), 0.85, 0.0001, "and nothing more is charged later")
	# armour at its cap: the drop is the unavoidable share, no more
	g.sent(3, 50.0, 1, 4.0)
	var after := 0.85 - _hit_share(50.0, 1)
	assert_near(g.report(3, after, 4.3), after, 0.0001)
	assert_near(g.report(3, after, 6.0), after, 0.0001, "fully paid")


func test_dodges_and_the_mercy_window_are_forgiven() -> void:
	var g := HealthLedger.new()
	g.report(4, 1.0, 0.0)
	g.rolled(4, 1.0)
	g.sent(4, 60.0, 1, 1.2)   # inside the roll's invulnerable start
	assert_near(g.report(4, 1.0, 3.0), 1.0, 0.0001, "a rolled-through hit costs nothing")
	g.report(4, 0.7, 5.0)     # a real hit at 5 s
	g.sent(4, 60.0, 1, 5.2)   # inside the mercy window after it
	assert_near(g.report(4, 0.7, 7.0), 0.7, 0.0001, "a hit in the mercy window costs nothing")
	# a roll spammer gets one roll counted a ROLL_EVERY, not more
	g.rolled(4, 10.0)
	g.rolled(4, 10.5)   # too soon: not counted
	g.sent(4, 60.0, 1, 10.5 + 0.2)
	assert_true(g.report(4, 0.7, 13.0) < 0.7, "a roll the stamina could not pay for is not a dodge")


func test_health_rises_no_faster_than_the_game_allows() -> void:
	var g := HealthLedger.new()
	g.report(5, 1.0, 0.0)
	g.report(5, 0.05, 1.0)
	assert_near(g.report(5, 1.0, 1.1), 1.0, 0.01, "one full heal (a potion, a power) is fine")
	g.report(5, 0.05, 1.2)
	var h := g.report(5, 1.0, 1.3)
	assert_true(h < 0.15, "a second at once is refused (%.2f)" % h)
	var later := g.report(5, 1.0, 1.3 + HealthLedger.HEAL_REFILL_TIME)
	assert_near(later, 1.0, 0.01, "the budget comes back with time")


func test_back_on_their_feet_only_after_being_down_a_while() -> void:
	var g := HealthLedger.new()
	g.report(6, 1.0, 0.0)
	assert_eq(g.report(6, 0.0, 1.0), 0.0, "down")
	assert_eq(g.report(6, 1.0, 1.0 + HealthLedger.DOWN_MIN * 0.5), 0.0, "not straight back up")
	assert_eq(g.report(6, 1.0, 1.0 + HealthLedger.DOWN_MIN), 1.0, "but after the wake-up, full")


func test_hostile_reports_are_refused() -> void:
	var g := HealthLedger.new()
	g.report(7, 0.5, 0.0)
	assert_near(g.report(7, NAN, 0.1), 0.5, 0.0001, "NaN keeps what the host has")
	assert_near(g.report(7, INF, 0.2), 0.5, 0.0001, "so does infinity")
	assert_true(g.report(7, 1e9, 0.3) <= 1.0, "never above full")
	assert_near(g.report(7, -5.0, 0.4), 0.0, 0.0001, "a negative report is a down, nothing stranger")
	g.sent(8, 1e9, 1, 0.0)   # an unknown peer: nothing happens
	assert_eq(g.health(8), 1.0)
	g.report(9, 1.0, 0.0)
	g.sent(9, NAN, 1, 1.0)
	g.sent(9, -50.0, 1, 1.0)
	assert_near(g.report(9, 1.0, 5.0), 1.0, 0.0001, "nonsense hits charge nothing")
	g.forget(9)
	assert_eq(g.health(9), 1.0, "a peer that left is forgotten")
