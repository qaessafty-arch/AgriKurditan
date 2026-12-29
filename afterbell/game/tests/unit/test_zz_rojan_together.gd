extends TestCase
## Marks, the land and the race with friends (F74): what the host believes of
## what a friend asks for, and what a friend's machine takes from the host.
## The two-process proof is tools/rojan_net_smoke.sh.

var rj: Rojan
var net: RojanNet
var friend: RemotePlayer
var _peers := {}


func before_each() -> void:
	Campaign.new_campaign()
	_peers = Net.peers.duplicate(true)


func after_each() -> void:
	Net.peers = _peers
	if net:
		net.free()
	net = null
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	net = RojanNet.new()
	net.rojan = rj
	friend = RemotePlayer.new().setup(7, "A", 0)
	rj.add_child(friend)
	friend.team = &"player"
	friend.health = 1.0
	net.remotes[7] = friend
	Net.peers[7] = Net._sanitize({"name": "A", "side": "peshmerga"})


func _at(p: Vector2) -> void:
	Net.peers[7].pos = rj.terrain.ground(p)
	friend.global_position = Net.peers[7].pos


func test_deeds_that_make_no_sense_are_refused() -> void:
	for bad: Array in [["burn", []], ["claim", [1]], ["build", []], ["build", ["x"]], ["build", [-1]], ["build", [1.5]], ["build", [1 << 40]],
			["place", ["castle", 0.0, 0.0, 0.0, 1]], ["place", ["house", NAN, 0.0, 0.0, 1]], ["place", ["house", 0.0, INF, 0.0, 1]], ["place", ["house", 1e9, 0.0, 0.0, 1]],
			["place", ["house", 0.0, 0.0, 99.0, 1]], ["place", ["house", 0.0, 0.0, 0.0]], ["sow", [1, "gold"]], ["sow", [1, 4]], ["gather", ["wool", 0.0, 0.0]],
			["gather", ["wood", "a", 0.0]], ["trade", [99]], ["trade", [-1]], ["trade", [0.5]], ["animal", ["wolf"]], [7, []], ["claim", null], ["claim", {}]]:
		assert_true(HomesteadActs.clean(bad[0], bad[1]) == null, str(bad))
	assert_eq(HomesteadActs.clean("place", ["house", -950.0, 750.0, 0.5, 12]), ["house", -950.0, 750.0, 0.5, 12])


func test_the_host_checks_a_friends_work_on_its_land() -> void:
	await _load()
	var land := rj.land
	var h := HomesteadNet.new().setup(net)
	_at(Vector2.ZERO)
	assert_false(h.apply(7, 1, "claim", []), "not from across the map")
	assert_false(h.apply(8, 1, "claim", []), "nor by somebody unknown")
	_at(HomesteadRules.AT + Homestead.POST)
	friend.team = &"enemy"
	assert_false(h.apply(7, 2, "claim", []), "nor by the other side")
	friend.team = &"player"
	friend.health = 0.0
	assert_false(h.apply(7, 3, "claim", []), "nor by the fallen")
	friend.health = 1.0
	assert_true(h.apply(7, 4, "claim", []), "at the post it is taken")
	assert_eq(int(h._answered[7]), 4, "and the host says what it heard")
	# a field, set down where the slope lets it
	var at := Vector2.INF
	for i in 200:
		var p := HomesteadRules.AT + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.5
		if HomesteadRules.refusal("field", p, 0.0, [], land.height) == "":
			at = p
			break
	assert_false(h.apply(7, 5, "place", ["field", at.x + 90.0, at.y, 0.0, 5]), "nothing off the land")
	_at(at)
	assert_true(h.apply(7, 6, "place", ["field", at.x, at.y, 0.0, 5]))
	assert_false(h.apply(7, 7, "place", ["field", at.x, at.y, 0.0, 5]), "not twice")
	var wood := int(land.goods.wood)
	_at(at + Vector2(60, 0))
	assert_false(h.apply(7, 8, "build", [5]), "not from 60 m")
	_at(at)
	assert_true(h.apply(7, 9, "build", [5]))
	assert_eq(int(land.goods.wood), wood - 4, "paid from the host's store")
	assert_false(h.apply(7, 10, "sow", [5, "wheat"]), "no faster than hands work")
	h._worked.clear()
	assert_true(h.apply(7, 11, "sow", [5, "wheat"]))
	h._worked.clear()
	assert_false(h.apply(7, 12, "reap", [5]), "not before it is ripe")
	assert_false(h.apply(7, 13, "down", [5]), "only the host takes things down")
	assert_false(h.apply(7, 14, "move", [5, HomesteadRules.AT.x, HomesteadRules.AT.y, 0.0]), "or moves them")
	# wood: near them, a spot once a day
	assert_false(h.apply(7, 14, "gather", ["wood", at.x + 40.0, at.y]), "a tree 40 m off")
	assert_true(h.apply(7, 15, "gather", ["wood", at.x + 2.0, at.y]))
	h._worked.clear()
	assert_false(h.apply(7, 16, "gather", ["wood", at.x + 2.0, at.y]), "the same tree again")
	assert_eq(int(land.goods.wood), wood + 2)
	friend.ride.kind = "horse"
	assert_false(h.apply(7, 17, "gather", ["wood", at.x - 3.0, at.y]), "nor from the saddle")
	friend.ride.kind = ""
	h.free()


