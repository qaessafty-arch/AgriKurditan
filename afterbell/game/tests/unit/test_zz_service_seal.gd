extends TestCase
## The encrypted wire to a clan or world server (ServiceSeal): one that does
## not encrypt gets nowhere, a known server cannot be replaced unseen, and
## what a player signs for one server is worth nothing to another.

const HOME := "user://test_seal"
var nodes: Array[Node] = []


func before_each() -> void:
	await frames(1)                      # the runner is still being added on the first
	_wipe(HOME)
	ClanClient.key_path = HOME + "/me.key"


func after_each() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()
	ClanClient.key_path = ClanClient.KEY
	_wipe(HOME)


func _wipe(at: String) -> void:
	if DirAccess.dir_exists_absolute(at):
		for d in DirAccess.get_directories_at(at):
			_wipe(at + "/" + d)
		for f in DirAccess.get_files_at(at):
			DirAccess.remove_absolute(at + "/" + f)


func _server(port: int, folder: String) -> ClanServer:
	var s := ClanServer.new()
	s.name = "Seal%d" % nodes.size()
	get_tree().root.add_child(s)
	nodes.append(s)
	assert_eq(s.start(port, HOME + "/" + folder), OK, "the server starts")
	return s


func _client() -> ClanClient:
	var c := ClanClient.new()
	c.name = "SealClient%d" % nodes.size()
	get_tree().root.add_child(c)
	nodes.append(c)
	return c


func test_a_server_keeps_its_certificate_and_a_player_remembers_it() -> void:
	var s := _server(24771, "one")
	var c := _client()
	assert_eq(await c.enter("127.0.0.1", 24771, "Ana"), "", "in")
	var was := ServiceSeal.print_of(c.cert)
	assert_eq(was, ServiceSeal.print_of(s.seal.cert), "both know the same certificate")
	assert_eq(ServiceSeal.words(was).length(), 14, "and show the same words")
	var id := c.my_id
	c.free()
	s.free()
	await frames(5)
	s = _server(24771, "one")
	assert_eq(ServiceSeal.print_of(s.seal.cert), was, "started again, it is the same")
	c = _client()
	assert_eq(await c.enter("127.0.0.1", 24771, "Ana"), "", "known at once")
	assert_eq(c.my_id, id, "and so is she")


func test_another_server_at_a_known_address_is_refused_until_the_player_agrees() -> void:
	var s := _server(24772, "one")
	var c := _client()
	assert_eq(await c.enter("127.0.0.1", 24772, "Ana"), "", "in")
	c.free()
	s.free()
	await frames(5)
	s = _server(24772, "two")
	c = _client()
	var why := await c.enter("127.0.0.1", 24772, "Ana")
	assert_true(why.contains("not the server you knew") and c.changed_server and not c.signed_in, "refused (%s)" % why)
	assert_eq(s.store.accounts.size(), 0, "and it never learned who came")
	c.free()
	ClanClient.forget_server("127.0.0.1", 24772)
	c = _client()
	assert_eq(await c.enter("127.0.0.1", 24772, "Ana"), "", "let in by the player's word")


func test_a_line_that_is_not_encrypted_gets_nowhere() -> void:
	var s := _server(24773, "one")
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 24773)
	for i in 150:
		peer.poll()
		await frames(1)
	assert_true(peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED, "no connection")
	assert_eq(s._peers.size(), 0, "the server never saw it")
	peer.close()
	var c := _client()
	assert_eq(await c.enter("127.0.0.1", 24773, "Ana"), "", "and still takes those who do")


## A dishonest server hands on another's question to be signed.
func test_a_signature_for_one_server_is_no_use_at_another() -> void:
	var honest := _server(24774, "one")
	var other := ServiceSeal.own(HOME + "/two")
	var key := Crypto.new().generate_rsa(2048)
	for mine: Array in [[other.cert, false], [honest.seal.cert, true]]:
		var p := {"id": "", "name": ""}
		var a := honest._key(p, {"protocol": float(ClanServer.PROTOCOL), "key": key.save_to_string(true), "name": "Ana"})
		var text: String = ClanServer.SALT + ServiceSeal.print_of(mine[0]) + a.nonce
		var sig := Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA256, text.sha256_buffer(), key))
		assert_eq(honest._sign(1, p, {"sign": sig}).ok, mine[1], "signed for %s" % ("itself" if mine[1] else "the other"))


func test_half_a_pair_and_junk_are_refused() -> void:
	var s := ServiceSeal.own(HOME + "/three")
	assert_true(s != null)
	DirAccess.remove_absolute(HOME + "/three/server.key")
	assert_eq(ServiceSeal.own(HOME + "/three"), null, "never a new one over half an old one")
	for bad: Variant in [null, 5, "", "x", "-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----\n", "-----BEGIN CERTIFICATE-----".rpad(9000)]:
		assert_eq(ServiceSeal.read(bad), null)
	var f := FileAccess.open(HOME + "/servers.json", FileAccess.WRITE)
	f.store_string("[1, 2")
	f.close()
	assert_eq(ServiceSeal.pinned(HOME, "a:1"), null, "a spoilt list knows nobody")
	for i in ServiceSeal.PINS_MOST + 5:
		ServiceSeal.pin(HOME, "h%d:1" % i, s.cert)
	assert_eq(ServiceSeal._pins(HOME).size(), ServiceSeal.PINS_MOST)
	assert_eq(ServiceSeal.print_of(ServiceSeal.pinned(HOME, "h64:1")), ServiceSeal.print_of(s.cert))
