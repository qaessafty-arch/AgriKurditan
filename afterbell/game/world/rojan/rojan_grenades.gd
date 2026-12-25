class_name RojanGrenades
extends Node
## The player's grenades on the Rojan map: a few carried, one made good now
## and then, thrown at what the sight is on. Alone or as the host, the blast
## is this machine's; a client asks the host, who checks the throw and owns
## what it does (Net.request_grenade).

signal changed(left: int)
signal thrown(from: Vector3, vel: Vector3)

const CARRIED := 3
const REFILL := 40.0          ## seconds until another one is to hand
const THROW_REACH := 60.0

var player: Player
var left := CARRIED
var _t := -1.0                ## seconds through the throw, below 0 = not throwing
var _refill := 0.0


func setup(p: Player) -> RojanGrenades:
	player = p
	name = "Grenades"
	p.firearm.throw_asked.connect(func() -> void: throw_one())
	return self


func throwing() -> bool:
	return _t >= 0.0


## Starts a throw. False when there is none left or the hands are not free.
func throw_one() -> bool:
	if throwing() or not player.firearm.can_shoot():
		return false
	if left <= 0:
		Events.toast_requested.emit("No grenades. Another in %d s" % ceili(REFILL - _refill))
		Sfx.play_ui(&"fail", -10.0)
		return false
	_t = 0.0
	player.firearm.set_scoped(false)
	player.firearm.gun.reloading = 0.0
	player.firearm.gun.cooldown = maxf(player.firearm.gun.cooldown, RifleHold.TOSS_TIME)
	var hold := RojanKit.hold_of(player.model)
	if hold:
		hold.toss()
	player.animator.action_played.emit(RemotePlayer.TOSS_WORD, 1.0)
	Sfx.play_at(&"grenade_pin", player.global_position + Vector3.UP, -4.0)
	return true


func _physics_process(delta: float) -> void:
	if left < CARRIED:
		_refill += delta
		if _refill >= REFILL:
			_refill = 0.0
			left += 1
			changed.emit(left)
	if _t < 0.0:
		return
	if player.stats.is_down():
		_t = -1.0
		return
	var was := _t
	_t += delta
	# turned to where it is thrown
	var to := target() - player.global_position
	to.y = 0.0
	if to.length() > 0.5 and Vector2(player.velocity.x, player.velocity.z).length() < 0.6:
		player.facing = player.facing.slerp(to.normalized(), clampf(delta * 10.0, 0.0, 1.0)).normalized()
	var goes := RifleHold.TOSS_TIME * RifleHold.TOSS_GOES
	if was < goes and _t >= goes:
		_let_go()
	if _t >= RifleHold.TOSS_TIME:
		_t = -1.0


func _let_go() -> void:
	left -= 1
	changed.emit(left)
	var hold := RojanKit.hold_of(player.model)
	var from := hold.hand() if hold else player.global_position + Vector3.UP * 1.8
	# never from the far side of a wall the arm went through
	var chest := player.global_position + Vector3.UP * 1.3
	var q := PhysicsRayQueryParameters3D.create(chest, from, 1)
	q.exclude = [player.get_rid()]
	if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		from = chest
	var vel := Grenade.lob(from, target())
	var parent := player.get_parent()
	if Net.active() and not Net.is_host():
		Grenade.launch(parent, from, vel, player)
	else:
		Grenade.launch(parent, from, vel, player, foes_of.bind(player))
	thrown.emit(from, vel)


## Whom `who` can hurt here: everyone the other side has, and game.
static func foes_of(who: Node3D) -> Array:
	return PlayerCombat.candidates_for(who.get_tree(), who.get(&"team")).filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false)).map(func(c: Dictionary) -> Node3D: return c.id as Node3D)


## What the middle of the view is on, as far as a throw can matter.
func target() -> Vector3:
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return player.global_position + player.facing * 18.0
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * THROW_REACH, 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var far := from.distance_to(hit.position) if not hit.is_empty() else THROW_REACH
	return from + dir * GunSight.ground_distance(from, dir, far)
