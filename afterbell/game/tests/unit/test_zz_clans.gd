extends TestCase
## Clans: names, ranks, what the server decides (ClanBook), what survives a
## restart (ClanStore), and the server over a real connection with hostile
## clients (ClanServer).

const FOLDER := "user://test_clans"
const LOOK := {"emblem": "peak", "primary": "1f5fc4", "secondary": "d9dde2"}

var book: ClanBook
var store: ClanStore
var clock := [1000000]
var nodes: Array[Node] = []


func before_each() -> void:
	_wipe()
	_open("")


func after_each() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()
	ClanClient.key_path = ClanClient.KEY
	_wipe()


func _wipe() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for f in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER + "/" + f)


func _open(folder: String) -> void:
	store = ClanStore.new()
	assert_true(store.open(folder), "the store opens")
	book = ClanBook.new().setup(store)
	book.now = func() -> int: return clock[0]


func _people(ids: Array) -> void:
	for id: String in ids:
		book.arrive(id, id.capitalize())


func _new_clan(who: String, name: String, tag: String, more := {}) -> Dictionary:
	return book.ask(who, "create", {"name": name, "tag": tag, "about": ""}.merged(LOOK).merged(more, true))


func _add(clan: String, who: String, rank := "recruit") -> void:
	var founder: String = store.clans[clan].founder
	book.ask(founder, "invite", {"who": who})
	assert_true(book.ask(who, "answer", {"clan": clan, "yes": true}).ok, "%s joins" % who)
	if rank != "recruit":
		assert_true(book.ask(founder, "rank", {"who": who, "to": rank}).ok, "%s is %s" % [who, rank])


# --- names --------------------------------------------------------------------

func test_names_and_tags() -> void:
	assert_eq(ClanRules.clean_name("  Çiyayê   Bilind "), "Çiyayê Bilind", "Kurdish Latin letters, tidied")
	assert_eq(ClanRules.clean_name("شاخی بەرز"), "شاخی بەرز", "and Kurdish Arabic letters")
	for bad: Variant in ["", "ab", "x".repeat(25), "123 456", "Wolf\nPack", "Wolf\u202EPack", "Woلf", "The Admins", "S-y-s-t-e-m", null, 5, ["a"], "<b>x</b>"]:
		assert_eq(ClanRules.clean_name(bad), "", "refused: %s" % str(bad))
	assert_eq(ClanRules.clean_tag(" pk1 "), "PK1", "a tag in capitals")
	for bad: Variant in ["A", "ABCDEF", "A B", "12", "ADMIN", {}, 3.5]:
		assert_eq(ClanRules.clean_tag(bad), "", "refused tag: %s" % str(bad))
	assert_eq(ClanRules.fold("Çi-ya 0"), ClanRules.fold("CIYA O"), "names that look alike are one")
	assert_eq(ClanRules.fold("كورد"), ClanRules.fold("کورد"), "and so are the two kafs")
	assert_eq(ClanRules.clean_text("a\nb\u202Ec" + "d".repeat(300), 10), "a bcdddddd", "one line, cut")
	assert_true(ClanRules.clean_look("peak", "1f5fc4", "1f5fc4").is_empty() and ClanRules.clean_look("res://x", "1f5fc4", "d9dde2").is_empty(), "only looks the game has")


func test_no_rank_reaches_its_own_or_above() -> void:
	for me: String in ClanRules.RANKS:
		for was: String in ClanRules.RANKS:
			for to: String in ClanRules.RANKS:
				if ClanRules.may_rank(me, was, to):
					assert_true(ClanRules.power(was) < ClanRules.power(me) and ClanRules.power(to) < ClanRules.power(me) and ClanRules.power(me) >= 4, "%s: %s to %s" % [me, was, to])
			assert_false(ClanRules.may_remove(me, was) and ClanRules.power(was) >= ClanRules.power(me), "%s removes %s" % [me, was])
	assert_false(ClanRules.may("king", "disband") or ClanRules.may("founder", "fly"), "nothing unknown")


# --- the book -------------------------------------------------------------------

