class_name Footwork
extends RefCounted
## Which way the legs go when the body aims one way and moves another. The
## animation library (43 CC0 clips) has no strafe and no backward walk, so
## the hips turn towards the movement as far as the chest can still aim,
## and a body moving away from its aim walks its own stride backwards. The
## feet then always travel along the ground they cover.

## The furthest the hips turn from the aim (RifleHold bends the chest back
## by as much as RifleHold.TURN).
const HIPS := 1.2
## Past this angle from the aim, the stride is played backwards.
const BACK_FROM := 1.75
const BACK_SPEED := 3.0       ## nobody backs away faster than this, m/s


## For a body moving along `move` and aiming along `aim`: {yaw: the way the
## hips face (atan2(x, z)), back: play the stride backwards}.
static func legs(move: Vector3, aim: Vector3) -> Dictionary:
	var to_aim := atan2(aim.x, aim.z)
	if Vector2(move.x, move.z).length() < 0.05:
		return {"yaw": to_aim, "back": false}
	var off := wrapf(atan2(move.x, move.z) - to_aim, -PI, PI)
	var back := absf(off) > BACK_FROM
	if back:
		off = wrapf(off + PI, -PI, PI)
	return {"yaw": wrapf(to_aim + clampf(off, -HIPS, HIPS), -PI, PI), "back": back}
