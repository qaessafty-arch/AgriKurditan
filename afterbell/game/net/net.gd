extends Node
## Net (autoload): peer-to-peer co-op over ENet (M3).
##
## One player hosts their world; up to three friends join with a code. No
## server, account or monthly cost: the host's device is the server. On the
## same Wi-Fi it works as is; over the internet the host's router has to
## forward PORT (UDP) to the host, or both players use a VPN such as a
## tailnet. There is no relay or matchmaking service.
##
## Authority: the host runs the only real enemies and decides every hit,
## kill and reward. Clients send what they did ("I struck enemy 12 with a
## heavy blow") and the host checks the range, the rate and a damage ceiling
## before applying it; XP for kills comes back from the host. Clients never
## grant themselves rewards from the network.
##
## Every RPC lives on this node (/root/Net, the same path on every peer).
## The region side (positions, puppets, snapshots) is net/net_world.gd.

signal status_changed(text: String)
signal session_started(as_host: bool)
signal session_ended(reason: String)
signal peers_changed

const PORT := 24711
const MAX_PLAYERS := 4
const PROTOCOL := 12                # bump when any message changes
const COOP_SAVE := "user://afterbell_coop.json"
const RECONNECT_DELAYS := [2.0, 4.0, 8.0]
const HIT_RANGE := 14.0             # how far a client may be from what it hits
const HITS_PER_SECOND := 10
const IGNITE_RANGE := 30.0         # how far from itself a client may light a fire (lightning reaches)
const IGNITES_PER_SECOND := 8
const NAME_MAX := 16
## Rojan (docs/ROJAN.md, Stage 4): the session's land id for the Rojan map,
## and the sides a player can take there.
const ROJAN := "rojan"
const SIDES := ["peshmerga", "militia"]

enum Mode { OFFLINE, HOST, CLIENT }

var mode := Mode.OFFLINE
var status := ""
## peer id -> {name, level, outfit, pos, yaw, health, region, hits: Array[int]}
var peers := {}
## Phase 7: the host checks every friend's reported moves (MoveGuard).
var move_guard := MoveGuard.new()
## TD2: the host's mirror of each friend's magazine (ShotGuard).
var shot_guard := ShotGuard.new()
## TD1: the host's record of each friend's health (HealthLedger).
var health_ledger := HealthLedger.new()
var _health_fix_at := {}   # peer -> when the host last corrected them
## `person`: a PersonLook's code for the Rojan map; `looks`: those kept in the
## fitting room, on this device only.
var profile := {"name": "Wanderer", "outfit": 0, "side": "peshmerga", "person": "", "looks": []}
var world: Node                     # the live NetWorld, if a region is loaded
var region_id := ""                 # the host's region
var last_error := ""
var _address := ""
var _port := PORT
var _closing := false
var _reconnecting := false
var _story_path := Campaign.SAVE_PATH   # the save to return to after co-op


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	var saved: Dictionary = Settings.get_value("net/profile")
	profile.name = clean_name(str(saved.get("name", "Wanderer")))
	profile.outfit = clampi(int(saved.get("outfit", 0)), 0, 3)
	profile.side = clean_side(saved.get("side", "peshmerga"))
	profile.person = PersonLook.clean(saved.get("person", ""))
	profile.looks = clean_looks(saved.get("looks", []))


func active() -> bool:
	return mode != Mode.OFFLINE


func is_host() -> bool:
	return mode == Mode.HOST


func is_client() -> bool:
	return mode == Mode.CLIENT


func my_id() -> int:
	return multiplayer.get_unique_id() if active() else 1


func party_size() -> int:
	return peers.size() + (1 if active() else 0)


func _set_status(t: String) -> void:
	status = t
	status_changed.emit(t)


# --------------------------------------------------------------------------
# sessions

## Opens this player's world to friends. The co-op world has its own save.
func host(port := PORT) -> Error:
	if active():
		leave("")
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		last_error = "Could not open port %d (%s)" % [port, error_string(err)]
		_set_status(last_error)
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	_port = port
	peers.clear()
	move_guard = MoveGuard.new()
	shot_guard = ShotGuard.new()
	health_ledger = HealthLedger.new()
	_health_fix_at.clear()
	elements_wanted.clear()
	_use_coop_save()
	_set_status("Hosting  ·  code %s" % join_code())
	session_started.emit(true)
	return OK


## Joins a friend's world by code (or "address" / "address:port").
func join(code: String) -> Error:
	if active():
		leave("")
	var target := decode_code(code)
	if target.is_empty():
		last_error = "That code is not valid"
		_set_status(last_error)
		return ERR_INVALID_PARAMETER
	_address = target.address
	_port = int(target.port)
	_use_coop_save()
	return _connect()


func _connect() -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(_address, _port)
	if err != OK:
		last_error = "Could not reach %s (%s)" % [_address, error_string(err)]
		_set_status(last_error)
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	_set_status("Connecting to %s…" % _address)
	return OK


## Ends the session (both sides). Saves the co-op character and puts the
## single-player save back.
func leave(reason := "You left the session") -> void:
	if not active():
		return
	_closing = true
	Campaign.save_to_disk()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.OFFLINE
	peers.clear()
	move_guard = MoveGuard.new()
	shot_guard = ShotGuard.new()
	health_ledger = HealthLedger.new()
	_health_fix_at.clear()
	elements_wanted.clear()
	world = null
	region_id = ""
	_closing = false
	_reconnecting = false
	Campaign.save_path = _story_path
	if not Campaign.load_from_disk():
		Campaign.new_campaign()
	_set_status(reason)
	peers_changed.emit()
	session_ended.emit(reason)


