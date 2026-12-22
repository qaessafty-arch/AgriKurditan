class_name RojanTactics
extends RefCounted
## How a soldier behaves under fire: jolted by a hit, kept down by rounds
## that pass close, on the move between bursts, and behind something solid
## when there is something near. Decided only where the soldier is run (the
## host in co-op); clients see the result in its position and stance.

const NEAR_MISS := 2.6        ## metres from the line of a shot that is felt
const PIN_TIME := 1.6         ## seconds a round close by keeps a head down
const FLINCH := 0.45          ## seconds before a soldier who was hit fires again
const FIRST_BURST := 1.8      ## the first rounds at a new target stray this much more
const STEP := Vector2(1.8, 3.6)     ## a sidestep between bursts, metres
const COVER_REACH := 9.0
const COVER_EVERY := 4.0      ## seconds between looks for cover
const COVER_SPOTS := 10

var pinned := 0.0
var flinch := HitFlinch.new()
var goal := Vector3.INF       ## where it is moving to between bursts
var in_cover := false
var bursts := 0               ## fired at the current target
var _look_t := 0.0


## How hard a round passing `miss` metres away presses, 0..1.
static func pressure(miss: float) -> float:
	return clampf(1.0 - miss / NEAR_MISS, 0.0, 1.0)


## How much wider this soldier shoots now.
func spread_mult() -> float:
	return (FIRST_BURST if bursts == 0 else 1.0) * (1.0 + 0.8 * clampf(pinned / PIN_TIME, 0.0, 1.0))


## A step to the side of the line to `threat`: `roll` 0..1 picks which side
## and how far.
static func sidestep(from: Vector3, threat: Vector3, roll: float) -> Vector3:
	var to := threat - from
	var side := Vector3(-to.z, 0.0, to.x).normalized() * (1.0 if roll < 0.5 else -1.0)
	return from + side * lerpf(STEP.x, STEP.y, absf(roll - 0.5) * 2.0)


func update(delta: float) -> void:
	pinned = maxf(0.0, pinned - delta)
	_look_t = maxf(0.0, _look_t - delta)
	flinch.update(delta)


func new_target() -> void:
	bursts = 0
	goal = Vector3.INF
	in_cover = false


## Picks where to go once a burst is over: cover if there is some, else a
## step aside. Stays put in good cover.
func after_burst(s: RojanSoldier, threat: Vector3) -> void:
	bursts += 1
	if in_cover:
		return
	goal = Vector3.INF
	if _look_t <= 0.0:
		_look_t = COVER_EVERY
		goal = find_cover(s, threat)
		if goal != Vector3.INF:
			return
	var p := sidestep(s.global_position, threat, s.rng.randf())
	if walkable(s, p):
		goal = p


## Whether a crouching body here is hidden from `threat`.
func covered(s: RojanSoldier, threat: Vector3) -> bool:
	var a := s.global_position + Vector3.UP * 0.7
	return _blocked(s, a, a + (threat - a).normalized() * 3.0)


## The nearest spot that hides a crouching body from `threat` but lets it
## fire standing. INF when there is none close by.
static func find_cover(s: RojanSoldier, threat: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var turn := s.rng.randf() * TAU
	for i in COVER_SPOTS:
		var r := COVER_REACH * (0.45 if i % 2 == 0 else 1.0)
		var p := s.global_position + Vector3(cos(turn + TAU * i / COVER_SPOTS) * r, 0.0, sin(turn + TAU * i / COVER_SPOTS) * r)
		if RojanSoldier.terrain:
			p.y = RojanSoldier.terrain.height(p.x, p.z)
		var to := (threat - p).normalized()
		var hidden := _blocked(s, p + Vector3.UP * 0.7, p + Vector3.UP * 0.7 + to * 3.0)
		var open := not _blocked(s, p + Vector3.UP * 1.5, p + Vector3.UP * 1.5 + to * 3.0)
		var d := p.distance_to(s.global_position)
		if hidden and open and d < best_d and walkable(s, p):
			best = p
			best_d = d
	return best


static func _blocked(s: RojanSoldier, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [s.get_rid()]
	return not s.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Whether a soldier can walk straight to `p`: near its post, on ground
## about as high, no wall between. Nobody leaves a tower.
static func walkable(s: RojanSoldier, p: Vector3) -> bool:
	if s.ground_offset > 0.01 or not s._home_ok(p):
		return false
	var a := s.global_position
	var to := Vector3(p.x - a.x, 0.0, p.z - a.z)
	if RojanSoldier.terrain and absf(RojanSoldier.terrain.height(p.x, p.z) - a.y) > maxf(1.0, to.length() * 0.5):
		return false
	for h: float in [0.5, 1.2]:
		var from := a + Vector3.UP * h
		var end := Vector3(p.x, p.y + h, p.z) + to.normalized() * 0.4
		if _blocked(s, from, end):
			return false
	return true
