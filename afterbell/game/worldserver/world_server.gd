class_name WorldServer
extends ServiceServer
## PROTOTYPE: keeps one region of the world with no player of its own. Not
## joined to the game yet: co-op still runs through Net and a hosting player.
##
## - A player reports steps; the server decides where they are: never faster
##   than FASTEST, never under the ground or far above it, never outside the
##   region by more than a border's width. A step it refuses is answered with
##   where they really stand.
## - Each player hears only of those near them: within NEAR ten times a
##   second, within FAR twice a second, beyond that nothing at all, so nobody
##   can learn where a distant player is.
## - Past the border the player is sealed a ticket (WorldTicket) and told
##   which server keeps the next region.
## - Places are saved every SAVE_EVERY seconds and when someone leaves: a
##   server killed outright loses at most that much walking.
##
## Not here yet: riding, fighting, soldiers, wildlife, houses and walls, and
## seeing players on the other side of a border (docs/claude/WORLD_CLANS_PLAN.md).

const PROTOCOL := 2                      ## 2: encrypted
const PORT := 24731
const SALT := "null-methology world 1 "

const FASTEST := 9.0                     ## m/s on foot: a sprint is 7.2
const SAVED_UP := 1.0                    ## seconds of it held while packets are late
const FALLING := 60.0                    ## m/s up or down
const UNDER := 1.5                       ## m below the ground a step may be
const OVER := 25.0                       ## m above it: a roof, a rock, a jump
const NEAR := 160.0
const FAR := 480.0
const CELL := 160.0
const SNAPS := 10.0                      ## a second
const FAR_EACH := 5                      ## every so many snapshots
const BORDER := 24.0                     ## m past the edge before someone is handed on
const SAVE_EVERY := 10.0

var region := ""
var store: WorldStore
var next_doors := {}                     ## region -> [address, port]
var begin_by_border := false             ## the smoke: new players start 30 m from the border
var counts := {"steps": 0, "refused": 0, "arrived": 0, "handed on": 0, "tickets refused": 0}
var slowest := 0.0                       ## ms of the longest round of snapshots

var _land: RojanTerrain
var _secret := PackedByteArray()
var _who := {}                           ## peer -> {id, name, eid, pos, yaw, speed, flags, bank, at, n, trip, known, going, saved}
var _next_eid := 1
var _snap := 0
var _snap_t := 0.0
var _save_t := 0.0


func start(p_region: String, p_port := PORT, folder := "user://world/server", secret_path := "") -> Error:
	if not WorldAtlas.REGIONS.has(p_region):
		return ERR_INVALID_PARAMETER
	region = p_region
	_secret = WorldTicket.secret(secret_path) if secret_path != "" else _crypto.generate_random_bytes(32)
	store = WorldStore.new()
	if _secret.is_empty() or not store.open(folder):
		return ERR_FILE_CORRUPT
	_land = RojanTerrain.new()
	var err := listen(p_port, secret_path.get_base_dir() if secret_path != "" else "")   # one certificate for all its regions
	if err != OK:
		stop()
		return err
	_api.peer_packet.connect(_step)
	return OK


func stop() -> void:
	super.stop()
	if store:
		store.close()
	store = null


func protocol() -> int:
	return PROTOCOL


func salt() -> String:
	return SALT


func _now() -> float:
	return Time.get_unix_time_from_system()


# --- coming and going -------------------------------------------------------------

## Signing in only says who they are; "arrive" puts them in the world.
func _answer(peer: int, p: Dictionary, what: String, a: Dictionary) -> Dictionary:
	match what:
		"arrive":
			return _arrive(peer, p, a)
	return {"ok": false, "why": "The server does not know that question"}