func _use_coop_save() -> void:
	Campaign.save_to_disk()
	if Campaign.save_path != COOP_SAVE:
		_story_path = Campaign.save_path
	Campaign.save_path = COOP_SAVE
	if not Campaign.load_from_disk():
		Campaign.new_campaign()


## Host only: removes a player from the session.
func kick(id: int) -> void:
	if is_host() and peers.has(id):
		_rejected.rpc_id(id, "The host removed you from the session")
		get_tree().create_timer(0.3).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
				(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id))


func _on_peer_connected(id: int) -> void:
	# a peer counts once its _hello is accepted
	_patient(id)


## ENet drops a peer after about 5 s without an answer. Loading a large map
## (Rojan) holds the main thread for several seconds on a slower machine,
## which read as a lost connection and threw the player out of the session
## (seen in tools/rojan_net_smoke.sh). A peer now has 20 s, and 45 s at most.
const PEER_TIMEOUT_MIN_MS := 20000
const PEER_TIMEOUT_MAX_MS := 45000

func _patient(id: int) -> void:
	var mp := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if mp == null:
		return
	var p := mp.get_peer(id)
	if p:
		p.set_timeout(0, PEER_TIMEOUT_MIN_MS, PEER_TIMEOUT_MAX_MS)


func _on_peer_disconnected(id: int) -> void:
	if not peers.has(id):
		return
	var n := str(peers[id].name)
	peers.erase(id)
	move_guard.forget(id)
	shot_guard.forget(id)
	health_ledger.forget(id)
	_health_fix_at.erase(id)
	if world:
		world.call(&"remove_remote", id)
		world.call(&"toast", "%s left" % n)
	if is_host():
		_roster.rpc(public_roster())
	peers_changed.emit()


func _on_connected() -> void:
	_patient(1)
	_reconnecting = false
	_set_status("Connected. Waiting for the host…")
	_hello.rpc_id(1, profile_public(), PROTOCOL)


func _on_connection_failed() -> void:
	if _reconnecting:
		return
	last_error = "Could not reach the host"
	leave(last_error)


func _on_server_disconnected() -> void:
	if _closing or not is_client():
		return
	_reconnect()


## Client: the host vanished. Tries again a few times before giving up.
func _reconnect() -> void:
	_reconnecting = true
	if world:
		world.call(&"toast", "Lost the host. Reconnecting…")
	for d: float in RECONNECT_DELAYS:
		_set_status("Reconnecting…")
		await get_tree().create_timer(d).timeout
		if not is_client():
			return
		if _connect() != OK:
			continue
		var t := 0.0
		while t < 5.0 and is_client() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
			await get_tree().process_frame
			t += get_process_delta_time()
		if is_client() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			return
	_reconnecting = false
	leave("The host's world closed")


# --------------------------------------------------------------------------
# profile and roster

static func clean_name(s: String) -> String:
	var out := ""
	for ch in s.strip_edges():
		var c := ch.unicode_at(0)
		if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch == " " or ch == "-" or ch == "_":
			out += ch
	out = out.strip_edges().left(NAME_MAX)
	return out if out != "" else "Wanderer"


func set_player_name(n: String) -> void:
	profile.name = clean_name(n)
	Settings.set_value("net/profile", profile.duplicate(true))


func profile_public() -> Dictionary:
	return {"name": profile.name, "level": Campaign.level, "outfit": int(profile.outfit), "side": clean_side(profile.side),
		"person": PersonLook.clean(profile.person)}


const LOOKS_KEPT := 6


## Stores what the fitting room chose: clothes, and the person in them.
func set_person(outfit: int, code: String) -> void:
	profile.outfit = clampi(outfit, 0, 3)
	profile.person = PersonLook.clean(code)
	Settings.set_value("net/profile", profile.duplicate(true))


func set_looks(all: Array) -> void:
	profile.looks = clean_looks(all)
	Settings.set_value("net/profile", profile.duplicate(true))


## The kept looks, each [clothes, code], with anything unreadable left out.
static func clean_looks(v: Variant) -> Array:
	var out := []
	for e: Variant in (v if v is Array else []):
		if e is Array and (e as Array).size() == 2 and typeof(e[0]) in [TYPE_INT, TYPE_FLOAT] and out.size() < LOOKS_KEPT:
			out.append([clampi(int(e[0]), 0, 3), PersonLook.clean(e[1])])
	return out


## A side as sent over the wire: one of SIDES, Peshmerga if anything else.
static func clean_side(v: Variant) -> String:
	var t := str(v)
	return t if t in SIDES else "peshmerga"


## The side this player takes on the Rojan map; saved with the profile.
func set_side(v: String) -> void:
	profile.side = clean_side(v)
	Settings.set_value("net/profile", profile.duplicate(true))


## The side of a player in the session (our own for our id).
func side_of(id: int) -> String:
	if id == my_id() or (id == 1 and is_host()):
		return clean_side(profile.side)
	return clean_side(peers.get(id, {}).get("side", "peshmerga"))


