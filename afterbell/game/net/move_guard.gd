class_name MoveGuard
extends RefCounted
## Phase 7: the host checks each friend's reported position before using it.
##
## A client moves its own body and tells the others where it is, so a
## modified client could claim to be anywhere: next to a boss to land a
## blow (the host checks reach from this position), or across the island.
## The host now accepts a move only as far as the fastest legal movement
## allows since the last accepted one: FOOT_MAX on foot, RIDE_MAX in the
## saddle (with a quarter more for uneven packet timing, and JITTER per
## report), plus a Blink budget of SLACK that refills over SLACK_REFILL
## seconds, so one Blink passes but repeated jumps do not. A longer move is cut
## short along its line. A friend who stays out of reach for RESYNC
## seconds is taken at their word once (a respawn or a portal moves the
## body legally); each such jump is counted. Positions that are not
## finite, or lie outside the world, are refused outright.
##
## A legal long jump (fast travel, respawn) is announced with warp(): the
## next report is taken where it lands. A peer holds WARP_BURST of these
## and earns one back every WARP_EVERY seconds (a respawn right after a
## fast travel is fine); more often is refused and counted.
##
## Limits: this stops a forged reach or a speed hack from counting at once;
## it does not make movement host-authoritative (the client still moves
## itself), and a slow, patient cheat within the speed limits passes.

const FOOT_MAX := 14.0      # sprint 7.2 with every buff, dodges and falls
const RIDE_MAX := 40.0      # a flyer's boost (20 m/s) and its dive
const SLACK := 9.0          # one Blink (7.5 m) and some margin
const SLACK_REFILL := 1.5   # seconds to earn the Blink budget back
const JITTER := 0.5         # metres per report for timing noise
const TIMING := 1.25        # allowance on speed x time for packet timing
const RESYNC := 3.0         # seconds out of reach before a jump is taken
const WARP_EVERY := 6.0     # seconds to earn one announced long jump back
const WARP_BURST := 3.0     # announced long jumps a peer can hold
const WORLD_XZ := 6000.0
const WORLD_Y_MIN := -300.0
const WORLD_Y_MAX := 3000.0

var _last := {}     # peer -> Vector3 accepted
var _region := {}   # peer -> region id at that position
var _away := {}     # peer -> seconds the reports have been out of reach
var _t := {}        # peer -> time (s) of the last accepted report
var _budget := {}   # peer -> Blink budget left (m)
var _warp := {}     # peer -> [warps held, time they were counted]
var _warp_next := {}   # peer -> true: take the next report as it is
## Counts per peer (tests and the host's log): "cut" moves shortened,
## "resync" jumps taken after RESYNC, "bad" reports refused.
var counts := {}


static func sane(pos: Vector3) -> bool:
	return pos.is_finite() and absf(pos.x) <= WORLD_XZ and absf(pos.z) <= WORLD_XZ \
			and pos.y >= WORLD_Y_MIN and pos.y <= WORLD_Y_MAX


## The position the host should believe for `peer` reporting `pos` at time
## `now` (seconds), or Vector3.INF to ignore this report.
func accept(peer: int, pos: Vector3, now: float, riding: bool, region: String) -> Vector3:
	if not sane(pos):
		_count(peer, "bad")
		return Vector3.INF
	if not _last.has(peer) or _region.get(peer, "") != region or _warp_next.get(peer, false):
		_warp_next.erase(peer)
		_take(peer, pos, now, region)   # first report, or a new region
		return pos
	var last: Vector3 = _last[peer]
	var dt := clampf(now - float(_t[peer]), 0.0, 2.0)
	var budget := minf(SLACK, float(_budget.get(peer, SLACK)) + SLACK * dt / SLACK_REFILL)
	var base := (RIDE_MAX if riding else FOOT_MAX) * dt * TIMING + JITTER
	var reach := base + budget
	var d := last.distance_to(pos)
	if d <= reach:
		_away[peer] = 0.0
		_budget[peer] = budget - maxf(0.0, d - base)
		_take(peer, pos, now, region)
		return pos
	_budget[peer] = 0.0
	_away[peer] = float(_away.get(peer, 0.0)) + dt
	if float(_away[peer]) >= RESYNC:
		_count(peer, "resync")
		_away[peer] = 0.0
		_take(peer, pos, now, region)
		return pos
	_count(peer, "cut")
	var cut := last + (pos - last) / d * reach
	_take(peer, cut, now, region)
	return cut


## The host puts the peer here itself (a passenger in a vehicle).
func place(peer: int, pos: Vector3, now: float, region: String) -> void:
	_away[peer] = 0.0
	_take(peer, pos, now, region)


## The peer announces a legal long jump. True if allowed (it still holds
## one of its WARP_BURST warps, earned back one per WARP_EVERY seconds).
func warp(peer: int, now: float) -> bool:
	var held := WARP_BURST
	if _warp.has(peer):
		var w: Array = _warp[peer]
		held = minf(WARP_BURST, float(w[0]) + (now - float(w[1])) / WARP_EVERY)
	if held < 1.0:
		_warp[peer] = [held, now]
		_count(peer, "warp_refused")
		return false
	_warp[peer] = [held - 1.0, now]
	_warp_next[peer] = true
	_count(peer, "warp")
	return true


func forget(peer: int) -> void:
	for d: Dictionary in [_last, _region, _away, _t, _budget, _warp, _warp_next]:
		d.erase(peer)


func count(peer: int, what: String) -> int:
	return int((counts.get(peer, {}) as Dictionary).get(what, 0))


func _take(peer: int, pos: Vector3, now: float, region: String) -> void:
	_last[peer] = pos
	_region[peer] = region
	_t[peer] = now


func _count(peer: int, what: String) -> void:
	if not counts.has(peer):
		counts[peer] = {}
	counts[peer][what] = int(counts[peer].get(what, 0)) + 1
