class_name Telegraph
extends Node3D
## A ground warning: an outline ring that fills from the centre over
## `duration` seconds, then calls `on_done` and fades. Enemy and boss area
## attacks show one so the player always has time to read and dodge.

var radius := 2.0
var duration := 0.8
var color := Color(1.0, 0.35, 0.2)
var on_done: Callable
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


func _ready() -> void:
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
