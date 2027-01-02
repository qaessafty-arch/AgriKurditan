class_name RojanSurfaces
extends RefCounted
## What Rojan's buildings are made of: Poly Haven's scanned surfaces, worn
## and tinted (house_wall.gdshader), and the woven rugs drawn in code.

const TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
## material -> texture, metres per tile
const SURFACES := {
	"stone": ["stacked_stone_wall", 2.2],
	"plaster": ["clay_plaster", 2.5],
	"roof": ["brown_mud_dry", 3.0],
	"wood": ["weathered_planks", 1.6],
	"block": ["concrete_block_wall", 2.4],
	"floor": ["dirt_floor", 1.8],
	"flag": ["withered_grass", 2.6]      # its fine pale grain is worn limestone's,
}

## The woven floor rugs: two colourways, drawn in code (no textile scan is
## in the project). Plain bands, a border and rows of lozenges, the kind of
## flat-woven rug found across the mountain villages; no one tribe's or
## town's pattern is copied.
const CARPETS := {
	"carpet": [Color(0.41, 0.16, 0.13), Color(0.16, 0.14, 0.27), Color(0.78, 0.68, 0.5), Color(0.62, 0.42, 0.15)],
	"carpet2": [Color(0.2, 0.22, 0.32), Color(0.42, 0.17, 0.13), Color(0.76, 0.66, 0.48), Color(0.33, 0.38, 0.22)],
}

static var _mats := {}


