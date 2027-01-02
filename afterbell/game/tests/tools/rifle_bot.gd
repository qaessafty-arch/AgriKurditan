extends Node
## Plays a chapter's rifle fight in the player's place (FightBot has the
## blades). Three hands:
##   "careful"  goes from stone to stone, keeps down, comes up for one or two
##              shots with a moment's aim, goes down when a rifle is on it
##   "eager"    the same, but notices a rifle half the time and stays up longer
##   "hammer"   stands where it is and fires as fast as the bolt goes

const EYE := 1.42
const HURRY := 7.0                 ## at one stone with nothing to fire at

var era: EraScene
var hand := "careful"
var rng := RandomNumberGenerator.new()
var turned := 0                    ## times it went down in time
var hurts := 0
var shots := 0
var _goal := Vector3.INF
var _goal_t := 0.0
var _up := 0.0                     ## how long it has been up
var _down := 0.0
var _here := 0.0
var _off := Vector2.ZERO           ## how far its aim is off, degrees
var _seen := {}
var _aside := false
var _way := PackedVector3Array()       ## found on foot, round what stood in the way
var _quiet := 0.0
var _blind := 0.0                  ## how long nobody of them has been in sight
var _looked := 0                   ## the attack for which it last looked for a stone
var _mark: EraRifle = null
var _lost := 0                     ## how often something stood in the way with nobody left
var _stood := 0.0                  ## how long it has been walking without getting on
var _was := Vector3.ZERO


func setup(p_era: EraScene, p_hand: String, seed_value: int) -> Node:
	era = p_era
	hand = p_hand
	rng.seed = seed_value
	era.player.combat.hurt.connect(func(_h: Hit) -> void: hurts += 1)
	return self


func _exit_tree() -> void:
	if era and is_instance_valid(era.player):
		era.player.move_override = Vector2.INF
		era.player.sprint_toggled = false
		era.player.set_crouch(false)


func _physics_process(delta: float) -> void:
	var p := era.player
	var f := era.story.fight
	if f == null or f.over or p.dead or not p.input_enabled:
		return
	_here += delta
	_up += delta
	_down += delta
	var it := _within_reach(f)
	if it and (f.foes.is_empty() or hand != "hammer" and _threat(f) == null):
		it.use(p)
	if _goal != Vector3.INF:
		_go(p, delta)
		return
	_walk(Vector3.ZERO)
	_pick(f)
	# whoever is taking what is held goes before all others
	var taker := _taker(f)
	if taker and hand != "hammer":
		if _line(taker):
			_mark = taker
		elif _threat(f) == null and _here > 1.0:
			_goal_t = 0.0
			_goal = _post(f, taker)
			return
	if _mark == null:
		_quiet += delta
		_blind += delta
		if _blind > 5.0 and not f.foes.is_empty() and not f.beat.has("keep") and hand != "hammer":
			# a wall between: on foot round it, by the gap, as anybody would
			_blind = 0.0
			_way = _route(f, [_nearest(f).global_position])
			if not _way.is_empty():
				_goal_t = 0.0
				_goal = _way[0]
				_way.remove_at(0)
				return
		if _aside and f.foes.is_empty():
			_aside = false
			_goal_t = 4.0
			_lost += 1                       # wider each time, round whatever it is
			_way = _route(f, era.story.goals()) if _lost % 4 != 0 else PackedVector3Array()
			if _way.is_empty():
				_goal = p.global_position + _along_it() * (4.0 + 2.0 * (_lost % 6))
		if not _way.is_empty() and f.foes.is_empty():
			_goal_t = 0.0
			_goal = _way[0]
			_way.remove_at(0)
		elif _goal == Vector3.INF and _quiet > (1.2 if f.foes.is_empty() else HURRY * 0.5):
			_move_on(f)
		return
	_quiet = 0.0
	_blind = 0.0
	_way.clear()
	# in the open: to the nearest stone first
	if hand != "hammer" and _looked != f.wave and _far(_mark) > 14.0:
		_looked = f.wave
		if _clear(_mark.global_position + Vector3.UP * EYE, p.global_position + Vector3.UP * 0.62):
			_move_on(f)
			if _goal != Vector3.INF:
				return
	# one lies behind a stone close by: round it
	if _mark.low and hand != "hammer" and _far(_mark) < 16.0 and _here > 2.5 and not _open(_mark) and not _astray(f, _mark.global_position):
		_goal = _mark.global_position + (p.global_position - _mark.global_position).rotated(Vector3.UP, rng.randf_range(-1.2, 1.2)).normalized() * 3.0
		_goal_t = 0.0
		return
	if hand == "hammer":
		p.set_crouch(false)
		_aim_and_fire(delta, 0.25)
		return
	var threat := _threat(f)
	if threat and not p.crouching and _notices(threat):
		p.set_crouch(true)
		turned += 1
		_down = 0.0
		return
	if p.crouching:
		_look(delta)
		# up again once theirs has gone by, or after a breath
		if p.firearm.gun.reloading > 0.0:
			return
		if (threat == null and _down > 0.5) or _down > 2.4:
			p.set_crouch(false)
			_up = 0.0
			_off = Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 0.7))
		return
	if _aim_and_fire(delta, 0.55):
		if _up > (1.6 if hand == "careful" else 3.0):
			p.set_crouch(true)
			_down = 0.0
	elif _up > 3.4:
		p.set_crouch(true)
		_down = 0.0
	if _here > 14.0 and _far(_mark) > 45.0:
		_move_on(f)


