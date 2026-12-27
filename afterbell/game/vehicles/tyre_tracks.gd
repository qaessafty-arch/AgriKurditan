class_name TyreTracks
extends MultiMeshInstance3D
## The marks wheels leave on soft ground: one MultiMesh (one draw) with a
## ring of the last lengths laid, for every vehicle in the world. The shader
## fades them, so a track costs nothing after it is laid.

const MOST := 480
const STEP := 0.7              ## metres of one length
const WIDTH := 0.26
## colour (alpha: how plain) and how long it lasts, by ground
const LOOK := {
	&"mud": [Color(0.10, 0.07, 0.045, 0.85), 120.0], &"snow": [Color(0.40, 0.46, 0.55, 0.75), 150.0],
	&"dust": [Color(0.24, 0.21, 0.17, 0.50), 60.0], &"road": [Color(0.26, 0.23, 0.18, 0.40), 40.0], &"": [Color(0.20, 0.17, 0.10, 0.42), 45.0],
}

var laid := 0
var _next := 0
var _now := 0.0
var _mat: ShaderMaterial


## The tracks of `parent`'s world.
static func of(parent: Node) -> TyreTracks:
	var t := parent.get_node_or_null(^"TyreTracks") as TyreTracks
	if t == null:
		t = TyreTracks.new()
		t.name = "TyreTracks"
		parent.add_child(t)
	return t


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/tyre_track.gdshader")
	_mat.render_priority = -1
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	q.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 200.0
	top_level = true


func _process(delta: float) -> void:
	_now += delta
	if multimesh.visible_instance_count > 0:
		_mat.set_shader_parameter("now", _now)


## One length from `a` to `b` on ground facing `up`; `deep` 0..1 darkens it.
func lay(a: Vector3, b: Vector3, up: Vector3, s: StringName, deep := 0.0, wide := 1.0) -> bool:
	if not LOOK.has(s):
		return false
	var way := b - a
	var long := way.length()
	if long < 0.05 or long > STEP * 4.0:
		return false
	way /= long
	var side := way.cross(up).normalized()
	if side == Vector3.ZERO:
		return false
	up = side.cross(way).normalized()
	var look: Array = LOOK[s]
	var c: Color = look[0]
	c.a = minf(0.95, c.a * (1.0 + 0.4 * deep))
	var i := _next
	_next = (_next + 1) % MOST
	multimesh.set_instance_transform(i, Transform3D(Basis(side * WIDTH * wide, up, -way * (long + 0.04)), (a + b) * 0.5 + up * 0.03))
	multimesh.set_instance_color(i, c)
	multimesh.set_instance_custom_data(i, Color(_now, float(look[1]), 0.0, 0.0))
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	laid += 1
	return true
