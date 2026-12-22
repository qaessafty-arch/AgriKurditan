extends TestCase
## Sitting down to tea (RojanTea, PlayerSeat, TeaGlass): the player and the
## host sit, tea is poured and drunk, and moving, shots, night and being hurt
## all get the player up again.

const ID := "mill_hamlet"

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> RojanFolk:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	Campaign.world.hour = 10.0
	var f: RojanFolk = rj.settlements.get_node("Folk_" + ID)
	rj.chunks.build_all_now(f.table.out)
	rj.player.teleport_to((f.table.out as Vector3) + Vector3.UP * 0.05)
	rj.rig.snap()
	await physics_frames(8)
	for i in 40:
		f._t = 0.0
		f._process(0.02)
	return f


## Runs the scene's people and seats forward without waiting for real time.
func _run(f: RojanFolk, seconds: float) -> void:
	var tea := rj.hosts.tea
	for i in int(seconds / 0.05):
		if rj.player.seat.on:
			rj.player.seat.step(0.05, Vector3.ZERO)
		f._process(0.05)
		(rj.hosts.people[ID] as RojanPerson)._process(0.05)
		for g: TeaGlass in [tea.mine, tea.theirs]:
			if is_instance_valid(g):
				g._process(0.05)
		tea._process(0.05)


func test_tea_with_a_host_from_sitting_down_to_getting_up() -> void:
	var f := await _load()
	var p := rj.player
	var tea := rj.hosts.tea
	assert_eq(rj.hosts.with(ID), RojanHosts.STRANGER, "nobody met yet")
	tea.sit(ID)
	assert_true(p.seat.on, "seated")
	assert_false(p.firearm.can_shoot(), "no gun at the table")
	_run(f, 1.0)
	assert_true(p.global_position.distance_to(f.table.seat) < 0.05, "on the bench")
	_run(f, 14.0)
	var host: RojanPerson = rj.hosts.people[ID]
	assert_true(host.arrived() and host.global_position.distance_to(f.table.host_seat) < 0.05, "the host sits too")
	await frames(3)
	assert_true(rj.mission.talking, "and speaks")
	while rj.mission.talking:
		rj.hud.dialogue.finish_now() if rj.hud.dialogue.has_method("finish_now") else rj.hud.dialogue.advance()
		await frames(1)
	await frames(2)
	assert_eq(rj.hosts.with(ID), RojanHosts.MET, "who shares tea is no stranger")
	assert_eq(p.seat.prompt, "Drink", "the glass is full")
	for i in TeaGlass.SIPS:
		assert_eq(tea.mine.level, TeaGlass.SIPS - i, "a sip less each time")
		p.seat.used.emit()
		_run(f, TeaGlass.TIME + 0.2)
	assert_eq(p.seat.prompt, "Another glass", "empty")
	p.seat.used.emit()
	_run(f, RojanTea.POUR_BY + 1.0)
	assert_eq(tea.mine.level, TeaGlass.SIPS, "poured again")
	p.seat.step(0.05, Vector3.FORWARD)
	assert_false(p.seat.on, "moving gets up")
	assert_true(p.global_position.distance_to(f.table.out) < 0.05, "clear of the bench")
	assert_eq(p.hold_mode, "", "hands free")
	assert_false(p._body_shape.disabled, "solid again")
	_run(f, 14.0)
	assert_true(host.global_position.distance_to(host._home) < 0.05 and host.talk.enabled, "the host is back in their place")


func test_shots_hurt_and_a_moved_player_end_it() -> void:
	var f := await _load()
	var p := rj.player
	rj.hosts.tea._told[ID] = true          # no words this time
	rj.hosts.tea.sit(ID)
	f.heard_shot(null, p.global_position + Vector3(30, 0, 0), 300.0)
	rj.hosts.tea._process(0.05)
	assert_false(p.seat.on, "nobody drinks through shots")
	rj.hosts.tea.sit(ID)
	assert_false(p.seat.on, "nor sits down among them")
	f._alarm = 0.0
	await physics_frames(5)
	rj.hosts.tea.sit(ID)
	assert_true(p.seat.on, "quiet again")
	p.teleport_to(p.global_position + Vector3(0, 0.2, 4))
	assert_false(p.seat.on, "taken elsewhere")
	assert_eq(rj.hosts.tea.at, "", "and the table is free")
	await physics_frames(20)
	p.teleport_to((f.table.out as Vector3) + Vector3.UP * 0.05)
	await physics_frames(8)
	rj.hosts.tea.sit(ID)
	assert_true(p.seat.on, "seated a last time")
	p.combat.downed.emit()
	await frames(2)
	assert_false(p.seat.on, "down, not seated")


func test_every_table_has_room_for_two_and_the_host_a_way_to_it() -> void:
	await _load()
	var space := rj.get_world_3d().direct_space_state
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS:
		var f: RojanFolk = rj.settlements.get_node("Folk_" + id)
		assert_true(f.has_node("TeaSeat"), "%s: a place to sit" % id)
		var t := f.table
		for r in f.jobs:
			if r.role == "guest":
				for seat: String in ["seat", "host_seat"]:
					assert_true(Vector2(t[seat].x, t[seat].z).distance_to(r.stops[0].at) > 0.55, "%s: not on a guest's knees" % id)
		if id == "old_village":
			continue
		var host: RojanPerson = rj.hosts.people[id]
		var pts: Array = [host.position] + RojanTea.way(t, host.position)
		for i in pts.size() - 1:
			var n := int((pts[i] as Vector3).distance_to(pts[i + 1]) / 0.3) + 1
			for k in n + 1:
				var q: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], float(k) / n)
				var pq := PhysicsPointQueryParameters3D.new()
				pq.position = rj.terrain.ground(Vector2(q.x, q.z)) + Vector3.UP * 0.35
				pq.collision_mask = 1
				var hit := space.intersect_point(pq, 4).filter(func(h: Dictionary) -> bool: return h.collider.get_parent() != host)
				assert_true(hit.is_empty(), "%s: the host meets something at %s" % [id, q])
