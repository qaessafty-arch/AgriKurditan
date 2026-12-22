class_name ShotGuard
extends RefCounted
## The co-op host's mirror of each player's magazine (TD2). A client only
## reports rounds that hit, so the host cannot count every round; it can
## still refuse hits that no magazine could have fired. Rules, as in
## Firearm: a magazine holds `magazine` rounds; an empty one reloads in
## `reload` seconds, during which the gun cannot fire; a reload can also be
## started early. So any pause between two rounds at least as long as the
## reload may have held a full reload, and refills the mirror. Each gun a
## player carries has its own magazine, so swapping back and forth does not
## fill one. Misses are never
## reported, which only makes the mirror more lenient, never stricter than
## the real gun.

## Seconds of timing allowance on a reload (packets arrive bunched).
const SLACK := 0.35

var _state := {}   # peer -> {gun -> {left, last}}
var _last_gun := {}   # peer -> gun


## Whether `peer` could have fired a round of `gun` at `now` (seconds).
## Counts the round when it could.
func allow(peer: int, gun: String, now: float) -> bool:
	if not Firearm.KINDS.has(gun):
		return false
	var k: Dictionary = Firearm.KINDS[gun]
	var mag := int(k.magazine)
	if not _state.has(peer):
		_state[peer] = {}
	var guns: Dictionary = _state[peer]
	_last_gun[peer] = gun
	var s: Dictionary = guns.get(gun, {})
	if s.is_empty() or now - float(s.last) >= float(k.reload) - SLACK:
		s = {"left": mag, "last": now}
	if int(s.left) <= 0:
		guns[gun] = s
		return false
	s.left = int(s.left) - 1
	s.last = now
	guns[gun] = s
	return true


## Rounds the host thinks are left in the gun `peer` last fired (tests).
func left(peer: int) -> int:
	var guns: Dictionary = _state.get(peer, {})
	return int((guns.get(_last_gun.get(peer, ""), {}) as Dictionary).get("left", -1))


func forget(peer: int) -> void:
	_state.erase(peer)
	_last_gun.erase(peer)
