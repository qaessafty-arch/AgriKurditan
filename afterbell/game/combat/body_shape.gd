class_name BodyShape
extends RefCounted
## Where on a person a round lands: the whole standing or crouched figure
## from the feet to the head, as wide as a chest, and nothing beside it. It
## took the place of one ball round the chest, which counted near misses as
## hits and let rounds through the legs. Pure numbers; damage is applied by
## whoever asks.

const WIDE := 0.27             ## metres from the middle to the side
const TOUCH := 0.10            ## added at full aim assist: a thumb is no mouse
const LEG := 0.75              ## a round in the leg does this share
const KNEE := 0.44             ## the lower share of the figure that is leg


## The figure's middle line, [feet, head]; [] for one without a head_point,
## for an animal (hit_radius) and for one lying down.
static func line(n: Object) -> Array[Vector3]:
	if not n.has_method(&"head_point") or n.get(&"hit_radius") != null or n.get(&"prone") == true or not n is Node3D:
		return []
	var feet := (n as Node3D).global_position + Vector3.UP * 0.12
	var head: Vector3 = n.call(&"head_point")
	if head.y - feet.y > 0.5 and head.distance_to(feet) < 2.6:
		return [feet, head]
	return []


static func wide() -> float:
	return WIDE + TOUCH * clampf(float(Settings.get_value("gameplay/aim_assist")), 0.0, 1.0)


## How far along the round's way it meets the figure `l`, or -1.
static func along(from: Vector3, dir: Vector3, reach: float, l: Array[Vector3], half: float) -> float:
	var two := Geometry3D.get_closest_points_between_segments(from, from + dir * reach, l[0], l[1])
	if two[0].distance_to(two[1]) > half:
		return -1.0
	return from.distance_to(two[0])


## The share of its damage a round does at `point` of `n`.
static func share(n: Object, point: Vector3) -> float:
	var l := line(n)
	if l.is_empty():
		return 1.0
	return LEG if inverse_lerp(l[0].y, l[1].y, point.y) < KNEE else 1.0
