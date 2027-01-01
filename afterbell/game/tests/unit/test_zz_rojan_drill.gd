extends TestCase
## Slice stage 3: militia who notice, fight, fall back, search and give up
## the chase, and rounds that show what they struck. The rules first, then
## one scripted fight through every state.

const State := RojanSoldier.State
var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func _load() -> Vector3:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	var g := rj.terrain.ground(Vector2(120.0, 260.0))
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(6)
	return rj.player.global_position


func _soldier(at2: Vector2, look_at: Vector3) -> RojanSoldier:
	var at := rj.terrain.ground(at2)
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", at, look_at - at, 4242)
	s.damage_mult = 0.0
	rj.add_child(s)
	return s


## A soldier `d` metres off who can really see the player when it looks:
## rocks and rises stand in the way of some directions.
func _in_view(p: Vector3, d: float) -> RojanSoldier:
	rj.scatter.build_all_now(p)
	await physics_frames(3)
	for k in 16:
		var s := _soldier(Vector2(p.x, p.z) + Vector2.from_angle(k * TAU / 16.0) * d, p)
		if s.sees(rj.player) and RojanTactics.walkable(s, s.global_position + (s.global_position - p).normalized() * 13.0):
			return s
		s.free()
	return null


## Until `s` is in `state`, at most `seconds`; how long it took, or INF.
func _until(s: RojanSoldier, state: int, seconds: float) -> float:
	for i in int(seconds * 60.0):
		if s.state == state:
			return i / 60.0
		await physics_frames(1)
	return INF


func test_who_falls_back() -> void:
	assert_false(RojanDrill.should_fall_back(1.0, 6, 6), "a whole squad holds")
	assert_false(RojanDrill.should_fall_back(0.6, 4, 6), "so does a hurt one that has friends")
	assert_true(RojanDrill.should_fall_back(1.0, 3, 6), "half the squad down breaks it")
	assert_true(RojanDrill.should_fall_back(0.2, 6, 6), "badly hurt goes back")
	assert_false(RojanDrill.should_fall_back(1.0, 1, 2), "two are not a squad")
	assert_false(RojanDrill.should_fall_back(1.0, 0, 0), "nor is one on its own")


func test_a_search_covers_the_ground_round_the_last_sighting() -> void:
	for r: float in [0.0, 0.3, 0.5, 0.9, 1.0]:
		var seen := Vector3(10, 0, 5)
		var spots := RojanDrill.pattern(seen, Vector3(1, 0, 0), r)
		assert_eq(spots.size(), RojanDrill.SPOTS)
		assert_eq(spots[0], seen, "first where it was seen")
		for i in range(1, spots.size()):
			assert_between(spots[i].distance_to(seen), RojanDrill.SEARCH_RING.x - 0.01, RojanDrill.SEARCH_RING.y + 0.01)
			assert_true(spots[i].x > seen.x, "then onward, not back")
		assert_true((spots[1].z - seen.z) * (spots[2].z - seen.z) < 0.0, "one to each side")
	assert_true(RojanDrill.pattern(Vector3.ZERO, Vector3.ZERO, 0.4)[1].is_finite(), "no direction is no crash")


## Notice, fight, fall back, fight on, lose sight, search, give up, go home.
func test_a_fight_through_every_state() -> void:
	var p := await _load()
	var s := await _in_view(p, 40.0)
	assert_true(s != null, "a post with a view")
	s.post_dir = -s.post_dir   # back turned
	s.facing = s.post_dir
	rj.forces.focus = rj.player
	await physics_frames(10)
	assert_eq(s.state, State.IDLE, "at its post, back turned")
	s.heard_shot(rj.player, p, 200.0)
	assert_eq(s.state, State.ALERT, "a shot alerts it")
	assert_true(await _until(s, State.FIGHT, 6.0) < 6.0, "it turns, sees and fights")
	await physics_frames(90)
	assert_true(s.shots_fired > 0, "it fires")
	var stood := s.global_position
	s.take_hit(Hit.make(s.max_health * 0.7, Hit.Kind.LIGHT, rj.player, Vector3(1, 0, 0)))
	assert_true(await _until(s, State.RETREAT, 2.0) < 2.0, "badly hurt, it falls back")
	var shots := s.shots_fired
	var run := 0.0
	for i in 60 * 9:
		await physics_frames(1)
		run = maxf(run, s.velocity.length())
		if s.state != State.RETREAT:
			break
	assert_eq(s.shots_fired, shots, "nobody fires with their back turned")
	assert_true(run > 3.0, "it runs (%.1f m/s)" % run)
	assert_true(s.global_position.distance_to(p) > stood.distance_to(p) + 5.0, "away from the player")
	assert_true(s.crouching, "and gets low")
	assert_true(await _until(s, State.FIGHT, 8.0) < 8.0, "then fights on")
	await physics_frames(60)
	assert_true(s.state != State.RETREAT, "it falls back once a fight, not for ever")
	# the player is gone: over the ridge, out of anyone's sight
	var gave := [false]
	s.gave_up.connect(func(_x: RojanSoldier) -> void: gave[0] = true)
	rj.player.global_position = rj.terrain.ground(Vector2(-1300, 900)) + Vector3.UP
	rj.player.set_physics_process(false)
	s.last_seen = s.global_position + (p - s.global_position).normalized() * 16.0
	assert_true(await _until(s, State.SEARCH, 9.0) < 9.0, "lost, it searches")
	var walked := 0.0
	var last := s.global_position
	for i in 60 * 30:
		await physics_frames(1)
		walked += s.global_position.distance_to(last)
		last = s.global_position
		if s.state != State.SEARCH:
			break
	assert_true(walked > 6.0, "over the ground (%.0f m)" % walked)
	assert_true(gave[0], "and gives up")
	assert_eq(s.state, State.IDLE, "calm again")
	for i in 60 * 40:
		await physics_frames(1)
		if s.global_position.distance_to(s.post) < 1.2:
			break
	assert_true(s.global_position.distance_to(s.post) < 1.2, "back at its post")


