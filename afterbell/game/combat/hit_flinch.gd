class_name HitFlinch
extends RefCounted
## Directional hit reaction layered over the hurt clip: the body lurches the
## way the blow pushes it, from the feet, and springs back. The rig's hurt
## clips (Hit_Chest, Hit_Head) only face forward, so a blow from behind or
## the side read wrong; this lean makes the direction plain.
##
## lean.x is pitch (+ tips the top forward, toward the body's +Z), lean.y is
## roll (+ tips the top toward the body's -X), as Node3D.rotation.x / .z in
## the body's yaw frame (Godot's YXZ order).

const STIFFNESS := 180.0             # spring constant (1/s^2)
const DAMPING := 26.8                # critical: 2 * sqrt(STIFFNESS)
const MAX_LEAN := 0.6                # radians
const LIGHT := 0.16                  # peak lean of a light blow, radians
const HEAVY := 0.3                   # and of a heavy one

## Knockback weight, shared by the enemies: a knocked body slides to a stop
## at KNOCK_FRICTION (slower than a walking body turns, so a blow carries
## it), its slide capped at KNOCK_MAX, and a heavy blow pops it up.
const KNOCK_FRICTION := 8.0          # m/s^2
const KNOCK_MAX := 7.0               # m/s
const HEAVY_HOP := 2.2               # m/s upward

var lean := Vector2.ZERO
var _vel := Vector2.ZERO


## The body's local push direction for a world-space push, given the body's
## yaw (its facing is (sin yaw, cos yaw)): x = toward the body's right
## (+X), y = forward (+Z).
static func local_push(push: Vector3, yaw: float) -> Vector2:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var r := Vector3(cos(yaw), 0, -sin(yaw))
	var h := Vector3(push.x, 0, push.z)
	if h.length() < 0.001:
		return Vector2.ZERO
	h = h.normalized()
	return Vector2(h.dot(r), h.dot(f))


## Kicks the lean: `push` is the world direction the blow drives the body
## (away from the attacker), `peak` the lean it reaches, in radians.
func kick(push: Vector3, yaw: float, peak: float) -> void:
	var p := local_push(push, yaw)
	if p == Vector2.ZERO:
		return
	# an impulse into a critically damped spring peaks at v0 / (w * e)
	var v0 := peak * sqrt(STIFFNESS) * exp(1.0)
	_vel += Vector2(p.y, -p.x) * v0


## The lean for a blow of this kind, scaled down for big bodies.
static func peak_for(kind: Hit.Kind, body_scale := 1.0) -> float:
	return (HEAVY if kind == Hit.Kind.HEAVY else LIGHT) / sqrt(maxf(body_scale, 0.5))


## The knock a blow gives a body of this scale: the hit's push over the
## scale, capped.
static func knock_for(hit: Hit, body_scale := 1.0) -> Vector3:
	return (hit.knockback / maxf(body_scale, 0.5)).limit_length(KNOCK_MAX)


## The push direction of a blow: its knockback, else away from its source.
static func push_of(hit: Hit, body: Node3D) -> Vector3:
	if hit.knockback.length() > 0.01:
		return hit.knockback
	if hit.source and is_instance_valid(hit.source):
		return body.global_position - hit.source.global_position
	return Vector3.ZERO


func update(delta: float) -> Vector2:
	if lean == Vector2.ZERO and _vel == Vector2.ZERO:
		return lean
	# semi-implicit Euler in small steps keeps the spring stable at low fps
	var steps := maxi(1, ceili(delta / 0.008))
	var h := delta / steps
	for i in steps:
		_vel += (-STIFFNESS * lean - DAMPING * _vel) * h
		lean += _vel * h
	lean = lean.limit_length(MAX_LEAN)
	if lean.length() < 0.0005 and _vel.length() < 0.005:
		lean = Vector2.ZERO
		_vel = Vector2.ZERO
	return lean


func is_settled() -> bool:
	return lean == Vector2.ZERO