func _arrive(peer: int, p: Dictionary, a: Dictionary) -> Dictionary:
	if _who.has(peer):
		return {"ok": false, "why": "Already here"}
	for other: int in _who.keys():
		if _who[other].id == p.id:
			_drop(other)                 # the same player again: the old line is dead
	var had: Dictionary = store.players.get(p.id, {})
	var trip := int(had.get("trip", 0))
	var pos := Vector3.INF
	var t := {}
	if a.has("ticket"):
		t = WorldTicket.open(a.ticket, _secret, p.id, region, _now())
		if t.is_empty():
			counts["tickets refused"] += 1
			return {"ok": false, "why": "That crossing no longer holds"}
		if int(t.trip) < trip or (int(t.trip) == trip and had.get("region") == region):
			t = {}                       # used before: what we know ourselves is newer
	if not t.is_empty():
		trip = int(t.trip)
		pos = _at(t.pos)
	elif had.get("region", region) != region:
		if not ServiceLink.yes(a.get("back")):
			return {"ok": true, "elsewhere": _hand_on(p.id, had.pos, had.region, trip)}
		trip += 1                        # the next server never took them: ours again
		pos = _at(had.pos)
	elif had.has("pos"):
		pos = _at(had.pos)
	if not pos.is_finite() or WorldAtlas.beyond(Vector2(pos.x, pos.z), region) > BORDER * 2.0:
		var spawns: Array = WorldAtlas.REGIONS[region].spawns
		pos = _land.place_point(spawns[absi(hash(p.id)) % spawns.size()]) + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		if begin_by_border:
			pos = Vector3(-30.0 if region == "rojan_west" else 30.0, 0, randf_range(200, 380))
	pos.y = maxf(pos.y, _land.height(pos.x, pos.z))
	var w := {"id": p.id, "name": p.name, "eid": _next_eid, "pos": pos, "yaw": 0.0, "speed": 0.0, "flags": WorldPackets.ON_GROUND,
		"bank": FASTEST * SAVED_UP, "at": _seconds(), "n": 0, "trip": trip, "known": {}, "going": false, "saved": Vector3.INF}
	_next_eid = _next_eid % 65535 + 1
	if not store.commit([["p", p.id, _row(w, region)]]):
		return {"ok": false, "why": "The server could not save that"}
	_who[peer] = w
	counts.arrived += 1
	return {"ok": true, "region": region, "pos": [pos.x, pos.y, pos.z], "eid": w.eid}


## A saved place, or INF for a row that does not hold one.
static func _at(v: Variant) -> Vector3:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != 3:
		return Vector3.INF
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


func _row(w: Dictionary, where: String) -> Dictionary:
	return {"name": w.name, "region": where, "pos": [snappedf(w.pos.x, 0.01), snappedf(w.pos.y, 0.01), snappedf(w.pos.z, 0.01)], "trip": w.trip, "seen": int(_now())}


func _hand_on(id: String, pos: Array, to: String, trip: int) -> Dictionary:
	var door: Array = next_doors.get(to, ["", 0])
	return {"region": to, "address": door[0], "port": door[1],
		"ticket": WorldTicket.seal({"id": id, "to": to, "pos": pos, "trip": trip, "until": _now() + WorldTicket.HOLDS}, _secret)}


func _left(peer: int) -> void:
	var w: Dictionary = _who.get(peer, {})
	_who.erase(peer)
	if not w.is_empty() and not w.going and store:
		store.commit([["p", w.id, _row(w, region)]])


# --- steps ------------------------------------------------------------------------

func _step(peer: int, raw: PackedByteArray) -> void:
	var w: Dictionary = _who.get(peer, {})
	if w.is_empty() or w.going:
		return
	var s := WorldPackets.read_up(raw)
	if s.is_empty() or not WorldPackets.after(s.n, w.n):
		return
	counts.steps += 1
	var t := _seconds()
	var dt := t - float(w.at)
	w.at = t
	w.bank = minf(FASTEST * SAVED_UP, float(w.bank) + dt * FASTEST)
	w.n = s.n
	var to: Vector3 = s.pos
	var flat := Vector2(to.x - w.pos.x, to.z - w.pos.z).length()
	if not _may_stand(to) or flat > w.bank + 0.05 or absf(to.y - w.pos.y) > FALLING * clampf(dt, 0.1, 1.0) + flat * 2.0:
		counts.refused += 1
		link.tell(peer, "stand", {"pos": [w.pos.x, w.pos.y, w.pos.z], "n": s.n})
		return
	w.bank = maxf(0.0, w.bank - flat)
	w.pos = to
	w.yaw = s.yaw
	w.speed = minf(s.speed, FASTEST)
	w.flags = s.flags
	if WorldAtlas.beyond(Vector2(to.x, to.z), region) > BORDER:
		_cross(peer, w)