# --- firing ------------------------------------------------------------------------

func _aim_and_fire(delta: float, settle: float) -> bool:
	var p := era.player
	_look(delta)
	var gun := p.firearm.gun
	if gun.ammo <= 0:
		if hand != "hammer":
			p.set_crouch(true)
			_down = 0.0
		p.firearm.reload()
		return false
	if _up < settle or not gun.can_fire() or _mark.low and not _open(_mark):
		return false
	var was := p.firearm.shots
	p.firearm.shoot()
	if p.firearm.shots > was:
		shots += 1
		_off = Vector2(rng.randfn(0.0, 0.9), rng.randfn(0.0, 0.6) + 0.5)
		if hand == "hammer":
			_off *= 2.0                  # it does not wait for the sights to settle
		_up = 0.0 if hand == "hammer" else _up
		return true
	return false


## A person's hand: it goes to the mark quickly and stays a little off it.
func _look(delta: float) -> void:
	if not is_instance_valid(_mark):
		return
	var cam := era.get_viewport().get_camera_3d()
	if cam == null:
		return
	_off = _off.lerp(Vector2(sin(_here * 1.7), cos(_here * 2.3)) * 0.28, clampf(delta * (1.0 if hand == "hammer" else 3.0), 0.0, 1.0))
	var to := _mark.aim_point() - cam.global_position
	var rig := era.rig
	var now := -cam.global_basis.z
	var yaw := atan2(-to.x, -to.z) - atan2(-now.x, -now.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(now.y, -1.0, 1.0))
	var k := clampf(delta * 9.0, 0.0, 1.0)
	rig.yaw += (wrapf(yaw, -PI, PI) + deg_to_rad(_off.x)) * k
	rig.pitch += (rad_to_deg(pitch) + _off.y) * k


func _pick(f: EraFight) -> void:
	var best: EraRifle = null
	var least := INF
	for o: EraFighter in f.foes:
		if not o is EraRifle or not o.is_alive():
			continue
		var r := o as EraRifle
		var d := _far(r)
		if not _line(r):
			continue
		if not r.low:
			d *= 0.55
		if r.goes_to != Vector3.INF:
			d *= 0.6
		if r == _mark:
			d *= 0.8
		if d < least:
			least = d
			best = r
	_mark = best


## Who is about to fire at the player: the one whose aim is nearest its end.
func _threat(f: EraFight) -> EraRifle:
	var best: EraRifle = null
	for o: EraFighter in f.foes:
		if o is EraRifle and o.target == era.player and o.threatens() and (o._t > float(o.n.aim) * 0.35 or o.state == EraFighter.Is.STRIKE):
			if best == null or o._t > best._t:
				best = o
	return best


