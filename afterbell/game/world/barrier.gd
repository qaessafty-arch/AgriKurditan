class_name Barrier
extends StaticBody3D
## A sheet of light that seals an arena opening while a fight is on.
## Down: no collision, invisible. Up: blocks the player and enemies.

const WIDTH := 7.0
const HEIGHT := 3.4

var is_up := false
var _shape: CollisionShape3D
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _tween: Tween


static func create(color: Color) -> Barrier:
	var b := Barrier.new()
	b._build(color)
	return b


func _build(color: Color) -> void:
	name = "Barrier"
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(WIDTH, HEIGHT, 0.4)
	_shape.shape = s
	_shape.position.y = HEIGHT * 0.5
	_shape.disabled = true
	add_child(_shape)
	_mesh = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(WIDTH, HEIGHT)
	_mesh.mesh = q
	_mesh.position.y = HEIGHT * 0.5
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(color, 0.0)
	_mat.albedo_texture = _stripes()
	_mat.uv1_scale = Vector3(3, 1, 1)
	_mesh.material_override = _mat
	_mesh.visible = false
	add_child(_mesh)


static func _stripes() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.05))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.5, 1)
	t.fill_to = Vector2(0.5, 0)
	t.width = 8
	t.height = 64
	return t


func _process(delta: float) -> void:
	if _mesh.visible:
		_mat.uv1_offset.x += delta * 0.4


func raise() -> void:
	if is_up:
		return
	is_up = true
	_shape.disabled = false
	_mesh.visible = true
	_fade(0.75)


func drop() -> void:
	if not is_up:
		return
	is_up = false
	_shape.disabled = true
	_fade(0.0)


func _fade(a: float) -> void:
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		_mat.albedo_color.a = a
		_mesh.visible = a > 0.0
		return
	_tween = create_tween()
	_tween.tween_property(_mat, "albedo_color:a", a, 0.35)
	if a <= 0.0:
		_tween.tween_callback(func() -> void: _mesh.visible = false)
