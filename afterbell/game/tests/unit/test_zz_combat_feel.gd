extends TestCase
## Stage 5 (TRANSFORMATION.md): combat feel. A trail tied to the blade,
## a directional lean when a blow lands, and a heavier enemy knockback.

var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	TestWorld.floor(self)
	add_child(CombatDirector.new())
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


func after_each() -> void:
	Campaign.new_campaign()


func _enemy(kind: String, pos: Vector3) -> Enemy:
	var e := Enemy.new().setup(kind, 1.0, Color(0.6, 0.4, 1.0))
	add_child(e)
	e.global_position = pos
	e.home = pos
	return e


# ---------------------------------------------------------------- trail

func test_swing_trail_follows_the_blade_and_fades() -> void:
	Campaign.unlock_weapon("veil_blade")
	await physics_frames(3)
	p.combat.request_attack()
	p.combat.release_attack()
	await frames(8)
	var tr: BladeTrail = p.combat.trail
	assert_true(tr != null, "a swing makes a trail")
	assert_true(tr.active, "the trail records during the swing")
	assert_true(tr.sample_count() >= 3, "it has sampled the blade (%d)" % tr.sample_count())
	assert_true(tr.tip_length() > 0.2, "the tip edge follows the swing (%.2f m)" % tr.tip_length())
	# every sample sits on the blade: base to tip is about the blade's length
	var last: Array = tr._samples[-1]
	var blade := (last[1] as Vector3).distance_to(last[0])
	assert_near(blade, 0.8, 0.05, "the ribbon spans base to tip")
	await physics_frames(90)
	assert_false(tr.active, "the trail stops when the swing ends")
	await frames(30)
	assert_eq(tr.sample_count(), 0, "and fades away")
	assert_false(tr.visible, "nothing is left drawn")


func test_trail_is_flat_and_pale() -> void:
	var tr := BladeTrail.new()
	add_child(tr)
	tr.start(Color(0.2, 0.4, 0.9))
	var m := tr.material_override as StandardMaterial3D
	assert_eq(m.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_eq(m.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "blended, not additive")
	assert_eq(m.blend_mode, BaseMaterial3D.BLEND_MODE_MIX)
	assert_false(m.emission_enabled, "no glow")
	assert_true(m.albedo_color.b > 0.9 and m.albedo_color.r > 0.5, "a pale tint of the weapon")
	tr.queue_free()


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


func test_enemy_leans_when_hit_from_the_side() -> void:
	var e := _enemy("brute", Vector3(0, 0.05, -4))
	await physics_frames(3)
	var yaw: float = atan2(e.facing.x, e.facing.z)
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	e.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, p, right * 4.0))
	await physics_frames(4)
	assert_true(absf(e.flinch.lean.y) > 0.03, "the body rolls with a side blow (%.3f)" % e.flinch.lean.y)
	await physics_frames(60)
	assert_true(e.flinch.is_settled(), "and comes back upright")


func test_player_leans_when_hit() -> void:
	p.facing = Vector3(0, 0, 1)
	var e := _enemy("brute", Vector3(0, 0.05, 3))
	await physics_frames(2)
	p.take_hit(Hit.make(1.0, Hit.Kind.HEAVY, e, Vector3(0, 0, -4)))
	await physics_frames(4)
	assert_true(p.flinch.lean.x < -0.05, "a blow from the front tips the hero back (%.3f)" % p.flinch.lean.x)
	assert_near(p.model.rotation.x, p.flinch.lean.x, 0.001, "the model shows the lean")
	await physics_frames(60)
	assert_true(p.flinch.is_settled())
	assert_near(p.model.rotation.x, 0.0, 0.001, "and stands up straight again")


# ---------------------------------------------------------------- knockback

func test_enemy_knockback_slides_further() -> void:
	var e := _enemy("grunt", Vector3(0, 0.05, -4))
	await physics_frames(10)
	var start := e.global_position
	e.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, p, Vector3(0, 0, -5)))
	var reach := await _reach(e, start, Vector3(0, 0, -1), 50)
	# at the old 14 m/s^2 a 5 m/s knock stopped within 5^2/28 = 0.89 m
	assert_true(reach > 1.0, "a blow carries the body (%.2f m)" % reach)


func test_poised_brute_sways_but_holds_its_ground() -> void:
	var e := _enemy("brute", Vector3(0, 0.05, -4))
	await physics_frames(10)
	var start := e.global_position
	e.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, p, Vector3(0, 0, -5)))
	await physics_frames(4)
	assert_true(e.flinch.lean.length() > 0.02, "a light blow still shows on a brute")
	assert_true(start.distance_to(e.global_position) < 0.3, "but does not move it")


## How far a body gets along `dir` from `start` within `n` physics frames.
func _reach(body: Node3D, start: Vector3, dir: Vector3, n: int) -> float:
	var best := 0.0
	for i in n:
		await physics_frames(1)
		best = maxf(best, (body.global_position - start).dot(dir))
	return best


func test_heavy_blow_pops_the_enemy_up() -> void:
	var e := _enemy("brute", Vector3(0, 0.05, -4))
	await physics_frames(10)
	assert_true(e.is_on_floor(), "standing first")
	e.take_hit(Hit.make(1.0, Hit.Kind.HEAVY, p, Vector3(0, 0, -5)))
	await physics_frames(2)
	assert_true(e.global_position.y > 0.06 or e.velocity.y > 0.0, "a heavy blow lifts it off its feet")


func test_knock_is_capped_and_scaled() -> void:
	var big := Hit.make(1.0, Hit.Kind.HEAVY, null, Vector3(30, 0, 0))
	assert_near(HitFlinch.knock_for(big).length(), HitFlinch.KNOCK_MAX, 0.001, "capped")
	var h := Hit.make(1.0, Hit.Kind.LIGHT, null, Vector3(4, 0, 0))
	assert_near(HitFlinch.knock_for(h, 2.0).length(), 2.0, 0.001, "a big body moves less")
	assert_true(HitFlinch.peak_for(Hit.Kind.HEAVY) > HitFlinch.peak_for(Hit.Kind.LIGHT))


func test_hollow_leans_and_slides_too() -> void:
	var h := Hollow.new()
	add_child(h)
	h.global_position = Vector3(0, 0.05, -4)
	h.home = h.global_position
	await physics_frames(10)
	var start := h.global_position
	h.take_hit(Hit.make(1.0, Hit.Kind.LIGHT, p, Vector3(0, 0, -5)))
	await physics_frames(4)
	assert_true(h.flinch.lean.length() > 0.03, "the Hollow leans with the blow")
	var reach := await _reach(h, start, Vector3(0, 0, -1), 46)
	assert_true(reach > 1.0, "and slides with it (%.2f m)" % reach)
