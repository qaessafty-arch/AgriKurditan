class_name Momentum
extends RefCounted
## The weight of a moving body: it leans into a start, back against a stop
## and inwards on a turn. Angles as HitFlinch.lean: x tips the top forward,
## y towards the body's right.

const FORWARD := 0.014         ## radians for each m/s2
const TURN := 0.02             ## for each m/s times rad/s
const MOST := Vector2(0.13, 0.12)

var lean := Vector2.ZERO
var _was := Vector3.ZERO
var _yaw := INF
var _pull := 0.0


func update(velocity: Vector3, yaw: float, delta: float) -> Vector2:
	if delta <= 0.0:
		return lean
	var v := Vector3(velocity.x, 0.0, velocity.z)
	if _yaw == INF:
		_yaw = yaw
		_was = v
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw))
	_pull = lerpf(_pull, (v - _was).dot(ahead) / delta, 1.0 - exp(-10.0 * delta))
	var turning := wrapf(yaw - _yaw, -PI, PI) / delta
	_was = v
	_yaw = yaw
	var want := Vector2(clampf(_pull * FORWARD, -MOST.x, MOST.x), clampf(-turning * v.length() * TURN, -MOST.y, MOST.y))
	lean = lean.lerp(want, 1.0 - exp(-7.0 * delta))
	if lean.length() < 0.0005:
		lean = Vector2.ZERO
	return lean
