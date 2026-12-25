class_name Footwork
extends RefCounted
## Which way the legs go when the body aims one way and moves another. The
## animation library (43 CC0 clips) has no strafe and no backward walk, so
## the hips turn towards the movement as far as the chest can still aim,
## and a body moving away from its aim walks its own stride backwards. The
## feet then always travel along the ground they cover. What the hips do
## not take of the turn, the stride does (SideStep).

## The furthest the hips turn from the aim (RifleHold bends the chest back
## by as much as RifleHold.TURN).
const HIPS := 0.45
## Past this angle from the aim, the stride is played backwards.
const BACK_FROM := 1.75
const SIDE_SPEED := 3.4       ## nor goes sideways faster
const BACK_SPEED := 3.0       ## nobody backs away faster than this, m/s


## For a body moving along `move` and aiming along `aim`: {yaw: the way the
## hips face (atan2(x, z)), back: play the stride backwards, turn: from the
## hips to the way the stride runs}.
static func legs(move: Vector3, aim: Vector3) -> Dictionary:
	var to_aim := atan2(aim.x, aim.z)
	if Vector2(move.x, move.z).length() < 0.05:
		return {"yaw": to_aim, "back": false, "turn": 0.0}
	var off := wrapf(atan2(move.x, move.z) - to_aim, -PI, PI)
	var back := absf(off) > BACK_FROM
	if back:
		off = wrapf(off + PI, -PI, PI)
	var hips := clampf(off, -HIPS, HIPS)
	return {"yaw": wrapf(to_aim + hips, -PI, PI), "back": back, "turn": off - hips}


## How fast a body aiming along `aim` may move along `move`, m/s.
static func pace(move: Vector3, aim: Vector3, full: float) -> float:
	var l := legs(move, aim)
	if bool(l.back):
		return minf(full, BACK_SPEED)
	return minf(full, lerpf(full, SIDE_SPEED, clampf(absf(float(l.turn)) / 0.8, 0.0, 1.0)))
