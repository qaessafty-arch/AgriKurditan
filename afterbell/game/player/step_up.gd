class_name StepUp
extends RefCounted
## A doorstep, a kerb, the edge of a terrace: someone walking at it puts a foot
## up and is on it, without jumping. Player.step_height says how high (0: not
## at all). Only from the ground, only upwards, and only on to something level
## with room to stand over it.

const REACH := 0.14             ## how far on to it the body is tried
const EASE := 7.0               ## the body follows the feet: this fast

var _seen := 0.0                ## how far the drawn body still is below the feet


## Before the move: `going` is the way and the speed across the ground.
func climb(p: Player, going: Vector3, delta: float) -> void:
	_seen = move_toward(_seen, 0.0, maxf(_seen, 0.08) * EASE * delta)
	p.model.position.y = -_seen
	if going.length_squared() < 0.04:
		return
	var from := p.global_transform
	var dir := going.normalized()
	var hit := KinematicCollision3D.new()
	if not p.test_move(from, dir * maxf(going.length() * delta, 0.05), hit):
		return
	if hit.get_normal().y > cos(p.floor_max_angle):
		return                      # a slope: walked up as it is
	var up := Vector3.UP * p.step_height
	if p.test_move(from, up, hit):
		up = hit.get_travel()
	var over := from.translated(up)
	if up.y < 0.05 or p.test_move(over, dir * REACH):
		return                      # a wall, or a ceiling
	if not p.test_move(over.translated(dir * REACH), -up, hit) or hit.get_normal().y < cos(p.floor_max_angle):
		return
	var rise := up.y + hit.get_travel().y
	if rise < 0.02:
		return
	p.global_position += Vector3.UP * (rise + 0.01) + dir * 0.02
	_seen += rise