static func _sanitize(p: Variant) -> Dictionary:
	var d: Dictionary = p if p is Dictionary else {}
	return {"name": clean_name(str(d.get("name", ""))), "level": clampi(int(d.get("level", 1)), 1, 99),
		"outfit": clampi(int(d.get("outfit", 0)), 0, 3), "side": clean_side(d.get("side", "")),
		"person": PersonLook.clean(d.get("person", "")), "pos": Vector3.ZERO, "yaw": 0.0, "health": 1.0,
		"region": "", "hits": [], "ignites": []}


func public_roster() -> Dictionary:
	var r := {1: profile_public()} if is_host() else {}
	for id: int in peers:
		r[id] = {"name": peers[id].name, "level": peers[id].level, "outfit": peers[id].outfit, "side": peers[id].get("side", "peshmerga"),
			"person": peers[id].get("person", "")}
	return r


# --------------------------------------------------------------------------
# join codes: an IPv4 address and port as ten letters (Crockford base32)

const CODE_ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


static func encode_code(ip: String, port: int) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var v := 0
	for p in parts:
		v = (v << 8) | (int(p) & 255)
	v = (v << 16) | (port & 0xFFFF)
	var s := ""
	for i in 10:
		s = CODE_ALPHABET[v & 31] + s
		v >>= 5
	return s.left(5) + "-" + s.right(5)


## {address, port} or {} if the text is neither a code nor an address.
static func decode_code(code: String) -> Dictionary:
	var c := code.strip_edges()
	if c.count(".") == 3:
		var hp := c.split(":")
		var port := int(hp[1]) if hp.size() > 1 else PORT
		if IP.resolve_hostname(hp[0], IP.TYPE_IPV4) == "" or port <= 0 or port > 65535:
			return {}
		return {"address": hp[0], "port": port}
	c = c.to_upper().replace("-", "").replace(" ", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if c.length() != 10:
		return {}
	var v := 0
	for ch in c:
		var k := CODE_ALPHABET.find(ch)
		if k < 0:
			return {}
		v = (v << 5) | k
	var port := v & 0xFFFF
	v >>= 16
	var ip := "%d.%d.%d.%d" % [(v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255]
	if port == 0 or ip.begins_with("0."):
		return {}
	return {"address": ip, "port": port}


## This device's address on the local network (Wi-Fi), best guess.
static func local_address() -> String:
	var best := ""
	for a: String in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		if a.begins_with("192.168.") or a.begins_with("10."):
			return a
		if a.begins_with("172.") or best == "":
			best = a
	return best if best != "" else "127.0.0.1"


func join_code() -> String:
	return encode_code(local_address(), _port)


# --------------------------------------------------------------------------
# handshake

@rpc("any_peer", "reliable")
func _hello(p: Variant, proto: int) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if proto != PROTOCOL:
		_rejected.rpc_id(id, "Version mismatch: update the game")
		return
	if peers.size() >= MAX_PLAYERS - 1:
		_rejected.rpc_id(id, "The world is full")
		return
	peers[id] = _sanitize(p)
	var w: Dictionary = Campaign.world
	_welcome.rpc_id(id, region_id, float(w.hour), int(w.day), public_roster())
	_roster.rpc(public_roster())
	if world:
		world.call(&"toast", "%s joined" % peers[id].name)
	peers_changed.emit()


@rpc("authority", "reliable")
func _welcome(region: String, hour: float, day: int, roster: Dictionary) -> void:
	region_id = region
	_apply_roster(roster)
	Campaign.world.hour = hour
	Campaign.world.day = day
	_set_status("In %s's world" % str(roster.get(1, {}).get("name", "the host")))
	if world and str(world.get(&"region_id")) == region:
		if PropSync.current:
			PropSync.current.resync()   # the host's props may have moved meanwhile
		return   # a reconnect into the region we are already in
	session_started.emit(false)
	_load_land(region)


@rpc("authority", "reliable")
func _rejected(reason: String) -> void:
	last_error = reason
	leave(reason)


@rpc("authority", "reliable")
func _roster(roster: Dictionary) -> void:
	_apply_roster(roster)


func _apply_roster(roster: Dictionary) -> void:
	var me := multiplayer.get_unique_id()
	for id: int in peers.keys():
		if not roster.has(id):
			peers.erase(id)
			if world:
				world.call(&"remove_remote", id)
	for id: int in roster:
		if id == me:
			continue
		var keep: Dictionary = peers.get(id, _sanitize({}))
		var r: Dictionary = roster[id]
		keep.name = clean_name(str(r.get("name", "")))
		keep.level = clampi(int(r.get("level", 1)), 1, 99)
		keep.outfit = clampi(int(r.get("outfit", 0)), 0, 3)
		keep.side = clean_side(r.get("side", ""))
		keep.person = PersonLook.clean(r.get("person", ""))
		peers[id] = keep
	peers_changed.emit()


# --------------------------------------------------------------------------
# the host's region and clock

## The host moves the session to another land: by waystone (`at` INF,
## the others step out of the same waystone) or over a border (`at` is
## where the host crossed, on the continent; the others arrive beside it).
func go_region(id: String, at := Vector3.INF) -> void:
	region_id = id
	if is_host():
		_go_region.rpc(id, at)


@rpc("authority", "reliable")
func _go_region(id: String, at: Vector3) -> void:
	Region.arrive_from = region_id if not at.is_finite() else ""
	if at.is_finite():
		Region.arrive_at = at + Vector3(1.5, 0, 1.5)
	region_id = id
	_load_land(id)


## Opens the scene for a land: the Rojan map, or a region of the story.
func _load_land(id: String) -> void:
	if id == ROJAN:
		SceneLoader.go(Rojan.SCENE_PATH)
		return
	Region.region_override = id
	SceneLoader.go(Region.SCENE_PATH)


@rpc("authority", "reliable")
func _clock(hour: float, day: int, weather: String, objective: String) -> void:
	if world:
		world.call(&"on_clock", hour, day, weather, objective.left(160))


# --------------------------------------------------------------------------
# players

## Long jumps (fast travel, respawn) made by our own player: sent with
## every state, so the host's MoveGuard knows a jump was announced even if
## packets are lost (MoveGuard.warp).
var warps := 0


func send_state(pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, health: float, region: String) -> void:
	_state.rpc(pos, yaw, speed, grounded, vy, health, region, warps)


@rpc("any_peer", "unreliable_ordered")
func _state(pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, health: float, region: String, warp_count := 0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) and id != 1:
		return
	if not peers.has(id):
		peers[id] = _sanitize({"name": "Host"})
	var p: Dictionary = peers[id]
	if not MoveGuard.sane(pos):
		return
	if is_host():
		if warp_count != int(p.get("warps", 0)):
			p.warps = warp_count
			move_guard.warp(id, Time.get_ticks_msec() / 1000.0)
		var sat: Variant = world.call(&"seat_of", id) if world and world.has_method(&"seat_of") else Vector3.INF
		if sat != Vector3.INF:
			move_guard.place(id, sat, Time.get_ticks_msec() / 1000.0, region)
			pos = sat          # a passenger is where the vehicle is
		pos = move_guard.accept(id, pos, Time.get_ticks_msec() / 1000.0, str(p.get("ride_phase", "")) != "", region)
		if pos == Vector3.INF:
			return
		# TD1: the host's health, not the report, is what counts
		var told := health
		health = health_ledger.report(id, health, Time.get_ticks_msec() / 1000.0)
		if is_finite(told) and told > health + 0.02:
			_correct_health(id, health)
	p.pos = pos
	p.yaw = yaw
	p.health = clampf(health, 0.0, 1.0)
	p.region = region
	if world:
		world.call(&"on_state", id, pos, yaw, speed, grounded, vy, p.health, region)


## Our bonded mount, as our own device moves it (like our position): what
## it is, where, its pose and clip, and the saddle phase ("" = not riding).
## An empty species: no mount with us.
func send_mount(species: String, ride_phase: String, pos: Vector3, yaw: float, pitch: float, roll: float, key: String) -> void:
	_mount.rpc(species, ride_phase, pos, yaw, pitch, roll, key)


const MOUNT_PHASES := ["", "ground", "takeoff", "air", "landing", "leap", "sea", "deep", "breach", "drive"]
const MOUNT_KEYS := ["", "idle", "idle_b", "move", "run", "glide", "walk", "leap", "attack", "eat"]
const MOUNT_REACH := 80.0   # from the sender's own reported position


@rpc("any_peer", "unreliable_ordered")
func _mount(species: String, ride_phase: String, pos: Vector3, yaw: float, pitch: float, roll: float, key: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) and id != 1:
		return
	# on the Rojan map its own rides (F47); in the story a bonded creature
	if species != "" and region_id == ROJAN:
		if not RemoteRide.fits(species, ride_phase):
			return
	elif species != "" and (not Creature.SPECIES.has(species) or not Creature.SPECIES[species].has("ride") or ride_phase == "drive"):
		return
	if not MOUNT_PHASES.has(ride_phase) or not MOUNT_KEYS.has(key):
		return
	if not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)):
		return
	var known: Variant = peers.get(id, {}).get("pos")
	if species != "" and known is Vector3 and (known as Vector3).distance_to(pos) > MOUNT_REACH:
		return   # nowhere near its rider: not believed
	if peers.has(id):
		peers[id].ride_phase = ride_phase if species != "" else ""
	if world:
		world.call(&"on_mount", id, species, ride_phase, pos, wrapf(yaw, -PI, PI),
			clampf(pitch, -1.2, 1.2), clampf(roll, -1.0, 1.0), key)