func test_a_clan_is_made_once() -> void:
	_people(["ana", "ber"])
	assert_true(_new_clan("ana", "High Peak", "HP").ok, "made")
	assert_eq(book.rank_of("ana"), "founder", "and theirs")
	assert_false(_new_clan("ana", "Second", "SE").ok, "one clan a person")
	assert_false(_new_clan("ber", "HIGH-PEAK", "XX").ok, "the name is taken, however written")
	assert_false(_new_clan("ber", "Other", "hp").ok, "and the tag")
	assert_false(book.ask("nobody", "create", {"name": "Ghosts", "tag": "GH"}.merged(LOOK)).ok, "no account, no clan")
	assert_eq(store.clans.size(), 1, "one clan")
	var id: String = store.clans.keys()[0]
	assert_true(book.ask("ana", "edit", {"name": "Low Peak", "tag": "LP"}.merged(LOOK)).ok, "renamed")
	assert_true(_new_clan("ber", "High Peak", "HP").ok, "the old name is free again")
	assert_false(book.ask("ber", "edit", {"name": "Low Peak", "tag": "HP"}.merged(LOOK)).ok, "but not the new one")
	assert_eq(store.clans[id].name, "Low Peak", "as it was")


func test_invitations_and_applications() -> void:
	_people(["ana", "ber", "cem", "dil"])
	_new_clan("ana", "High Peak", "HP")
	var id: String = store.clans.keys()[0]
	assert_false(book.ask("ber", "answer", {"clan": id, "yes": true}).ok, "not without an invitation")
	assert_false(book.ask("ber", "invite", {"who": "cem"}).ok, "strangers invite nobody")
	assert_true(book.ask("ana", "invite", {"who": "BER"}).ok, "invited by name")
	assert_eq(book.ask("ber", "me", {}).invites.size(), 1, "they see it")
	assert_true(book.ask("ber", "answer", {"clan": id, "yes": true}).ok, "and come")
	assert_eq(book.rank_of("ber"), "recruit", "as a recruit")
	assert_false(book.ask("ber", "admit", {"who": "cem", "yes": true}).ok, "a recruit admits nobody")
	assert_true(book.ask("cem", "apply", {"clan": id, "text": "hello"}).ok, "someone asks")
	assert_eq(book.rank_of("cem"), "", "and waits")
	assert_eq(book.ask("ber", "me", {}).clan.asks, [], "a recruit does not see who asked")
	assert_eq(book.ask("ana", "me", {}).clan.asks[0].text, "hello", "the founder does")
	assert_true(book.ask("ana", "admit", {"who": "cem", "yes": true}).ok, "admitted")
	book.ask("dil", "apply", {"clan": id})
	assert_true(book.ask("ana", "admit", {"who": "dil", "yes": false}).ok and book.rank_of("dil") == "", "or not")
	book.ask("dil", "apply", {"clan": id})
	assert_true(_new_clan("dil", "Own Way", "OW").ok, "they found their own")
	assert_false(store.clans[id].asks.has("dil"), "and wait nowhere else")
	assert_false(book.ask("ana", "admit", {"who": "dil", "yes": true}).ok, "nor can they be pulled in")


func test_ranks_hold() -> void:
	_people(["ana", "ber", "cem", "dil"])
	_new_clan("ana", "High Peak", "HP")
	var id: String = store.clans.keys()[0]
	_add(id, "ber", "commander")
	_add(id, "cem", "officer")
	_add(id, "dil")
	assert_false(book.ask("ber", "rank", {"who": "ber", "to": "founder"}).ok, "not oneself")
	assert_false(book.ask("ber", "rank", {"who": "cem", "to": "commander"}).ok, "not to one's own rank")
	assert_false(book.ask("ber", "remove", {"who": "ana"}).ok, "not the founder")
	assert_false(book.ask("cem", "rank", {"who": "dil", "to": "member"}).ok, "an officer gives no ranks")
	assert_false(book.ask("ber", "disband", {"name": "High Peak"}).ok or book.ask("ber", "transfer", {"who": "ber"}).ok, "nor takes the clan")
	assert_false(book.ask("ana", "leave", {}).ok, "the founder cannot just go")
	assert_true(book.ask("ber", "remove", {"who": "dil"}).ok, "removed")
	assert_false(book.ask("dil", "say", {"text": "hi"}).ok or book.ask("dil", "chat", {}).ok, "and out of the chat")
	assert_false(book.ask("dil", "apply", {"clan": id}).ok, "and not back at once")
	clock[0] += ClanBook.REJOIN_WAIT + 1
	assert_true(book.ask("dil", "apply", {"clan": id}).ok, "later they may ask")
	assert_true(book.ask("ana", "transfer", {"who": "ber"}).ok, "handed over")
	assert_eq([book.rank_of("ana"), book.rank_of("ber"), store.clans[id].founder], ["commander", "founder", "ber"], "one founder")
	assert_false(book.ask("ana", "disband", {"name": "High Peak"}).ok, "no longer theirs to end")
	assert_false(book.ask("ber", "disband", {"name": "high peak"}).ok, "the name must be typed")
	assert_true(book.ask("ber", "disband", {"name": "High Peak"}).ok, "disbanded")
	assert_eq([store.clans.size(), book.rank_of("cem"), store.accounts["cem"].clan], [0, "", ""], "and everyone is free")


