class_name PlayerTraversal
extends RefCounted
## Swimming and climbing for the player, kept out of player.gd.
##
## Water (WaterVolume) and climbable faces (ClimbSurface) tell this which
## of them the player's body is inside. Each physics frame Player calls
## step(); when it returns true the player is swimming or climbing and this
## has moved them, so the normal ground movement is skipped.
##
## Swimming: once the water is chest deep the body floats at the surface,
## moves slower, sprints by burning stamina and can't fight; jump at the
## edge hops out. Climbing: push into a climbable face to grab it; the
## stick climbs up, down and sideways, stamina drains, an empty bar lets
## go; at the top edge the body mantles over; jump kicks off the wall.

const CHEST := 1.05            # water this deep (above the feet) means swimming
const FLOAT_DEPTH := 1.25      # feet this far under the surface while afloat
const SWIM_SPEED := 2.6
const SWIM_SPRINT := 4.2
const SWIM_STAMINA := 14.0     # per second while sprint-swimming
const HOP_OUT := 6.2
const CLIMB_SPEED := 2.1
const CLIMB_STAMINA := 9.0     # per second while moving on a wall
const CLIMB_GRAB_DOT := 0.6    # how squarely the stick must push into the wall
const MANTLE_UP := 6.0
const MANTLE_FWD := 3.0

var p: Player
var waters: Array[WaterVolume] = []
var climbs: Array[ClimbSurface] = []
var swimming := false
var climbing: ClimbSurface = null
var _regrab := 0.0
var _hop := 0.0         # after hopping out: free flight, no floating


func _init(player: Player) -> void:
	p = player


func enter_water(w: WaterVolume) -> void:
	if not waters.has(w):
		waters.append(w)


func leave_water(w: WaterVolume) -> void:
	waters.erase(w)


func enter_climb(c: ClimbSurface) -> void:
	if not climbs.has(c):
		climbs.append(c)


func leave_climb(c: ClimbSurface) -> void:
	climbs.erase(c)


## Swimming or climbing: combat, dodging and powers are off.
func busy() -> bool:
	return swimming or climbing != null


func water() -> WaterVolume:
	var best: WaterVolume = null
	for w in waters:
		if is_instance_valid(w) and (best == null or w.surface > best.surface):
			best = w
	return best


func depth() -> float:
	var w := water()
	return w.surface - p.global_position.y if w else 0.0


func step(delta: float, wish: Vector3, on_floor: bool) -> bool:
	_regrab = maxf(0.0, _regrab - delta)
	_hop = maxf(0.0, _hop - delta)
	climbs = climbs.filter(func(c: ClimbSurface) -> bool: return is_instance_valid(c))
	var w := water()
	swimming = w != null and w.surface - p.global_position.y > CHEST and _hop <= 0.0
	if climbing and not climbs.has(climbing):
		_let_go(0.0)
	if climbing == null and not swimming:
		climbing = _grab_candidate(wish)
	if climbing:
		_climb(delta)
		return true
	if swimming:
		_swim(delta, wish, w)
		return true
	p.animator.set_mode("ground")
	return false


func _grab_candidate(wish: Vector3) -> ClimbSurface:
	if _regrab > 0.0 or wish.length() < 0.5 or p.titan.is_giant() or p.stats.exhausted:
		return null
	for c in climbs:
		if wish.normalized().dot(-c.normal) > CLIMB_GRAB_DOT and p.global_position.y < c.top - 0.3:
			return c
	return null


func _let_go(regrab: float) -> void:
	climbing = null
	_regrab = regrab


func _climb(delta: float) -> void:
	var c := climbing
	var mi := p.move_input()
	var up := -mi.y
	var side := mi.x
	var right := Vector3.UP.cross(c.normal)
	p.animator.set_mode("climb")
	p.facing = -c.normal
	# jump kicks off the wall
	if p._jump_buffer > 0.0:
		p._jump_buffer = 0.0
		p.velocity = c.normal * 4.0 + Vector3.UP * 4.0
		p.facing = c.normal
		_let_go(0.5)
		p.move_and_slide()
		return
	# at the top edge: mantle over onto the ledge
	if up > 0.2 and p.global_position.y >= c.top - 0.35:
		p.velocity = Vector3.UP * MANTLE_UP - c.normal * MANTLE_FWD
		_let_go(0.6)
		p.move_and_slide()
		return
	# stepping down off the bottom
	if up < -0.2 and p.is_on_floor():
		_let_go(0.4)
		return
	var moving := Vector2(up, side).length() > 0.1
	if moving:
		p.stats.drain_stamina(CLIMB_STAMINA * delta)
		if p.stats.exhausted:
			Events.toast_requested.emit("Your grip gives out")
			_let_go(1.2)
			return
	p.velocity = (Vector3.UP * up + right * side * 0.7) * CLIMB_SPEED - c.normal * 0.6
	p.move_and_slide()
	p.animator.update_locomotion(p.velocity.length() if moving else 0.0, true, 0.0)


func _swim(delta: float, wish: Vector3, w: WaterVolume) -> void:
	p.animator.set_mode("swim")
	var speed := SWIM_SPEED
	if wish.length() > 0.05 and p.sprint_held() and not p.stats.exhausted:
		speed = SWIM_SPRINT
		p.stats.drain_stamina(SWIM_STAMINA * delta)
	var hv := Vector3(p.velocity.x, 0, p.velocity.z)
	var target := wish.normalized() * speed * minf(wish.length(), 1.0) if wish.length() > 0.05 else Vector3.ZERO
	hv = hv.move_toward(target, 9.0 * delta)
	if wish.length() > 0.05:
		p.facing = p.facing.slerp(wish.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized()
	var float_y := w.surface - FLOAT_DEPTH
	var vy := clampf((float_y - p.global_position.y) * 4.0, -3.0, 3.0)
	# jump at the surface hops out (onto a bank, if there is one in reach)
	if p._jump_buffer > 0.0 and p.global_position.y > float_y - 0.25:
		p._jump_buffer = 0.0
		vy = HOP_OUT
		_hop = 0.6
	p.velocity = Vector3(hv.x, vy, hv.z)
	p.move_and_slide()
	p.animator.update_locomotion(hv.length() if hv.length() > 0.3 else 0.0, true, 0.0)
