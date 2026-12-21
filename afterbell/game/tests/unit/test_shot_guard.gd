extends TestCase
## TD2: the co-op host's magazine mirror (ShotGuard). Pure rules, no scene.


func test_a_magazine_then_a_reload() -> void:
	var g := ShotGuard.new()
	var mag := int(Firearm.KINDS.rifle.magazine)
	var gap := float(Firearm.KINDS.rifle.interval)
	var t := 10.0
	for i in mag:
		assert_true(g.allow(7, "rifle", t), "round %d of the magazine" % (i + 1))
		t += gap
	assert_true(not g.allow(7, "rifle", t), "one more than the magazine holds is refused")
	assert_eq(g.left(7), 0, "the mirror is empty")
	# a reload takes Firearm's reload time after the last round
	var last := t - gap
	assert_true(not g.allow(7, "rifle", last + float(Firearm.KINDS.rifle.reload) * 0.5), "not halfway through a reload")
	assert_true(g.allow(7, "rifle", last + float(Firearm.KINDS.rifle.reload)), "after a reload: a full magazine")
	assert_eq(g.left(7), mag - 1, "and it counts again")


func test_an_early_reload_or_a_new_gun_refills() -> void:
	var g := ShotGuard.new()
	assert_true(g.allow(3, "sidearm", 0.0))
	assert_true(g.allow(3, "sidearm", 0.3))
	# a pause as long as a reload: the player may have reloaded early
	assert_true(g.allow(3, "sidearm", 0.3 + float(Firearm.KINDS.sidearm.reload)))
	assert_eq(g.left(3), int(Firearm.KINDS.sidearm.magazine) - 1, "full again after the pause")
	# equipping another gun is a fresh magazine (PlayerFirearm.equip)
	assert_true(g.allow(3, "rifle", 2.0))
	assert_eq(g.left(3), int(Firearm.KINDS.rifle.magazine) - 1, "the rifle's own magazine")


func test_hostile_input_is_refused() -> void:
	var g := ShotGuard.new()
	assert_true(not g.allow(4, "cannon", 1.0), "an unknown gun")
	assert_true(not g.allow(4, "", 1.0), "no gun")
	# a flood: a magazine's worth in one instant, then nothing
	var mag := int(Firearm.KINDS.sidearm.magazine)
	var ok := 0
	for i in 100:
		ok += 1 if g.allow(4, "sidearm", 5.0) else 0
	assert_eq(ok, mag, "a flood gets one magazine, no more")
	# one peer's magazine is not another's
	assert_true(g.allow(5, "sidearm", 5.0), "another player fires their own")
	g.forget(4)
	assert_eq(g.left(4), -1, "a peer that left is forgotten")
