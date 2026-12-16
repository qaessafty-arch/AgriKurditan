class_name EnemySenses
extends RefCounted
## What an enemy knows about its target: sight (a view cone with a line of
## sight check), hearing (close range, any direction), and memory (where the
## target was last seen, and for how long it has been out of sight).
##
## Sight is checked a few times a second, not every frame, so a camp of
## enemies costs a handful of raycasts per second on mobile.

const VIEW_ARC := 130.0        ## degrees, centred on facing
const HEAR_RANGE := 5.0        ## heard in any direction inside this
const CHECK_EVERY := 0.25
const EYE := 1.5               ## eye height above the feet
const WORLD_MASK := 1          ## static world geometry

var sees := false
var last_seen := Vector3.INF   ## INF = never seen
var unseen_for := 0.0          ## seconds since last seen
var _check := 0.0


func has_memory() -> bool:
	return last_seen != Vector3.INF


func forget() -> void:
	last_seen = Vector3.INF
	unseen_for = 0.0
	sees = false


## Called each physics frame by the enemy. `body` is the enemy, `facing` its
## look direction, `tgt` the current target (or null), `sight` its range.
func update(body: Node3D, facing: Vector3, tgt: Node3D, sight: float, delta: float) -> void:
	_check -= delta
	if tgt == null:
		sees = false
		unseen_for += delta
		return
	if _check <= 0.0:
		_check = CHECK_EVERY
		sees = perceives(body, facing, tgt.global_position, sight)
		if sees:
			last_seen = tgt.global_position
	if sees:
		unseen_for = 0.0
	else:
		unseen_for += delta


## Alerted by a hit or an ally's call: the target is known to be here now.
func alert(at: Vector3) -> void:
	last_seen = at
	unseen_for = 0.0
	sees = true
	_check = CHECK_EVERY


func perceives(body: Node3D, facing: Vector3, at: Vector3, sight: float) -> bool:
	var to := at - body.global_position
	to.y = 0.0
	var dist := to.length()
	if dist > sight:
		return false
	if dist <= HEAR_RANGE:
		return true
	if not in_view(facing, to):
		return false
	return clear_line(body, at)


static func in_view(facing: Vector3, to: Vector3) -> bool:
	var f := Vector3(facing.x, 0.0, facing.z)
	if f.length() < 0.01 or to.length() < 0.01:
		return true
	return rad_to_deg(f.normalized().angle_to(to.normalized())) <= VIEW_ARC * 0.5


static func clear_line(body: Node3D, at: Vector3) -> bool:
	if not body.is_inside_tree():
		return true
	var space := body.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * EYE, at + Vector3.UP * 1.2, WORLD_MASK)
	if body is CollisionObject3D:
		q.exclude = [(body as CollisionObject3D).get_rid()]
	return space.intersect_ray(q).is_empty()