func test_a_friends_land_follows_the_hosts() -> void:
	await _load()
	var land := rj.land
	land.claim()
	var spots: Array[Vector2] = []
	for i in 300:
		var p := HomesteadRules.AT + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.6
		if HomesteadRules.refusal("field", p, 0.0, spots.map(func(s: Vector2) -> Dictionary: return {"kind": "field", "at": s, "turn": 0.0}), land.height) == "":
			spots.append(p)
		if spots.size() == 2:
			break
	land.put_down("field", spots[0], 0.0, 11)
	land.put_down("wall", spots[1], 0.0, 12)
	var said: Dictionary = land.to_dict()
	var kept := land.nodes[0]
	# the host: the wall gone, the field dug and sown, a well marked out
	said.things[0].merge({"done": 1, "crop": "wheat", "grown": 9.0, "wet": 3.0}, true)
	said.things[1] = {"kind": "well", "x": spots[1].x, "z": spots[1].y, "turn": 0.0, "done": 0, "seed": 13}
	said.goods.wood = 77
	land.follow(HomesteadRules.parse(said))
	assert_eq(land.things.map(func(t: Dictionary) -> String: return t.kind), ["field", "well"])
	assert_eq([int(land.goods.wood), land.things[0].crop, int(land.things[0].done)], [77, "wheat", 1])
	assert_true(land.nodes[0] != kept, "drawn again when it changed")
	kept = land.nodes[1]
	land.follow(HomesteadRules.parse(said))
	assert_true(land.nodes[1] == kept, "and left alone when it did not")
	assert_eq(land.chores.spots.size(), 2)
	assert_eq(HomesteadNet.parse({"land": said, "race": {"best": 61.0, "won": 1}}).race.won, 1)
	for bad: Variant in [null, {}, {"land": said}, {"land": {"claimed": 3}, "race": {}}, {"land": said, "race": {"best": -1.0, "won": 0}}]:
		assert_true(HomesteadNet.parse(bad).is_empty(), str(bad).left(60))


func test_marks_are_for_ones_own_side() -> void:
	await _load()
	Net.peers[8] = Net._sanitize({"name": "B", "side": "militia"})
	var m := RojanMarks.new().setup(net)
	m.put(7, Vector2(10, 20))
	m.put(8, Vector2(30, 40))
	assert_eq(m.seen_by(8), {}, "the other side's are not told")
	assert_eq(m.seen_by(7), {}, "nor one's own")
	Net.peers[8].side = "peshmerga"
	assert_eq(m.seen_by(7), {8: Vector2(30, 40)})
	m.put(8, Vector2.INF)
	assert_eq(m.seen_by(7), {}, "taken away")
	for bad: Vector2 in [Vector2.INF, Vector2(NAN, 0), Vector2(9000, 0), Vector2(0, -3172)]:
		assert_false(RojanMarks.on_map(bad), str(bad))
	m.free()


