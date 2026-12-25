class_name ServiceClient
extends Node
## A player's side of a service (ServiceServer): connects, signs in with the
## key this device made, asks and hands the answers back. It decides nothing.
##
##   var a := await client.ask("create", {...})     # {"ok": bool, ...}

signal gone(why: String)                 ## the connection ended

const WAIT := 8.0
const KEY := "user://clans/player.key"

static var key_path := KEY

var signed_in := false
var address := ""
var my_id := ""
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


## Connects and signs in: "" or why not.
func sign_in(p_address: String, port: int, player_name: String) -> String:
	address = p_address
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
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(p_address, port) != OK:
		return "That address cannot be used"
	_api.multiplayer_peer = peer
	_api.server_disconnected.connect(_lost)
	var until := Time.get_ticks_msec() + int(WAIT * 1000.0)
	while peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if not is_inside_tree():
			return "Stopped"
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return "No server answered at %s" % p_address
	var key: CryptoKey = await _own_key()
	if key == null:
		return "This device could not keep a player key"
	var a := await ask("key", {"protocol": protocol(), "key": key.save_to_string(true), "name": player_name})
	if not a.ok:
		return a.why
	var sig := Crypto.new().sign(HashingContext.HASH_SHA256, (salt() + str(a.get("nonce"))).sha256_buffer(), key)
	a = await ask("sign", {"sign": Marshalls.raw_to_base64(sig)})
	if not a.ok:
		return a.why
	my_id = str(a.get("id", ""))
	signed_in = true
	return ""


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
