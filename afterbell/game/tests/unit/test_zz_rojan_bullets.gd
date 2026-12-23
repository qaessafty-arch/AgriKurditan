extends TestCase
## Rounds that fly, the scope's drift, the damage counter, the leaning body,
## guns that fall and spent brass. The rules first, then in the scene.

var _made: Array[Node] = []


class _Foe:
	extends Node3D
	var blows: Array[Hit] = []
	var velocity := Vector3.ZERO
	func aim_point() -> Vector3:
		return global_position + Vector3.UP * 1.1
	func head_point() -> Vector3:
		return global_position + Vector3.UP * 1.65


func after_each() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	await frames(2)


func _keep(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


## A foe `at`, a wall if asked, and one round fired at `aim` from the origin.
func _volley(foe: _Foe, got: Dictionary) -> Bullets.Volley:
	var v := Bullets.Volley.new()
	v.shooter = _keep(Node3D.new()) as Node3D
	v.radius = 0.42
	v.targets = func() -> Array: return [foe]
	v.strike = func(blows: Dictionary, _way: Vector3) -> void: got["blows"] = blows
	v.ended = func(_from: Vector3, to: Vector3) -> void: got["end"] = to
	return v


# --- rules --------------------------------------------------------------

func test_a_round_falls_and_the_hold_brings_it_back() -> void:
	assert_near(Bullets.drop(100.0, 500.0), 0.196, 0.005, "a fifth of a second of falling")
	assert_true(Bullets.drop(400.0, 560.0) > 2.0, "far off it falls metres")
	assert_true(Bullets.drop(100.0, 280.0) > Bullets.drop(100.0, 560.0) * 3.0, "a pistol's falls more")
	var way := Bullets.lifted(Vector3.FORWARD, 200.0, 500.0)
	assert_true(way.y > 0.0, "aimed over")
	assert_near(way.y / -way.z * 200.0 - Bullets.drop(200.0, 500.0), 0.0, 0.02, "by what it falls")
	assert_near(RojanScope.fall_angle(GunSight.ZERO, 560.0), 0.0, 0.0001, "on the centre where the scope is zeroed")
	assert_true(RojanScope.fall_angle(400.0, 560.0) > RojanScope.fall_angle(200.0, 560.0), "lower ticks for further off")


func test_every_gun_has_a_speed() -> void:
	for id: String in Firearm.KINDS:
		assert_between(Bullets.speed_of(id), 200.0, 900.0, id)
	assert_true(Bullets.speed_of("rifle") > Bullets.speed_of("sidearm"))


func test_a_held_breath_steadies_the_scope_until_it_runs_out() -> void:
	var loose := ScopeSway.new()
	var held := ScopeSway.new()
	var low := ScopeSway.new()
	var a := 0.0
	var b := 0.0
	var c := 0.0
	for i in 180:
		a = maxf(a, loose.step(1.0 / 60.0, false, 0.0, false).length())
		var h := held.step(1.0 / 60.0, false, 0.0, true).length()
		if i > 60:
			b = maxf(b, h)
		c = maxf(c, low.step(1.0 / 60.0, true, 0.0, false).length() if i > 60 else 0.0)
	assert_true(b < a * 0.3, "steady while held (%.3f against %.3f)" % [b, a])
	assert_true(c < a * 0.7, "crouching steadies too")
	for i in 150:
		held.step(1.0 / 60.0, false, 0.0, true)
	assert_false(held.holding, "nobody holds it for five and a half seconds")
	assert_true(loose.breath == 1.0)


func test_the_counter_adds_up_hits_and_clears_after_a_pause() -> void:
	var c := DamageCounter.new()
	c.note(30.0, Vector3.ZERO, false, false, 20.0)
	c.note(80.4, Vector3.ZERO, true, true, 212.0)
	assert_near(c.total, 110.4, 0.01)
	assert_eq(c.hits, 2)
	assert_eq(c.numbers.size(), 2)
	assert_eq(c.numbers[1].text, "80")
	assert_eq(c.numbers[1].color, DamageCounter.KILL)
	assert_eq(c.last, "Head shot, down  212 m")
	c.step(DamageCounter.RISE + 0.01)
	assert_true(c.numbers.is_empty(), "the numbers are gone")
	assert_eq(c.hits, 2, "the sum stays a little")
	c.step(DamageCounter.PAUSE)
	assert_eq(c.hits, 0, "and clears")
	for i in 40:
		c.note(5.0, Vector3.ZERO, false, false, 5.0)
	assert_true(c.numbers.size() <= DamageCounter.MOST, "never a wall of numbers")


func test_a_body_leans_into_a_start_and_against_a_stop() -> void:
	var m := Momentum.new()
	var v := 0.0
	for i in 20:
		v += 0.35
		m.update(Vector3(0, 0, v), 0.0, 1.0 / 60.0)
	assert_true(m.lean.x > 0.03, "forward into the start (%.3f)" % m.lean.x)
	for i in 90:
		m.update(Vector3(0, 0, v), 0.0, 1.0 / 60.0)
	assert_true(absf(m.lean.x) < 0.01, "upright at a steady run")
	for i in 14:
		v = maxf(0.0, v - 0.6)
		m.update(Vector3(0, 0, v), 0.0, 1.0 / 60.0)
	assert_true(m.lean.x < -0.03, "back against the stop")
	for i in 120:
		m.update(Vector3.ZERO, 0.0, 1.0 / 60.0)
	assert_eq(m.lean, Vector2.ZERO, "and still when still")


# --- in the scene -------------------------------------------------------

func test_a_round_needs_time_to_get_there() -> void:
	var foe := _keep(_Foe.new()) as _Foe
	foe.global_position = Vector3(0, 0, -120)
	await physics_frames(2)
	var got := {}
	var b := Bullets.of(self)
	_made.append(b)
	var v := _volley(foe, got)
	b.fire(v, Vector3.UP * 1.1, Bullets.lifted(Vector3.FORWARD, 120.0, 400.0), 400.0, 300.0)
	b.loose(v)
	assert_eq(b.rounds.size(), 1, "on its way")
	await physics_frames(8)
	assert_true(got.is_empty(), "not there after an eighth of a second")
	await physics_frames(20)
	assert_true(got.has("blows"), "there within half a second")
	assert_near(float(got.blows[foe][3]), 120.0, 1.0, "having flown the distance")
	assert_true(b.rounds.is_empty(), "and gone")


func test_a_target_that_steps_aside_is_missed() -> void:
	var foe := _keep(_Foe.new()) as _Foe
	foe.global_position = Vector3(0, 0, -200)
	await physics_frames(2)
	var got := {}
	var b := Bullets.of(self)
	_made.append(b)
	var v := _volley(foe, got)
	b.fire(v, Vector3.UP * 1.1, Bullets.lifted(Vector3.FORWARD, 200.0, 400.0), 400.0, 260.0)
	await physics_frames(5)
	foe.global_position.x += 1.5
	await physics_frames(50)
	assert_false(got.has("blows"), "it went by")
	assert_true(got.has("end"), "and ended at the end of its reach")


func test_a_wall_stops_a_round_and_a_crate_is_knocked() -> void:
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(6, 6, 0.1)   # thinner than a tick of flight
	wall.add_child(cs)
	_keep(wall)
	wall.global_position = Vector3(0, 1, -50)
	var foe := _keep(_Foe.new()) as _Foe
	foe.global_position = Vector3(0, 0, -60)
	await physics_frames(3)
	var got := {}
	var b := Bullets.of(self)
	_made.append(b)
	b.fire(_volley(foe, got), Vector3.UP * 1.1, Vector3.FORWARD, 560.0, 300.0)
	await physics_frames(20)
	assert_false(got.has("blows"), "the wall takes it")
	assert_near((got.end as Vector3).z, -49.95, 0.1, "where the wall stands")


func test_far_too_many_rounds_drop_the_oldest() -> void:
	var foe := _keep(_Foe.new()) as _Foe
	foe.global_position = Vector3(500, 0, 0)
	var b := Bullets.of(self)
	_made.append(b)
	var v := _volley(foe, {})
	for i in Bullets.MAX_ROUNDS + 30:
		b.fire(v, Vector3.UP * 50.0, Vector3.FORWARD, 300.0, 400.0)
	assert_eq(b.rounds.size(), Bullets.MAX_ROUNDS)


func test_a_dropped_gun_falls_and_lies_on_the_ground() -> void:
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 1, 20)
	ground.add_child(cs)
	_keep(ground)
	ground.global_position = Vector3(0, -0.5, 0)
	await physics_frames(2)
	for id: String in GunModels.ORDER:
		var g := GunDrop.fall(self, id, Transform3D(Basis(), Vector3(0, 1.3, 0)), Vector3(1, 0, 0))
		_made.append(g)
		await physics_frames(110)
		assert_true(g.global_position.y > -0.02 and g.global_position.y < 0.3, "%s lies on the ground (%.2f)" % [id, g.global_position.y])
		assert_true(g.linear_velocity.length() < 0.4, id + " at rest")
	for i in GunDrop.MAX_LYING + 4:
		_made.append(GunDrop.fall(self, "rifle", Transform3D(Basis(), Vector3(i, 1, 0)), Vector3.ZERO))
	await frames(2)
	var lying := get_children().filter(func(n: Node) -> bool: return n is GunDrop and not n.is_queued_for_deletion())
	assert_true(lying.size() <= GunDrop.MAX_LYING, "only so many lie about (%d)" % lying.size())


func test_brass_lands_and_is_cleared_away() -> void:
	var cam := _keep(Camera3D.new()) as Camera3D
	cam.make_current()
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 1, 20)
	ground.add_child(cs)
	_keep(ground)
	ground.global_position = Vector3(0, -0.5, 0)
	await physics_frames(3)
	for i in Casings.MOST + 5:
		Casings.eject(self, "automatic", Vector3(0, 1.4, 0), Vector3.RIGHT)
	var c := Casings.of(self)
	_made.append(c)
	assert_eq(c.lying.size(), Casings.MOST, "a bounded heap")
	await frames(150)
	var last: Node3D = c.lying[-1][0]
	assert_near(last.global_position.y, 0.006, 0.01, "on the ground")
	assert_true(last.global_position.x > 0.3, "out to the side")
	assert_eq(c.lying[-1][1], Vector3.ZERO, "lying still")
	Casings.eject(self, "automatic", Vector3(0, 1.4, -300), Vector3.RIGHT)
	assert_eq(c.lying.size(), Casings.MOST, "none for a gun far off")
