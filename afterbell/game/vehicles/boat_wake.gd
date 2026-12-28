class_name BoatWake
extends MeshInstance3D
## The wake behind a motor boat (F111): one flat ribbon on the water along
## the way it came, wider and fainter with age. One draw call, drawn on each
## machine for itself.

const LIFE := 6.5
const STEP := 0.8               ## metres between its points
const MOST := 90

var _line: Array[Dictionary] = []    ## {at, side, t, much}, the newest last
var _im := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://vehicles/boat_wake.gdshader")
	m.set_shader_parameter("foam", noise())
	m.render_priority = 2
	material_override = m


static var _noise: ImageTexture


## A tiling cloudy grain, made once.
static func noise() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 111
		n.frequency = 0.045
		n.fractal_octaves = 4
		var img := n.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


## The stern is at `at` (on the water), the boat points along `ahead`;
## `much`: how hard it churns, 0..1.
func step(delta: float, at: Vector3, ahead: Vector3, much: float) -> void:
	for p in _line:
		p.t += delta
	while not _line.is_empty() and (_line[0].t > LIFE or _line.size() > MOST):
		_line.pop_front()
	if much > 0.03 and (_line.is_empty() or (_line[-1].at as Vector3).distance_to(at) > STEP):
		if not _line.is_empty() and (_line[-1].at as Vector3).distance_to(at) > 12.0:
			_line.clear()        # it was put somewhere else
		_line.append({"at": at, "side": Vector3(-ahead.z, 0.0, ahead.x).normalized(), "t": 0.0, "much": much})
	_im.clear_surfaces()
	visible = _line.size() > 1
	if not visible:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _line:
		_pair(p.at, p.side, p.t, p.much)
	if much > 0.03:
		_pair(at, Vector3(-ahead.z, 0.0, ahead.x).normalized(), 0.0, much)
	_im.surface_end()


func _pair(at: Vector3, side: Vector3, t: float, much: float) -> void:
	var half := 0.85 + 3.4 * pow(t / LIFE, 0.7) * much
	for s: float in [-1.0, 1.0]:
		_im.surface_set_normal(Vector3.UP)
		_im.surface_set_color(Color(much, 0, 0))
		_im.surface_set_uv(Vector2(s, t / LIFE))
		_im.surface_add_vertex(at + side * half * s)
