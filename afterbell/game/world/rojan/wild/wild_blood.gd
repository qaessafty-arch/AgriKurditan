class_name WildBlood
extends RefCounted
## The dark marks a wounded animal leaves on the ground as it goes.

const LASTS := 240.0
static var _mat: StandardMaterial3D


static func drop(under: Node, at: Vector3, size: float, turn: float) -> void:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.32, 0.03, 0.03)
		_mat.roughness = 0.45
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 0.8)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 90.0
	m.rotation.y = turn
	m.add_to_group(&"rojan_blood")
	under.add_child(m)
	m.global_position = at
	under.get_tree().create_timer(LASTS, false).timeout.connect(m.queue_free)