func _may_stand(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	if not _land.inside(at, 8.0) or WorldAtlas.beyond(at, region) > BORDER * 2.0:
		return false
	var h := _land.height(p.x, p.z)
	return p.y > h - UNDER and p.y < h + OVER


func _cross(peer: int, w: Dictionary) -> void:
	var to := WorldAtlas.region_at(Vector2(w.pos.x, w.pos.z))
	if not next_doors.has(to) or not to in WorldAtlas.REGIONS[region].neighbours:
		return                           # nobody keeps it: the border holds them (_may_stand)
	w.trip += 1
	var row := _row(w, to)
	if not store.commit([["p", w.id, row]]):
		return
	w.going = true
	w.at = _seconds()
	counts["handed on"] += 1
	link.tell(peer, "cross", _hand_on(w.id, row.pos, to, w.trip))


# --- who sees whom ------------------------------------------------------------------

func _process(delta: float) -> void:
	super._process(delta)
	if store == null:
		return
	_snap_t += delta
	if _snap_t >= 1.0 / SNAPS:
		_snap_t = fmod(_snap_t, 1.0 / SNAPS)
		var began := Time.get_ticks_usec()
		_snapshots()
		slowest = maxf(slowest, (Time.get_ticks_usec() - began) / 1000.0)
	_save_t += delta
	if _save_t >= SAVE_EVERY:
		_save_t = 0.0
		save()


func save() -> void:
	for peer: int in _who.keys():        # told to cross, and still holding the line
		if _who[peer].going and _seconds() - float(_who[peer].at) > WorldTicket.HOLDS:
			_drop(peer)
	var rows: Array = []
	for w: Dictionary in _who.values():
		if not w.going and w.pos != w.saved:
			w.saved = w.pos
			rows.append(["p", w.id, _row(w, region)])
	if not rows.is_empty():
		store.commit(rows)


func _snapshots() -> void:
	_snap += 1
	var cells := {}
	for peer: int in _who:
		if not _who[peer].going:
			(cells.get_or_add(Vector2i((Vector2(_who[peer].pos.x, _who[peer].pos.z) / CELL).floor()), []) as Array).append(_who[peer])
	var far_turn := _snap % FAR_EACH == 0
	for peer: int in _who:
		var w: Dictionary = _who[peer]
		if w.going:
			continue
		var seen := near(w, cells, FAR if far_turn else NEAR)
		if seen.is_empty() and not far_turn:
			continue
		var names := {}
		var rows: Array = []
		for o: Dictionary in seen:
			rows.append([o.eid, o.pos, o.yaw, o.speed, o.flags])
			if not w.known.has(o.eid):
				w.known[o.eid] = true
				names[str(o.eid)] = o.name
		if not names.is_empty():
			link.tell(peer, "names", names)
		_api.send_bytes(WorldPackets.down(_snap, w.pos, rows), peer, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)


## Everyone within `reach` of `w`, nearest first, no more than fit a packet.
func near(w: Dictionary, cells: Dictionary, reach: float) -> Array:
	var c := Vector2i((Vector2(w.pos.x, w.pos.z) / CELL).floor())
	var span := ceili(reach / CELL)
	var found: Array = []
	for x in range(c.x - span, c.x + span + 1):
		for y in range(c.y - span, c.y + span + 1):
			for o: Dictionary in cells.get(Vector2i(x, y), []):
				if not is_same(o, w):
					var d: float = o.pos.distance_squared_to(w.pos)
					if d <= reach * reach:
						found.append([d, o])
	if found.size() > WorldPackets.NEAR_MOST:
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		found.resize(WorldPackets.NEAR_MOST)
	return found.map(func(f: Array) -> Dictionary: return f[1])
