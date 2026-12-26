class_name RojanMarks
extends Node
## Marks on the map in co-op (F74): each player's own is seen by their side,
## on the maps and the compass. The host keeps them all and sends each player
## only those of their side.

const LOOK := 0.4               ## seconds between looks at our own mark
const EVERY := 5.0              ## and between words, for whoever just came

var net: RojanNet
var kept := {}                 ## the host: peer -> where
var _said := Vector2.INF
var _t := 0.0
var _every := 0.0


func setup(p_net: RojanNet) -> RojanMarks:
	net = p_net
	name = "Marks"
	return self


## A place on the map, as another machine sent it.
static func on_map(at: Vector2) -> bool:
	return at.is_finite() and absf(at.x) <= RojanTerrain.HALF and absf(at.y) <= RojanTerrain.HALF


func _physics_process(delta: float) -> void:
	if not Net.active():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = LOOK
	var own: Vector2 = (net.rojan.get(&"minimap") as RojanMinimap).own
	if own != _said:
		_said = own
		if Net.is_host():
			put(Net.my_id(), own)
		else:
			Net.request_mark(own, own != Vector2.INF)
	if not Net.is_host():
		return
	for id: int in kept.keys():
		if id != Net.my_id() and not Net.peers.has(id):
			kept.erase(id)
			_every = 0.0
	_every -= LOOK
	if _every <= 0.0:
		tell()


## The host: `who` set a mark, or took it away (INF).
func put(who: int, at: Vector2) -> void:
	if at == Vector2.INF:
		kept.erase(who)
	else:
		kept[who] = at
	_every = 0.0


## What `to` may see: their own side's, without their own.
func seen_by(to: int) -> Dictionary:
	var out := {}
	for id: int in kept:
		if id != to and Net.side_of(id) == Net.side_of(to):
			out[id] = kept[id]
	return out


func tell() -> void:
	_every = EVERY
	for id: int in Net.peers:
		var d := seen_by(id)
		Net.send_marks(id, PackedInt32Array(d.keys()), PackedVector2Array(d.values()))
	_show(seen_by(Net.my_id()))


func on_marks(who: PackedInt32Array, at: PackedVector2Array) -> void:
	if Net.is_host() or who.size() != at.size() or who.size() > Net.MAX_PLAYERS:
		return
	var d := {}
	for i in who.size():
		if on_map(at[i]) and Net.peers.has(who[i]):
			d[who[i]] = at[i]
	_show(d)


func _show(d: Dictionary) -> void:
	var out := []
	for id: int in d:
		out.append([str(Net.peers.get(id, {}).get("name", "")), d[id]])
	var map: RojanMinimap = net.rojan.get(&"minimap")
	map.theirs = out
	map.queue_redraw()