func send_action(anim: StringName, speed: float) -> void:
	_action.rpc(anim, speed)


@rpc("any_peer", "reliable")
func _action(anim: StringName, speed: float) -> void:
	if is_host() and anim == &"Roll" and peers.has(multiplayer.get_remote_sender_id()):
		health_ledger.rolled(multiplayer.get_remote_sender_id(), Time.get_ticks_msec() / 1000.0)
	if world:
		world.call(&"on_action", multiplayer.get_remote_sender_id(), anim, clampf(speed, 0.1, 4.0))


# --------------------------------------------------------------------------
# enemies (host authoritative)

func send_enemies(snap: Array) -> void:
	_enemies.rpc(snap)


@rpc("authority", "unreliable_ordered")
func _enemies(snap: Array) -> void:
	if world:
		world.call(&"on_enemies", snap)


func send_enemy_action(id: int, anim: StringName, speed: float) -> void:
	_enemy_action.rpc(id, anim, speed)


@rpc("authority", "reliable")
func _enemy_action(id: int, anim: StringName, speed: float) -> void:
	if world:
		world.call(&"on_enemy_action", id, anim, speed)


func send_bolt(from: Vector3, vel: Vector3, color: Color) -> void:
	_bolt.rpc(from, vel, color)


@rpc("authority", "unreliable")
func _bolt(from: Vector3, vel: Vector3, color: Color) -> void:
	if world:
		world.call(&"on_bolt", from, vel, color)


