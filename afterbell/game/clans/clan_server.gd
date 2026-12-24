class_name ClanServer
extends Node
## Keeps the clans: takes connections, learns who each one is, and passes
## what they ask to ClanBook. Runs by itself (scenes/clan_server) or inside
## one player's game for friends on the same network; it needs no paid
## service and never publishes itself anywhere.
##
## Who someone is: their game makes a key pair once and keeps the private
## half. The server sends random bytes, the game signs them, and the account
## is the fingerprint of the public half. No password exists to be stolen
## here or on the way. The wire is not encrypted: for a public server that
## has to be added first (docs/claude/WORLD_CLANS_PLAN.md).

const SIGN_IN_WITHIN := 15.0
const PEERS_MOST := 200
const BURST := 30.0                      ## questions at once,
const A_SECOND := 6.0                    ## and what comes back each second
const CHAT_BURST := 5.0
const CHAT_A_SECOND := 0.5
const STRIKES := 200                     ## refused for haste this often: disconnected
const SALT := "null-methology clans 1 "

static var here: ClanServer              ## the one this game keeps, if it does

var book: ClanBook
var store: ClanStore
var link: ClanLink
var port := 0
var log_to := func(_t: String) -> void: pass

var _api: SceneMultiplayer
var _peers := {}                         ## peer -> {nonce, key, id, left, chat, at, strikes, since}
var _crypto := Crypto.new()


## OK, or why it cannot start. `folder` "" keeps nothing (tests).
func start(p_port := ClanLink.PORT, folder := "user://clans/server") -> Error:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the clans do not wait for a pause menu
	store = ClanStore.new()
	if not store.open(folder):
		return ERR_FILE_CORRUPT
	book = ClanBook.new().setup(store)
	book.tell = _tell
	link = ClanLink.new()
	link.name = "Link"
	_api = SceneMultiplayer.new()
	_api.root_path = get_path()
	_api.server_relay = false
	get_tree().set_multiplayer(_api, get_path())
	add_child(link)
	link.asked.connect(_asked)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(p_port, PEERS_MOST)
	if err != OK:
		stop()
		return err
	_api.multiplayer_peer = peer
	_api.peer_connected.connect(func(id: int) -> void:
		_peers[id] = {"id": "", "left": BURST, "chat": CHAT_BURST, "at": _seconds(), "since": _seconds(), "strikes": 0})
	_api.peer_disconnected.connect(func(id: int) -> void: _peers.erase(id))
	port = p_port
	return OK


func stop() -> void:
	if _api and _api.multiplayer_peer:
		_api.multiplayer_peer.close()
		_api.multiplayer_peer = null
	if store:
		store.close()
	store = null
	_peers.clear()


func _exit_tree() -> void:
	if here == self:
		here = null
	stop()
	if _api:
		get_tree().set_multiplayer(null, get_path())
		_api = null


func online() -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in _peers.values():
		if p.id != "" and not p.id in out:
			out.append(p.id)
	return out


func _seconds() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	for id: int in _peers.keys():
		if _peers[id].id == "" and _seconds() - float(_peers[id].since) > SIGN_IN_WITHIN:
			_drop(id)


func _drop(id: int) -> void:
	_peers.erase(id)
	if _api and _api.multiplayer_peer:
		_api.disconnect_peer(id)


func _asked(from: int, number: int, what: String, args: Dictionary) -> void:
	if not _peers.has(from):
		return
	var p: Dictionary = _peers[from]
	var t := _seconds()
	p.left = minf(BURST, float(p.left) + (t - float(p.at)) * A_SECOND)
	p.chat = minf(CHAT_BURST, float(p.chat) + (t - float(p.at)) * CHAT_A_SECOND)
	p.at = t
	if p.left < 1.0 or (what == "say" and p.chat < 1.0):
		p.strikes += 1
		if p.strikes > STRIKES:
			_drop(from)
			return
		link.answer(from, number, {"ok": false, "why": "Too fast. Wait a moment"})
		return
	p.left -= 1.0
	if what == "say":
		p.chat -= 1.0
	var a: Dictionary
	match what:
		"key":
			a = _key(p, args)
		"sign":
			a = _sign(p, args)
		_:
			a = book.ask(p.id, what, args) if p.id != "" else {"ok": false, "why": "Not signed in"}
	link.answer(from, number, a)
	if a.get("ok") == true and not what in ["me", "browse", "view", "chat", "key"]:
		log_to.call("%s %s" % [what, str(p.id).left(10)])


## First half: the public key. Answered with bytes to sign.
func _key(p: Dictionary, a: Dictionary) -> Dictionary:
	if p.id != "" or int(a.get("protocol", 0) if typeof(a.get("protocol")) == TYPE_FLOAT else 0) != ClanLink.PROTOCOL:
		return {"ok": false, "why": "Update the game to use clans on this server"}
	var pem: Variant = a.get("key")
	if typeof(pem) != TYPE_STRING or (pem as String).length() > 900 or (pem as String).length() < 300 or not (pem as String).begins_with("-----BEGIN PUBLIC KEY-----"):
		return {"ok": false, "why": "That is no key"}
	p.key = pem
	p.name = ClanRules.clean_text(a.get("name"), Net.NAME_MAX)
	p.nonce = _crypto.generate_random_bytes(32).hex_encode()
	return {"ok": true, "nonce": p.nonce}


func _sign(p: Dictionary, a: Dictionary) -> Dictionary:
	var nonce := str(p.get("nonce", ""))
	p.erase("nonce")                     # one try for each
	var sig: Variant = a.get("sign")
	if nonce == "" or typeof(sig) != TYPE_STRING or (sig as String).length() > 1200:
		return {"ok": false, "why": "Not signed in"}
	var key := CryptoKey.new()
	if key.load_from_string(p.key, true) != OK \
			or not _crypto.verify(HashingContext.HASH_SHA256, (SALT + nonce).sha256_buffer(), Marshalls.base64_to_raw(sig), key):
		return {"ok": false, "why": "The server could not tell who you are"}
	var id := account_id(key)
	if not book.arrive(id, Net.clean_name(p.name)):
		return {"ok": false, "why": "The server could not save that"}
	p.id = id
	return {"ok": true, "id": id}


## The same for a key however its text was laid out.
static func account_id(key: CryptoKey) -> String:
	return "p" + key.save_to_string(true).strip_edges().sha256_text().left(24)


func _tell(who: Array, kind: String, data: Dictionary) -> void:
	for peer: int in _peers:
		if _peers[peer].id in who:
			link.tell(peer, kind, data)
