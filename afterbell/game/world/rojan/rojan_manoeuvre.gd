class_name RojanManoeuvre
extends RefCounted
## What riflemen do together in a fight: one of a pair works round the
## enemy's side while the other keeps firing, and an enemy who stays behind
## something gets a grenade. Decided only where the soldiers are run (alone,
## or the host in co-op); friends' devices are shown the outcome.

const PAIR := 45.0            ## metres within which two fight as a pair
const FLANK_FROM := Vector2(20.0, 95.0)   ## how far the enemy is when it is worth it
const FLANK_EVERY := 6.0
const FLANK_TIME := 16.0      ## given up after this long
const ANGLES := [75.0, 55.0, 100.0]
const CLIMB := 0.7            ## metres up or down a metre: steeper is not a way round
const THROW := Vector2(11.0, 28.0)
const THROW_EVERY := 14.0     ## seconds between the grenades of one place's men
const HIDDEN_FOR := 1.6       ## unseen this long, the enemy is behind something
const STILL_FOR := 7.0        ## or in sight but dug in this long
const FLEE := 8.0
const DAMAGE := 95.0          ## a militia grenade: caught square it leaves a little life
const STRAY := {"recruit": 4.5, "regular": 3.2, "veteran": 2.2, "elite": 1.5}

var grenades := 1
var path: Array[Vector3] = [] ## the way round, while flanking
var covering := 0.0           ## seconds left of firing for a partner who moves
var _left := 0.0
var _look := 0.0
var _wind := -1.0
var _aim := Vector3.ZERO
var _still := 0.0
var _still_at := Vector3.INF

static var _thrown := {}      ## place -> physics second of its last grenade


static func now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func flanking() -> bool:
	return not path.is_empty()


func calm() -> void:
	path.clear()
	covering = 0.0
	_still = 0.0


## One tick of a fight. INF: nothing of this kind to do; else how to move.
func step(s: RojanSoldier, delta: float, see: bool, at: Vector3) -> Vector3:
	covering = maxf(0.0, covering - delta)
	_look -= delta
	if _wind >= 0.0:
		return _throwing(s, delta)
	if see and _still_at.distance_to(at) < 1.6:
		_still += delta
	else:
		_still = 0.0
		if see:
			_still_at = at
	if flanking():
		return _go_round(s, delta, see, at)
	if _look > 0.0:
		return Vector3.INF
	_look = 0.7
	if _wants_throw(s, see, at):
		_wind = 0.0
		_aim = at
		if s.hold:
			s.hold.toss()
		Sfx.play_at(&"grenade_pin", s.global_position + Vector3.UP, -6.0)
		return Vector3.ZERO
	if _start_round(s, at):
		return _go_round(s, 0.0, see, at)
	return Vector3.INF


# --- grenades ---------------------------------------------------------

func _wants_throw(s: RojanSoldier, see: bool, at: Vector3) -> bool:
	if grenades <= 0 or s.ground_offset > 0.01 or at == Vector3.INF:
		return false
	if see and _still < STILL_FOR or not see and s.unseen < HIDDEN_FOR:
		return false
	var d := s.global_position.distance_to(at)
	if d < THROW.x or d > THROW.y or now() - float(_thrown.get(s.place, -INF)) < THROW_EVERY:
		return false
	for n: Node in s.get_tree().get_nodes_in_group(&"rojan_soldier"):
		var o := n as RojanSoldier
		if o.team == s.team and o.is_alive() and o.global_position.distance_to(at) < Grenade.REACH + 1.0:
			return false      # never onto their own
	var from := s.global_position + Vector3.UP * 1.9
	return arc_clear(s, from, Grenade.lob(from, at), at)


## Whether a throw meets nothing before it is nearly there.
static func arc_clear(s: RojanSoldier, from: Vector3, vel: Vector3, to: Vector3) -> bool:
	var p := from
	var v := vel
	for i in 14:
		var q := p + v * 0.16
		v.y -= Grenade.FALL * 0.16
		if q.distance_to(to) < 3.0:
			return true
		if RojanTactics._blocked(s, p, q) or not RojanSoldier.clear_terrain(p, q):
			return false
		if RojanSoldier.terrain and RojanSoldier.terrain.height(q.x, q.z) > q.y:
			return false
		p = q
	return false


func _throwing(s: RojanSoldier, delta: float) -> Vector3:
	s._turn_to(_aim - s.global_position, delta, 7.0)
	var was := _wind
	_wind += delta / RifleHold.TOSS_TIME
	if was < RifleHold.TOSS_GOES and _wind >= RifleHold.TOSS_GOES:
		grenades -= 1
		_thrown[s.place] = now()
		var off := Vector3(s.rng.randfn(), 0.0, s.rng.randfn()) * 0.5 * float(STRAY.get(s.level, 3.0))
		var from := s.hold.hand() if s.hold else s.global_position + Vector3.UP * 1.9
		var vel := Grenade.lob(from, _aim + off)
		Grenade.launch(s.get_parent(), from, vel, s, s._foes, DAMAGE * s.damage_mult)
		s.threw.emit(s, from, vel)
	if _wind >= 1.0:
		_wind = -1.0
		_look = 1.0
	return Vector3.ZERO