## Client: asks the host to apply one of this player's blows.
func request_hit(enemy_id: int, amount: float, kind: int, point: Vector3) -> void:
	_request_hit.rpc_id(1, enemy_id, amount, kind, point)


## Client: asks the host to apply one of this player's shots (Phase 4).
func request_shot(enemy_id: int, amount: float, point: Vector3) -> void:
	_request_shot.rpc_id(1, enemy_id, amount, point)


## Guns that can reach the story's co-op. Rojan's are checked one by one,
## each by its own numbers (gun_cap, gun_rate).
const STORY_GUNS := ["sidearm", "rifle"]


## Shots a second the host accepts from one peer in the story: its fastest
## gun's rate, with room for timing.
static func shots_per_second() -> int:
	var fastest := 1.0
	for k: String in STORY_GUNS:
		fastest = minf(fastest, float(Firearm.KINDS[k].interval))
	return ceili(1.0 / fastest) + 1


@rpc("any_peer", "reliable")
func _request_shot(enemy_id: int, amount: float, point: Vector3) -> void:
	if not is_host() or world == null:
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id):
		return
	var p: Dictionary = peers[id]
	var now := Time.get_ticks_msec()
	if not p.has("shots"):
		p.shots = []
	var shots: Array = p.shots
	while not shots.is_empty() and now - int(shots[0]) > 1000:
		shots.pop_front()
	if shots.size() >= shots_per_second():
		return
	shots.append(now)
	var cap := 0.0
	for k: String in STORY_GUNS:
		cap = maxf(cap, float(Firearm.KINDS[k].damage))
	world.call(&"apply_remote_shot", id, enemy_id, clampf(amount, 0.0, cap * 2.0), point)


## The damage ceiling for one blow from a player of this level: generous
## enough for crits, charged heavies and gear, far below a cheat's 1e9.
static func hit_cap(level: int, kind: int) -> float:
	return (40.0 + 14.0 * clampi(level, 1, 99)) * (2.2 if kind == Hit.Kind.HEAVY else 1.4)


@rpc("any_peer", "reliable")
func _request_hit(enemy_id: int, amount: float, kind: int, point: Vector3) -> void:
	if not is_host() or world == null:
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id):
		return
	var p: Dictionary = peers[id]
	# rate limit: at most HITS_PER_SECOND blows in any second
	var now := Time.get_ticks_msec()
	var hits: Array = p.hits
	while not hits.is_empty() and now - int(hits[0]) > 1000:
		hits.pop_front()
	if hits.size() >= HITS_PER_SECOND:
		return
	hits.append(now)
	world.call(&"apply_remote_hit", id, enemy_id, clampf(amount, 0.0, hit_cap(int(p.level), kind)),
		clampi(kind, 0, Hit.Kind.size() - 1), point, HIT_RANGE)


## Host: an enemy struck a remote player; the owner applies it (so its own
## dodge frames and guard still count).
func send_damage(id: int, amount: float, kind: int, knock: Vector3, point: Vector3) -> void:
	if is_host() and peers.has(id):
		health_ledger.sent(id, amount, int(peers[id].get("level", 1)), Time.get_ticks_msec() / 1000.0)
	_damage.rpc_id(id, amount, kind, knock, point)


## Host → a friend whose report ran ahead of the host's record (TD1):
## their health is this. At most twice a second per friend.
func _correct_health(id: int, frac: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_health_fix_at.get(id, -10.0)) < 0.5:
		return
	_health_fix_at[id] = now
	_health_fix.rpc_id(id, frac)


@rpc("authority", "reliable")
func _health_fix(frac: float) -> void:
	if world and world.has_method(&"on_health_fix") and is_finite(frac):
		world.call(&"on_health_fix", clampf(frac, 0.0, 1.0))


@rpc("authority", "reliable")
func _damage(amount: float, kind: int, knock: Vector3, point: Vector3) -> void:
	if world:
		world.call(&"on_damage", amount, kind, knock, point)


func send_kill_reward(id: int, archetype: String, xp: int, area: String) -> void:
	_kill_reward.rpc_id(id, archetype, xp, area)


@rpc("authority", "reliable")
func _kill_reward(archetype: String, xp: int, area: String) -> void:
	if world:
		world.call(&"on_kill_reward", archetype, clampi(xp, 0, 5000), area)


# --------------------------------------------------------------------------
# shared props (PropSync): the host owns them, clients ask

## Client → host: the whole prop set of `land`, please. Asked again until
## it comes (PropSync._ask_roster).
func request_props(land: String) -> void:
	_request_props.rpc_id(1, land)


@rpc("any_peer", "reliable")
func _request_props(land: String) -> void:
	if not is_host() or PropSync.current == null:
		return
	var ps := PropSync.current
	# only the land the host is in, and only once all of it is placed
	if land != ps.land or not ps.placed:
		return
	var id := multiplayer.get_remote_sender_id()
	if peers.has(id):
		_prop_roster.rpc_id(id, ps.land, ps.roster())


@rpc("authority", "reliable")
func _prop_roster(land: String, list: Array) -> void:
	if PropSync.current and is_client():
		PropSync.current.on_roster(land, list)