func test_a_full_clan_takes_nobody() -> void:
	_people(["ana"])
	_new_clan("ana", "High Peak", "HP", {"open": true})
	var id: String = store.clans.keys()[0]
	for i in ClanRules.MEMBERS_MAX + 3:
		book.arrive("p%d" % i, "P%d" % i)
		assert_eq(book.ask("p%d" % i, "apply", {"clan": id}).ok, i < ClanRules.MEMBERS_MAX - 1, "number %d" % i)
	assert_eq(store.clans[id].members.size(), ClanRules.MEMBERS_MAX, "full")


func test_alliances_need_both() -> void:
	_people(["ana", "ber"])
	_new_clan("ana", "High Peak", "HP")
	_new_clan("ber", "Low Valley", "LV")
	var a: String = store.accounts.ana.clan
	var b: String = store.accounts.ber.clan
	assert_true(book.ask("ana", "relate", {"clan": b, "kind": "rival"}).ok, "a rival by one side's word")
	assert_eq(store.clans[b].rivals, [], "theirs alone")
	assert_true(book.ask("ana", "relate", {"clan": b, "kind": "ally"}).ok, "offered")
	assert_eq([store.clans[a].allies, store.clans[b].allies], [[], []], "an offer is no alliance")
	assert_true(book.ask("ber", "relate", {"clan": a, "kind": "ally"}).ok, "taken")
	assert_eq([store.clans[a].allies, store.clans[b].allies, store.clans[a].rivals], [[b], [a], []], "now it is")
	assert_false(book.ask("ana", "relate", {"clan": a, "kind": "ally"}).ok, "not with oneself")
	book.ask("ber", "disband", {"name": "Low Valley"})
	assert_eq(store.clans[a].allies, [], "gone with the clan")


func test_nonsense_changes_nothing() -> void:
	_people(["ana", "ber"])
	_new_clan("ana", "High Peak", "HP")
	_add(store.accounts.ana.clan, "ber")
	var before := JSON.stringify(store.clans)
	for what: String in ClanBook.ASKS + ["_commit", "setup", "arrive", ""]:
		if what in ["leave", "say", "report"]:
			continue
		for a: Dictionary in [{}, {"who": 5, "clan": [], "to": {}, "name": null, "yes": "true"}, {"who": "ana", "clan": "zz", "to": "founder", "kind": "x", "name": "x"}]:
			book.ask("ber", what, a)
	assert_eq(JSON.stringify(store.clans), before, "a recruit's nonsense")


func test_chat_and_reports() -> void:
	_people(["ana", "ber", "cem"])
	_new_clan("ana", "High Peak", "HP")
	var id: String = store.accounts.ana.clan
	_add(id, "ber")
	var heard: Array = []
	book.tell = func(who: Array, kind: String, _d: Dictionary) -> void:
		if kind == "chat":
			heard.append_array(who)
	for i in ClanStore.CHAT_KEPT + 5:
		assert_true(book.ask("ber", "say", {"text": "line %d" % i}).ok, "said")
	assert_eq(store.chat[id].size(), ClanStore.CHAT_KEPT, "the last ones are kept")
	assert_false("cem" in heard, "nobody outside hears")
	assert_false(book.ask("ber", "say", {"text": " \n "}).ok, "nothing is nothing")
	var line: Dictionary = store.chat[id][-1]
	assert_true(book.ask("ana", "report", {"line": line.id}).ok and book.ask("ana", "report", {"line": line.id}).ok, "reported")
	assert_eq([store.reports.size(), store.reports[0].text], [1, line.text], "once, with its words")
	assert_false(book.ask("cem", "report", {"line": line.id}).ok, "not from outside")