static func material(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	if key == CLOTH:
		_mats[key] = _cloth_material()
		return _mats[key]
	if CARPETS.has(key):
		_mats[key] = _carpet_material(CARPETS[key])
		return _mats[key]
	var s: Array = SURFACES[key]
	var asset: String = s[0]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % [asset, asset, "diff"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [asset, asset, "nor_gl"])
	var arm: Texture2D = load(TEX % [asset, asset, "arm"])
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / float(s[1])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true   # each house's own tint and its dirt (RojanBuilder)
	# the photographed wall is red-brown; the mountains' stone is grey-tan
	if key == "stone":
		m.albedo_color = Color(0.92, 1.05, 1.2)
	elif key == "floor":
		m.albedo_color = WORN.floor.shade
	elif key == "flag":
		m.albedo_color = Color(0.64, 0.70, 0.76)      # grey limestone, not sand
	_mats[key] = m
	return m


## What house_wall.gdshader is told of each surface: the photo's own colour
## moved to the country's (stone is photographed red-brown, clay orange),
## and how the wall is worn.
const WORN := {
	"stone": {"shade": Color(1.12, 1.18, 1.25), "bend": 0.035, "grey": 0.6, "lined": true},
	"plaster": {"shade": Color(1.05, 1.22, 1.62), "bend": 0.03, "worn": 0.2, "even": 0.8, "mean": Vector3(0.169, 0.102, 0.045)},
	"roof": {"shade": Color(0.74, 0.84, 1.05), "bend": 0.03, "relief": 0.6, "smooth_sides": 0.8, "even": 0.5, "mean": Vector3(0.194, 0.121, 0.058)},
	"block": {"shade": Color(1.0, 1.0, 1.0), "bend": 0.0},
	"wood": {"shade": Color(1.0, 1.0, 1.0), "timber": true},
	"floor": {"shade": Color(0.40, 0.45, 0.58)},      # beaten earth, trodden smooth; the photo is of pale sand
}
const WALL_SHADER := "res://world/rojan/house_wall.gdshader"
const WEAR := "res://assets/rojan/textures/wall_wear/wall_wear.png"

static var _night := 0.0


## The surface RojanBuilder puts on a building's `key`, in a community's own
## shade. The shade is on the material: a vertex colour cannot go above 1,
## so it could never make clay paler.
static func surface(key: String, shade := Color.WHITE) -> Material:
	if not WORN.has(key):
		return material(key)
	var id := "built_" + key + (shade.to_html(false) + str(shade.b) if shade != Color.WHITE else "")
	if _mats.has(id):
		return _mats[id]
	var spec: Dictionary = WORN[key]
	var asset: String = SURFACES[key][0]
	var m := ShaderMaterial.new()
	m.shader = load(WALL_SHADER)
	for part: Array in [["albedo_tex", "diff"], ["normal_tex", "nor_gl"], ["arm_tex", "arm"]]:
		m.set_shader_parameter(part[0], load(TEX % [asset, asset, part[1]]))
	var beneath: String = SURFACES.plaster[0] if key == "stone" else SURFACES.stone[0]
	m.set_shader_parameter("under_tex", load(TEX % [beneath, beneath, "diff"]))
	m.set_shader_parameter("wear_tex", load(WEAR))
	m.set_shader_parameter("metres", float(SURFACES[key][1]))
	var c: Color = spec.shade
	m.set_shader_parameter("shade", Vector3(c.r * shade.r, c.g * shade.g, c.b * shade.b))
	c = WORN.plaster.shade
	m.set_shader_parameter("lining", Vector3(c.r, c.g, c.b) * 1.1)
	c = WORN.stone.shade
	m.set_shader_parameter("under_shade", Vector3(c.r, c.g, c.b))
	for p: String in spec:
		if p != "shade":
			m.set_shader_parameter(p, spec[p])
	m.set_shader_parameter("night", _night)
	_mats[id] = m
	return m


## How far the day has gone (0 .. 1): lamplight shows in the windows.
static func set_night(k: float) -> void:
	if absf(k - _night) < 0.01:
		return
	_night = k
	for id: String in _mats:
		if id.begins_with("built_wood"):
			(_mats[id] as ShaderMaterial).set_shader_parameter("night", k)


## Bedding, cushions and pots indoors: one matt material, coloured by vertex.
const CLOTH := "cloth"
const DYES := [Color(0.34, 0.155, 0.125), Color(0.18, 0.20, 0.265), Color(0.27, 0.29, 0.20), Color(0.44, 0.33, 0.19), Color(0.62, 0.55, 0.43)]


static func _cloth_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = load("res://assets/characters/people/T_Weave.png")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 5.0
	m.roughness = 1.0
	m.metallic_specular = 0.2
	return m


## A flat-woven rug's texture: field, border, pale lines and lozenges, in
## four colours [field, border, line, accent]. 64 x 96 texels, one rug.
static func carpet_image(cols: Array) -> Image:
	const W := 64
	const H := 96
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var field: Color = cols[0]
	var border: Color = cols[1]
	var line: Color = cols[2]
	var accent: Color = cols[3]
	for y in H:
		for x in W:
			var edge := mini(mini(x, W - 1 - x), mini(y, H - 1 - y))
			var c := field
			if edge < 6:
				c = border
				if edge == 3 and (x + y) % 4 < 2:
					c = line
			elif edge == 6 or edge == 7:
				c = line
			else:
				# rows of lozenges down the field, each outlined
				var cy := 8 + int((y - 8) / 16) * 16 + 8
				var d := absi(x - W / 2) + absi(y - cy)
				if d < 5:
					c = accent
				elif d < 7:
					c = line
				elif d < 9 and (absi(x - W / 2) % 3 == 0):
					c = border
			# a little unevenness in the dye
			var v := 0.94 + 0.06 * float((x * 7 + y * 13) % 5) / 4.0
			img.set_pixel(x, y, Color(c.r * v, c.g * v, c.b * v))
	img.generate_mipmaps()
	return img


## A community's own rug, by place id: the key `material` knows it by.
static func rug(id: String, cols: Array) -> String:
	var key := "rug_" + id
	if not _mats.has(key):
		_mats[key] = _carpet_material(cols)
	return key


static func _carpet_material(cols: Array) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var img := carpet_image(cols)
	img.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(0.80, 0.78, 0.74)      # years of feet and sun on the dye
	m.metallic_specular = 0.2
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# the wool's own threads, laid over every rug alike (24 cm a repeat)
	m.normal_enabled = true
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_albedo = load("res://assets/characters/people/T_Weave.png")
	m.detail_normal = load("res://assets/characters/people/T_Weave_Normal.png")
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.uv2_triplanar = true
	m.uv2_scale = Vector3.ONE * 4.0
	return m
