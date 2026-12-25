class_name SeatTable
extends RefCounted
## Who sits beside whom in a vehicle in co-op, as the host keeps it. A friend
## asks for a seat; the host gives one only in a vehicle that is being
## driven, slowly enough to climb into, by somebody of the same side, to
## somebody standing beside it who drives or sits in nothing else. The rules
## only: RojanSeats knows where the vehicles are.

const SEATS := 3               ## places beside the driver (Offroader.PLACES)
const REACH := 5.0             ## metres from the vehicle's middle
const SLOW := 3.0              ## m/s

var rows := {}                 ## passenger's peer id -> [driver's peer id, seat 1..SEATS]


## Gives `who` the first free seat of `driver`. `at`: what the host knows:
## {drives, kind_ok, distance, speed, same_side, alive}. Returns the seat, or 0.
func ask(who: int, driver: int, at: Dictionary) -> int:
	if who == driver or rows.has(who) or rows.has(driver) or rows.values().any(func(r: Array) -> bool: return r[0] == who):
		return 0
	if not at.get("drives", false) or at.get("busy", false) or not at.get("same_side", false) or not at.get("alive", false):
		return 0
	if not float(at.get("distance", INF)) <= REACH or not absf(float(at.get("speed", INF))) <= SLOW:
		return 0
	for seat in range(1, SEATS + 1):
		if not rows.values().any(func(r: Array) -> bool: return r[0] == driver and r[1] == seat):
			rows[who] = [driver, seat]
			return seat
	return 0


func leave(who: int) -> bool:
	return rows.erase(who)


## The driver got out or went: everybody is let out. True if anyone was in.
func empty(driver: int) -> bool:
	var had := false
	for who: int in rows.keys():
		if rows[who][0] == driver:
			rows.erase(who)
			had = true
	return had


func drivers() -> Array:
	var out := []
	for r: Array in rows.values():
		if not out.has(r[0]):
			out.append(r[0])
	return out


## For sending: flat whole numbers, three to a passenger.
func pack() -> PackedInt32Array:
	var out := PackedInt32Array()
	for who: int in rows:
		out.append_array([who, rows[who][0], rows[who][1]])
	return out


## What a client takes from the host's word; anything odd is left out.
static func unpack(a: PackedInt32Array) -> Dictionary:
	var out := {}
	for i in mini(a.size() / 3, 8):
		if a[i * 3 + 2] >= 1 and a[i * 3 + 2] <= SEATS and a[i * 3] != a[i * 3 + 1]:
			out[a[i * 3]] = [a[i * 3 + 1], a[i * 3 + 2]]
	return out