# --- the disk ---------------------------------------------------------------------

func test_it_all_comes_back() -> void:
	_open(FOLDER)
	_people(["ana", "ber"])
	_new_clan("ana", "Çiyayê Bilind", "ÇB")
	_add(store.accounts.ana.clan, "ber", "officer")
	book.ask("ber", "say", {"text": "silav"})
	var clans := JSON.stringify(store.clans)
	store._journal.close()                  # as a crash leaves it: never written out
	# a line half written when the power went
	var f := FileAccess.open(FOLDER + "/journal.jsonl", FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string("[99,[[\"c\",\"" + store.clans.keys()[0] + "\",nu")
	f.close()
	_open(FOLDER)
	assert_eq(store.dropped, 1, "the torn line is dropped")
	assert_eq(JSON.stringify(JSON.parse_string(clans)), JSON.stringify(store.clans), "the clan is as it was")
	assert_eq([book.rank_of("ber"), store.chat.values()[0][0].text], ["officer", "silav"], "with its people and words")
	assert_false(_new_clan("ber", "x", "y").ok, "still one clan each")
	# the state written, the journal not yet emptied: nothing twice
	var old := FileAccess.get_file_as_string(FOLDER + "/journal.jsonl")
	book.ask("ber", "say", {"text": "two"})
	var lines := FileAccess.get_file_as_string(FOLDER + "/journal.jsonl")
	assert_true(old.length() < lines.length(), "each change is a line")
	store.close()
	f = FileAccess.open(FOLDER + "/journal.jsonl", FileAccess.WRITE)
	f.store_string(lines)
	f.close()
	_open(FOLDER)
	assert_eq(store.chat.values()[0].size(), 2, "a line already in the state is not said again")
	store.close()


func test_a_ruined_state_is_not_built_over() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var f := FileAccess.open(FOLDER + "/clans.json", FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"clans\": []}")
	f.close()
	assert_false(ClanStore.new().open(FOLDER), "it refuses to start")
	assert_true(FileAccess.file_exists(FOLDER + "/clans.json"), "and leaves the file")


# --- the wire -----------------------------------------------------------------------

func _server(port: int) -> ClanServer:
	var s := ClanServer.new()
	s.name = "TestClanServer"
	get_tree().root.add_child(s)
	nodes.append(s)
	assert_eq(s.start(port, ""), OK, "the server starts")
	return s


func _client(key: String, port: int, called: String) -> ClanClient:
	ClanClient.key_path = FOLDER + "/" + key
	var c := ClanClient.new()
	c.name = "TestClient" + key.get_basename().capitalize()
	get_tree().root.add_child(c)
	nodes.append(c)
	assert_eq(await c.enter("127.0.0.1", port, called), "", "%s signs in" % called)
	return c


func test_two_players_over_the_wire() -> void:
	var s := _server(24741)
	var a := await _client("a.key", 24741, "Ana")
	var b := await _client("b.key", 24741, "Ber")
	assert_true(a.me.id != b.me.id and s.online().size() == 2, "two people")
	assert_true((await a.ask("create", {"name": "High Peak", "tag": "HP", "about": "x"}.merged(LOOK))).ok, "a clan")
	await a.refresh()
	assert_eq([a.rank(), a.me.clan.name], ["founder", "High Peak"], "seen by its founder")
	assert_true((await a.ask("invite", {"who": b.me.id})).ok, "an invitation")
	for i in 60:
		if not b.me.invites.is_empty():
			break
		await frames(1)
	assert_eq(b.me.invites.size(), 1, "arrives by itself")
	assert_false((await b.ask("invite", {"who": a.me.id})).ok, "no rank, no invitation")
	assert_true((await b.ask("answer", {"clan": b.me.invites[0].id, "yes": true})).ok, "accepted")
	var heard: Array = []
	a.said.connect(func(l: Dictionary) -> void: heard.append(l.text))
	await b.ask("say", {"text": "hello"})
	for i in 60:
		if not heard.is_empty():
			break
		await frames(1)
	assert_eq(heard, ["hello"], "chat arrives")
	# the same key is the same person
	var id: String = b.me.id
	b.free()
	await frames(5)
	b = await _client("b.key", 24741, "Ber")
	assert_eq([b.me.id, b.rank()], [id, "recruit"], "back in their clan")


func test_hostile_clients_get_nothing() -> void:
	var s := _server(24742)
	var a := await _client("a.key", 24742, "Ana")
	# not signed in
	var c := ClanClient.new()
	c.name = "TestThief"
	get_tree().root.add_child(c)
	nodes.append(c)
	c.link = ServiceLink.new()
	c.link.name = "Link"
	c._api = SceneMultiplayer.new()
	c._api.root_path = c.get_path()
	get_tree().set_multiplayer(c._api, c.get_path())
	c.add_child(c.link)
	c.link.answered.connect(func(n: int, d: Dictionary) -> void: c._waiting[n] = d)
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 24742)
	peer.host.dtls_client_setup(ServiceSeal.NAME, TLSOptions.client_unsafe())
	c._api.multiplayer_peer = peer
	var until := Time.get_ticks_msec() + 8000
	while peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED and Time.get_ticks_msec() < until:
		await frames(1)
	assert_eq(peer.get_connection_status(), MultiplayerPeer.CONNECTION_CONNECTED, "a stranger may connect")
	assert_false((await c.ask("me")).ok, "no name, no answer")
	assert_false((await c.ask("sign", {"sign": "AAAA"})).ok, "nothing to sign")
	assert_false((await c.ask("key", {"protocol": ClanServer.PROTOCOL, "key": "x".repeat(400)})).ok, "no key")
	# Ana's public key without her private one
	var key := CryptoKey.new()
	key.load(FOLDER + "/a.key")
	var hers := key.save_to_string(true)
	assert_true((await c.ask("key", {"protocol": ClanServer.PROTOCOL, "key": hers, "name": "Ana"})).ok, "anyone may show it")
	var other := Crypto.new().generate_rsa(1024)
	var sig := Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA256, "x".sha256_buffer(), other))
	assert_false((await c.ask("sign", {"sign": sig})).ok, "but not be her")
	assert_false((await c.ask("sign", {"sign": sig})).ok, "nor try the same bytes twice")
	# noise, too long, and too fast
	c.link._ask.rpc_id(1, 900, "me", PackedByteArray([1, 2, 3]))
	c.link._ask.rpc_id(1, 901, "create", "{}".rpad(ServiceLink.ASK_MOST + 10).to_utf8_buffer())
	var fast := {"ok": true}
	for i in int(ClanServer.BURST) + 10:
		fast = await a.ask("browse")
		if not fast.ok:
			break
	assert_false(fast.ok, "the hurried are told to wait")
	assert_eq([s.store.clans.size(), s.store.accounts.size()], [0, 1], "and the server is as it was")


