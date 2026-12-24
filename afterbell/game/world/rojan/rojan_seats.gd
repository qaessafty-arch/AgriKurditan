class_name RojanSeats
extends Node
## Passengers on the Rojan map in co-op: a friend's vehicle that stands or
## rolls slowly offers "Ride along"; the host gives the seat (SeatTable) and
## tells everybody; each device then sits its own people on the vehicle as it
## sees it. When the driver gets out, everybody gets out. The host takes a
## passenger's place from the vehicle, never from the passenger's word.

const OFFER_EVERY := 0.3

var rojan: Node
var net: RojanNet
var table := SeatTable.new()    ## the host's own; on a client a copy of it
var _offers := {}              ## driver's peer id -> Interactable
var _t := 0.0
var _quiet := 0.0              ## after we got out or could not sit: do not sit us back
var _tell := 0.0


func setup(p_net: RojanNet) -> RojanSeats:
	net = p_net
	rojan = p_net.rojan
	name = "Seats"
	return self


## What `peer` drives, as it stands on this device, or null.
func vehicle_of(peer: int) -> Offroader:
	if peer == Net.my_id():
		var p: Player = rojan.get(&"player")
		return p.vehicle as Offroader if p else null
	var r: RemotePlayer = net.remotes.get(peer)
	return r.ride.node as Offroader if r and r.ride.on() else null


func seated(peer: int) -> bool:
	return table.rows.has(peer)


# --- the host's part ----------------------------------------------------------

## Somebody (a friend, or the host's own player) asks. `driver` 0: to get out.
func ask(who: int, driver: int) -> void:
	if not Net.is_host():
		return
	if driver == 0:
		if table.leave(who):
			_say()
		return
	if table.ask(who, driver, _known(who, driver)) > 0:
		_say()


func _known(who: int, driver: int) -> Dictionary:
	var c := vehicle_of(driver)
	var mine: Player = rojan.get(&"player")
	var at: Variant = mine.global_position if who == Net.my_id() else Net.peers.get(who, {}).get("pos")
	if c == null or not at is Vector3:
		return {}
	var busy := vehicle_of(who) != null
	var alive := not mine.dead and not mine.stats.is_down()
	if who != Net.my_id():
		var r: RemotePlayer = net.remotes.get(who)
		busy = r == null or r.ride.kind != ""
		alive = r != null and r.is_alive()
	return {"drives": true, "busy": busy, "alive": alive, "same_side": Net.side_of(who) == Net.side_of(driver),
		"distance": (at as Vector3).distance_to(c.global_position), "speed": _speed(driver)}


func _speed(driver: int) -> float:
	if driver == Net.my_id():
		return vehicle_of(driver).linear_velocity.length()
	return (net.remotes[driver] as RemotePlayer).ride._v


func _say() -> void:
	_tell = 3.0
	Net.send_seats(table.pack())


## Where the host believes a passenger is; INF when they are none.
func place_of(peer: int) -> Vector3:
	if not table.rows.has(peer):
		return Vector3.INF
	var c := vehicle_of(table.rows[peer][0])
	return c.place(table.rows[peer][1]).origin if c else Vector3.INF


func _keep() -> void:
	var gone := false
	for d: int in table.drivers():
		if vehicle_of(d) == null:
			gone = table.empty(d) or gone
	for who: int in table.rows.keys():
		if who != Net.my_id() and not net.remotes.has(who):
			gone = table.leave(who) or gone
	_tell -= OFFER_EVERY
	if gone or (_tell <= 0.0 and not table.rows.is_empty()):
		_say()                   # and now and then, for whoever joined since


# --- everybody's part ---------------------------------------------------------

func on_seats(packed: PackedInt32Array) -> void:
	if not Net.is_host():
		table.rows = SeatTable.unpack(packed)


func _physics_process(delta: float) -> void:
	if not Net.active():
		return
	_quiet = maxf(0.0, _quiet - delta)
	_t -= delta
	if _t <= 0.0:
		_t = OFFER_EVERY
		if Net.is_host():
			_keep()
		_offer()
	for id: int in net.remotes:
		var r: RemotePlayer = net.remotes[id]
		var row: Variant = table.rows.get(id)
		r.carrier = vehicle_of(row[0]) if row else null
		r.carried_at = row[1] if row else 0
	_sit_ourselves()


func _sit_ourselves() -> void:
	var p: Player = rojan.get(&"player")
	if p == null:
		return
	var row: Variant = table.rows.get(Net.my_id())
	var c := vehicle_of(row[0]) if row else null
	if p.seat.carried and (c == null or c != p.seat.carrier):
		p.seat.leave()
	elif c and not p.seat.on and _quiet <= 0.0:
		if p.seat.ride(c, row[1]):
			p.seat.left.connect(_got_out, CONNECT_ONE_SHOT)
		else:
			_got_out()


func _got_out() -> void:
	_quiet = 1.5
	if table.rows.has(Net.my_id()):
		if Net.is_host():
			ask(Net.my_id(), 0)
		else:
			Net.request_seat(0)


## "Ride along" beside each friend's vehicle that can be climbed into.
func _offer() -> void:
	for id: int in _offers.keys():
		if not is_instance_valid(_offers[id]) or vehicle_of(id) != _offers[id].get_parent():
			if is_instance_valid(_offers[id]):
				(_offers[id] as Node).queue_free()
			_offers.erase(id)
	for id: int in net.remotes:
		var c := vehicle_of(id)
		if c == null:
			continue
		if not _offers.has(id):
			var it := Interactable.create("Ride along", Car.DOOR_RANGE, 1.8)
			it.position = Vector3(1.45, -0.2, -0.1)
			c.add_child(it)
			it.interacted.connect(func(_p: Player) -> void:
				if Net.is_host():
					ask(Net.my_id(), id)
				else:
					Net.request_seat(id))
			_offers[id] = it
		var taken := table.rows.values().filter(func(r: Array) -> bool: return r[0] == id).size()
		(_offers[id] as Interactable).enabled = Net.side_of(id) == Net.side_of(Net.my_id()) and taken < SeatTable.SEATS \
				and _speed(id) <= SeatTable.SLOW and not table.rows.has(Net.my_id())