func _notices(o: EraRifle) -> bool:
	if hand == "careful":
		return true
	var id := [o.get_instance_id(), o.fired]
	if not _seen.has(id):
		_seen[id] = rng.randf() < 0.5
	return _seen[id]


# --- going -------------------------------------------------------------------------

## Nobody left to hide from, and something in the way: as a player who sees it
## goes round it.
func _route(f: EraFight, goals: Array) -> PackedVector3Array:
	for g: Vector3 in goals:
		var find := RouteFinder.new(era.get_world_3d().direct_space_state, [era.player.get_rid()], 0.4)
		find.bounds = era.stage.state.get("bounds")
		find.lost = era.place.lost_in
		var way := find.find(era.player.global_position, g, 2.0)
		var out := PackedVector3Array()
		for i in way.size():
			if (i % 2 == 1 or i == way.size() - 1) and f.within(way[i]):
				out.append(way[i])
		if not out.is_empty():
			return out
	return PackedVector3Array()


func _nearest(f: EraFight) -> EraFighter:
	var foe: EraFighter = f.foes[0]
	for o in f.foes:
		if _far(o) < _far(foe):
			foe = o
	return foe


func _astray(f: EraFight, at: Vector3) -> bool:
	return f.beat.has("keep") and at.distance_to(era.place.spot(f.beat.at)) > 24.0


## Whoever stands where he must not ("They are on the path to the cave").
func _taker(f: EraFight) -> EraRifle:
	if not f.beat.has("keep"):
		return null
	var at := era.place.spot(f.beat.keep.at)
	for o: EraFighter in f.foes:
		if o is EraRifle and o.is_alive() and Vector2(o.global_position.x - at.x, o.global_position.z - at.z).length() < float(f.beat.keep.near):
			return o
	return null


## Along whatever stands in the way, as one walks along a wall to its end: some
## way to the one side, and when that was no good, farther to the other.
func _along_it() -> Vector3:
	var to := Vector3.FORWARD
	for g: Vector3 in era.story.goals():
		to = ((g - era.player.global_position) * Vector3(1, 0, 1)).normalized()
	var side := 1.0 if (_lost / 6) % 2 == 0 else -1.0
	return to.rotated(Vector3.UP, side * rng.randf_range(1.3, 1.8))


func _go(p: Player, delta: float) -> void:
	_goal_t += delta
	var to := (_goal - p.global_position) * Vector3(1, 0, 1)
	_stood = 0.0 if p.global_position.distance_to(_was) > 0.5 else _stood + delta
	if _stood == 0.0:
		_was = p.global_position
	if to.length() < 0.5 and not _way.is_empty():
		_goal = _way[0]                      # on along the way, without stopping
		_way.remove_at(0)
		_goal_t = 0.0
		return
	if to.length() < (0.5 if not _way.is_empty() else 0.8) or _goal_t > 9.0 or _stood > 1.5:
		# something is in the way: a few steps aside, and again
		_aside = to.length() >= 0.8
		_stood = 0.0
		_goal = Vector3.INF
		_here = 0.0
		_quiet = 0.0
		p.sprint_toggled = false
		_walk(Vector3.ZERO)
		p.set_crouch(hand != "hammer")
		_down = 0.0
		return
	p.set_crouch(false)
	p.sprint_toggled = to.length() > 3.0 and p.stats.stamina > 15.0
	_walk(to)


## The stick is pushed from where the camera looks, as a player's is.
func _walk(way: Vector3) -> void:
	var to := way.rotated(Vector3.UP, -era.player.camera_yaw)
	era.player.move_override = Vector2(to.x, to.z).normalized()


