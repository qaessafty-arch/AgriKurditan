class_name Telegraph
extends Node3D
## A ground warning: an outline ring that fills from the centre over
## `duration` seconds, then calls `on_done` and fades. Enemy and boss area
## attacks show one so the player always has time to read and dodge.
## With `arc_deg` > 0 it is a cone instead (melee swings and lunges) that
## grows out from the attacker and turns with it while `follow` is set.

var radius := 2.0
var duration := 0.8
var color := Color(1.0, 0.35, 0.2)
var on_done: Callable
var arc_deg := 0.0
var follow: Node3D
var _t := 0.0
var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _done := false


static func spawn(parent: Node, pos: Vector3, p_radius: float, p_duration: float, p_color: Color, p_done := Callable()) -> Telegraph:
	var t := Telegraph.new()
	t.radius = p_radius
	t.duration = p_duration
	t.color = p_color
	t.on_done = p_done
	parent.add_child(t)
	t.global_position = pos + Vector3.UP * 0.05
	return t


## A cone of `reach` metres and `arc_deg` degrees from `pos`, pointing along
## `dir`. With `p_follow`, it stays at that node's feet and turns with its
## `facing` (a Vector3 property) until it is done.
static func spawn_arc(parent: Node, pos: Vector3, dir: Vector3, reach: float, p_arc_deg: float,
		p_duration: float, p_color: Color, p_follow: Node3D = null) -> Telegraph:
	var t := Telegraph.new()
	t.radius = reach
	t.arc_deg = p_arc_deg
	t.duration = p_duration
	t.color = p_color
	t.follow = p_follow
	parent.add_child(t)
	t.global_position = pos + Vector3.UP * 0.05
	t.rotation.y = atan2(dir.x, dir.z)
	return t


## A flat fan along +Z: radius 1, `half` radians each side.
static func _fan_mesh(half: float, inner := 0.0) -> ArrayMesh:
	var seg := maxi(4, int(half * 2.0 / 0.12))
	var v := PackedVector3Array()
	for i in seg:
		var a0 := -half + 2.0 * half * i / seg
		var a1 := -half + 2.0 * half * (i + 1) / seg
		var o0 := Vector3(sin(a0), 0, cos(a0))
		var o1 := Vector3(sin(a1), 0, cos(a1))
		# both windings, so it shows from above whatever the camera does
		for tri in [[o0 * inner, o0, o1], [o0 * inner, o1, o1 * inner]]:
			if tri[0] == tri[2]:
				continue
			v.append_array(PackedVector3Array([tri[0], tri[2], tri[1]]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _ready() -> void:
	if arc_deg > 0.0:
		_build_arc()
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.08
	tm.outer_radius = radius
	tm.rings = 40
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale.y = 0.05
	ring.material_override = _mat(0.9)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.layers = 1 << 19
	add_child(ring)
	_fill = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	cm.radial_segments = 40
	_fill.mesh = cm
	_fill_mat = _mat(0.35)
	_fill.material_override = _fill_mat
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.layers = 1 << 19
	_fill.scale = Vector3(0.01, 1, 0.01)
	add_child(_fill)


func _build_arc() -> void:
	var half := deg_to_rad(clampf(arc_deg, 4.0, 359.0)) * 0.5
	var edge := MeshInstance3D.new()
	edge.mesh = _fan_mesh(half, 0.93)
	edge.scale = Vector3.ONE * radius
	edge.material_override = _mat(0.85)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge.layers = 1 << 19
	add_child(edge)
	var base := MeshInstance3D.new()
	base.mesh = _fan_mesh(half)
	base.scale = Vector3.ONE * radius
	base.material_override = _mat(0.12)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.layers = 1 << 19
	add_child(base)
	_fill = MeshInstance3D.new()
	_fill.mesh = _fan_mesh(half)
	_fill_mat = _mat(0.35)
	_fill.material_override = _fill_mat
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.layers = 1 << 19
	_fill.scale = Vector3.ONE * 0.01
	add_child(_fill)


func _mat(a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color, a)
	return m


func _physics_process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / duration, 0.0, 1.0)
	if arc_deg > 0.0:
		_fill.scale = Vector3.ONE * maxf(k * radius, 0.01)
		if not _done and is_instance_valid(follow):
			global_position = follow.global_position + Vector3.UP * 0.05
			var f: Variant = follow.get("facing")
			if f is Vector3 and (f as Vector3).length_squared() > 0.01:
				rotation.y = atan2((f as Vector3).x, (f as Vector3).z)
	else:
		_fill.scale = Vector3(k, 1, k)
	_fill_mat.albedo_color.a = 0.25 + 0.35 * k
	if k >= 1.0 and not _done:
		_done = true
		if on_done.is_valid():
			on_done.call()
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1.15, 1, 1.15), 0.15)
		tw.parallel().tween_property(_fill_mat, "albedo_color:a", 0.0, 0.15)
		tw.tween_callback(queue_free)
