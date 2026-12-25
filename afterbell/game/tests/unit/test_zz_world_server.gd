extends TestCase
## The world server prototype: regions and their borders, tickets, what a
## server lets a player do, who hears of whom, and crossing between two real
## servers over a connection.

const FOLDER := "user://test_world"

var nodes: Array[Node] = []


func before_each() -> void:
	_wipe()
	await frames(1)


func after_each() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()
	_wipe()
	await frames(1)


func _wipe() -> void:
	for d: String in ["", "/west", "/east"]:
		if DirAccess.dir_exists_absolute(FOLDER + d):
			for f in DirAccess.get_files_at(FOLDER + d):
				DirAccess.remove_absolute(FOLDER + d + "/" + f)


func _server(region: String, port: int, doors := {}) -> WorldServer:
	var s := WorldServer.new()
	s.name = "TestWorld" + region
	get_tree().root.add_child(s)
	nodes.append(s)
	s.next_doors = doors
	assert_eq(s.start(region, port, "%s/%s" % [FOLDER, region.get_slice("_", 1)], FOLDER + "/secret"), OK, "%s starts" % region)
	return s


func _trip(key: String) -> WorldTrip:
	var t := WorldTrip.new()
	t.name = "TestTrip" + key
	t.my_key = "%s/%s.key" % [FOLDER, key]
	get_tree().root.add_child(t)
	nodes.append(t)
	return t


func _until(what: Callable, most := 400) -> bool:
	for i in most:
		if what.call():
			return true
		await frames(1)
		OS.delay_msec(2)
	return false


# --- regions -------------------------------------------------------------------

func test_the_atlas_holds_together() -> void:
	assert_eq(Array(WorldAtlas.faults()), [], "regions, neighbours and beginnings")
	var n := 0
	for id: String in WorldAtlas.REGIONS:
		n += WorldAtlas.places_in(id).size()
	assert_eq(n, RojanTerrain.PLACES.size(), "every place in exactly one region")
	assert_eq(WorldAtlas.region_at(Vector2(-0.01, 5)), "rojan_west", "west of the border")
	assert_eq(WorldAtlas.region_at(Vector2(0, 5)), "rojan_east", "on it")
	assert_eq(WorldAtlas.region_at(Vector2(0, 5000)), "", "outside the world")
	assert_eq(WorldAtlas.beyond(Vector2(30, 0), "rojan_west"), 30.0, "past the edge")
	assert_eq([WorldAtlas.sector_of(Vector2(-1, 1025)), WorldAtlas.chunk_of(Vector2(-1, 300))], [Vector2i(-1, 1), Vector2i(-1, 1)], "sectors and chunks")


func test_a_bad_atlas_is_told() -> void:
	var bad := {
		"a": {"rect": Rect2(-2048, -2048, 2048, 4096), "neighbours": ["b", "c"], "spawns": ["old_village"]},
		"b": {"rect": Rect2(-256, 0, 1000, 256), "neighbours": [], "spawns": ["old_village"]},
	}
	var f := "\n".join(WorldAtlas.faults(bad))
	for w: String in ["b is not made of whole chunks", "a lies over b", "not there: c", "b does not know its neighbour a", "b begins outside itself"]:
		assert_true(f.contains(w), w)


# --- tickets and packets --------------------------------------------------------

func test_tickets_cannot_be_made_or_changed() -> void:
	var key := Crypto.new().generate_random_bytes(32)
	var t := WorldTicket.seal({"id": "p1", "to": "rojan_east", "pos": [1, 2, 3], "trip": 4, "until": 100.0}, key)
	assert_eq(int(WorldTicket.open(t, key, "p1", "rojan_east", 50.0).get("trip", 0)), 4, "holds")
	assert_true(WorldTicket.open(t, key, "p2", "rojan_east", 50.0).is_empty(), "for them alone")
	assert_true(WorldTicket.open(t, key, "p1", "rojan_west", 50.0).is_empty(), "there alone")
	assert_true(WorldTicket.open(t, key, "p1", "rojan_east", 101.0).is_empty(), "and not for ever")
	assert_true(WorldTicket.open(t, Crypto.new().generate_random_bytes(32), "p1", "rojan_east", 50.0).is_empty(), "another secret")
	var body := Marshalls.base64_to_utf8(t.get_slice(".", 0)).replace("[1,2,3]", "[9,2,3]").replace("[1.0,2.0,3.0]", "[9.0,2.0,3.0]")
	assert_true(WorldTicket.open(Marshalls.utf8_to_base64(body) + "." + t.get_slice(".", 1), key, "p1", "rojan_east", 50.0).is_empty(), "changed")
	for junk: Variant in [null, 5, "", ".", "a.b", "x".repeat(5000), {}, "AAAA." + "0".repeat(64)]:
		assert_true(WorldTicket.open(junk, key, "p1", "rojan_east", 50.0).is_empty(), "junk")