## To what is to be done, or nearer to whoever is left: behind stone if there is any.
func _move_on(f: EraFight) -> void:
	var p := era.player
	var goals := era.story.goals()
	var to := Vector3.INF
	if goals and era.story.state.holding and (f.foes.is_empty() or not f.beat.get("free", false)):
		to = goals[0]
		for g: Vector3 in goals:
			if g.distance_to(p.global_position) < to.distance_to(p.global_position):
				to = g
	var foe: EraFighter = null
	for o in f.foes:
		if foe == null or _far(o) < _far(foe):
			foe = o
	if foe and (to == Vector3.INF or hand == "careful") and not f.beat.has("keep"):
		to = foe.global_position
	if f.beat.has("keep"):
		_goal_t = 0.0
		_goal = _post(f, foe)
		return
	if to == Vector3.INF:
		return
	_goal_t = 0.0
	if to.distance_to(p.global_position) < 11.0 and f.foes.is_empty():
		_goal = to
		return
	var here := Vector2(p.global_position.x, p.global_position.z)
	var there := Vector2(to.x, to.z)
	if foe == null:                          # nobody to hide from: straight on
		var on := here.move_toward(there, 10.0)
		_goal = era.stage.settled(era.place.spot(on))
		return
	var eye := (foe.global_position if foe else to) + Vector3.UP * EYE
	var most := -INF
	for i in 14:
		var q := here + Vector2.from_angle((there - here).angle() + rng.randf_range(-1.1, 1.1)) * rng.randf_range(5.0, 14.0)
		var at := era.stage.settled(era.place.spot(q))
		if not f.within(at) or _in_bed(q) or absf(at.y - era.place.floor_at(q.x, q.y)) > 0.5:
			continue
		var v := RifleRules.worth(here, there, q, not _clear(eye, at + Vector3.UP * 0.62), _clear(eye, at + Vector3.UP * EYE), INF)
		if v > most:
			most = v
			_goal = at


## In a river's bed, where a person would not go to fight.
func _in_bed(q: Vector2) -> bool:
	var land := era.place.land as EraValley
	return land != null and land.river.x > 0.0 and land.from_water(q.x, q.y) < 0.5


## A place at the wall that is held, from which one of them can be seen.
func _post(f: EraFight, foe: EraFighter) -> Vector3:
	var home := era.place.spot(f.beat.at)
	var eye := (foe.global_position if foe else home + Vector3(0, -8, -30)) + Vector3.UP * EYE
	var best := Vector3.INF
	var most := 3.0
	for i in 24:
		var q := Vector2(home.x, home.z) + Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(0.5, 12.0)
		var at := era.stage.settled(era.place.spot(q))
		if not f.within(at) or absf(at.y - era.place.floor_at(q.x, q.y)) > 0.5:
			continue
		var v := (4.0 if not _clear(eye, at + Vector3.UP * 0.62) else 0.0) + (6.0 if _clear(at + Vector3.UP * EYE, eye) else 0.0) - minf(at.distance_to(era.player.global_position), 24.0) * 0.12
		if v > most:
			most = v
			best = at
	return best


func _within_reach(f: EraFight) -> Interactable:
	for m: Dictionary in f.beat.get("burn", []):
		var it: Interactable = era.stage.use.get(m.id)
		if it and it.global_position.distance_to(era.player.global_position) < 2.8:
			if m.get("how", "") != "roll" or _below(f, m) >= 2:
				return it
	return null


## How many stand where the stones would go.
func _below(f: EraFight, m: Dictionary) -> int:
	var a: Vector3 = era.place.spot(m.at)
	var b: Vector3 = era.place.spot(m.to)
	var n := 0
	for o in f.foes:
		if Geometry3D.get_closest_point_to_segment(o.global_position, a, b).distance_to(o.global_position) < 7.0:
			n += 1
	return n


func _far(o: Node3D) -> float:
	return o.global_position.distance_to(era.player.global_position)


func _open(o: EraRifle) -> bool:
	return _clear(era.player.global_position + Vector3.UP * 1.35, o.aim_point())


func _line(o: EraRifle) -> bool:
	return _clear(era.player.global_position + Vector3.UP * EYE, o.global_position + Vector3.UP * EYE)


func _clear(a: Vector3, b: Vector3) -> bool:
	return era.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