## Client → host: use / drop / throw / push / hit a prop. The host checks
## it (PropSync.apply_request).
func request_prop(id: int, action: StringName, v: Vector3, f: float) -> void:
	_request_prop.rpc_id(1, id, action, v, f)


@rpc("any_peer", "reliable")
func _request_prop(id: int, action: StringName, v: Vector3, f: float) -> void:
	if not is_host() or PropSync.current == null:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not peers.has(peer) or not (action in [&"use", &"drop", &"throw", &"push", &"hit"]):
		return
	if not (is_finite(f) and is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
		return
	PropSync.current.apply_request(peer, id, action, v, f)


## Host → everyone: props that moved since the last snapshot.
func send_props(land: String, list: Array) -> void:
	_props.rpc(land, list)


@rpc("authority", "unreliable_ordered")
func _props(land: String, list: Array) -> void:
	if PropSync.current and is_client():
		PropSync.current.on_snapshot(land, list)


## Host → everyone: a prop broke or a cache opened.
func send_prop_event(land: String, id: int, ev: StringName, v: Vector3) -> void:
	_prop_event.rpc(land, id, ev, v)


@rpc("authority", "reliable")
func _prop_event(land: String, id: int, ev: StringName, v: Vector3) -> void:
	if PropSync.current and is_client():
		PropSync.current.on_event(land, id, ev, v)


## Host → the one player who opened a cache: what was in it.
func send_prop_loot(id: int, item: Dictionary) -> void:
	_prop_loot.rpc_id(id, item)


@rpc("authority", "reliable")
func _prop_loot(item: Dictionary) -> void:
	if PropSync.current and is_client():
		PropSync.current.grant_loot(item)



# --------------------------------------------------------------------------
# creatures (NetWorld): the host runs them, clients draw puppets

func send_creatures(snap: Array) -> void:
	_creatures.rpc(snap)


@rpc("authority", "unreliable_ordered")
func _creatures(snap: Array) -> void:
	if world and is_client():
		world.call(&"on_creatures", snap)


func request_creature_hit(id: int, amount: float, kind: int, point: Vector3) -> void:
	_request_creature_hit.rpc_id(1, id, amount, kind, point)


## Same checks as an enemy blow: rate, size, range.
@rpc("any_peer", "reliable")
func _request_creature_hit(id: int, amount: float, kind: int, point: Vector3) -> void:
	if not is_host() or world == null:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not peers.has(peer):
		return
	var p: Dictionary = peers[peer]
	var now := Time.get_ticks_msec()
	var hits: Array = p.hits
	while not hits.is_empty() and now - int(hits[0]) > 1000:
		hits.pop_front()
	if hits.size() >= HITS_PER_SECOND:
		return
	hits.append(now)
	world.call(&"apply_creature_hit", peer, id, clampf(amount, 0.0, hit_cap(int(p.level), kind)),
		clampi(kind, 0, Hit.Kind.size() - 1), point, HIT_RANGE)


# --------------------------------------------------------------------------
# fire and the elements (Elements): the host runs them, clients draw them

## Peers that asked for the whole fire state before the host's was ready.
var elements_wanted := {}


## Client → host: light the ground at `p` (land XZ) with `power`.
func request_ignite(p: Vector2, power: float) -> void:
	_request_ignite.rpc_id(1, p, power)


## Rate limited, power clamped, and only near the one asking.
@rpc("any_peer", "reliable")
func _request_ignite(p: Vector2, power: float) -> void:
	if not is_host() or world == null:
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) or not (is_finite(p.x) and is_finite(p.y) and is_finite(power)):
		return
	var now := Time.get_ticks_msec()
	var ig: Array = peers[id].ignites
	while not ig.is_empty() and now - int(ig[0]) > 1000:
		ig.pop_front()
	if ig.size() >= IGNITES_PER_SECOND:
		return
	ig.append(now)
	world.call(&"apply_remote_ignite", id, p, clampf(power, 0.0, 3.0), IGNITE_RANGE)


## Client → host: the whole fire state, please (on arrival).
func request_elements() -> void:
	_request_elements.rpc_id(1)


@rpc("any_peer", "reliable")
func _request_elements() -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if peers.has(id):
		elements_wanted[id] = true    # NetWorld sends it once the host's grid is ready


## Host → one peer (`to` > 0) or everyone: the fire grid (Elements.net_delta / net_full).
func send_elements(to: int, land: String, pk: Array) -> void:
	if to > 0:
		_elements.rpc_id(to, land, pk[0], pk[1], pk[2])
	else:
		_elements.rpc(land, pk[0], pk[1], pk[2])


@rpc("authority", "reliable")
func _elements(land: String, rows: PackedByteArray, raw: int, fires: PackedByteArray) -> void:
	if is_client() and Elements.current and is_instance_valid(Elements.current):
		Elements.current.net_apply(land, rows, raw, fires)


# --------------------------------------------------------------------------
# Rojan (docs/ROJAN.md, Stage 4): the host's soldiers, and shots checked
# gun by gun

## Host: every soldier's state, in the order RojanForces built them.
func send_soldiers(snap: PackedFloat32Array) -> void:
	_soldiers.rpc(snap)


@rpc("authority", "unreliable_ordered")
func _soldiers(snap: PackedFloat32Array) -> void:
	if world and world.has_method(&"on_soldiers"):
		world.call(&"on_soldiers", snap)


## Host: a soldier fired a round (drawn by the clients).
func send_soldier_shot(index: int, from: Vector3, to: Vector3) -> void:
	_soldier_shot.rpc(index, from, to)