func test_packets_there_and_back() -> void:
	var u := WorldPackets.read_up(WorldPackets.up(70000, Vector3(1, 2, 3), 1.5, 4.0, 1))
	assert_eq([u.n, u.pos, u.flags], [70000 & 0xffff, Vector3(1, 2, 3), 1], "a step")
	assert_true(absf(u.yaw - 1.5) < 0.01 and absf(u.speed - 4.0) < 0.02, "yaw and speed")
	var d := WorldPackets.read_down(WorldPackets.down(9, Vector3(100, 50, -900), [[7, Vector3(110.5, 51, -1300), 3.0, 6.0, 1]]))
	assert_true(d.who[0][0] == 7 and (d.who[0][1] as Vector3).distance_to(Vector3(110.5, 51, -1300)) < 0.05, "someone near")
	for n in [0, 1, 18, 20, 500]:
		var b := PackedByteArray()
		b.resize(n)
		assert_true(WorldPackets.read_up(b).is_empty(), "%d bytes are no step" % n)
	assert_true(WorldPackets.read_up(WorldPackets.up(1, Vector3(NAN, 0, 0), 0, 0, 0)).is_empty(), "nowhere")
	assert_true(WorldPackets.after(2, 65535) and not WorldPackets.after(65535, 2) and not WorldPackets.after(5, 5), "numbers go round")


# --- what the server lets happen ----------------------------------------------------

func test_the_server_decides_where_you_are() -> void:
	var s := _server("rojan_west", 24751)
	var t := _trip("a")
	var puts: Array[Vector3] = []
	t.put.connect(func(p: Vector3) -> void: puts.append(p))
	assert_eq(await t.begin("127.0.0.1", 24751, "Ana"), "", "arrives")
	var w: Dictionary = s._who.values()[0]
	var at: Vector3 = w.pos
	assert_true(at.distance_to(puts[0]) < 0.1, "both agree")
	var go := func(p: Vector3) -> void:
		t.step(p, 0.0, 5.0)
	var near_by := Vector3(at.x + 3.0, s._land.height(at.x + 3.0, at.z), at.z)
	go.call(near_by)
	assert_true(await _until(func() -> bool: return w.pos.distance_to(near_by) < 0.1), "a step is taken")
	for bad: Vector3 in [near_by + Vector3(300, 0, 0), near_by - Vector3(0, 8, 0), near_by + Vector3(0, 200, 0), Vector3(1000, 200, 0), Vector3(-1e9, 0, 0)]:
		var before := puts.size()
		go.call(bad)
		assert_true(await _until(func() -> bool: return puts.size() > before), "answered: %s" % bad)
		assert_true(w.pos.distance_to(near_by) < 0.1 and puts[-1].distance_to(near_by) < 0.1, "refused and put back")
	# many small steps are no way round the limit
	var p := near_by
	for i in 200:
		p.x += 1.0
		p.y = s._land.height(p.x, p.z)
		go.call(p)
	await _until(func() -> bool: return false, 30)
	assert_true(w.pos.x - near_by.x < WorldServer.FASTEST * 2.5, "went %.1f m of 200" % (w.pos.x - near_by.x))


func test_only_those_near_are_heard_of() -> void:
	var s := _server("rojan_west", 24752)
	var a := _trip("a")
	var b := _trip("b")
	assert_eq(await a.begin("127.0.0.1", 24752, "Ana"), "", "one")
	assert_eq(await b.begin("127.0.0.1", 24752, "Ber"), "", "two")
	var by_name := {}
	for w: Dictionary in s._who.values():
		by_name[w.name] = w
	by_name.Ana.pos = Vector3(-1000, 100, 0)
	by_name.Ber.pos = Vector3(-950, 100, 0)
	assert_true(await _until(func() -> bool: return a.line.others.size() == 1 and a.line.others.values()[0].name == "Ber"), "near: seen, by name")
	assert_true(a.line.seen_at(a.line.others.keys()[0]).distance_to(Vector3(-950, 100, 0)) < 60.0, "and placed")
	by_name.Ber.pos = Vector3(-1000 + WorldServer.FAR + 50.0, 100, 0)
	assert_true(await _until(func() -> bool: return a.line.others.is_empty(), 1500), "far: not sent, and gone")


