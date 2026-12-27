extends TestCase
## Phase 7: the host only believes a friend's reported position as far as
## legal movement allows (MoveGuard).


func test_walking_and_riding_pass_untouched() -> void:
	var g := MoveGuard.new()
	var pos := Vector3.ZERO
	assert_eq(g.accept(2, pos, 0.0, false, Net.ROJAN), pos, "first report taken")
	for i in 20:   # 15 Hz at a sprint
		pos += Vector3(7.2 / 15.0, 0, 0)
		assert_eq(g.accept(2, pos, (i + 1) / 15.0, false, Net.ROJAN), pos)
	for i in 20:   # a flyer's boost
		pos += Vector3(0, 0, 20.0 / 15.0)
		assert_eq(g.accept(2, pos, (21 + i) / 15.0, true, Net.ROJAN), pos)
	assert_eq(g.count(2, "cut"), 0, "nothing cut")


func test_a_leap_passes_a_teleport_is_cut() -> void:
	var g := MoveGuard.new()
	g.accept(2, Vector3.ZERO, 0.0, false, Net.ROJAN)
	var leapt := Vector3(7.5, 0, 0)
	assert_eq(g.accept(2, leapt, 0.066, false, Net.ROJAN), leapt, "one short leap is legal")
	var far := Vector3(200, 0, 0)
	var got := g.accept(2, far, 0.133, false, Net.ROJAN)
	# a run's step plus what is left of the leap budget, not 192 m
	assert_true(got.distance_to(leapt) < 6.0, "cut to a short legal step (%.2f)" % got.distance_to(leapt))
	assert_true(got.x < far.x, "not where it claimed")
	assert_eq(g.count(2, "cut"), 1)


func test_a_long_absence_resyncs_once() -> void:
	var g := MoveGuard.new()
	g.accept(2, Vector3.ZERO, 0.0, false, Net.ROJAN)
	var spawn := Vector3(0, 0, 400)   # respawned at the last safe spot
	var got := Vector3.ZERO
	var t := 0.0
	while t < MoveGuard.RESYNC + 0.5:
		t += 1.0 / 15.0
		got = g.accept(2, spawn, t, false, Net.ROJAN)
	assert_eq(got, spawn, "taken at their word after RESYNC seconds")
	assert_eq(g.count(2, "resync"), 1)


func test_repeated_jumps_cannot_outrun_the_limit() -> void:
	# A cheat reporting a 9 m hop every packet makes no faster progress
	# than a fast runner.
	var g := MoveGuard.new()
	g.accept(2, Vector3.ZERO, 0.0, false, Net.ROJAN)
	var got := Vector3.ZERO
	for i in 15:   # one second at 15 Hz
		got = g.accept(2, got + Vector3(9, 0, 0), (i + 1) / 15.0, false, Net.ROJAN)
	var bound := MoveGuard.FOOT_MAX * MoveGuard.TIMING + 15 * MoveGuard.JITTER \
			+ MoveGuard.SLACK + MoveGuard.SLACK / MoveGuard.SLACK_REFILL   # a run, one Blink and its refill
	assert_true(got.x <= bound + 0.1, "no faster than the legal limit (%.1f m of %.1f)" % [got.x, bound])
	assert_true(got.x < 135.0 * 0.5, "far short of the 135 m claimed")


func test_new_region_and_bad_numbers() -> void:
	var g := MoveGuard.new()
	g.accept(2, Vector3.ZERO, 0.0, false, Net.ROJAN)
	assert_eq(g.accept(2, Vector3(900, 0, 900), 0.1, false, "frost"), Vector3(900, 0, 900), "a portal to another region")
	assert_eq(g.accept(2, Vector3(NAN, 0, 0), 0.2, false, "frost"), Vector3.INF, "NaN refused")
	assert_eq(g.accept(2, Vector3(1e9, 0, 0), 0.3, false, "frost"), Vector3.INF, "outside the world refused")
	assert_eq(g.count(2, "bad"), 2)
	g.forget(2)
	assert_eq(g.accept(2, Vector3(5, 0, 5), 0.4, false, "frost"), Vector3(5, 0, 5), "forgotten peer starts fresh")


func test_forged_reach_no_longer_lands_a_blow() -> void:
	# A client 100 m away claims to stand beside somebody and strikes them.
	var g := MoveGuard.new()
	g.accept(3, Vector3(0, 0, 100), 0.0, false, Net.ROJAN)
	var believed := g.accept(3, Vector3(0, 0, 1), 0.066, false, Net.ROJAN)
	assert_true(believed.distance_to(Vector3.ZERO) > 80.0, "the host still sees it far away")
	assert_true(believed.distance_to(Vector3.ZERO) > 3.5, "so a 3.5 m blow is out of reach")


func test_an_announced_warp_is_taken_once_in_a_while() -> void:
	var g := MoveGuard.new()
	g.accept(2, Vector3.ZERO, 0.0, false, Net.ROJAN)
	assert_true(g.warp(2, 0.05), "fast travel announced")
	assert_eq(g.accept(2, Vector3(300, 0, 0), 0.1, false, Net.ROJAN), Vector3(300, 0, 0), "taken where it lands")
	assert_true(g.warp(2, 0.5), "a respawn right after is fine")
	assert_true(g.warp(2, 0.9), "and a third")
	g.accept(2, Vector3(300, 0, 0), 0.95, false, Net.ROJAN)   # each lands
	assert_false(g.warp(2, 1.0), "a fourth at once is refused")
	assert_true(g.accept(2, Vector3(0, 0, 0), 1.1, false, Net.ROJAN).distance_to(Vector3.ZERO) > 100.0, "and that jump is cut")
	assert_true(g.warp(2, 1.0 + MoveGuard.WARP_EVERY), "one is earned back later")
	assert_false(g.warp(2, 1.1 + MoveGuard.WARP_EVERY), "only one")
	assert_eq(g.count(2, "warp_refused"), 2)


func test_the_player_announces_long_jumps_only() -> void:
	TestWorld.floor(self)
	var p := TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(4)
	var seen: Array[Vector3] = []
	p.warped.connect(func(to: Vector3) -> void: seen.append(to))
	p.teleport_to(Vector3(5, 0.05, 0))     # a short step
	assert_true(seen.is_empty(), "a short one is not a warp")
	p.teleport_to(Vector3(5, 0.05, 15))
	assert_eq(seen.size(), 1, "fast travel is")
	p.last_safe_position = Vector3(-15, 0.05, -15)
	p.respawn()
	assert_eq(seen.size(), 2, "so is a respawn")
	p.queue_free()
