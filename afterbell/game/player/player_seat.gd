class_name PlayerSeat
extends RefCounted
## Sitting down: the player slides onto a seat, stays there with the camera
## free to look round, and gets up by moving. The action button does
## whatever the seat is for (`used`), and `prompt` is what it says; empty
## when there is nothing to do. Whoever offers the seat sets it all up
## (RojanTea). Single-player for now: nothing about it is sent in co-op.

signal used
signal left

const SLIDE := 0.7            ## seconds to sit down
const HOLD := "sit"           ## Player.hold_mode while seated: no gun, no car

var on := false
var prompt := ""
var out := Vector3.ZERO       ## where to stand again
var _p: Player
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _yaw := 0.0
var _t := 0.0


func _init(player: Player) -> void:
	_p = player


## Sits at `at`, facing `yaw`; gets up to `p_out`. False when the player
## cannot sit now.
func take(at: Vector3, yaw: float, p_out: Vector3) -> bool:
	if on or _p.dead or _p.stats.is_down() or _p.vehicle or _p.hold_mode != "" \
			or _p.mount_rider.riding() or _p.traversal.busy() or _p.titan.is_giant() or not _p.is_on_floor():
		return false
	_p._drop_crouch()
	_p.combat.cancel_attack()
	on = true
	prompt = ""
	out = p_out
	_from = _p.global_position
	_to = at
	_yaw = yaw
	_t = 0.0
	_p.velocity = Vector3.ZERO
	_p.hold_mode = HOLD
	_p._body_shape.disabled = true
	_p.animator.ease_idle(&"Sitting_Idle")
	return true


func settled() -> bool:
	return on and _t >= 1.0


func step(delta: float, wish: Vector3) -> void:
	_t = minf(1.0, _t + delta / SLIDE)
	var k := smoothstep(0.0, 1.0, _t)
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
	_p.hold_mode = ""
	_p._body_shape.disabled = false
	_p._jump_buffer = 0.0
	_p.animator.ease_idle(&"Idle")
	_p.global_position = out
	_p.last_safe_position = out
	left.emit()
