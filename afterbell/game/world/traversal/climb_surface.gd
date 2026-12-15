class_name ClimbSurface
extends Area3D
## A climbable face (ivy, a rope net, a ledge wall). The area sits in front
## of the wall; `normal` points out of the wall. Pushing into the wall
## while inside starts a climb (Player.traversal).

var normal := Vector3.BACK
var top := 0.0          # world height of the climbable top edge


## A climbable patch `width` × `height` whose base centre is `base`, facing
## `p_normal` (horizontal). Adds a visible ivy sheet unless `visual` is false.
static func make(base: Vector3, width: float, height: float, p_normal: Vector3, visual := true) -> ClimbSurface:
	var c := ClimbSurface.new()
	c.normal = Vector3(p_normal.x, 0, p_normal.z).normalized()
	c.position = base + c.normal * 0.45 + Vector3.UP * height * 0.5
	c.set_meta("height", height)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(width, height + 0.6, 0.9)
	cs.shape = b
	c.add_child(cs)
	if visual:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(width, height)
		mi.mesh = q
		mi.position = Vector3(0, 0, -0.4)   # local +Z is the normal once _ready turns the area
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("3f5a2a")
		m.roughness = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		c.add_child(mi)
	return c


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false


func _ready() -> void:
	# face the normal: the local -Z/+Z plane of the box spans the wall
	look_at(global_position - normal, Vector3.UP)
	top = global_position.y + float(get_meta("height", 2.0)) * 0.5
	body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			(b as Player).traversal.enter_climb(self))
	body_exited.connect(func(b: Node3D) -> void:
		if b is Player:
			(b as Player).traversal.leave_climb(self))
