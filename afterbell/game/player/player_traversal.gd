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
##
## Vaulting: JUMP while running at a low obstacle (a fence, a wall, a
## crate, 0.45 to 1.25 m high) hops over it, or up onto it when it is
## deep, along a short scripted arc. The path is checked first: a solid
## top within reach, room for the body above it and where it lands.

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
# Diving (P1 ocean): DODGE at the surface dives; underwater the stick swims
# where the camera looks (look down to go deeper) and JUMP kicks upward.
const DIVE_SPEED := 2.4
const DIVE_SPRINT := 3.8
const KICK_UP := 3.2
const BREATH_MAX := 30.0        # seconds of air
const BREATH_REFILL := 10.0     # seconds of air regained per second at the surface
const DROWN_DPS := 9.0
const HEAD := 1.55              # head height above the feet
const VAULT_MIN := 0.45         # lower than this is a step: walk or jump it
const VAULT_MAX := 1.25         # higher than this is a wall: climb it
const VAULT_REACH := 1.1        # the obstacle's face within this, ahead
const VAULT_DEPTH := 1.4        # thicker than this: land on top (mantle)
const VAULT_TIME := 0.42        # seconds for the hop over
const VAULT_LIFT := 0.3         # the arc clears the top by this
const WORLD := 1

var p: Player
var waters: Array[WaterVolume] = []
var climbs: Array[ClimbSurface] = []
var swimming := false
var climbing: ClimbSurface = null
var _regrab := 0.0
var _hop := 0.0         # after hopping out: free flight, no floating
var diving := false
var breath := BREATH_MAX
var _kick := 0.0
## Swimming beyond this distance from the island's centre, a current pushes
## back (0 = no limit). RegionOcean sets it.
var sea_limit := 0.0
var _current_warned := false
## Mid-vault: the body follows the arc (_v_from, _v_top, _v_to).
var vaulting := false
var _v_t := 0.0
var _v_from := Vector3.ZERO
var _v_top := Vector3.ZERO
var _v_to := Vector3.ZERO


## The head is under the water (the breath meter runs).
func head_under() -> bool:
	var w := water()
	return w != null and p.global_position.y + HEAD < w.surface - 0.05


## DODGE while swimming: dive under (true if it took the press).
func request_dive() -> bool:
	if not swimming or diving:
		return swimming
	diving = true
	p.velocity.y = -3.0
	return true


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
	return swimming or climbing != null or vaulting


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
	if not swimming:
		diving = false
	_breathe(delta)
	if climbing and not climbs.has(climbing):
		_let_go(0.0)
	if vaulting:
		_vault_step(delta)
		return true
	if climbing == null and not swimming:
		climbing = _grab_candidate(wish)
	if climbing:
		_climb(delta)
		return true
	if swimming:
		_swim(delta, wish, w)
		return true
	p.animator.set_mode("crouch" if p.crouching else "ground")
	return false


