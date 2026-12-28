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
static var _drops: ImageTexture


## A tiling picture of foam, made once: red the cloudy patches it gathers
## in, green its bubbles' web (bright along the walls between the cells).
static func noise() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 111
		n.frequency = 0.022
		n.fractal_octaves = 4
		var web := FastNoiseLite.new()
		web.seed = 112
		web.noise_type = FastNoiseLite.TYPE_CELLULAR
		web.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		web.frequency = 0.055
		web.fractal_octaves = 2
		web.domain_warp_enabled = true
		web.domain_warp_amplitude = 14.0
		web.domain_warp_frequency = 0.03
		var a := n.get_seamless_image(256, 256)
		var b := web.get_seamless_image(256, 256)
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				img.set_pixel(x, y, Color(a.get_pixel(x, y).r, 1.0 - b.get_pixel(x, y).r, 0.0))
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


## Thrown water: many small drops in a thin mist, thickest in the middle.
static func drops() -> ImageTexture:
	if _drops == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var size := 128
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5 - size * 0.5, y + 0.5 - size * 0.5).length() / (size * 0.5)
				img.set_pixel(x, y, Color(0.75, 0, 0, 0.10 * pow(maxf(0.0, 1.0 - d), 1.4)))
		for i in 190:
			var out := pow(rng.randf(), 0.75) * size * 0.44
			var turn := rng.randf() * TAU
			var c := Vector2(cos(turn), sin(turn)) * out + Vector2.ONE * size * 0.5
			var r := rng.randf_range(0.7, 1.4) + 1.6 * pow(rng.randf(), 4.0)
			var much := rng.randf_range(0.45, 1.0)
			for y in range(maxi(0, int(c.y - r - 1)), mini(size, int(c.y + r + 2))):
				for x in range(maxi(0, int(c.x - r - 1)), mini(size, int(c.x + r + 2))):
					var a := much * clampf(r + 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(c), 0.0, 1.0)
					var was := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(1.0, 0, 0, maxf(was.a, a)))
		img.generate_mipmaps()
		_drops = ImageTexture.create_from_image(img)
	return _drops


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
	var half := 1.15 + 3.6 * pow(t / LIFE, 0.7) * much
	for s: float in [-1.0, 1.0]:
		_im.surface_set_normal(Vector3.UP)
		_im.surface_set_color(Color(much, 0, 0))
		_im.surface_set_uv(Vector2(s, t / LIFE))
		_im.surface_add_vertex(at + side * half * s)
