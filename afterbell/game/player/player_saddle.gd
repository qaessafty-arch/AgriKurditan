class_name PlayerSaddle
extends RefCounted
## The player on one of Rojan's rides (RideMount): walking up beside it,
## swinging into the saddle, riding, and getting down again. The mount moves
## itself (ride_step); this keeps the player on it, hands the controls over
## and tells the panel (Events.ride_changed). The story's bonded mounts keep
## their own rider (MountRider).

const HOLD := "ride"           ## Player.hold_mode in the saddle: no gun, no car
const UP_TIME := 1.45
const DOWN_TIME := 1.05
const REACH := 3.4
const GUN_ARC := 1.9           ## how far round from straight ahead a rider can shoot, radians
const HIPS := 0.90             ## the hips over the player's feet, standing

var mount: RideMount
var state := ""                ## "", "up", "on", "down"
var t := 0.0
var side := 1                  ## the side it is mounted from: 1 left
var pose: RiderPose
var _p: Player
var _from := Vector3.ZERO
var _yaw_from := 0.0
var _hud_t := 0.0


func _init(player: Player) -> void:
	_p = player


var on: bool:
	get: return mount != null


func riding() -> bool:
	return state == "on"


## A gun can be used from here: a horse, not the eagle.
func armed() -> bool:
	return riding() and is_instance_valid(mount) and mount.medium == "land" and _p.firearm.gun_first


## Whether a rider can turn far enough to shoot along `dir`.
func reaches(dir: Vector3) -> bool:
	return absf(wrapf(atan2(dir.x, dir.z) - mount.yaw, -PI, PI)) <= GUN_ARC


func get_on(m: RideMount) -> bool:
	var afloat := m is RowBoat        # it can be climbed into from the water
	if on or m == null or not m.can_mount(_p) or _p.dead or _p.stats.is_down() or _p.vehicle or _p.seat.on \
			or _p.hold_mode != "" or _p.mount_rider.riding() or (_p.traversal.busy() and not (afloat and _p.traversal.swimming)) or _p.titan.is_giant() \
			or _p.global_position.distance_to(m.global_position) > REACH:
		return false
	_p._drop_crouch()
	_p.combat.cancel_attack()
	_p.firearm.trigger_held = false
	_p.traversal.swimming = false
	mount = m
	m.rider = _p
	m.ridden_at = Time.get_ticks_msec()
	state = "up"
	t = 0.0
	side = 1 if m.beside(1).distance_to(_p.global_position) <= m.beside(-1).distance_to(_p.global_position) else -1
	_from = _p.global_position
	_yaw_from = _p.model.rotation.y
	_p.velocity = Vector3.ZERO
	_p.hold_mode = HOLD
	_p._body_shape.disabled = true
	_sit()
	pose.begin(m, side)
	return true


func get_off() -> bool:
	if state != "on":
		return false
	if not mount.can_dismount():
		Events.toast_requested.emit("Land first")
		return false
	if mount is RowBoat:
		side = (mount as RowBoat).best_side(side)
	# down on the side it was mounted from, or the other when that is blocked
	if not _open(side):
		if not _open(-side):
			Events.toast_requested.emit("No room to get down")
			return false
		side = -side
	state = "down"
	t = 0.0
	pose.side = side
	return true


func _open(s: int) -> bool:
	var at := mount.beside(s)
	if absf(at.y - mount.global_position.y) > 1.1 or mount.water_depth(at.x, at.z) > 1.2:
		return false
	var q := PhysicsRayQueryParameters3D.create(mount.global_position + Vector3.UP * 1.3, at + Vector3.UP * 1.0, 1, [_p.get_rid(), mount.get_rid()])
	return _p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Off at once: downed, moved by the game, or the mount gave out.
func throw_off() -> void:
	if not on:
		return
	var m := mount
	var at := _p.global_position
	if is_instance_valid(m) and m.is_inside_tree():
		at = m.beside(side)
		at.y = maxf(at.y, m.global_position.y if m.phase != "ground" else at.y)
	_leave(at)


func _leave(at: Vector3) -> void:
	if is_instance_valid(mount) and mount:
		mount.rider = null
	mount = null
	state = ""
	_p.hold_mode = ""
	_p._body_shape.disabled = false
	_p._jump_buffer = 0.0
	_p.global_position = at
	_p.velocity = Vector3.ZERO
	_p.last_safe_position = at
	_p.model.rotation = Vector3(0.0, _p.model.rotation.y, 0.0)
	_p.reset_physics_interpolation()
	if pose:
		pose.end()
	Events.ride_changed.emit({})


