extends TestCase
## M3 co-op: the pieces that need no second process. The live two-process
## session is tools/net_smoke.sh.


func test_join_code_round_trip() -> void:
	for ip in ["192.168.1.24", "10.0.0.7", "100.64.12.250"]:
		var code := Net.encode_code(ip, Net.PORT)
		assert_eq(code.length(), 11, "XXXXX-XXXXX")
		var back := Net.decode_code(code)
		assert_eq(str(back.get("address", "")), ip, "address survives the code")
		assert_eq(int(back.get("port", 0)), Net.PORT, "port survives the code")


func test_codes_forgive_case_and_take_plain_addresses() -> void:
	var code := Net.encode_code("192.168.0.9", 24711)
	assert_eq(str(Net.decode_code(code.to_lower()).get("address", "")), "192.168.0.9", "lower case works")
	assert_eq(int(Net.decode_code("192.168.0.9:5000").get("port", 0)), 5000, "address:port works")
	assert_true(Net.decode_code("nonsense!").is_empty(), "junk is refused")


func test_hit_cap_stops_forged_damage() -> void:
	assert_true(Net.hit_cap(1, Hit.Kind.LIGHT) < 100.0, "a level 1 light blow is small")
	assert_true(Net.hit_cap(30, Hit.Kind.HEAVY) > Net.hit_cap(30, Hit.Kind.LIGHT), "heavies may hit harder")
	assert_true(Net.hit_cap(99, Hit.Kind.HEAVY) < 5000.0, "never a cheat's 1e9")


func test_names_are_cleaned() -> void:
	assert_eq(Net.clean_name("  Ari<script>  "), "Ariscript", "markup stripped")
	assert_eq(Net.clean_name(""), "Wanderer", "empty gets a default")
	assert_true(Net.clean_name("x".repeat(80)).length() <= Net.NAME_MAX, "length capped")


func test_offline_by_default() -> void:
	assert_false(Net.active(), "no session unless asked")
	assert_true(Campaign.save_path != Net.COOP_SAVE, "story save in use")


func test_puppet_forwards_blows_and_keeps_health() -> void:
	var got := []
	Enemy.net_hit_hook = func(e: Enemy, h: Hit) -> void: got.append(h.amount)
	var e := Enemy.new().setup("grunt", 1.0, Color.RED)
	e.puppet = true
	add_child(e)
	var h0 := e.health
	e.take_hit(Hit.make(25.0, Hit.Kind.LIGHT, null))
	assert_eq(got, [25.0], "the blow goes to the host")
	assert_eq(e.health, h0, "only the host lowers health")
	e.net_update(Vector3(1, 0, 1), 0.0, 0.5, false)
	assert_near(e.health, h0 * 0.5, 0.01, "health follows the host")
	e.net_update(Vector3(1, 0, 1), 0.0, 0.0, true)
	assert_false(e.is_alive(), "dies when the host says so")
	Enemy.net_hit_hook = Callable()
	e.queue_free()


func test_title_offers_coop() -> void:
	assert_true(TitleScreen.menu_items(false).has("coop"), "Online Co-op on the title screen")


func test_teammate_markers_only_for_friends_out_of_view() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3.ZERO
	cam.look_at(Vector3(0, 0, -10))
	var view := Rect2(0, 0, 1280, 720)
	assert_true(TeammateMarkers.edge_point(cam, Vector3(0, 0, -10), view) == null, "in front: the name tag is enough")
	var right: Variant = TeammateMarkers.edge_point(cam, Vector3(60, 0, -5), view)
	assert_true(right != null and (right as Vector2).x > 1100.0, "far right: arrow on the right edge (%s)" % [right])
	var behind: Variant = TeammateMarkers.edge_point(cam, Vector3(0, 0, 10), view)
	assert_true(behind != null and view.has_point(behind), "behind: still an arrow, on screen (%s)" % [behind])
	# a window smaller than twice the edge margin (the headless smoke run's)
	var tiny := Rect2(0, 0, 64, 64)
	var t: Variant = TeammateMarkers.edge_point(cam, Vector3(60, 0, -5), tiny)
	assert_true(t != null and tiny.grow(0.01).has_point(t), "a tiny view still gets an arrow inside it (%s)" % [t])
	vp.queue_free()


func test_party_goal_line() -> void:
	var p := PartyPanel.new()
	add_child(p)
	p.set_party_goal("Find the crown")
	assert_eq(p._goal.text, "Host: Find the crown", "the host's objective is shown")
	assert_false(p._goal.visible, "only to clients (offline here)")
	p.queue_free()


## A puppet enemy freed by the region (a land unloading) stays in the
## table until the next snapshot; looking it up gives null, not an error.
func test_freed_puppet_enemy_reads_as_none() -> void:
	var nw := NetWorld.new()
	var e := Enemy.new()
	nw._enemies[7] = e
	assert_eq(nw._enemy(7), e, "a live one is found")
	e.free()
	assert_true(nw._enemy(7) == null, "a freed one reads as none")
	assert_true(nw._enemy(99) == null, "and so does an unknown id")
	nw.free()


## B16: the co-op panel set a button's visibility before making it, so
## _ready stopped there: no join row, no status, and hosting failed on a
## missing label. Every part must exist once the panel is up.
func test_coop_panel_builds_every_part() -> void:
	var panel := CoopPanel.new()
	add_child(panel)
	await frames(2)
	assert_true(panel._start != null and panel._start_rojan != null, "enter buttons made")
	assert_true(panel._host_info != null, "the host's code label made")
	assert_true(panel._code != null, "the join row made")
	assert_true(panel._status != null, "the status line made")
	assert_true(Net.status_changed.is_connected(panel._on_status), "follows the connection status")
	panel.queue_free()
	await frames(1)
