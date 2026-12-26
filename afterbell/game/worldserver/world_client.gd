class_name WorldClient
extends ServiceClient
## PROTOTYPE: one player's line to one region's server (WorldServer): sends
## their steps, keeps those near them, a little in the past so they move
## evenly between packets. WorldTrip changes lines at a border.

signal stand(pos: Vector3)               ## the server says we are here
signal cross(to: Dictionary)             ## {region, address, port, ticket}

const BEHIND := 0.2                      ## seconds others are drawn in the past
const GONE_AFTER := 1.5                  ## seconds without word of someone

var region := ""
var pos := Vector3.INF                   ## where the server first put us
var others := {}                         ## eid -> {name, steps: [[seconds, pos, yaw, speed]]}

var _n := 0
var _names := {}
var _last := -1


func protocol() -> int:
	return WorldServer.PROTOCOL


func salt() -> String:
	return WorldServer.SALT


## Signs in and arrives: the server's answer, or {"ok": false, "why"}.
func enter(at: String, port: int, player_name: String, args := {}, known: X509Certificate = null) -> Dictionary:
	var why := await sign_in(at, port, player_name, known)
	if why != "":
		return {"ok": false, "why": why}
	_api.peer_packet.connect(_heard)
	var a := await ask("arrive", args)
	if a.ok and a.has("pos"):
		region = str(a.region)
		pos = WorldServer._at(a.pos)
	return a


func step(p: Vector3, yaw: float, speed: float, on_ground := true) -> void:
	if signed_in and _api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_n = (_n + 1) & 0xffff
		_api.send_bytes(WorldPackets.up(_n, p, yaw, speed, WorldPackets.ON_GROUND if on_ground else 0), 1, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)


func _told(kind: String, d: Dictionary) -> void:
	match kind:
		"stand":
			stand.emit(WorldServer._at(d.get("pos")))
		"cross":
			cross.emit(d)
		"names":
			for k: String in d:
				_names[int(k)] = str(d[k])
				if others.has(int(k)):
					others[int(k)].name = _names[int(k)]


func _heard(_from: int, raw: PackedByteArray) -> void:
	var s := WorldPackets.read_down(raw)
	if s.is_empty() or (_last >= 0 and not WorldPackets.after(s.n, _last)):
		return
	_last = s.n
	var t := Time.get_ticks_msec() / 1000.0
	for r: Array in s.who:
		var o: Dictionary = others.get_or_add(r[0], {"name": _names.get(r[0], ""), "steps": []})
		o.steps.append([t, r[1], r[2], r[3]])
		if o.steps.size() > 12:
			o.steps.pop_front()
	for eid: int in others.keys():
		if t - float(others[eid].steps[-1][0]) > GONE_AFTER:
			others.erase(eid)


## Where to draw someone now, between what we heard before and after.
func seen_at(eid: int, now := Time.get_ticks_msec() / 1000.0) -> Vector3:
	var steps: Array = others[eid].steps
	var t := now - BEHIND
	for i in range(steps.size() - 1, 0, -1):
		if steps[i - 1][0] <= t:
			var f := clampf((t - steps[i - 1][0]) / maxf(0.001, steps[i][0] - steps[i - 1][0]), 0.0, 1.0)
			return (steps[i - 1][1] as Vector3).lerp(steps[i][1], f)
	return steps[0][1]