@rpc("authority", "unreliable")
func _soldier_shot(index: int, from: Vector3, to: Vector3) -> void:
	if world and world.has_method(&"on_soldier_shot"):
		world.call(&"on_soldier_shot", index, from, to)


## Client: one of this player's rounds hit `target`: a soldier's index
## (0 and up) or another player (minus their peer id).
func request_gun_shot(target: int, gun: String, amount: float, point: Vector3) -> void:
	_request_gun_shot.rpc_id(1, target, gun, amount, point)


## How much one round of `gun` may do at most: its full damage, times its
## head-shot factor, with half again for buffs and rounding.
static func gun_cap(gun: String) -> float:
	if not Firearm.KINDS.has(gun):
		return 0.0
	var k: Dictionary = Firearm.KINDS[gun]
	return float(k.damage) * float(k.get("head", 1.0)) * 1.5


## Rounds of `gun` a second the host accepts from one player: its own
## rate, with one to spare for timing.
static func gun_rate(gun: String) -> int:
	if not Firearm.KINDS.has(gun):
		return 0
	return ceili(1.0 / float(Firearm.KINDS[gun].interval)) + 1


## Whether a round of `gun` from `from` could have reached `point`: inside
## the gun's own range, with a few metres for movement between packets.
static func gun_reaches(gun: String, from: Vector3, point: Vector3) -> bool:
	if not Firearm.KINDS.has(gun) or not from.is_finite() or not point.is_finite():
		return false
	return from.distance_to(point) <= float(Firearm.KINDS[gun].range) + 6.0


@rpc("any_peer", "reliable")
func _request_gun_shot(target: int, gun: String, amount: float, point: Vector3) -> void:
	if not is_host() or world == null or not world.has_method(&"apply_gun_shot"):
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) or not Firearm.KINDS.has(gun):
		return
	var p: Dictionary = peers[id]
	var now := Time.get_ticks_msec()
	if not p.has("gun_shots"):
		p.gun_shots = []
	var shots: Array = p.gun_shots
	while not shots.is_empty() and now - int(shots[0]) > 1000:
		shots.pop_front()
	if shots.size() >= gun_rate(gun):
		return
	if not gun_reaches(gun, p.get("pos", Vector3.INF), point):
		return
	# no more rounds than the magazine holds between reloads (TD2)
	if not shot_guard.allow(id, gun, now / 1000.0):
		return
	shots.append(now)
	world.call(&"apply_gun_shot", id, target, gun, clampf(amount, 0.0, gun_cap(gun)), point)


## A grenade in the air, for the picture (Rojan): `who` threw it, a
## soldier's index (0 and up) or a player (minus their peer id). What the
## blast does stays with the host. `but` is the client that has it already.
func send_grenade(who: int, from: Vector3, vel: Vector3, but := 0) -> void:
	for id: int in peers:
		if id != but:
			_grenade.rpc_id(id, who, from, vel)


@rpc("authority", "reliable")
func _grenade(who: int, from: Vector3, vel: Vector3) -> void:
	if world and world.has_method(&"on_grenade") and from.is_finite() and vel.is_finite():
		world.call(&"on_grenade", who, from, vel.limit_length(Grenade.MAX_SPEED))


## Client: this player's grenade has left the hand.
func request_grenade(from: Vector3, vel: Vector3) -> void:
	_request_grenade.rpc_id(1, from, vel)


const GRENADE_HAND := 5.0      # metres from where the host last saw them


@rpc("any_peer", "reliable")
func _request_grenade(from: Vector3, vel: Vector3) -> void:
	if not is_host() or world == null or not world.has_method(&"apply_grenade"):
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) or not from.is_finite() or not vel.is_finite():
		return
	var p: Dictionary = peers[id]
	if from.distance_to(p.get("pos", Vector3.INF)) > GRENADE_HAND:
		return
	if not grenade_allowed(p, Time.get_ticks_msec() / 1000.0):
		return
	world.call(&"apply_grenade", id, from, vel.limit_length(Grenade.MAX_SPEED))


## No more grenades than a player carries and is given back (RojanGrenades),
## no faster than an arm throws. Counts the one asked for.
static func grenade_allowed(p: Dictionary, now: float) -> bool:
	var last := float(p.get("grenade_at", -INF))
	var got := float(RojanGrenades.CARRIED) if last == -INF \
			else minf(RojanGrenades.CARRIED, float(p.grenades) + (now - last) / RojanGrenades.REFILL)
	p.grenades = got
	if last != -INF:
		p.grenade_at = now
	if got < 0.95 or now - float(p.get("grenade_thrown", -INF)) < RifleHold.TOSS_TIME * 0.8:
		return false
	p.grenades = got - 1.0
	p.grenade_at = now
	p.grenade_thrown = now
	return true


# --------------------------------------------------------------------------
# riding along in a friend's vehicle on Rojan (the host gives the seats)

const SEAT_ASKS_PER_SECOND := 4


## Host: who sits where, to everyone (SeatTable.pack).
func send_seats(packed: PackedInt32Array) -> void:
	_seats.rpc(packed)


@rpc("authority", "reliable")
func _seats(packed: PackedInt32Array) -> void:
	if world and world.has_method(&"on_seats"):
		world.call(&"on_seats", packed)


## Client: a seat beside `driver`, please; 0 to get out.
func request_seat(driver: int) -> void:
	_request_seat.rpc_id(1, driver)


