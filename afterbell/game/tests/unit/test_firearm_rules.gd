extends TestCase
## One gun's numbers: magazine, interval, recoil, reload, falloff, spread.


func test_firearm_rules() -> void:
	var g := Firearm.new("sidearm")
	var k := g.def()
	assert_eq(g.ammo, int(k.magazine), "starts loaded")
	var first := g.trigger()
	assert_near(first, float(k.spread), 0.001, "the first shot is accurate")
	assert_eq(g.trigger(), -1.0, "not before the interval")
	g.step(float(k.interval))
	var second := g.trigger()
	assert_true(second > first, "recoil widens the next shot (%.2f > %.2f)" % [second, first])
	g.step(5.0)
	assert_near(g.kick, 0.0, 0.001, "and settles back")
	while g.ammo > 0:
		g.step(float(k.interval))
		g.trigger()
	assert_true(g.reloading > 0.0, "an empty magazine reloads by itself")
	g.step(float(k.reload) + 0.01)
	assert_eq(g.ammo, int(k.magazine), "full again after the reload time")
	assert_near(g.damage_at(5.0), float(k.damage), 0.001, "full damage close in")
	assert_near(g.damage_at(float(k.range)), float(k.damage) * float(k.min_damage), 0.01, "less at the edge of range")
	assert_eq(g.damage_at(float(k.range) + 1.0), 0.0, "none beyond")


func test_spread_and_pick() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		var d := Firearm.spread_dir(Vector3.FORWARD, 3.0, rng)
		assert_true(rad_to_deg(d.angle_to(Vector3.FORWARD)) <= 3.0001, "inside the cone")
	var near := Node3D.new()
	var far := Node3D.new()
	var behind := Node3D.new()
	for n: Node3D in [near, far, behind]:
		add_child(n)
	near.global_position = Vector3(0.3, 0, -5)
	far.global_position = Vector3(0, 0, -12)
	behind.global_position = Vector3(0, 0, 4)
	var got := Firearm.pick(Vector3(0, 1.1, 0), Vector3.FORWARD, 40.0, [far, behind, near])
	assert_eq(got.get("node"), near, "the first one along the line")
	got = Firearm.pick(Vector3(0, 1.1, 0), Vector3.FORWARD, 8.0, [far, behind])
	assert_true(got.is_empty(), "nothing behind, nothing past the wall")