func test_no_chase_beyond_the_leash() -> void:
	var p := await _load()
	var s := _soldier(Vector2(p.x + 40.0, p.z), p)
	s.target = rj.player
	s.last_seen = s.post + Vector3(RojanSoldier.LEASH + 30.0, 0, 0)
	s.state = State.FIGHT
	s._search()
	assert_true(s.state != State.SEARCH, "further than its leash it lets them go")


func test_half_the_outpost_down_breaks_the_rest() -> void:
	var p := await _load()
	var outpost := rj.forces.soldiers.filter(func(s: RojanSoldier) -> bool: return s.place == "militia_outpost")
	assert_eq(outpost.size(), 6)
	for i in 3:
		assert_eq((outpost[i] as RojanSoldier).squad, 6, "each knows its squad's size")
		(outpost[i] as RojanSoldier).take_hit(Hit.make(999.0, Hit.Kind.LIGHT, rj.player, Vector3(1, 0, 0)))
	var left := outpost[4] as RojanSoldier
	assert_eq(left._squad_left(), 3)
	assert_true(RojanDrill.should_fall_back(left.health_fraction(), left._squad_left(), left.squad), "the rest lose heart")
	assert_true(p.is_finite())


func test_rounds_show_what_they_struck() -> void:
	var p := await _load()
	var g := rj.terrain.ground(Vector2(p.x + 24, p.z))   # past the river
	var eye := p + Vector3.UP * 1.4
	assert_eq(GunImpact.struck(rj, eye, g).kind, "soil", "the ground")
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.4, 4, 4)
	cs.shape = b
	wall.add_child(cs)
	rj.add_child(wall)
	wall.global_position = g + Vector3.UP * 2.0
	await physics_frames(2)
	var face := wall.global_position + Vector3(-0.2, 0, 0)
	var hit := GunImpact.struck(rj, face + Vector3(-5, 0, 0), face)
	assert_eq(hit.kind, "stone", "a wall")
	assert_true((hit.normal as Vector3).dot(Vector3.LEFT) > 0.9, "and which way it faces")
	wall.set_meta(&"struck", "wood")
	assert_eq(GunImpact.struck(rj, face + Vector3(-5, 0, 0), face).kind, "wood", "a trunk")
	assert_eq(GunImpact.struck(rj, eye, eye + Vector3(0, 0, 8)).kind, "body", "in mid air it was somebody")
	var lake := rj.terrain.lake_at
	var top := rj.terrain.water_level(lake, RojanRiver.WIDTH * 0.5)
	var bed := Vector3(lake.x, rj.terrain.height(lake.x, lake.y), lake.y)
	var wet := GunImpact.struck(rj, bed + Vector3(-20, 20, 0), bed)
	assert_eq(wet.kind, "water", "the lake")
	assert_near((wet.at as Vector3).y, top, 0.01, "at its face, not its bed")
	for k: String in GunImpact.KINDS:
		assert_true(Sfx.stream(GunImpact.KINDS[k].sound) != null, "%s has its sound" % k)
	var n := rj.get_child_count()
	GunImpact.show(rj, face, Vector3.LEFT, "stone")
	assert_eq(rj.get_child_count(), n + 2, "a puff and a handful of chips")
	await get_tree().create_timer(0.8).timeout
	assert_eq(rj.get_child_count(), n, "gone again")


## How long a person lasts against the whole outpost, standing in the open
## and moving: the numbers the encounter is judged by.
func test_the_outpost_gives_a_person_time_to_act() -> void:
	await _load()
	var c: Vector2 = RojanTerrain.PLACES.militia_outpost.at
	var g := rj.terrain.ground(c + Vector2(0, 90))
	rj.chunks.build_all_now(g)
	rj.scatter.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.1)
	rj.player.set_physics_process(false)   # the bank is steep: hold the spot
	# since F119 a ledge between the two stops the low half of the rounds (over 40 s instead
	# of 24): cover that is there to be used, but this is the time without any
	rj.crags.set_process(false)
	for cell: Node in rj.crags.cells.values():
		cell.queue_free()
	rj.crags.cells.clear()
	rj.forces._check = 0.0
	var t := 0.0
	while t < 40.0 and rj.player.stats.health > 0.0 and not rj.is_down():
		await physics_frames(6)
		t += 0.1
	print("    standing in the open, 80 m from the outpost: %.1f s" % t)
	assert_true(t > 4.0, "never cut down before they can react (%.1f s)" % t)
	assert_true(t < 40.0, "and standing still is a mistake")


func test_breath_comes_back_only_when_it_is_quiet() -> void:
	assert_eq(RojanRecover.step(40.0, 100.0, 3.0, 1.0), 40.0, "not under fire")
	assert_eq(RojanRecover.step(40.0, 100.0, RojanRecover.AFTER, 1.0), 40.0 + RojanRecover.RATE)
	assert_eq(RojanRecover.step(99.0, 100.0, 60.0, 1.0), 100.0, "never past whole")
	assert_eq(RojanRecover.step(0.0, 100.0, 60.0, 1.0), 0.0, "the fallen do not get up by it")