@rpc("any_peer", "reliable")
func _request_seat(driver: int) -> void:
	if not is_host() or world == null or not world.has_method(&"apply_seat"):
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) or not (driver == 0 or driver == 1 or peers.has(driver)):
		return
	if not _asked_slowly(peers[id], "seat_asks", SEAT_ASKS_PER_SECOND):
		return
	world.call(&"apply_seat", id, driver)


## No more than `most` asks of a kind in a second.
static func _asked_slowly(p: Dictionary, key: String, most: int) -> bool:
	var now := Time.get_ticks_msec()
	var asks: Array = p.get_or_add(key, [])
	while not asks.is_empty() and now - int(asks[0]) > 1000:
		asks.pop_front()
	if asks.size() >= most:
		return false
	asks.append(now)
	return true


# --------------------------------------------------------------------------
# Rojan's missions (the host keeps them)

const MISSION_ASKS := ["start", "talk", "take"]
const MISSION_ASKS_PER_SECOND := 4


## Host: where the missions stand, to everyone.
func send_mission(d: Dictionary) -> void:
	_mission.rpc(d)


@rpc("authority", "reliable")
func _mission(d: Dictionary) -> void:
	if world and world.has_method(&"on_mission"):
		world.call(&"on_mission", d)


## Client: this player has done what a mission waits for.
func request_mission(kind: String, what: String) -> void:
	_request_mission.rpc_id(1, kind, what)


@rpc("any_peer", "reliable")
func _request_mission(kind: String, what: String) -> void:
	if not is_host() or world == null or not world.has_method(&"apply_mission"):
		return
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id) or not MISSION_ASKS.has(kind) or what.length() > 40:
		return
	if not _asked_slowly(peers[id], "mission_asks", MISSION_ASKS_PER_SECOND):
		return
	world.call(&"apply_mission", id, kind, what)


# --------------------------------------------------------------------------
# Rojan together (F74): marks on the map, the land, the race. The host hears
# what friends ask for and tells everyone how things stand.

const MARK_ASKS_PER_SECOND := 3
const LAND_ASKS_PER_SECOND := 5
const RACE_ASKS_PER_SECOND := 2


## Client: our mark on the map, for our own side; `on` false takes it away.
func request_mark(at: Vector2, on: bool) -> void:
	_request_mark.rpc_id(1, at if on else Vector2.ZERO, on)


@rpc("any_peer", "reliable")
func _request_mark(at: Vector2, on: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _may_ask(id, &"apply_mark", "mark_asks", MARK_ASKS_PER_SECOND) or not RojanMarks.on_map(at):
		return
	world.call(&"apply_mark", id, at, on)


## Host: the marks of `to`'s side, whose each is and where.
func send_marks(to: int, who: PackedInt32Array, at: PackedVector2Array) -> void:
	_marks.rpc_id(to, who, at)


@rpc("authority", "reliable")
func _marks(who: PackedInt32Array, at: PackedVector2Array) -> void:
	if world and world.has_method(&"on_marks"):
		world.call(&"on_marks", who, at)


## Client: a deed on the host's land (HomesteadActs), our `number`th.
func request_land(number: int, deed: String, given: Array) -> void:
	_request_land.rpc_id(1, number, deed, given)


@rpc("any_peer", "reliable")
func _request_land(number: int, deed: String, given: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if deed.length() > 12 or given.size() > 5 or not _may_ask(id, &"apply_land", "land_asks", LAND_ASKS_PER_SECOND):
		return
	world.call(&"apply_land", id, number, deed, given)


## Host: its land as it stands, and the last of `to`'s deeds it heard.
func send_land(to: int, answered: int, d: Dictionary) -> void:
	_land.rpc_id(to, answered, d)


@rpc("authority", "reliable")
func _land(answered: int, d: Dictionary) -> void:
	if world and world.has_method(&"on_land"):
		world.call(&"on_land", answered, d)


## Client: we will ride in the race.
func request_race() -> void:
	_request_race.rpc_id(1)


@rpc("any_peer", "reliable")
func _request_race() -> void:
	var id := multiplayer.get_remote_sender_id()
	if _may_ask(id, &"apply_race", "race_asks", RACE_ASKS_PER_SECOND):
		world.call(&"apply_race", id)


## Host: how the race stands (RaceParty.pack), ten times a second while it lasts.
func send_race(who: PackedInt32Array, nums: PackedFloat32Array) -> void:
	_race.rpc(who, nums)


@rpc("authority", "unreliable_ordered")
func _race(who: PackedInt32Array, nums: PackedFloat32Array) -> void:
	if world and world.has_method(&"on_race"):
		world.call(&"on_race", who, nums)


## Host: something about the race for one friend (RaceParty.WORDS).
func send_race_word(to: int, word: int, place := 0, seconds := 0.0) -> void:
	_race_word.rpc_id(to, word, place, seconds)


@rpc("authority", "reliable")
func _race_word(word: int, place: int, seconds: float) -> void:
	if world and world.has_method(&"on_race_word"):
		world.call(&"on_race_word", word, place, seconds)


## Host: whether to listen to `id` at all: somebody in the session, about a
## thing this map has, not more often than people do.
func _may_ask(id: int, about: StringName, key: String, most: int) -> bool:
	return is_host() and world != null and world.has_method(about) and peers.has(id) and _asked_slowly(peers[id], key, most)
