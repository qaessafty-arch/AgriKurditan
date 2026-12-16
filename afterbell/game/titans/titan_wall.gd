class_name TitanWall
extends StaticBody3D
## A wall only a Titan can break (group `destructible_titan`). Normal
## attacks pass it by: it is not in the combatant group. Breaking it is
## permanent (Campaign.world.destroyed) and leaves walkable rubble, so a
## smash can open a route but never close one.

signal broken(w: TitanWall)

const GROUP := &"destructible_titan"

var id := ""
var size := Vector3(6, 4, 1.2)
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var intact := true


static func create(p_id: String, p_size: Vector3, mat: Material) -> TitanWall:
	var w := TitanWall.new()
	w.id = p_id
	w.name = "TitanWall_" + p_id
	w.size = p_size
	w.collision_layer = 1
	w.collision_mask = 0
	w._shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = p_size
	w._shape.shape = bs
	w._shape.position.y = p_size.y * 0.5
	w.add_child(w._shape)
	var kit := MeshKit.new()
	kit.set_scale(&"stone", 2.0)
	# coursed blocks with a cracked, glowing seam: reads as "breakable"
	var rows := int(p_size.y / 0.8)
	for r in rows:
		var off := 0.0 if r % 2 == 0 else 0.6
		var x := -p_size.x * 0.5 - off
		while x < p_size.x * 0.5:
			var x0 := maxf(x, -p_size.x * 0.5)
			var x1 := minf(x + 1.2, p_size.x * 0.5)
			if x1 - x0 > 0.1:
				kit.box(&"stone", Vector3(x0 + 0.02, r * 0.8 + 0.02, -p_size.z * 0.5), Vector3(x1 - x0 - 0.04, 0.76, p_size.z))
			x += 1.2
	kit.box(&"seam", Vector3(-0.08, 0.2, -p_size.z * 0.5 - 0.02), Vector3(0.16, p_size.y - 0.6, p_size.z + 0.04))
	var seam := DimensionBuilder._glow(Color(0.95, 0.6, 0.25), 2.2)
	w._mesh = MeshInstance3D.new()
	w._mesh.mesh = kit.commit({&"stone": mat, &"seam": seam})
	w.add_child(w._mesh)
	return w


func _ready() -> void:
	add_to_group(GROUP)


## Centre used by Titan moves for range checks.
func center() -> Vector3:
	return global_position + Vector3.UP * size.y * 0.5


func reach_radius() -> float:
	return maxf(size.x, size.z) * 0.5


func smash(from: Vector3) -> void:
	if not intact:
		return
	intact = false
	remove_from_group(GROUP)
	Campaign.destroy_prop(id)
	_shape.disabled = true
	_mesh.visible = false
	var parent := get_parent()
	Sfx.play_at(&"slam", center(), 2.0, 0.55)
	Sfx.play_at(&"rumble", center(), 0.0, 0.8)
	VFX.burst(parent, center(), Color(0.8, 0.74, 0.62), 60, 7.0, 0.9)
	VFX.shockwave(parent, global_position, Color(0.95, 0.6, 0.25), 5.0, 0.6)
	Reactions.blast(global_position, 6.0, 6.0)
	Events.camera_shake_requested.emit(0.7)
	_rubble(from)
	broken.emit(self)


## Low rubble: visual only and flat enough to walk over.
func _rubble(from: Vector3) -> void:
	var push := (global_position - from)
	push.y = 0.0
	push = push.normalized() if push.length() > 0.1 else Vector3.FORWARD
	push = global_transform.basis.inverse() * push   # rubble is placed in local space
	push.y = 0.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.68, 0.6)
	m.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for i in 14:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(0.4, 1.0), rng.randf_range(0.2, 0.35), rng.randf_range(0.4, 0.9))
		mi.mesh = bm
		mi.material_override = m
		add_child(mi)
		mi.position = Vector3(rng.randf_range(-size.x * 0.5, size.x * 0.5), 0.12, 0) + push * rng.randf_range(0.3, 3.0)
		mi.rotation.y = rng.randf() * TAU


## Rebuilds the wall as already broken (region load after a save).
func set_broken() -> void:
	intact = false
	remove_from_group(GROUP)
	_shape.disabled = true
	_mesh.visible = false
	_rubble(global_position - Vector3.FORWARD)