## The arc over an obstacle ahead along `dir`, or {} if there is none to
## vault: {"top": height above the feet, "land": landing feet position,
## "onto": true when it lands on top}.
func vault_path(dir: Vector3) -> Dictionary:
	if not p.is_inside_tree():
		return {}
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.1:
		return {}
	d = d.normalized()
	var space := p.get_world_3d().direct_space_state
	var feet := p.global_position
	# a face ahead at knee height, none at head height
	var knee := _ray(space, feet + Vector3.UP * 0.35, feet + Vector3.UP * 0.35 + d * VAULT_REACH)
	if knee.is_empty() or (knee.normal as Vector3).y > 0.5:
		return {}
	if not _ray(space, feet + Vector3.UP * (VAULT_MAX + 0.25), feet + Vector3.UP * (VAULT_MAX + 0.25) + d * (VAULT_REACH + 0.4)).is_empty():
		return {}
	var face: Vector3 = knee.position
	var reach := Vector3(face.x - feet.x, 0.0, face.z - feet.z).length()
	# the top: feel down just past the face
	var top_h := _top_at(space, feet, feet + d * (reach + 0.15))
	if top_h < VAULT_MIN or top_h > VAULT_MAX:
		return {}
	# how deep it is: step along until the top drops away
	var depth := 0.15
	var onto := true
	while depth < VAULT_DEPTH:
		depth += 0.2
		if _top_at(space, feet, feet + d * (reach + depth)) < top_h - 0.3:
			onto = false
			break
	var land: Vector3
	if onto:
		land = feet + d * (reach + 0.45) + Vector3.UP * top_h
	else:
		land = feet + d * (reach + depth + 0.45)
		var g := _ray(space, land + Vector3.UP * (top_h + 0.3), land + Vector3.DOWN * 2.5)
		if g.is_empty():
			return {}   # a drop with no floor in reach: don't leap blind
		land = g.position
	# room for the body over the top and where it lands
	var over := feet + d * (reach + 0.2) + Vector3.UP * (top_h + 0.05)
	if not _room(space, over, 0.25, 1.0) or not _room(space, land + Vector3.UP * 0.05, 0.28, Player.STAND_HEIGHT - 0.1):
		return {}
	return {"top": top_h, "land": land, "onto": onto}


## Starts a vault along `dir` if there is a clear one (Player.request_jump
## while running). True if the body is now vaulting.
func try_vault(dir: Vector3) -> bool:
	if vaulting or busy() or p.titan.is_giant() or p.hold_mode != "" or p.dead:
		return false
	var path := vault_path(dir)
	if path.is_empty():
		return false
	vaulting = true
	_v_t = 0.0
	_v_from = p.global_position
	_v_to = path.land
	var mid := (_v_from + _v_to) * 0.5
	# the control point of a quadratic arc sits twice as high as the arc's
	# middle, so the feet at mid-flight clear the top by VAULT_LIFT
	var peak := _v_from.y + float(path.top) + VAULT_LIFT
	_v_top = Vector3(mid.x, 2.0 * peak - mid.y, mid.z)
	p.facing = Vector3(dir.x, 0.0, dir.z).normalized()
	p.velocity = Vector3.ZERO
	p.animator.play_action(&"Jump_Start", 1.6)
	p.vaulted.emit(bool(path.onto))
	return true


func _vault_step(delta: float) -> void:
	_v_t = minf(1.0, _v_t + delta / VAULT_TIME)
	var t := _v_t
	# a quadratic arc through the raised middle point
	var a := _v_from.lerp(_v_top, t)
	var b := _v_top.lerp(_v_to, t)
	var prev := p.global_position
	p.global_position = a.lerp(b, t)
	p.velocity = (p.global_position - prev) / maxf(delta, 0.0001)
	p.animator.update_locomotion(0.0, false, p.velocity.y)
	if _v_t >= 1.0:
		vaulting = false
		var fwd := Vector3(p.facing.x, 0.0, p.facing.z) * Player.JOG_SPEED * 0.6
		p.velocity = fwd   # land in stride
		p.animator.play_action(&"Jump_Land", 1.4)


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD)
	q.exclude = [p.get_rid()]
	return space.intersect_ray(q)


## Height of the solid surface at `at` above `feet` (-1 when none).
func _top_at(space: PhysicsDirectSpaceState3D, feet: Vector3, at: Vector3) -> float:
	var hit := _ray(space, Vector3(at.x, feet.y + VAULT_MAX + 0.2, at.z), Vector3(at.x, feet.y - 0.6, at.z))
	return (hit.position as Vector3).y - feet.y if not hit.is_empty() else -1.0