## Every question with every kind of junk in every place: always an answer,
## never a script error (the runner counts those), never a change.
func test_junk_in_every_place_is_answered() -> void:
	_people(["ana", "ber", "cem"])
	_new_clan("ana", "High Peak", "HP")
	var id: String = store.accounts.ana.clan
	_add(id, "ber")
	var junk: Array = [null, true, 5.0, -1e300, "x", "", [], [[1]], {}, {"a": []}, "\u202E", "y".repeat(3000)]
	var before := JSON.stringify([store.clans, store.accounts])
	for who: String in ["ana", "ber", "cem", "nobody"]:
		for what: String in ClanBook.ASKS + ["", "ask", "_done", "setup"]:
			if what in ["say", "report", "me", "browse", "view", "chat", "leave"] and who != "nobody":
				continue
			for k: String in ["clan", "who", "name", "tag", "about", "emblem", "primary", "open", "text", "to", "kind", "yes", "line"]:
				for j: Variant in junk:
					var a := book.ask(who, what, {k: j})
					assert_true(typeof(a.get("ok")) == TYPE_BOOL, "%s %s %s" % [who, what, k])
	assert_eq(JSON.stringify([store.clans, store.accounts]), before, "nothing changed")
	for what: String in ["say", "report", "me", "browse", "view", "chat"]:
		for k: String in ["text", "line", "clan", "sort", "page"]:
			for j: Variant in junk:
				assert_true(typeof(book.ask("ber", what, {k: j}).get("ok")) == TYPE_BOOL, "%s %s" % [what, k])
	assert_true(book.ask("ana", "edit", {"name": "High Peak", "tag": "HP", "about": "", "open": "yes"}.merged(LOOK)).ok, "an odd value among good ones")
	assert_eq(store.clans[id].open, false, "counts as no")
