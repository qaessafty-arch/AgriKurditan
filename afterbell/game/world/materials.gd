class_name WorldMaterials
extends RefCounted
## Material library for the academy and its Veil counterpart.
##
## PBR texture sets are CC0 from ambientCG (see assets/materials/*/SOURCE.txt).
## Every material is created once per variant and cached. Texture repeat
## sizes (metres per tile) are declared here so MeshKit can generate
## world-scaled UVs that match.

const TEX := "res://assets/materials/%s/%s_%s.jpg"

## key -> [texture set or "", metres per repeat, albedo tint, roughness scale]
const SPEC := {
	&"brick": ["brick", 1.6, Color(1.0, 0.94, 0.9), 1.0],
	&"limestone": ["limestone", 2.2, Color(1.18, 1.12, 1.02), 1.0],
	&"slate": ["slate", 2.0, Color(0.7, 0.74, 0.82), 1.0],
	&"cobble": ["cobble", 2.4, Color(0.95, 0.93, 0.9), 1.0],
	&"grass": ["grass", 2.6, Color(0.86, 1.0, 0.78), 1.0],
	&"plaster": ["plaster", 3.0, Color(0.96, 0.94, 0.9), 1.0],
	&"wood": ["wood", 2.0, Color(0.62, 0.42, 0.3), 1.0],
	&"rock": ["rock", 2.0, Color(0.8, 0.8, 0.82), 1.0],
	&"hedge": ["grass", 0.9, Color(0.42, 0.62, 0.3), 1.0],
}

static var _cache: Dictionary = {}


static func repeat_size(key: StringName) -> float:
	return SPEC[key][1] if SPEC.has(key) else 2.0


static func configure_kit(kit: MeshKit) -> void:
	for k: StringName in SPEC:
		kit.set_scale(k, SPEC[k][1])


static func get_all(variant: StringName) -> Dictionary:
	if _cache.has(variant):
		return _cache[variant]
	var hi: bool = Settings.get_value("graphics/quality") == "high"
	var out := {}
	for k: StringName in SPEC:
		out[k] = _textured(k, variant, hi)
	out[&"glass"] = _glass(variant, false)
	out[&"glass_lit"] = _glass(variant, true)
	out[&"iron"] = _plain(Color(0.08, 0.08, 0.09), 0.45, 0.8)
	out[&"door"] = _textured(&"wood", variant, hi)
	out[&"dark"] = _plain(Color(0.05, 0.045, 0.05), 0.9, 0.0)
	out[&"lantern"] = _emissive(Color(1.0, 0.8, 0.5), 1.1 if variant == &"academy" else 0.0)
	out[&"foliage"] = _plain(Color(0.2, 0.36, 0.16), 0.85, 0.0)
	out[&"rune"] = _emissive(Color(0.35, 0.75, 1.0), 0.15 if variant == &"academy" else 3.0)
	if variant == &"veil":
		out[&"crystal"] = _crystal()
	_cache[variant] = out
	return out


static func _textured(k: StringName, variant: StringName, hi: bool) -> StandardMaterial3D:
	var spec: Array = SPEC[k]
	var set_name: String = spec[0]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % [set_name, set_name, "color"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [set_name, set_name, "normalgl"])
	m.normal_scale = 1.0
	var rough_path := TEX % [set_name, set_name, "roughness"]
	if ResourceLoader.exists(rough_path):
		m.roughness_texture = load(rough_path)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = spec[3]
	var ao_path := TEX % [set_name, set_name, "ambientocclusion"]
	if hi and ResourceLoader.exists(ao_path):
		m.ao_enabled = true
		m.ao_texture = load(ao_path)
	m.albedo_color = spec[2]
	m.metallic_specular = 0.5 if k != &"slate" else 0.25
	if k == &"grass" or k == &"hedge":
		m.metallic_specular = 0.15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if variant == &"veil":
		# The Veil: the same stone, drained of colour and lit from within.
		var c: Color = spec[2]
		m.albedo_color = Color(c.r * 0.62, c.g * 0.55, c.b * 0.85)
		m.emission_enabled = true
		m.emission = Color(0.12, 0.05, 0.22)
		m.emission_energy_multiplier = 0.5
	return m


static func _glass(variant: StringName, lit: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.12, 0.16)
	m.metallic = 0.7
	m.roughness = 0.08
	m.metallic_specular = 0.8
	if lit:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.72, 0.38) if variant == &"academy" else Color(0.45, 0.3, 1.0)
		m.emission_energy_multiplier = 0.9 if variant == &"academy" else 2.0
	elif variant == &"veil":
		m.albedo_color = Color(0.05, 0.03, 0.09)
	return m


static func _plain(c: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = energy > 0.0
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


static func _crystal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.35, 1.0, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.6, 0.35, 1.0)
	m.emission_energy_multiplier = 2.2
	m.roughness = 0.05
	m.metallic = 0.3
	m.rim_enabled = true
	m.rim = 0.6
	return m
