class_name GunFx
extends RefCounted
## What a rifle shot looks like: a short thin tracer that flies, a flash at
## the muzzle for a frame or two, and a puff of dust where the round lands.
## Flat colours, no lights and no particles, so a firefight costs a phone a
## few small draws. Meshes and materials are shared.

const TRACER_LENGTH := 9.0
const TRACER_SPEED := 420.0         ## metres a second, as drawn
const FAR := 160.0                  ## no flash or puff further from the camera

static var _box: BoxMesh
static var _star: ArrayMesh
static var _puff: QuadMesh


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _place(parent: Node, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _seen(parent: Node, at: Vector3) -> bool:
	var cam := parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	return cam != null and cam.global_position.distance_to(at) < FAR


## One round from `from` to `to`. `landed`: it struck wall or ground.
static func shot(parent: Node, from: Vector3, to: Vector3, landed: bool) -> void:
	if parent == null or not parent.is_inside_tree() or from.distance_to(to) < 0.5:
		return
	tracer(parent, from, to)
	if _seen(parent, from):
		flash(parent, from, (to - from).normalized())
	if landed and _seen(parent, to):
		puff(parent, to)


static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3(0.022, 0.022, 1.0)
		_box.material = _flat(Color(1.0, 0.93, 0.76))
	var dist := from.distance_to(to)
	var length := minf(TRACER_LENGTH, dist * 0.6)
	var dir := (to - from) / dist
	var mi := _place(parent, _box)
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(dir, up) * Basis.from_scale(Vector3(1, 1, length)), from + dir * length * 0.5)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", to - dir * length * 0.5, clampf((dist - length) / TRACER_SPEED, 0.02, 0.6))
	tw.tween_callback(mi.queue_free)


static func flash(parent: Node, at: Vector3, dir: Vector3) -> void:
	if _star == null:
		_star = _star_mesh()
	var mi := _place(parent, _star)
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(dir, up).rotated(dir, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.2)), at)
	var tw := mi.create_tween()
	tw.tween_interval(0.045)
	tw.tween_callback(mi.queue_free)


## Three thin blades along the barrel's line (-Z) and a small cross.
static func _star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := TAU * i / 3.0
		var side := Vector3(cos(a), sin(a), 0)
		for p: Vector3 in [side * 0.035, side * -0.035, Vector3(0, 0, -0.34)]:
			st.add_vertex(p)
		for p: Vector3 in [side * 0.13 + Vector3(0, 0, -0.06), side.rotated(Vector3.FORWARD, 1.6) * 0.03, side.rotated(Vector3.FORWARD, -1.6) * 0.03]:
			st.add_vertex(p)
	var m := st.commit()
	m.surface_set_material(0, _flat(Color(1.0, 0.86, 0.55)))
	return m


static func puff(parent: Node, at: Vector3, color := Color(0.66, 0.58, 0.46)) -> void:
	if _puff == null:
		_puff = QuadMesh.new()
		_puff.size = Vector2.ONE
	var mi := _place(parent, _puff)
	var m := _flat(Color(color, 0.7))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = VFX.soft_dot()
	mi.material_override = m
	mi.global_position = at + Vector3.UP * 0.1
	mi.scale = Vector3.ONE * 0.25
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.1, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mi, "global_position", at + Vector3.UP * 0.55, 0.45)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(mi.queue_free)


## How near the line of a shot passes to `p`.
static func passes(from: Vector3, to: Vector3, p: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, from, to).distance_to(p)
