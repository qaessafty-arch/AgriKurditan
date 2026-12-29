class_name MapGround
extends SubViewportContainer
## The country in relief behind the map's signs: one plate of ground, raised
## by its height map in the shader, in a little world of its own. It is
## drawn again only when something on it changed, so an open map costs a
## phone one picture and not sixty a second.

const SHADER := preload("res://ui/menus/map/map_ground.gdshader")

var mat := ShaderMaterial.new()
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _houses: MultiMeshInstance3D
var _boxes: Array = []           ## [Transform2D, Vector2 size]
var _tall := -1.0


func _init() -> void:
	name = "Ground"
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	_view.own_world_3d = true
	_view.handle_input_locally = false
	_view.gui_disable_input = true
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0c0a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	mat.shader = SHADER
	mat.set_shader_parameter("heights", MapSpace.HEIGHTS)
	mat.set_shader_parameter("land", load(MapSpace.PICTURE))
	mat.set_shader_parameter("size", RojanTerrain.SIZE)
	var plate := PlaneMesh.new()
	plate.size = Vector2.ONE * RojanTerrain.SIZE
	var n := int(Settings.quality_value(128, 256, 256))
	plate.subdivide_width = n - 1
	plate.subdivide_depth = n - 1
	var mi := MeshInstance3D.new()
	mi.mesh = plate
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-RojanTerrain.HALF, -200, -RojanTerrain.HALF), Vector3(RojanTerrain.SIZE, 2400, RojanTerrain.SIZE))
	_view.add_child(mi)
	_cam.fov = MapSpace.Eye.FOV
	_cam.near = 20.0
	_cam.far = 20000.0
	_view.add_child(_cam)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.msaa_3d = Viewport.MSAA_DISABLED if Settings.quality_value(0, 1, 1) == 0 else Viewport.MSAA_4X
	_cam.make_current()


## Shows the land as `eye` sees it.
func look(eye: MapSpace.Eye) -> void:
	_cam.position = eye.origin()
	_cam.basis = eye.basis()
	mat.set_shader_parameter("tall", eye.tall)
	mat.set_shader_parameter("pixel", 1.0 / eye.scale())
	if not is_equal_approx(eye.tall, _tall):
		_tall = eye.tall
		_stand()
	if _houses:
		_houses.visible = eye.scale() > 0.35
	again()


func again() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func put(what: String, value: Variant) -> void:
	mat.set_shader_parameter(what, value)
	again()


## The houses, each a small box where it stands.
func set_houses(boxes: Array) -> void:
	_boxes = boxes
	if _houses == null:
		_houses = MultiMeshInstance3D.new()
		_houses.multimesh = MultiMesh.new()
		_houses.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		box.material = _roofs()
		_houses.multimesh.mesh = box
		_view.add_child(_houses)
	_tall = -1.0


func _stand() -> void:
	if _houses == null:
		return
	var mm := _houses.multimesh
	mm.instance_count = _boxes.size()
	for i in _boxes.size():
		var x: Transform2D = _boxes[i][0]
		var s: Vector2 = _boxes[i][1]
		var up := 5.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -x.get_rotation()).scaled_local(Vector3(s.x, up, s.y)),
			Vector3(x.origin.x, MapSpace.height(x.origin) * _tall + up * 0.4, x.origin.y)))


## Clay roofs in the light, walls by how they are turned to it.
static func _roofs() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled;\nvarying vec3 n;\nvoid vertex() { n = normalize(mat3(MODEL_MATRIX) * NORMAL); }\nvoid fragment() { ALBEDO = vec3(0.56, 0.46, 0.33) * (0.35 + 0.75 * max(0.0, dot(normalize(n), normalize(vec3(-0.55, 0.75, 0.25))))); }"
	m.shader = s
	return m


## Every house of the settlements and of the player's land, seen from above.
static func houses_of(rj: Rojan) -> Array:
	var out: Array = []
	for b: Node3D in rj.settlements.buildings:
		var mi := b.get_node_or_null("Mesh") as MeshInstance3D
		var s := mi.get_aabb().size if mi else Vector3(6, 3, 5)
		out.append([Transform2D(-b.global_rotation.y, Vector2(b.global_position.x, b.global_position.z)), Vector2(s.x, s.z)])
	return out
