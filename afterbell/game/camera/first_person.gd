class_name FirstPerson
extends SkeletonModifier3D
## The view from the player's own eyes on Rojan (Settings, a key and a touch
## button turn it on). It gives CameraRig the place of the eyes, taken from
## the head and steadied so that a run does not shake the view, and puts the
## player's own head away while the camera is inside it. The body, the arms
## and the gun stay: they are the same ones everybody else sees.

const UP := 0.13               ## the eyes from the head's joint
const AHEAD := 0.13
const OVER_SHOULDER := 0.15
const NEAR := 0.05
const FAR_NEAR := 0.08         ## CameraRig's own near plane
const FOV := 68.0
const PITCH_MIN := -78.0
const PITCH_MAX := 65.0
const STEADY := 7.0            ## per second on foot; seated the head hardly moves
const SETTING := "gameplay/first_person"

var on := false
var _p: Player
var _head := -1
var _arm := -1
var _head_at := Vector3(0.0, 1.55, 0.05)   ## in the skeleton, after every other modifier
var _arm_at := Vector3(0.0, 1.4, 0.0)
var _off := Vector3.INF        ## the head from the player's feet, in the body's own turn


static func of(p: Player) -> FirstPerson:
	var f := p.model.skeleton.get_node_or_null(^"FirstPerson") as FirstPerson
	if f == null:
		f = FirstPerson.new()
		f.name = "FirstPerson"
		f._p = p
		f._head = p.model.skeleton.find_bone(p.model.bone("Head"))
		f._arm = p.model.skeleton.find_bone(p.model.bone("upperarm_r"))
		f._head_at = p.model.skeleton.get_bone_global_pose(f._head).origin
		f._arm_at = p.model.skeleton.get_bone_global_pose(f._arm).origin
		f.active = false
		p.model.skeleton.add_child(f)      # last: after the aim has turned the head
	return f


## Whether the view can be from the eyes now: not down, under a scope (which
## has its own), swimming or in a giant's body.
static func fits(p: Player, scope: float) -> bool:
	return not p.dead and not p.stats.is_down() and scope <= 1.0 and not p.titan.is_giant() and not p.traversal.swimming


static func toggle() -> void:
	Settings.set_value(SETTING, not Settings.get_value(SETTING))


func turn(p_on: bool) -> void:
	if p_on == on:
		return
	on = p_on
	active = p_on
	_p.model.own_eyes = p_on
	_off = Vector3.INF
	if not on and _head >= 0:
		get_skeleton().reset_bone_pose(_head)


## Seated the eyes go with the seat; on foot they are steadied.
func eye(delta: float, yaw: float) -> Vector3:
	var seated := _p.vehicle != null or _p.seat.on or _p.saddle.on
	var b := Basis(Vector3.UP, _p.model.global_rotation.y)
	# where the last pose left the head, moved along with the body since
	var sk := get_skeleton().global_transform
	var now := b.inverse() * (sk * _head_at - _p.global_position)
	# a crouch or a run bends the neck; the eyes stay above the gun's sights
	now.y = maxf(now.y, (sk * _arm_at).y - _p.global_position.y + OVER_SHOULDER)
	_off = now if _off == Vector3.INF else _off.lerp(now, 1.0 - exp(-(24.0 if seated else STEADY) * delta))
	return _p.global_position + b * _off + Vector3.UP * UP + Vector3(-sin(yaw), 0.0, -cos(yaw)) * AHEAD


func _process_modification() -> void:
	if _head >= 0:
		_head_at = get_skeleton().get_bone_global_pose(_head).origin
		_arm_at = get_skeleton().get_bone_global_pose(_arm).origin
		get_skeleton().set_bone_pose_scale(_head, Vector3.ONE * 0.001)