## Nothing solid in a capsule standing on `base`.
func _room(space: PhysicsDirectSpaceState3D, base: Vector3, radius: float, height: float) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(height, radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = WORLD
	q.exclude = [p.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, base + Vector3.UP * (shape.height * 0.5))
	return space.intersect_shape(q, 1).is_empty()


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


func _breathe(delta: float) -> void:
	if head_under():
		breath = maxf(0.0, breath - delta)
		if breath <= 0.0:
			p.stats.damage(DROWN_DPS * delta, true)
	else:
		breath = minf(BREATH_MAX, breath + BREATH_REFILL * delta)


func _swim(delta: float, wish: Vector3, w: WaterVolume) -> void:
	p.animator.set_mode("swim")
	_kick = maxf(0.0, _kick - delta)
	if diving:
		_dive(delta, w)
		return
	var speed := SWIM_SPEED
	if wish.length() > 0.05 and p.sprint_held() and not p.stats.exhausted:
		speed = SWIM_SPRINT
		p.stats.drain_stamina(SWIM_STAMINA * delta)
	var hv := Vector3(p.velocity.x, 0, p.velocity.z)
	var target := wish.normalized() * speed * minf(wish.length(), 1.0) if wish.length() > 0.05 else Vector3.ZERO
	hv = hv.move_toward(target, 9.0 * delta)
	if wish.length() > 0.05:
		p.facing = p.facing.slerp(wish.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized()
	var float_y := w.surface - FLOAT_DEPTH + w.wave_at(p.global_position)
	hv += _current()
	var vy := clampf((float_y - p.global_position.y) * 4.0, -3.0, 3.0)
	# jump at the surface hops out (onto a bank, if there is one in reach)
	if p._jump_buffer > 0.0 and p.global_position.y > float_y - 0.25:
		p._jump_buffer = 0.0
		vy = HOP_OUT
		_hop = 0.6
	p.velocity = Vector3(hv.x, vy, hv.z)
	p.move_and_slide()
	p.animator.update_locomotion(hv.length() if hv.length() > 0.3 else 0.0, true, 0.0)


## Under the surface: the stick moves along the camera's view, pitch and
## all; JUMP kicks up; with no input the body drifts gently upward.
func _dive(delta: float, w: WaterVolume) -> void:
	var mi := p.move_input()
	var cam := p.get_viewport().get_camera_3d()
	var b := cam.global_basis if cam else Basis()
	var dir := (-b.z * -mi.y + b.x * mi.x)
	var speed := DIVE_SPEED
	if dir.length() > 0.05 and p.sprint_held() and not p.stats.exhausted:
		speed = DIVE_SPRINT
		p.stats.drain_stamina(SWIM_STAMINA * delta)
	if p._jump_buffer > 0.0:
		p._jump_buffer = 0.0
		_kick = 0.5
	var target := dir.limit_length(1.0) * speed
	if _kick > 0.0:
		target.y = maxf(target.y, KICK_UP)
	elif dir.length() < 0.05:
		target.y = 0.35        # slow drift up
	p.velocity = p.velocity.move_toward(target + _current(), 7.0 * delta)
	var flat := Vector3(p.velocity.x, 0, p.velocity.z)
	if flat.length() > 0.3:
		p.facing = p.facing.slerp(flat.normalized(), clampf(5.0 * delta, 0.0, 1.0)).normalized()
	# back at the surface: swim there again
	var float_y := w.surface - FLOAT_DEPTH
	if p.global_position.y >= float_y and p.velocity.y > 0.0:
		diving = false
	p.global_position.y = minf(p.global_position.y, float_y + 0.05)
	p.move_and_slide()
	p.animator.update_locomotion(p.velocity.length() if p.velocity.length() > 0.3 else 0.0, true, 0.0)


## Far out at sea a current turns the swimmer back toward the island.
func _current() -> Vector3:
	if sea_limit <= 0.0:
		return Vector3.ZERO
	var flat := Vector2(p.global_position.x, p.global_position.z)
	var over := flat.length() - sea_limit
	if over <= 0.0:
		_current_warned = false
		return Vector3.ZERO
	if not _current_warned:
		_current_warned = true
		Events.toast_requested.emit("A cold current turns you back")
	var back := -flat.normalized() * minf(1.0 + over * 0.4, 6.0)
	return Vector3(back.x, 0, back.y)
