class_name ServiceClient
extends Node
## A player's side of a service (ServiceServer): connects, signs in with the
## key this device made, asks and hands the answers back. It decides nothing.
##
##   var a := await client.ask("create", {...})     # {"ok": bool, ...}

signal gone(why: String)                 ## the connection ended

const WAIT := 8.0
const TRIES := 2
const KEY := "user://clans/player.key"

static var key_path := KEY

var signed_in := false
var address := ""
var my_id := ""
var cert: X509Certificate                ## the server's, once it is known
var changed_server := false              ## refused: somebody else answers there now
var my_key := key_path                   ## whose key this one signs with

var link: ServiceLink
var _api: SceneMultiplayer
var _number := 0
var _waiting := {}                       ## number -> answer, once here


func protocol() -> int:
	return 0


func salt() -> String:
	return ""


func _told(_kind: String, _d: Dictionary) -> void:
	pass


## Connects and signs in: "" or why not. `known`: the certificate the server
## must have, when another of the same world has vouched for it.
func sign_in(p_address: String, port: int, player_name: String, known: X509Certificate = null) -> String:
	address = p_address
	changed_server = false
	link = ServiceLink.new()
	link.name = "Link"
	_api = SceneMultiplayer.new()
	_api.root_path = get_path()
	get_tree().set_multiplayer(_api, get_path())
	add_child(link)
	link.answered.connect(func(n: int, a: Dictionary) -> void:
		if _waiting.has(n):
			_waiting[n] = a)
	link.told.connect(_told)
	var folder := my_key.get_base_dir()
	var at := "%s:%d" % [p_address, port]
	cert = known if known else ServiceSeal.pinned(folder, at)
	var why := ""
	if cert == null:
		# never been here: ask who it is, then hold it to that
		cert = await _who_is_there(p_address, port)
		if cert == null:
			return "No server answered at %s" % p_address
		why = await _connect(p_address, port, TLSOptions.client(cert, ServiceSeal.NAME))
	else:
		why = await _connect(p_address, port, TLSOptions.client(cert, ServiceSeal.NAME))
		if why != "":
			var other := await _who_is_there(p_address, port)
			if other and ServiceSeal.print_of(other) != ServiceSeal.print_of(cert):
				changed_server = true
				return "This is not the server you knew at %s" % p_address
	if why != "":
		return why
	_api.server_disconnected.connect(_lost)
	var key: CryptoKey = await _own_key()
	if key == null:
		return "This device could not keep a player key"
	var a := await ask("key", {"protocol": protocol(), "key": key.save_to_string(true), "name": player_name})
	if not a.ok:
		return a.why
	var sig := Crypto.new().sign(HashingContext.HASH_SHA256, (salt() + ServiceSeal.print_of(cert) + str(a.get("nonce"))).sha256_buffer(), key)
	a = await ask("sign", {"sign": Marshalls.raw_to_base64(sig)})
	if not a.ok:
		return a.why
	my_id = str(a.get("id", ""))
	signed_in = true
	if known == null:
		ServiceSeal.pin(folder, at, cert)
	return ""


## The next visit to this address takes whoever is there for the server. Only
## for a player who was asked.
static func forget_server(p_address: String, port: int) -> void:
	ServiceSeal.forget(key_path.get_base_dir(), "%s:%d" % [p_address, port])


## Tried again when nobody answers: on a bad line a handshake can get lost.
func _connect(p_address: String, port: int, tls: TLSOptions) -> String:
	var why := ""
	for i in TRIES:
		why = await _connect_once(p_address, port, tls)
		if why == "" or not is_inside_tree():
			break
	return why


func _connect_once(p_address: String, port: int, tls: TLSOptions) -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(p_address, port) != OK or peer.host.dtls_client_setup(ServiceSeal.NAME, tls) != OK:
		return "That address cannot be used"
	_api.multiplayer_peer = peer
	var until := Time.get_ticks_msec() + int(WAIT * 1000.0)
	while peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if not is_inside_tree():
			return "Stopped"
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		peer.close()
		return "No server answered at %s" % p_address
	return ""


## The certificate of whoever answers there, or null. Nothing of the
## player's is said on this line.
func _who_is_there(p_address: String, port: int) -> X509Certificate:
	if await _connect(p_address, port, TLSOptions.client_unsafe()) != "":
		return null
	var a := await ask("who")
	if _api and _api.multiplayer_peer:
		_api.multiplayer_peer.close()
	return ServiceSeal.read(a.get("cert")) if a.ok else null


func leave() -> void:
	signed_in = false
	if _api and _api.multiplayer_peer:
		_api.multiplayer_peer.close()
		_api.multiplayer_peer = null


func _exit_tree() -> void:
	leave()
	if _api:
		get_tree().set_multiplayer(null, get_path())
		_api = null


func _lost() -> void:
	signed_in = false
	gone.emit("The server closed the connection")


func ask(what: String, args := {}) -> Dictionary:
	if _api == null or _api.multiplayer_peer == null or _api.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return {"ok": false, "why": "Not connected to a server"}
	_number += 1
	var n := _number
	_waiting[n] = null
	link.ask(n, what, args)
	var until := Time.get_ticks_msec() + int(WAIT * 1000.0)
	while _waiting[n] == null and Time.get_ticks_msec() < until and is_inside_tree():
		await get_tree().process_frame
	var a: Variant = _waiting[n]
	_waiting.erase(n)
	if a == null:
		return {"ok": false, "why": "The server did not answer"}
	return (a as Dictionary).merged({"ok": ServiceLink.yes(a.get("ok")), "why": str(a.get("why", ""))}, true)


## The key this device made on its first visit. Making one takes a moment on
## a phone, so it is done off the main thread. It never leaves the device; the
## file is only readable to the game, and losing it is losing the account.
func _own_key() -> CryptoKey:
	var key := CryptoKey.new()
	if FileAccess.file_exists(my_key):
		return key if key.load(my_key) == OK else null    # never replace one that will not open
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(my_key.get_base_dir()))
	var made: Array[CryptoKey] = []
	var task := WorkerThreadPool.add_task(func() -> void: made.append(Crypto.new().generate_rsa(2048)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return made[0] if made[0].save(my_key) == OK else null
