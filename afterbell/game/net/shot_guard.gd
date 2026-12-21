class_name ShotGuard
extends RefCounted
## The co-op host's mirror of each player's magazine (TD2). A client only
## reports rounds that hit, so the host cannot count every round; it can
## still refuse hits that no magazine could have fired. Rules, as in
## Firearm: a magazine holds `magazine` rounds; an empty one reloads in
## `reload` seconds, during which the gun cannot fire; a reload can also be
## started early. So any pause between two rounds at least as long as the
## reload may have held a full reload, and refills the mirror; a change of
## gun is a fresh, full magazine (PlayerFirearm.equip). Misses are never
## reported, which only makes the mirror more lenient, never stricter than
## the real gun.

## Seconds of timing allowance on a reload (packets arrive bunched).
const SLACK := 0.35

var _state := {}   # peer -> {gun, left, last}


## Whether `peer` could have fired a round of `gun` at `now` (seconds).
## Counts the round when it could.
func allow(peer: int, gun: String, now: float) -> bool:
	if not Firearm.KINDS.has(gun):
		return false
	var k: Dictionary = Firearm.KINDS[gun]
	var mag := int(k.magazine)
	var s: Dictionary = _state.get(peer, {})
	if s.is_empty() or str(s.gun) != gun or now - float(s.last) >= float(k.reload) - SLACK:
		s = {"gun": gun, "left": mag, "last": now}
	if int(s.left) <= 0:
		_state[peer] = s
		return false
	s.left = int(s.left) - 1
	s.last = now
	_state[peer] = s
	return true


## Rounds the host thinks are left in `peer`'s magazine (tests, debugging).
func left(peer: int) -> int:
	return int((_state.get(peer, {}) as Dictionary).get("left", -1))


func forget(peer: int) -> void:
	_state.erase(peer)
