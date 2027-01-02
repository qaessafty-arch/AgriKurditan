extends HistoryCase
## The Sheikh Said Uprising, played from its first step to its last on its own
## land, and what is its own: a city behind walls, a bridge, rooms one goes
## into, and both readings of what it was about.


func before_each() -> void:
	chapter_id = "sheikh_said"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("sheikh_said")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	for page: String in ["readings", "gate", "numbers"]:
		assert_eq(c.codex[page].kind, "disputed", page)
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(ThirtiesDress.MEN.has(f[0]), "%s in %s" % [f[0], id])


## Somebody at each fire says why they came, and no two say the same.
func test_the_fires_give_more_than_one_reason() -> void:
	for b: Dictionary in HistoryBook.chapter("sheikh_said").beats:
		if b.get("page", "") == "readings":
			assert_eq(b.marks.size(), 3)
			return
	assert_true(false, "nobody is asked")


## Floors laid over the land are stood on, and the river under the bridge is not.
func test_rooms_and_bridge_carry_whoever_walks_there() -> void:
	await _open()
	var p: ZinarPlace = era.place
	assert_true(p.floor_at(ZinarLand.BRIDGE.x, ZinarLand.BRIDGE.y) > p.ground.height(ZinarLand.BRIDGE.x, ZinarLand.BRIDGE.y) + 5.0, "the bridge is over the water")
	assert_near(p.ground.height(ZinarLand.CITY.x + 60.0, ZinarLand.CITY.y), ZinarLand.CITY_Y, 0.2, "the city is level")
	var space := era.get_world_3d().direct_space_state
	for id: String in ["school", "books", "open_room", "bridge"]:
		var at: Vector3 = p.spot(id)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 0.6)
		q.exclude = [era.player.get_rid()]
		var hit := space.intersect_ray(q)
		assert_false(hit.is_empty(), "something to stand on in " + id)
		if not hit.is_empty():
			assert_near(hit.position.y, p.floor_at(at.x, at.z), 0.12, id)
	await _shut()


## The gate is shut on the night of the attack, and open on a market day.
func test_the_gate_is_shut_at_night() -> void:
	await _open()
	var p: ZinarPlace = era.place
	for s: Array in [["night", true], ["city", false]]:
		era.stage.put(s[0])
		await physics_frames(3)
		var g := ZinarLand.SOUTH_GATE
		var q := PhysicsRayQueryParameters3D.create(Vector3(g.x, ZinarLand.CITY_Y + 1.0, g.y + 9.0), Vector3(g.x, ZinarLand.CITY_Y + 1.0, g.y - 6.0))
		q.exclude = [era.player.get_rid()]
		assert_eq(not era.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), s[1], "gate, " + str(s[0]))
	assert_true(p.city.market.visible)
	await _shut()
