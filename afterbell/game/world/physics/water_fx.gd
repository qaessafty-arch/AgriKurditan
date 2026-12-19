class_name WaterFx
extends RefCounted
## Water effects shared by the sea and every other water volume: a splash
## (spray, a spreading ring and a sound) sized by the body that makes it,
## and a swimmer's wake (small rings left behind and a spray at the bow).

static var _spray_mat: StandardMaterial3D
static var _ring_mesh: TorusMesh
## Splashes made since start (tests).
static var splashes := 0


## A burst of spray and a ring at `pos` (on the surface). Bigger `scale` for
## bigger bodies: a crate is ~1, a giant 3.
static func splash(parent: Node, pos: Vector3, scale := 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	splashes += 1
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.emitting = false
	cp.amount = int(24 * scale) + 8
	cp.lifetime = 0.9
	cp.explosiveness = 0.95
	cp.direction = Vector3.UP
	cp.spread = 35.0
	cp.initial_velocity_min = 2.5 * scale
	cp.initial_velocity_max = 5.0 * scale
	cp.gravity = Vector3(0, -12, 0)
	cp.scale_amount_min = 0.5
	cp.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14) * sqrt(scale)
	qm.material = _spray()
	cp.mesh = qm
	parent.add_child(cp)
	cp.global_position = pos
	cp.emitting = true
	ring(parent, pos, scale)
	Sfx.play_at(&"splash", pos, -4.0 + 4.0 * minf(scale - 1.0, 1.0), randf_range(0.9, 1.1) / sqrt(maxf(scale, 0.3)))
	parent.get_tree().create_timer(1.6).timeout.connect(cp.queue_free)


## A ring that spreads on the water and fades. `scale` 1 grows to 4 m.
static func ring(parent: Node, pos: Vector3, scale := 1.0, life := 1.4, alpha := 0.7) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.42
		_ring_mesh.outer_radius = 0.5
		_ring_mesh.rings = 24
		_ring_mesh.ring_segments = 4
	mi.mesh = _ring_mesh
	mi.scale = Vector3(1, 0.05, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.92, 0.97, 1.0, alpha)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.03
	var tw := mi.create_tween().set_parallel(true)
	var r := 3.0 * scale + 1.0
	tw.tween_property(mi, "scale", Vector3(r, 0.05, r), life).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)


## One beat of a swimmer's wake at `pos` (on the surface), moving along
## `velocity`: a faint ring left behind and a little spray at the front.
## `size` 1 is a person, more for a giant or a big swimmer.
static func wake(parent: Node, pos: Vector3, velocity: Vector3, size := 1.0) -> void:
	var v := Vector3(velocity.x, 0.0, velocity.z)
	var speed := v.length()
	if speed < 0.3 or parent == null or not parent.is_inside_tree():
		return
	var dir := v / speed
	ring(parent, pos - dir * 0.4 * size, 0.25 * size, 1.1, 0.45)
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.amount = int(6 * size) + 2
	cp.lifetime = 0.5
	cp.explosiveness = 0.8
	cp.direction = Vector3(dir.x, 1.4, dir.z)
	cp.spread = 40.0
	cp.initial_velocity_min = 0.8
	cp.initial_velocity_max = 1.4 + speed * 0.3
	cp.gravity = Vector3(0, -9, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.08, 0.08) * sqrt(size)
	qm.material = _spray()
	cp.mesh = qm
	parent.add_child(cp)
	cp.global_position = pos + dir * 0.35 * size
	cp.emitting = true
	parent.get_tree().create_timer(1.0).timeout.connect(cp.queue_free)


static func _spray() -> StandardMaterial3D:
	if _spray_mat == null:
		_spray_mat = StandardMaterial3D.new()
		_spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spray_mat.albedo_color = Color(0.9, 0.97, 1.0, 0.85)
		_spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return _spray_mat