func step(delta: float) -> void:
	if not is_instance_valid(mount) or not mount.is_inside_tree():
		mount = null
		_leave(_p.global_position)
		return
	var m := mount
	match state:
		"up":
			t = minf(1.0, t + delta / UP_TIME)
			m.ride_step(delta, Vector3.ZERO, false)
			# a step up beside the stirrup, then the swing (RiderPose)
			var at := m.beside(side, 0.62)
			var walk := smoothstep(0.0, 0.3, t)
			var up := smoothstep(0.3, 1.0, t)
			var seat := _seated()
			_p.global_position = _from.lerp(at, walk).lerp(seat, up)
			_p.model.rotation = Vector3(m.pitch * up, lerp_angle(_yaw_from, m.yaw, walk), m.roll * up)
			pose.go(t, false)
			if t >= 1.0:
				state = "on"
				Events.haptic_requested.emit("light")
		"on":
			var spur := _p.input_enabled and (Input.is_action_pressed(InputActions.SPRINT) or _p.sprint_toggled)
			m.ride_step(delta, _p.wish_direction(), spur)
			if mount == null:
				return   # it threw us in that step
			_p.global_position = _seated()
			_p.model.rotation = Vector3(m.pitch, m.yaw, m.roll)
			_p.velocity = m.velocity
			pose.ride(delta)
		"down":
			t = minf(1.0, t + delta / DOWN_TIME)
			m.ride_step(delta, Vector3.ZERO, false)
			var out := m.beside(side)
			var k := smoothstep(0.25, 1.0, t)
			_p.global_position = _seated().lerp(out, k)
			_p.model.rotation = Vector3(m.pitch, m.yaw, m.roll) * Vector3(1.0 - k, 1.0, 1.0 - k)
			pose.go(1.0 - t, true)
			if t >= 1.0:
				_leave(out)
				return
	# with the gun up they face what they aim at, and friends are told so
	var along := _p.firearm.aiming_along() if armed() and _p.firearm.in_use() else Vector3.ZERO
	_p.facing = along if along != Vector3.ZERO else m.forward()
	_p.last_safe_position = m.beside(side)
	_p.animator.update_locomotion(0.0, true, 0.0)
	_hud_t -= delta
	if _hud_t <= 0.0:
		_hud_t = 0.1
		Events.ride_changed.emit(m.hud_state())


func _seated() -> Vector3:
	var s := mount.seat()
	return s.origin - s.basis.y * HIPS


func input(event: InputEvent) -> void:
	if state != "on":
		return
	if event.is_action_pressed(InputActions.INTERACT):
		get_off()
	elif event.is_action_pressed(InputActions.ITEM):
		_p.use_quick_item()
	elif armed() and _p.firearm.saddle_input(event):
		pass
	else:
		mount.ride_input(event)


## How far out the camera stands, by the ride and its pace.
func camera_size() -> float:
	if not on:
		return 1.0
	var fast := clampf(absf(mount.speed) / 14.0, 0.0, 1.0)
	if mount.medium == "air":
		return (2.7 if mount.phase != "ground" else 2.1) + fast * 0.4
	return 1.38 + fast * 0.22


## Part of a blow lands on the mount.
func shield(amount: float) -> float:
	# in co-op the host counts our health: the whole blow is ours
	if not riding() or not mount.is_alive() or Net.active():
		return amount
	mount.hurt(amount * 0.5)
	return amount * 0.6


func _sit() -> void:
	if pose == null or not is_instance_valid(pose):
		pose = RiderPose.give(_p.model)


## Whistles for the ride that was left somewhere.
func whistle() -> bool:
	if on or _p.dead:
		return false
	Sfx.play_at(&"whistle", _p.global_position + Vector3.UP * 1.6, -2.0)
	# the one ridden last comes; whistled again, the other
	var all := _p.get_tree().get_nodes_in_group(&"rojan_ride")
	all.sort_custom(func(a: Node, b: Node) -> bool: return a.ridden_at > b.ridden_at)
	for n: Node in all:
		if n.has_method(&"call_to") and n.call(&"call_to", _p):
			return true
	Events.toast_requested.emit("Nothing hears you")
	return false
