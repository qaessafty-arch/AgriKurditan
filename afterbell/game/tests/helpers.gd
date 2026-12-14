class_name TestWorld
extends RefCounted
## Small physics worlds for tests.

static func box(parent: Node, center: Vector3, size: Vector3, layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	parent.add_child(b)
	b.global_position = center
	return b


## A 40x40 floor with its top at y = 0.
static func floor(parent: Node, layer := 1) -> StaticBody3D:
	return box(parent, Vector3(0, -0.5, 0), Vector3(40, 1, 40), layer)


static func player(parent: Node, pos: Vector3) -> Player:
	var p := Player.new()
	parent.add_child(p)
	p.global_position = pos
	p.last_safe_position = pos
	return p
