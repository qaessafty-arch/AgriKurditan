class_name PlayerSeat
extends RefCounted
## Sitting down: the player slides onto a seat, stays there with the camera
## free to look round, and gets up by moving. The action button does
## whatever the seat is for (`used`), and `prompt` is what it says; empty
## when there is nothing to do. Whoever offers the seat sets it all up
## (RojanTea). A place in a friend's vehicle is a seat too (`ride`): it
## carries the player along, and the action button gets them out.

signal used
signal left

const SLIDE := 0.7            ## seconds to sit down
const HOLD := "sit"           ## Player.hold_mode while seated: no gun, no car

var on := false
var prompt := ""
var lying := false             ## on a bed
var carrier: Offroader        ## what carries the seat, or null
var out := Vector3.ZERO       ## where to stand again
var _p: Player
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _yaw := 0.0
var _t := 0.0
var _place := 0
var carried := false           ## the seat is (or was, until it is noticed) a vehicle's


func _init(player: Player) -> void:
	_p = player


## Sits at `at`, facing `yaw`; gets up to `p_out`. False when the player
## cannot sit now. `how`: on a "chair", cross-legged on the "floor", or on
## the back on a "bed".
func take(at: Vector3, yaw: float, p_out: Vector3, how := "chair") -> bool:
	if on or _p.dead or _p.stats.is_down() or _p.vehicle or _p.hold_mode != "" \
			or _p.mount_rider.riding() or _p.traversal.busy() or _p.titan.is_giant() or not _p.is_on_floor():
		return false
	_p._drop_crouch()
	_p.combat.cancel_attack()
	on = true
	lying = how == "bed"
	prompt = ""
	out = p_out
	_from = _p.global_position
	_to = at
	_yaw = yaw
	_t = 0.0
	_p.velocity = Vector3.ZERO
	_p.hold_mode = HOLD
	_p._body_shape.disabled = true
	_p.animator.ease_idle(&"Sitting_Idle" if how == "chair" else &"Idle")
	if how != "chair" and _p.model.skeleton:
		RestPose.of(_p.model).how = how
	return true


## Into place `n` of a friend's vehicle. False when the player cannot now.
func ride(c: Offroader, n: int) -> bool:
	if not take(c.place(n).origin, 0.0, _p.global_position):
		return false
	carrier = c
	carried = true
	_place = n
	prompt = "Get out"
	_p.animator.ease_idle(&"Idle")
	_p.animator.set_mode("ride")
	_p._fold_wings(true)
	Sfx.play_at(&"car_door", c.global_position, -8.0, 1.25)
	return true


func settled() -> bool:
	return on and _t >= 1.0


func step(delta: float, wish: Vector3) -> void:
	_t = minf(1.0, _t + delta / SLIDE)
	var k := smoothstep(0.0, 1.0, _t)
	if carried:
		if not is_instance_valid(carrier) or not carrier.is_inside_tree():
			leave()
			return
		var at := carrier.place(_place)
		_p.global_position = _from.lerp(at.origin, k) + Vector3.UP * sin(PI * k) * 0.12
		_p.model.rotation = (at.basis.orthonormalized() * Basis(Vector3.UP, PI)).get_euler()
		_p.facing = Vector3(sin(_p.model.rotation.y), 0.0, cos(_p.model.rotation.y))
		_p.animator.update_locomotion(0.0, true, 0.0)
		return
	_p.global_position = _from.lerp(_to, k)
	_p.facing = Vector3(sin(_yaw), 0.0, cos(_yaw))
	_p.model.rotation.y = lerp_angle(_p.model.rotation.y, _yaw, k)
	_p.animator.update_locomotion(0.0, true, 0.0)
	if _t >= 1.0 and _p.input_enabled and wish.length() > 0.5:
		leave()


## Up again, beside the seat (also when hurt, or when the company goes).
func leave() -> void:
	if not on:
		return
	on = false
	prompt = ""
	if carried:
		_step_out()
	_p.hold_mode = ""
	var rest := _p.model.skeleton.get_node_or_null(^"RestPose") as RestPose if _p.model and _p.model.skeleton else null
	if rest:
		rest.how = ""
	_p._body_shape.disabled = false
	_p._jump_buffer = 0.0
	_p.animator.ease_idle(&"Idle")
	_p.global_position = out
	_p.last_safe_position = out
	left.emit()


func _step_out() -> void:
	if is_instance_valid(carrier) and carrier.is_inside_tree():
		out = carrier.exit_point(1.0)
		if out == Vector3.INF:
			out = carrier.global_position + Vector3.UP * 2.0
		Sfx.play_at(&"car_door", carrier.global_position, -6.0)
	carrier = null
	carried = false
	_p.animator.set_mode("ground")
	_p._fold_wings(false)
	_p.model.rotation = Vector3(0.0, _p.model.rotation.y, 0.0)
