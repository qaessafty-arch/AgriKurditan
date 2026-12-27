extends TestCase
## Combat feel: a body leans the way a blow pushes it, and a knock is
## capped.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


# ---------------------------------------------------------------- flinch

func test_flinch_leans_the_way_the_blow_pushes() -> void:
	# facing +Z (yaw 0); a blow from the front pushes the body back (-Z)
	var f := HitFlinch.new()
	f.kick(Vector3(0, 0, -5), 0.0, HitFlinch.LIGHT)
	var peak := 0.0
	for i in 20:
		f.update(1.0 / 60.0)
		peak = minf(peak, f.lean.x)
	assert_true(peak < -0.1, "a blow from the front tips the body back (%.3f)" % peak)
	assert_near(peak, -HitFlinch.LIGHT, 0.03, "and the lean peaks where asked")
	# a push toward the body's right (+X) tips the top to the right: roll < 0
	var g := HitFlinch.new()
	g.kick(Vector3(5, 0, 0), 0.0, HitFlinch.HEAVY)
	g.update(0.06)
	assert_true(g.lean.y < -0.05, "a push to the right rolls the body right (%.3f)" % g.lean.y)
	assert_true(absf(g.lean.x) < 0.01, "and does not pitch it")
	# the same world push on a body facing the other way tips it forward
	var h := HitFlinch.new()
	h.kick(Vector3(0, 0, -5), PI, HitFlinch.LIGHT)
	h.update(0.06)
	assert_true(h.lean.x > 0.05, "a blow from behind tips the body forward")


func test_flinch_settles() -> void:
	var f := HitFlinch.new()
	f.kick(Vector3(1, 0, 1), 0.4, HitFlinch.HEAVY)
	var t := 0.0
	while not f.is_settled() and t < 2.0:
		f.update(1.0 / 60.0)
		t += 1.0 / 60.0
	assert_true(f.is_settled(), "the lean springs back")
	assert_true(t < 0.8, "within a moment (%.2f s)" % t)
	# a big frame step stays stable
	f.kick(Vector3(0, 0, 1), 0.0, HitFlinch.HEAVY)
	f.update(0.25)
	assert_true(f.lean.length() <= HitFlinch.MAX_LEAN, "a long frame cannot overshoot")


func test_player_leans_when_hit() -> void:
	p.facing = Vector3(0, 0, 1)
	var e := TestTarget.at(self, Vector3(0, 0.05, 3))
	await physics_frames(2)
	p.take_hit(Hit.make(1.0, Hit.Kind.HEAVY, e, Vector3(0, 0, -4)))
	await physics_frames(4)
	assert_true(p.flinch.lean.x < -0.05, "a blow from the front tips the player back (%.3f)" % p.flinch.lean.x)
	assert_near(p.model.rotation.x, p.flinch.lean.x, 0.001, "the model shows the lean")
	await physics_frames(60)
	assert_true(p.flinch.is_settled())
	assert_near(p.model.rotation.x, 0.0, 0.001, "and stands up straight again")


# ---------------------------------------------------------------- knockback


func test_knock_is_capped_and_scaled() -> void:
	var big := Hit.make(1.0, Hit.Kind.HEAVY, null, Vector3(30, 0, 0))
	assert_near(HitFlinch.knock_for(big).length(), HitFlinch.KNOCK_MAX, 0.001, "capped")
	var h := Hit.make(1.0, Hit.Kind.LIGHT, null, Vector3(4, 0, 0))
	assert_near(HitFlinch.knock_for(h, 2.0).length(), 2.0, 0.001, "a big body moves less")
	assert_true(HitFlinch.peak_for(Hit.Kind.HEAVY) > HitFlinch.peak_for(Hit.Kind.LIGHT))
