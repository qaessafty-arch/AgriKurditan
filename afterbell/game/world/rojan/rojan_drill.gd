class_name RojanDrill
extends RefCounted
## What a rifleman does when a fight goes wrong: looks for an enemy it
## lost, falls back when it is badly hurt or its squad is broken, and gives
## up the chase. The rules are pure; the legwork is a plan of spots worked
## out where the soldier is run (the host in co-op).

const LOOK := 1.6             ## seconds looking round at each spot
const SEARCH_TIME := 24.0     ## a search never lasts longer
const SEARCH_RING := Vector2(6.0, 13.0)   ## how far round the last sighting, metres
const SPOTS := 3
const HURT := 0.35            ## health share at which one falls back
const BACK := Vector2(13.0, 24.0)         ## how far it falls back, metres
const BACK_TIME := 7.0

var spots: Array[Vector3] = []   ## still to look at
var look := 0.0
var left := 0.0               ## seconds of the search or the retreat left
var goal := Vector3.INF       ## where it falls back to
var fell_back := false        ## once a fight


## Whether to fall back: badly hurt, or half the squad (of three or more)
## is down.
static func should_fall_back(health_share: float, alive: int, squad: int) -> bool:
	return health_share < HURT or (squad >= 3 and alive * 2 <= squad)


## The spots of a search: where the enemy was last seen, then on in the
## direction it was going, then to either side. `roll` 0..1 varies them.
static func pattern(seen: Vector3, away: Vector3, roll: float) -> Array[Vector3]:
	var on := Vector3(away.x, 0.0, away.z)
	on = on.normalized() if on.length() > 0.01 else Vector3.FORWARD
	var out: Array[Vector3] = [seen]
	var turn := lerpf(0.5, 1.1, roll) * (1.0 if roll < 0.5 else -1.0)
	for i in SPOTS - 1:
		var reach := lerpf(SEARCH_RING.x, SEARCH_RING.y, fposmod(roll + 0.5 * i, 1.0))
		out.append(seen + on.rotated(Vector3.UP, turn if i == 0 else -turn) * reach)
	return out


func start_search(s: RojanSoldier, seen: Vector3) -> void:
	spots.clear()
	for p: Vector3 in pattern(seen, seen - s.global_position, s.rng.randf()):
		if RojanSoldier.terrain:
			p.y = RojanSoldier.terrain.height(p.x, p.z)
		if s._home_ok(p):
			spots.append(p)
	look = LOOK
	left = SEARCH_TIME


## One step of the search: where to walk, ZERO while looking round. The
## search is over once `spots` is empty.
func search(s: RojanSoldier, delta: float) -> Vector3:
	left -= delta
	if left <= 0.0:
		spots.clear()
	if spots.is_empty():
		return Vector3.ZERO
	var to := spots[0]
	var flat := Vector3(to.x - s.global_position.x, 0.0, to.z - s.global_position.z)
	if flat.length() > 1.2 and RojanTactics.walkable(s, s.global_position + flat.normalized() * minf(flat.length(), 2.5)):
		s._turn_to(flat, delta, 5.0)
		return s._walk_to(to, 0.65)
	look -= delta
	# sweeps left and right while it stands
	s._turn_to(s.facing.rotated(Vector3.UP, 1.1 * (1.0 if look > LOOK * 0.5 else -1.0)), delta, 2.2)
	if look <= 0.0:
		look = LOOK
		spots.pop_front()
	return Vector3.ZERO


## Picks where to fall back to: away from `threat`, hidden from it if a
## spot is. False when there is nowhere to go.
func start_back(s: RojanSoldier, threat: Vector3) -> bool:
	fell_back = true
	goal = Vector3.INF
	var here := s.global_position
	var away := Vector3(here.x - threat.x, 0.0, here.z - threat.z)
	away = away.normalized() if away.length() > 0.01 else -s.facing
	var best := -INF
	for i in 10:
		var turn := lerpf(-1.2, 1.2, i / 9.0)
		var p := here + away.rotated(Vector3.UP, turn) * (BACK.x if i % 2 == 0 else BACK.y)
		if RojanSoldier.terrain:
			p.y = RojanSoldier.terrain.height(p.x, p.z)
		if not RojanTactics.walkable(s, p):
			continue
		var eye := threat + Vector3.UP * 0.3
		var low := p + Vector3.UP * 0.8
		var hidden := not RojanSoldier.clear_terrain(eye, low) or RojanTactics._blocked(s, eye, low)
		var score := (10.0 if hidden else 0.0) + cos(turn)
		if score > best:
			best = score
			goal = p
	left = BACK_TIME
	return goal != Vector3.INF
