class_name GunDrop
extends RigidBody3D
## A gun out of somebody's hands: a real body with the gun's shape that
## falls, tumbles and comes to rest. A picture only, on each machine by
## itself; nothing is picked up from it.

const LAST := 30.0             ## seconds it lies there, as the fallen do
const MAX_LYING := 10
const MASS := 3.6

static var _lying: Array = []


## Lets the gun `id` go at `at`, with `push` (m/s).
static func fall(parent: Node, id: String, at: Transform3D, push: Vector3) -> GunDrop:
	var mesh := GunModels.mesh(id)
	if mesh == null or parent == null or not parent.is_inside_tree():
		return null
	var still: Array[GunDrop] = []
	for old: Variant in _lying:      # some went with their scene
		if is_instance_valid(old) and not (old as Node).is_queued_for_deletion():
			still.append(old)
	_lying = still
	if _lying.size() >= MAX_LYING:
		(_lying.pop_front() as GunDrop).queue_free()
	var g := GunDrop.new()
	g.name = "FallenGun"
	g.mass = MASS if not GunModels.is_short(id) else 0.9
	g.collision_layer = 0
	g.collision_mask = 1
	g.continuous_cd = true
	g.angular_damp = 1.2
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.12
	g.physics_material_override = pm
	var box := mesh.get_aabb()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = -box.get_center()
	g.add_child(mi)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = box.size.max(Vector3.ONE * 0.03)
	cs.shape = s
	g.add_child(cs)
	parent.add_child(g)
	var b := at.basis.orthonormalized()
	g.global_transform = Transform3D(b, at.origin + b * box.get_center())
	g.linear_velocity = push + Vector3.UP * 0.8
	g.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
	_lying.append(g)
	g.get_tree().create_timer(LAST, false).timeout.connect(g.queue_free)
	return g


## Rojan's ground is only solid near the player: further off it is held at
## the height the terrain says.
func _physics_process(_delta: float) -> void:
	var t := RojanSoldier.terrain
	if t == null or freeze:
		return
	var floor_y := t.height(global_position.x, global_position.z)
	if global_position.y < floor_y - 0.05:
		global_position.y = floor_y + 0.03
		linear_velocity = Vector3.ZERO
		freeze = true