## A live grenade has come down near: the way to run from it, else ZERO.
static func flee(s: RojanSoldier) -> Vector3:
	if s.ground_offset > 0.01:
		return Vector3.ZERO
	for n: Node in s.get_tree().get_nodes_in_group(Grenade.GROUP):
		var g := n as Grenade
		if g.landed and g.fuse < Grenade.FUSE - 1.6 and g.danger(s.global_position) < INF and g.global_position.distance_to(s.global_position) < FLEE:
			var away := s.global_position - g.global_position
			away.y = 0.0
			if away.length() < 0.1:
				away = -s.facing
			return away.normalized() * float(s._rl.speed) * 1.3 * (0.45 if s._limp > 0.0 else 1.0)
	return Vector3.ZERO


# --- going round ------------------------------------------------------

## The men this one fights beside: alive, near, after the same enemy.
static func partners(s: RojanSoldier) -> Array[RojanSoldier]:
	var out: Array[RojanSoldier] = []
	for n: Node in s.get_tree().get_nodes_in_group(&"rojan_soldier"):
		var o := n as RojanSoldier
		if o != s and o.team == s.team and o.role == "rifleman" and o.is_alive() and o.can_process() and o.target == s.target \
				and o.state == RojanSoldier.State.FIGHT and o.global_position.distance_to(s.global_position) < PAIR:
			out.append(o)
	return out


func _start_round(s: RojanSoldier, at: Vector3) -> bool:
	if covering > 0.0 or s.tactics.pinned > 0.0 or s._limp > 0.0 or s.health < s.max_health * 0.5 or s.ground_offset > 0.01 or at == Vector3.INF:
		return false
	var d := Vector2(at.x - s.global_position.x, at.z - s.global_position.z).length()
	if d < FLANK_FROM.x or d > FLANK_FROM.y:
		return false
	var with := partners(s)
	if with.is_empty() or with.any(func(o: RojanSoldier) -> bool: return o.manoeuvre.flanking()):
		return false
	_look = FLANK_EVERY
	path = way_round(s, at, 1.0 if s.rng.randf() < 0.5 else -1.0)
	if path.is_empty():
		return false
	_left = FLANK_TIME
	for o in with:
		o.manoeuvre.covering = FLANK_TIME
	return true


## Two legs out to the side of `threat` and in again, `side` tried first.
## Empty when every way is blocked, too steep or too far from its post.
static func way_round(s: RojanSoldier, threat: Vector3, side: float) -> Array[Vector3]:
	var from := s.global_position
	var back := Vector3(from.x - threat.x, 0.0, from.z - threat.z)
	var d := back.length()
	back = back.normalized()
	var r := clampf(d * 0.65, 13.0, 42.0)
	for sgn: float in [side, -side]:
		for a: float in ANGLES:
			var mid := threat + back.rotated(Vector3.UP, deg_to_rad(a * 0.5) * sgn) * (d + r) * 0.56
			var end := threat + back.rotated(Vector3.UP, deg_to_rad(a) * sgn) * r
			if RojanSoldier.terrain:
				mid.y = RojanSoldier.terrain.height(mid.x, mid.z)
				end.y = RojanSoldier.terrain.height(end.x, end.z)
			if s._home_ok(mid) and s._home_ok(end) and passable(s, from, mid) and passable(s, mid, end):
				var out: Array[Vector3] = [mid, end]
				return out
	return []


## Whether a body can walk straight from `a` to `b`: nothing solid in the
## way, nowhere too steep, no river.
static func passable(s: RojanSoldier, a: Vector3, b: Vector3) -> bool:
	for h: float in [0.5, 1.3]:
		if RojanTactics._blocked(s, a + Vector3.UP * h, b + Vector3.UP * h) and not _under_ground(a, b, h):
			return false
	var t := RojanSoldier.terrain
	if t == null:
		return true
	var n := maxi(1, int(a.distance_to(b) / 3.0))
	var y := a.y
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var g := t.height(p.x, p.z)
		if absf(g - y) > CLIMB * a.distance_to(b) / n or t.river_distance(Vector2(p.x, p.z)) < 5.0:
			return false
		y = g
	return true


## A straight line over a rise goes through the ground: that is no wall.
static func _under_ground(a: Vector3, b: Vector3, h: float) -> bool:
	return RojanSoldier.terrain != null and not RojanSoldier.clear_terrain(a + Vector3.UP * h, b + Vector3.UP * h)


func _go_round(s: RojanSoldier, delta: float, see: bool, at: Vector3) -> Vector3:
	_left -= delta
	var to := path[0] - s.global_position
	to.y = 0.0
	if to.length() < 1.2:
		path.pop_front()
	var near := see and s.global_position.distance_to(at) < 11.0
	if path.is_empty() or _left <= 0.0 or near or s.tactics.pinned > 0.9 or s.health < s.max_health * 0.4:
		path.clear()
		s.tactics.new_target()
		for o in partners(s):
			o.manoeuvre.covering = 0.0
		return Vector3.ZERO
	if s.crouching:
		s._set_crouch(false)
	var v := s._walk_to(path[0], 1.2)
	s._turn_to(v, delta, 7.0)
	return v
