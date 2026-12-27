extends TestCase
## Operation Mountain Echo (QuestsEcho): six missions with friends, the host
## deciding every step.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false


func after_each() -> void:
	Net.mode = Net.Mode.OFFLINE
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


func test_every_mission_is_whole() -> void:
	for id in QuestsEcho.ORDER:
		var q: Dictionary = QuestDB.quest(id)
		assert_false(q.is_empty(), id)
		assert_true(RojanMission.PEOPLE.has(q.giver), "%s: %s" % [id, q.giver])
		assert_false(QuestsEcho.lines(id, "offer").is_empty(), id)
		for s: Dictionary in q.steps:
			match str(s.type):
				"take": assert_true(RojanMission.THINGS.has(s.target), s.target)
				"reach": assert_true(QuestsEcho.SPOTS.has(s.target), s.target)
				"talk": assert_true(RojanMission.PEOPLE.has(s.target), s.target)
				_: assert_true(false, "%s: nothing here is won by shooting" % s.type)
		for who: String in QuestsEcho.SAYS[id]:
			assert_eq((QuestsEcho.SAYS[id][who] as Array).size(), (q.steps as Array).size(), "%s: %s" % [id, who])
			for k: String in QuestsEcho.SAYS[id][who]:
				assert_false(QuestsEcho.lines(id, k).is_empty(), "%s: %s" % [id, k])
	assert_eq(MissionBook.order(), QuestsRojan.ORDER, "alone there are three")


func test_the_host_leads_them_from_first_to_last() -> void:
	await _load()
	var m := rj.mission
	var done := {}
	for id in QuestsRojan.ORDER:
		done[id] = {"step": (QuestDB.quest(id).steps as Array).size(), "count": 0, "done": true}
	assert_true(m.from_dict(done))
	assert_true(m.done(), "alone it ends there")
	Net.mode = Net.Mode.HOST
	assert_eq(MissionBook.order().size(), 9)
	var net := RojanNet.new()
	net.rojan = rj
	for bad: Array in [["start", QuestsEcho.HOME], ["start", QuestsEcho.CONVOY], ["take", "echo_blankets"], ["reach", "echo_ford"], ["take", ""]]:
		assert_false(net.apply_mission(7, bad[0], bad[1]), "from nobody: %s" % [bad])
	for id in QuestsEcho.ORDER:
		assert_eq(m.current(), id)
		assert_true(m.objective().begins_with("Speak with"), m.objective())
		assert_true(m.act("start", id), id)
		for s: Dictionary in QuestDB.quest(id).steps:
			assert_true(m.objective() != "" and m.target() != Vector2.INF, s.text)
			if s.type == "talk":
				assert_false(m.lines_for(s.target).is_empty(), s.text)
			assert_false(m.act(s.type, "somewhere else"))
			assert_true(m.act(s.type, s.target), s.text)
		assert_true(m.quests.is_done(id), id)
	assert_true(m.done())
	assert_eq(RojanMission.parse_coop(JSON.parse_string(JSON.stringify(m.to_dict()))).size(), 9, "kept for next time")
	net.free()


func test_its_places_can_be_walked_to() -> void:
	await _load()
	for id: String in QuestsEcho.SPOTS.keys() + QuestsEcho.THINGS.keys():
		var at: Vector2 = QuestsEcho.SPOTS[id].at if QuestsEcho.SPOTS.has(id) else QuestsEcho.THINGS[id].at
		assert_true(rj.terrain.normal(at.x, at.y).y > 0.75, "%s is not on a cliff" % id)
		assert_true(rj.terrain.height(at.x, at.y) > rj.terrain.water_at(at) - 0.2 if rj.terrain.has_method(&"water_at") else rj.terrain.river_distance(at) > RojanRiver.WIDTH * 0.5, "%s is dry" % id)
		assert_true(RojanLake.off(at) > 1.0, "%s is not in the lake" % id)
		for h: Node3D in rj.settlements.buildings:
			var o := h.to_local(rj.terrain.ground(at))
			assert_true(absf(o.x) > 2.0 or absf(o.z) > 2.0, "%s is not in a house" % id)
