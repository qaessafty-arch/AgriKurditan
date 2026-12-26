class_name ServiceServer
extends Node
## A small server the game can run by itself or inside one player's game:
## takes connections, learns who each one is, and holds each to a pace.
## ClanServer and WorldServer say what it answers. It needs no paid service
## and never publishes itself anywhere.
##
## Who someone is: their game makes a key pair once and keeps the private
## half (ServiceClient). The server sends random bytes, the game signs them,
## and the account is the fingerprint of the public half. No password exists
## to be stolen here or on the way. The wire is encrypted, and what is signed
## names this server's certificate (ServiceSeal).

const SIGN_IN_WITHIN := 15.0
const PEERS_MOST := 200
const BURST := 30.0                      ## questions at once,
const A_SECOND := 6.0                    ## and what comes back each second
const STRIKES := 200                     ## refused for haste this often: disconnected

var link: ServiceLink
var seal: ServiceSeal
var port := 0
var log_to := func(_t: String) -> void: pass

var _api: SceneMultiplayer
var _peers := {}                         ## peer -> {nonce, key, id, left, at, strikes, since}
var _crypto := Crypto.new()


# --- what each service says -----------------------------------------------------

func protocol() -> int:
	return 0


## Mixed into what is signed, so a signature for one service is no use to another.
func salt() -> String:
	return ""


## Someone has shown who they are. "" or why they may not come in.
func _arrived(_peer: int, _id: String, _called: String) -> String:
	return ""


func _left(_peer: int) -> void:
	pass


## Answers a question of someone signed in.
func _answer(_peer: int, _p: Dictionary, _what: String, _args: Dictionary) -> Dictionary:
	return {"ok": false, "why": ""}


## The service's own limits, before a question is answered. "" lets it pass.
func _held_back(_p: Dictionary, _what: String, _seconds_since: float) -> String:
	return ""


# --- the connection ---------------------------------------------------------------

## `folder`: where its certificate is kept, "" for one that is not.
func listen(p_port: int, folder := "") -> Error:
	seal = ServiceSeal.own(folder)
	if seal == null:
		return ERR_FILE_CORRUPT
	process_mode = Node.PROCESS_MODE_ALWAYS   # it does not wait for a pause menu
	link = ServiceLink.new()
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
		return err
	err = peer.host.dtls_server_setup(TLSOptions.server(seal.key, seal.cert))
	if err != OK:
		peer.close()
		return err
	_api.multiplayer_peer = peer
	_api.peer_connected.connect(func(id: int) -> void:
		_peers[id] = {"id": "", "left": BURST, "at": _seconds(), "since": _seconds(), "strikes": 0})
	_api.peer_disconnected.connect(_forget)
	port = p_port
	return OK


func stop() -> void:
	if _api and _api.multiplayer_peer:
		for id: int in _peers.keys():
			_forget(id)
		_api.multiplayer_peer.close()
		_api.multiplayer_peer = null
	_peers.clear()


func _exit_tree() -> void:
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


## Bytes a second out and in since the last call, `seconds` ago.
func traffic(seconds: float) -> Vector2:
	var host := (_api.multiplayer_peer as ENetMultiplayerPeer).host
	return Vector2(host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA), host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)) / seconds


func _seconds() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	for id: int in _peers.keys():
		if _peers[id].id == "" and _seconds() - float(_peers[id].since) > SIGN_IN_WITHIN:
			_drop(id)


func _forget(id: int) -> void:
	if _peers.has(id):
		if _peers[id].id != "":
			_left(id)
		_peers.erase(id)


func _drop(id: int) -> void:
	_forget(id)
	if _api and _api.multiplayer_peer:
		_api.disconnect_peer(id)


func _asked(from: int, number: int, what: String, args: Dictionary) -> void:
	if not _peers.has(from):
		return
	var p: Dictionary = _peers[from]
	var t := _seconds()
	var since := t - float(p.at)
	p.left = minf(BURST, float(p.left) + since * A_SECOND)
	p.at = t
	var held := "Too fast. Wait a moment" if p.left < 1.0 else _held_back(p, what, since)
	if held != "":
		p.strikes += 1
		if p.strikes > STRIKES:
			_drop(from)
			return
		link.answer(from, number, {"ok": false, "why": held})
		return
	p.left -= 1.0
	var a: Dictionary
	match what:
		"who":
			a = {"ok": true, "cert": seal.cert.save_to_string()}
		"key":
			a = _key(p, args)
		"sign":
			a = _sign(from, p, args)
		_:
			a = _answer(from, p, what, args) if p.id != "" else {"ok": false, "why": "Not signed in"}
	link.answer(from, number, a)


## First half: the public key. Answered with bytes to sign.
func _key(p: Dictionary, a: Dictionary) -> Dictionary:
	if p.id != "" or int(a.get("protocol", 0) if typeof(a.get("protocol")) == TYPE_FLOAT else 0) != protocol():
		return {"ok": false, "why": "This server is for another version of the game"}
	var pem: Variant = a.get("key")
	if typeof(pem) != TYPE_STRING or (pem as String).length() > 900 or (pem as String).length() < 300 or not (pem as String).begins_with("-----BEGIN PUBLIC KEY-----"):
		return {"ok": false, "why": "That is no key"}
	p.key = pem
	p.name = str(a.get("name", "")).left(80)
	p.nonce = _crypto.generate_random_bytes(32).hex_encode()
	return {"ok": true, "nonce": p.nonce}


func _sign(peer: int, p: Dictionary, a: Dictionary) -> Dictionary:
	var nonce := str(p.get("nonce", ""))
	p.erase("nonce")                     # one try for each
	var sig: Variant = a.get("sign")
	if nonce == "" or typeof(sig) != TYPE_STRING or (sig as String).length() > 1200:
		return {"ok": false, "why": "Not signed in"}
	var key := CryptoKey.new()
	if key.load_from_string(p.key, true) != OK \
			or not _crypto.verify(HashingContext.HASH_SHA256, (salt() + ServiceSeal.print_of(seal.cert) + nonce).sha256_buffer(), Marshalls.base64_to_raw(sig), key):
		return {"ok": false, "why": "The server could not tell who you are"}
	var id := account_id(key)
	var why := _arrived(peer, id, Net.clean_name(p.name)) if p.id == "" else "Already signed in"
	if why != "":
		return {"ok": false, "why": why}
	p.id = id
	return {"ok": true, "id": id}


## The same for a key however its text was laid out.
static func account_id(key: CryptoKey) -> String:
	return "p" + key.save_to_string(true).strip_edges().sha256_text().left(24)