func test_the_host_judges_a_friends_ride() -> void:
	await _load()
	var race := rj.race
	var party := RaceParty.new().setup(net)
	race.party = party
	_at(Vector2.ZERO)
	assert_false(party.apply(7), "not from across the map")
	_at(Vector2(race.starter.global_position.x, race.starter.global_position.z))
	friend.team = &"enemy"
	assert_false(party.apply(7), "nor for the other side")
	friend.team = &"player"
	assert_true(party.apply(7), "beside the starter")
	assert_false(party.apply(7), "once")
	assert_eq(race.state, "call")
	party._line_up()
	assert_eq([race.state, race.rivals.size(), race.field()], ["lining", 3, 5])
	assert_false(party.at_line(7), "on foot they are not at the line")
	_at(race.spot(party.slots[7]))
	friend.ride.kind = "eagle"
	assert_false(party.at_line(7), "an eagle is no horse")
	friend.ride.kind = "horse_grey"
	assert_true(party.at_line(7))
	race.state = "on"
	var wheat := int(rj.land.goods.wheat)
	# a jump straight to the last gate counts for nothing
	var g0 := race.gates[0]
	for k: float in [-2.0, 2.0]:
		_at((g0.at as Vector2) + (g0.way as Vector2) * k)
		party.judge(0.01)
	assert_eq(int(race.others[7].next), 1, "gates are taken in their order")
	race.seconds = 71.0
	for i in range(1, race.gates.size() + 1):
		var g := race.gates[i % race.gates.size()]
		for k: float in [-2.0, 2.0]:
			_at((g.at as Vector2) + (g.way as Vector2) * k)
			if i < race.gates.size() or k < 0.0:
				party.judge(0.01)
		if i < race.gates.size():
			assert_eq(int(race.others[7].next), (i + 1) % race.gates.size(), "gate %d" % i)
	net.remotes.clear()        # nobody to send the word to in a test
	net.remotes[7] = friend
	var p := RaceParty.pack(race, party.slots, 0.0)
	var d := RaceParty.unpack(p[0], p[1])
	assert_eq([d.state, d.people.size(), (d.rivals as Array).size(), int(d.people[7].next)], ["on", 1, 3, 0], "the word sent is the word read")
	race.others[7].done_at = 71.0
	assert_eq(race.came_home(), 1, "first home")
	assert_true(race.written(1, 71.0), "the best time")
	assert_eq(int(rj.land.goods.wheat), wheat + int(RaceRules.PRIZES[0].wheat), "its goods go to the store")
	party.free()
	race.party = null


func test_a_wrong_word_about_the_race_is_let_go() -> void:
	var ok := [PackedInt32Array([4, 1, 7, 1, 3, 0]), PackedFloat32Array([12.0, 0.0])]
	assert_eq(RaceParty.unpack(ok[0], ok[1]).people[7].next, 3)
	for bad: Array in [[[], []], [[9, 0], [0.0]], [[4, 9], [0.0]], [[4, 1, 7, 1], [0.0, 0.0]], [[4, 1, 7, 9, 3, 0], [0.0, 0.0]], [[4, 1, 7, 1, 99, 0], [0.0, 0.0]],
			[[4, 1, 7, 1, 3, 0], [NAN, 0.0]], [[4, 1, 7, 1, 3, 0], [0.0, 0.0, 1.0]], [[4, -1], [0.0]]]:
		assert_eq(RaceParty.unpack(PackedInt32Array(bad[0]), PackedFloat32Array(bad[1])), {}, str(bad))


func test_a_flood_of_asks_is_cut() -> void:
	for kind: Array in [["mark_asks", Net.MARK_ASKS_PER_SECOND], ["land_asks", Net.LAND_ASKS_PER_SECOND], ["race_asks", Net.RACE_ASKS_PER_SECOND]]:
		var p := {}
		var let := 0
		for i in 60:
			let += int(Net._asked_slowly(p, kind[0], kind[1]))
		assert_eq(let, kind[1])
	assert_false(Net._may_ask(7, &"apply_land", "land_asks", 5), "nobody is heard without a session")