func test_crossing_and_coming_back() -> void:
	var west := _server("rojan_west", 24753, {"rojan_east": ["127.0.0.1", 24754]})
	var east := _server("rojan_east", 24754, {"rojan_west": ["127.0.0.1", 24753]})
	var t := _trip("a")
	assert_eq(await t.begin("127.0.0.1", 24753, "Ana"), "", "in the west")
	var tickets: Array = []
	t.line.cross.connect(func(d: Dictionary) -> void: tickets.append(d.ticket))
	var w: Dictionary = west._who.values()[0]
	var y := west._land.height(23.0, 500.0)
	w.pos = Vector3(23.0, y, 500.0)
	t.step(Vector3(25.0, west._land.height(25.0, 500.0), 500.0), 0.0, 5.0)
	assert_true(await _until(func() -> bool: return t.line.region == "rojan_east"), "handed to the east")
	assert_eq([west._who.size(), east._who.size()], [0, 1], "in one place only")
	assert_true(east._who.values()[0].pos.distance_to(Vector3(25, y, 500)) < 3.0, "where they crossed")
	# the used ticket again, by its owner
	var again := WorldClient.new()
	again.name = "Again"
	again.my_key = t.my_key
	get_tree().root.add_child(again)
	nodes.append(again)
	var walked := Vector3(60, y, 500)
	east._who.values()[0].pos = walked
	var a := await again.enter("127.0.0.1", 24754, "Ana", {"ticket": tickets[0]})
	assert_true(a.ok and again.pos.distance_to(Vector3(60, again.pos.y, 500)) < 0.1, "a used ticket moves nobody: they are where they walked to")
	assert_eq(east._who.size(), 1, "and there once, not twice")
	again.free()
	# starting in the west again leads to the east, where they are
	t.free()
	var t2 := _trip("a")
	assert_eq(await t2.begin("127.0.0.1", 24753, "Ana"), "", "back in the game")
	assert_eq(t2.line.region, "rojan_east", "where they left")
	var e: Dictionary = east._who.values()[0]
	e.pos = Vector3(-23.0, west._land.height(-23.0, 500.0), 500.0)
	t2.step(Vector3(-25.0, west._land.height(-25.0, 500.0), 500.0), 0.0, 5.0)
	assert_true(await _until(func() -> bool: return t2.line.region == "rojan_west"), "and over again")
	# the east shuts as they set out for it: the west takes them back
	east.free()
	for n: Dictionary in west._who.values():
		n.pos = Vector3(23.0, y, 500.0)
	t2.step(Vector3(25.0, y, 500.0), 0.0, 5.0)
	assert_true(await _until(func() -> bool: return t2.crossings == 2 and not t2._busy, 6000), "tried")
	assert_eq([t2.line.region if t2.line else "", west._who.size()], ["rojan_west", 1], "still in the world")


func test_places_outlast_the_server() -> void:
	var s := _server("rojan_west", 24755)
	var t := _trip("a")
	await t.begin("127.0.0.1", 24755, "Ana")
	var stood := Vector3(-700, s._land.height(-700, 300), 300)
	s._who.values()[0].pos = stood
	s.save()
	# killed: no goodbye, nothing written out
	s.store._journal = null
	s.store.folder = ""
	t.free()
	s.free()
	await frames(3)
	var s2 := _server("rojan_west", 24755)
	assert_eq(s2.store.players.size(), 1, "known again")
	var t2 := _trip("a")
	assert_eq(await t2.begin("127.0.0.1", 24755, "Ana"), "", "in again")
	assert_true(t2.line.pos.distance_to(stood) < 0.1, "where they stood")


func test_junk_on_arrival_is_answered() -> void:
	var s := _server("rojan_west", 24756)
	s.store.commit([["p", "x", {"name": "X", "region": "rojan_east", "pos": [1, 2, 3], "trip": 2, "seen": 0}]])
	for k: String in ["ticket", "back", "pos"]:
		for j: Variant in [null, true, 5.0, "x", [], {}, "a.b"]:
			var a := s._arrive(99, {"id": "x", "name": "X"}, {k: j})
			assert_true(typeof(a.ok) == TYPE_BOOL, "%s: %s" % [k, j])
			s._who.erase(99)
			s.store.commit([["p", "x", {"name": "X", "region": "rojan_east", "pos": [1, 2, 3], "trip": 2, "seen": 0}]])
	for raw: PackedByteArray in [PackedByteArray(), PackedByteArray([1, 2, 3])]:
		s._step(99, raw)
