extends TestCase
## The horse race on the real map (F72): the rivals ride the whole course by
## themselves, the player's gates count, and a finish is written down.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func test_a_race_from_the_line_to_the_finish() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	var race := rj.race
	assert_true(race != null and race.gates.size() == RaceRules.GATES)
	var g := race.gates[0]
	var g3 := rj.terrain.ground(g.at)
	rj.player.teleport_to(g3 + Vector3.UP * 0.2)
	await rj.chunks.build_all_now(g3)
	assert_true(await race.ready_up(), "to the line")
	assert_eq(race.rivals.size(), RaceRules.RIVALS)
	assert_true(rj.player.saddle.on, "the player is in the saddle")
	await physics_frames(60)
	for r in race.rivals:
		assert_true(r.speed < 0.2, "nobody leaves early")
	race._count = 0.05
	await physics_frames(4)
	assert_eq(race.state, "on", "off the line (%s, on %s, down %s, at %s)" % [race.ended, rj.player.saddle.on, rj.is_down(), rj.player.global_position])
	if race.state != "on":
		return
	# the rivals go round alone; the player is carried from gate to gate
	var mount := rj.player.saddle.mount
	var seen := 0
	var stuck := 0
	var came := [0, 0.0]
	race.finished.connect(func(p: int, s: float) -> void: came[0] = p; came[1] = s)
	Engine.time_scale = 1.0
	for t in 60 * 150:
		await get_tree().physics_frame
		if race.state != "on":
			break
		if t % 120 == 0:
			seen = maxi(seen, race.rivals.map(func(r: RaceHorse) -> int: return r.laps * 12 + posmod(r.next - 1, 12)).max())
			var all_home := race.rivals.all(func(r: RaceHorse) -> bool: return r.done_at > 0.0)
			if all_home:
				break
			# the streamers follow the player: keep up with the last rider
			var last: RaceHorse = race.rivals[0]
			for r in race.rivals:
				if r.done_at <= 0.0:
					last = r
			race._was = race.gates[race.next].at
			race._home_first = 0.0
			mount.global_position = last.global_position + Vector3(0, 0.1, 0)
			race.next = last.next
		stuck = t
	for r in race.rivals:
		assert_true(r.done_at > 0.0, "%s came home (gate %d, %s)" % [r.name, r.next, r.refused])
	assert_eq(race.state, "on", race.ended)
	if race.state != "on":
		return
	var times := race.rivals.map(func(r: RaceHorse) -> float: return r.done_at)
	assert_true(times.min() > 50.0 and times.max() < 170.0, "in %s seconds" % [times])
	# the player rides through the last gate
	race.next = 0
	race.laps = 0
	var way := Vector3(g.way.x, 0, g.way.y)
	var wood := int(rj.land.goods.wheat)
	mount.global_position = g3 - way * 1.0
	await physics_frames(2)
	mount.global_position = g3 + way * 1.0
	await physics_frames(3)
	assert_eq(came[0], 4, "last home")
	assert_true(race.best > 0.0, "a time to beat")
	assert_eq(race.state, "")
	assert_eq(int(rj.land.goods.wheat), wood, "no prize for the last")
	var saved := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_near(saved.race.best, race.best, 0.01)
