extends TestCase
## The clans screen: from no server to a clan of one's own on this device,
## showing each rank only what it may do.

var panel: ClansPanel


func before_each() -> void:
	ClanClient.key_path = "user://test_clans/panel.key"
	await frames(1)                      # the tree takes no new nodes while it starts


func after_each() -> void:
	if is_instance_valid(panel):
		panel.free()
	if ClanClient.one:
		ClanClient.one.free()
	if ClanServer.here:
		ClanServer.here.free()
	ClanClient.key_path = ClanClient.KEY
	for f: String in ["clans.json", "clans.json.bak", "journal.jsonl"]:
		if FileAccess.file_exists("user://test_clans/" + f):
			DirAccess.remove_absolute("user://test_clans/" + f)
	await frames(2)


func _buttons() -> Array:
	return panel._box.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)


func _keep() -> void:
	var s := ClanServer.new()
	s.name = "ClanServer"
	get_tree().root.add_child(s)
	assert_eq(s.start(ClanServer.PORT, "user://test_clans"), OK, "it starts")
	ClanServer.here = s
	panel = ClansPanel.new()
	add_child(panel)
	panel.size = Vector2(1200, 660)
	await panel.keep_here()
	await frames(3)


func test_from_nothing_to_a_clan() -> void:
	panel = ClansPanel.new()
	add_child(panel)
	assert_eq(_buttons(), ["Connect", "Start here"], "no server: only ways to one")
	assert_false(await panel.connect_to("nonsense"), "no address")
	assert_true(panel._note.visible, "and it says so")
	panel.free()
	await _keep()
	assert_true(panel.is_ancestor_of(get_viewport().gui_get_focus_owner()) and not get_viewport().gui_get_focus_owner() is LineEdit, "a gamepad has somewhere to be, and no keyboard pops up")
	assert_true("Search" in _buttons() and panel._where.text.contains(ClansPanel.code()), "connected, with the code friends need")
	panel.select("form")
	await frames(2)
	var f := panel._box.get_child(0) as ClanForm
	f._name.text = "ab"
	f._tag.text = "HP"
	f.sent.emit(f.fields())
	for i in 30:
		await frames(1)
	assert_true(panel._note.text.contains("Names have"), "refused in words: %s" % panel._note.text)
	assert_true(is_instance_valid(f) and f._name.text == "ab", "what was typed is still there")
	f._name.text = "High Peak"
	f.sent.emit(f.fields())
	for i in 30:
		await frames(1)
	assert_eq(panel.clan().get("name"), "High Peak", "founded")
	assert_eq(panel._tab, "home", "and shown")
	assert_true("Disband" in _buttons() and not "Leave the clan" in _buttons(), "a founder's page")


func test_buttons_follow_the_rank() -> void:
	await _keep()
	var book := ClanServer.here.book
	var me: String = panel.client().me.id
	for n: String in ["Azad", "Berivan"]:
		book.arrive("p" + n, n)
	assert_true(book.ask("pAzad", "create", {"name": "High Peak", "tag": "HP", "about": "", "emblem": "sun", "primary": "1f5fc4", "secondary": "d9dde2", "open": true}).ok, "their clan")
	var id: String = book.store.accounts.pAzad.clan
	book.ask("pBerivan", "apply", {"clan": id})
	assert_true(await panel.act("apply", {"clan": id}), "an open clan")
	for r: Array in [["recruit", false, false], ["officer", true, false], ["commander", true, true]]:
		if r[0] != "recruit":
			book.ask("pAzad", "rank", {"who": me, "to": r[0]})
		await panel.client().refresh()
		await panel.select("people")
		await frames(2)
		assert_eq(["Invite" in _buttons(), "Remove" in _buttons()], [r[1], r[2]], str(r[0]))
	await panel.select("home")
	assert_true("Leave the clan" in _buttons() and "Change the clan" in _buttons() and not "Disband" in _buttons(), "a commander's page")
	book.ask("pAzad", "say", {"text": "hello"})
	await panel.select("chat")
	await frames(2)
	assert_true("Report" in _buttons(), "a line of someone else's can be reported")


func test_every_emblem_can_be_drawn() -> void:
	for id: String in ClanRules.EMBLEMS:
		assert_true(id in ["sun", "star"] or ClanEmblem.SHAPES.has(id), "%s has a shape" % id)
	for id: String in ClanEmblem.SHAPES:
		for shape: Array in ClanEmblem.SHAPES[id]:
			assert_false(Geometry2D.triangulate_polygon(ClanEmblem._points(shape, 100.0, Vector2.ZERO)).is_empty(), "%s can be filled" % id)
