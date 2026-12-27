class_name SmoothStep
extends RefCounted
## Draws what the physics moves between two of its ticks. The physics runs 60
## times a second; a screen shows 45, 90 or 120 pictures, and without this a
## car drawn where the last tick left it jumps about a hand's breadth, 7 to 12
## pixels, in every picture at 90 km/h (B40, tests/tools/judder.gd).
##
## Godot does the drawing between (physics interpolation, on in
## project.godot). It is off at the root (Settings), since most of the world
## is placed once or moved each frame, and on for the bodies that call `on`.

const JUMP := 6.0              ## further than this in one tick it was put there, m


## Called by a body the physics moves, when it enters the tree.
static func on(n: Node3D) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON


## Inside such a body, for what is posed every frame (a skeleton).
static func off(n: Node) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Where `n` is drawn now. Asked of a part that is posed each frame, Godot
## answers with the picture before: it is taken from the body that carries it.
static func at(n: Node3D) -> Transform3D:
	if not n.is_inside_tree():
		return n.global_transform
	var body := n
	while body and not body.is_physics_interpolated_and_enabled():
		body = body.get_parent() as Node3D
	if body == null:
		return n.global_transform
	var shown := body.get_global_transform_interpolated()
	return shown if body == n else shown * body.global_transform.affine_inverse() * n.global_transform


## Once a tick: a body that was put somewhere else is not swept across the
## screen to it. `was` is what this returned the tick before.
static func moved(n: Node3D, was: Vector3) -> Vector3:
	var now := n.global_position
	if was.distance_squared_to(now) > JUMP * JUMP:
		n.reset_physics_interpolation()
	return now
