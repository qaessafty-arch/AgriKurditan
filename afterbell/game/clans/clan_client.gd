class_name ClanClient
extends Node
## This player's side of the clans: holds their key, signs in, asks and hands
## the answers back. It decides nothing; what it holds is only for showing.
##
##   var a := await client.ask("create", {...})     # {"ok": bool, ...}

signal changed                           ## `me` is new
signal said(line: Dictionary)            ## a chat line has come
signal notice(text: String)
signal gone(why: String)                 ## the connection ended

const KEY := "user://clans/player.key"
const WAIT := 8.0

static var one: ClanClient               ## the game's own, while signed in
static var key_path := KEY

var me := {}                             ## ClanBook's answer to "me"
var signed_in := false
var address := ""
var my_key := key_path                   ## whose key this one signs with

var link: ClanLink
var _api: SceneMultiplayer
var _number := 0
var _waiting := {}                       ## number -> answer, once here
var _stale := false
var _asking := false


## Connects and signs in: "" or why not.
func enter(p_address: String, port := ClanLink.PORT, player_name := "") -> String:
	address = p_address
	link = ClanLink.new()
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
	var t := 0.0
	while peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and t < WAIT:
		await get_tree().process_frame
		if not is_inside_tree():
			return "Stopped"
		t += get_process_delta_time()
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return "No clan server answered at %s" % p_address
	var key: CryptoKey = await _own_key()
	if key == null:
		return "This device could not keep a player key"
	var a := await ask("key", {"protocol": ClanLink.PROTOCOL, "key": key.save_to_string(true), "name": player_name})
	if not a.ok:
		return a.why
	var sig := Crypto.new().sign(HashingContext.HASH_SHA256, (ClanServer.SALT + str(a.get("nonce"))).sha256_buffer(), key)
	a = await ask("sign", {"sign": Marshalls.raw_to_base64(sig)})
	if not a.ok:
		return a.why
	signed_in = true
	await refresh()
	return ""


func leave() -> void:
	signed_in = false
	if _api and _api.multiplayer_peer:
		_api.multiplayer_peer.close()
		_api.multiplayer_peer = null


func _exit_tree() -> void:
	leave()
	if one == self:
		one = null
	if _api:
		get_tree().set_multiplayer(null, get_path())


func _lost() -> void:
	signed_in = false
	gone.emit("The clan server closed the connection")


func ask(what: String, args := {}) -> Dictionary:
	if _api == null or _api.multiplayer_peer == null or _api.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return {"ok": false, "why": "Not connected to a clan server"}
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
		return {"ok": false, "why": "The clan server did not answer"}
	return {"ok": a.get("ok") == true, "why": str(a.get("why", ""))}.merged(a)


## Asks for our own clan again and waits until it is here. Many changes at
## once ask only once more.
func refresh() -> void:
	_stale = true
	while _asking:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not _stale:
		return                           # whoever was asking saw this change too
	_asking = true
	while _stale:
		_stale = false
		var a := await ask("me")
		if a.ok:
			me = a
			changed.emit()
	_asking = false


func rank() -> String:
	return str(me.get("rank", ""))


func may(what: String) -> bool:
	return ClanRules.may(rank(), what)


func _told(kind: String, d: Dictionary) -> void:
	if d.get("text") is String and kind != "chat":
		notice.emit(d.text)
	match kind:
		"chat":
			said.emit(d)
		"clan", "invite":
			if signed_in:
				refresh()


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
