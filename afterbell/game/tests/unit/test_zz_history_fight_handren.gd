extends FightCase
## Handren's fights are with rifles: what a man with one may do, what stone is
## good for, and that each of the five can be won by somebody who looks.


func before_each() -> void:
	super()
	chapter_id = "handren"


# --- the rules by themselves -------------------------------------------------------

func test_every_rifle_can_be_seen_coming_up() -> void:
	for level: String in ["easy", "normal", "hard"]:
		Settings.set_value("gameplay/difficulty", level, false)
		for kind: String in RifleRules.KINDS:
			var n := RifleRules.numbers(kind)
			assert_true(n.aim >= 0.6, "%s aims for %.2f s on %s" % [kind, n.aim, level])
			assert_true(n.pause > 0.8, "and goes down again")
			assert_true(GunModels.MODELS.has(n.gun), "%s has something in his hands" % kind)
	assert_true(RifleRules.numbers("marksman").aim > 1.5, "the worst one takes longest")


## Who is made of a blade and who of a rifle is told by the kind's name alone.
func test_no_kind_is_both_of_a_blade_and_of_a_rifle() -> void:
	for kind: String in RifleRules.KINDS:
		assert_false(DuelRules.KINDS.has(kind), kind)


func test_whoever_stays_is_found_and_whoever_runs_is_missed() -> void:
	var n := RifleRules.numbers("conscript")
	var first := RifleRules.stray(n, 0.0, false, true, 0)
	assert_true(RifleRules.stray(n, 0.0, false, true, 3) < first * 0.6, "the third from the same stone")
	assert_true(RifleRules.stray(n, 0.0, false, true, 50) > 0.2 * first, "but never a needle")
	assert_true(RifleRules.stray(n, 6.0, false, true, 0) > first * 2.0, "running across")
	assert_true(RifleRules.stray(n, 0.0, false, false, 0) > first * 2.0, "out of turn")


func test_a_place_behind_stone_is_worth_more() -> void:
	var a := Vector2.ZERO
	var to := Vector2(40, 0)
	var p := Vector2(11, 0)
	assert_true(RifleRules.worth(a, to, p, true, true, 20.0) > RifleRules.worth(a, to, p, false, true, 20.0))
	assert_true(RifleRules.worth(a, to, p, true, true, 20.0) > RifleRules.worth(a, to, p, true, true, 1.0), "not where another lies")
	assert_true(RifleRules.worth(a, to, p, true, true, 20.0) > RifleRules.worth(a, to, -p, true, true, 20.0), "and it goes forward")


func test_the_old_rifle_is_the_scan_without_its_glass() -> void:
	var old := GunModels.mesh("old_rifle")
	assert_eq(GunModels.mesh("rifle").get_surface_count() - old.get_surface_count(), 2)
	assert_false(Firearm.KINDS.old_rifle.has("scope"))
	assert_false(GunModels.ORDER.has("old_rifle"), "Rojan does not sell it")
	assert_true(GunGrips.HANDS.has(GunModels.MODELS.old_rifle.voice), "held like the other")


func test_cartridges_come_to_an_end() -> void:
	var c := Cartridges.new(7)
	var g := Firearm.new("old_rifle")
	g.pouch = c
	assert_eq(c.draw_rounds("old_rifle", 5), 5)
	assert_eq(c.draw_rounds("old_rifle", 5), 2)
	assert_eq(c.rounds_for("old_rifle"), 0)


# --- on the ground -----------------------------------------------------------------

func test_a_round_that_goes_by_puts_them_down() -> void:
	await _open()
	var f := await _go(0)
	var one := f.foes[0] as EraRifle
	one._be(EraFighter.Is.AIM)
	one._bend(false)
	var at := one.aim_point()
	one.shot_passed(era.player, at + Vector3(20, 0.6, 0), at + Vector3(-20, 0.6, 0))
	assert_eq(one.state, EraFighter.Is.WAIT)
	assert_true(one.low, "behind his stone")
	one._cowed = 0.0
	one._be(EraFighter.Is.AIM)
	one.shot_passed(era.player, at + Vector3(20, 0.6, 0), at + Vector3(-20, 0.6, 0))
	assert_eq(one.state, EraFighter.Is.AIM, "he does not fall for it twice at once")
	await _leave()
	await _shut()


func test_whoever_fires_over_the_wall_shows_himself() -> void:
	await _open()
	var f := await _go(1)
	var one := f.foes[0] as EraRifle
	era.player.set_crouch(true)
	var low := one._point(era.player).y
	era.player.firearm._shown = PlayerFirearm.HOLSTER_AFTER
	assert_true(one._point(era.player).y > low + 0.3, "his head is above it")
	era.player.firearm._shown = 0.0
	assert_near(one._point(era.player).y, low, 0.01)
	await _leave()
	await _shut()


func test_the_rounds_of_a_fight_have_an_end_and_are_given_back() -> void:
	await _open()
	await _go(2)
	var gun := era.player.firearm
	assert_true(gun.owned() and gun.gun.id == "old_rifle")
	assert_true(gun.pouch is Cartridges)
	var marks := era.story.fight.get_node("Aim") as RojanAim
	var hit := Hit.new()
	hit.crit = true
	marks.note_hit(era.story.fight.foes[0], hit)
	assert_eq(marks.counter.hits, 0, "nobody is counted")
	assert_eq(marks.marks().color, RojanAim.INK, "and no colour tells a kill from a hit")
	await _leave()
	assert_false(gun.owned(), "nothing in the hands afterwards")
	assert_true(gun.pouch == null)
	await _shut()


func test_whoever_looks_can_win_every_fight() -> void:
	await looking_wins(0, 4)
