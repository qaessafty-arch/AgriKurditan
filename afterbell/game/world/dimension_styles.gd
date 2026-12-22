class_name DimensionStyles
extends RefCounted
## Art direction for the eleven generated worlds (ten mythologies and the
## First Gate), as data that
## DimensionBuilder and Atmosphere turn into geometry, materials, light,
## sky and weather. Palettes follow ThemeRegistry (the UI never changes;
## only the world does).
##
## layout:  "islands" = floating platforms over a void, with gaps that need
##          Blink;  "ground" = one continuous floor with walls and props.
## floor / wall: [texture set (assets/materials), tint]
## props: perimeter set piece kind; vista: distant skyline kind
## weather: ambient particle kind

const STYLES := {
	"mesopotamia": {
		"layout": "ground", "floor": ["limestone", "d6c29a"], "wall": ["brick", "b08a5a"], "accent": "3a7bd5",
		"props": "ziggurat", "vista": "ziggurats", "weather": "dust", "weather_color": "e8d2a0",
		"zenith": "2f6fa8", "horizon": "e8c690", "ground": "4a3a24", "cloud_cover": 0.12, "cloud_color": "fff4dc", "cloud_shadow": "c8a878",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fff0c8",
		"fog": "d8b888", "fog_density": 0.011, "ambient": "a08a68", "ambient_energy": 1.0,
		"sun": [-52.0, 230.0], "sun_color": "fff0cc", "sun_energy": 1.9, "exposure": 1.0, "saturation": 1.05,
		"ambience": "amb_mesopotamia",
	},
	"greece": {
		"layout": "islands", "floor": ["limestone", "ece8de"], "wall": ["plaster", "d8d2c4"], "accent": "d4a24a",
		"props": "columns", "vista": "acropolis", "weather": "motes", "weather_color": "fff8e8",
		"zenith": "1f5fb0", "horizon": "bfe0f0", "ground": "0f3a5a", "cloud_cover": 0.25, "cloud_color": "ffffff", "cloud_shadow": "9ab8d0",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fffbe8",
		"fog": "a8cce0", "fog_density": 0.009, "ambient": "8aa8c8", "ambient_energy": 1.1,
		"sun": [-58.0, 150.0], "sun_color": "fff8e6", "sun_energy": 2.0, "exposure": 0.98, "saturation": 1.1,
		"ambience": "amb_greece",
	},
	# The Echo Realm as an open region (Stage 5): a dusk-violet sea of
	# lost voices. Only RegionBuilder uses it; chapter one's veil keeps its
	# own builder.
	"echo": {
		"layout": "islands", "floor": ["limestone", "8a8ea0"], "wall": ["plaster", "b8bccc"], "accent": "7fa8ff",
		"props": "columns", "vista": "acropolis", "weather": "motes", "weather_color": "b8d0ff",
		"zenith": "1c1f4a", "horizon": "8a7fc0", "ground": "10122a", "cloud_cover": 0.35, "cloud_color": "c8c8f0", "cloud_shadow": "5a5880",
		"stars": 0.35, "nebula": "3a2a6a", "moon_size": 0.0, "sun_tint": "e0e0ff",
		"fog": "5a5a90", "fog_density": 0.010, "ambient": "9aa2e0", "ambient_energy": 1.3,
		"sun": [-40.0, 200.0], "sun_color": "d8dcff", "sun_energy": 1.5, "exposure": 1.0, "saturation": 1.0,
		"ambience": "amb_veil",
	},
	# The Kingdom of Ash (M2, the prologue region): a burned kingdom under
	# a smoke-orange sky, falling ash, the ground still warm.
	"ash": {
		"layout": "islands", "floor": ["limestone", "5a5048"], "wall": ["plaster", "8a7a6a"], "accent": "ff8a3a",
		"props": "columns", "vista": "acropolis", "weather": "dust", "weather_color": "c8b8a8",
		# Golden late light over a living village; smoke haze on the horizon
		# where the kingdom burned. Cool ambient against a warm low sun
		# gives the shadows their depth.
		"zenith": "2f5f8e", "horizon": "f0c08a", "ground": "3a2a20", "cloud_cover": 0.38, "cloud_color": "fff1de", "cloud_shadow": "8a7680",
		"stars": 0.05, "nebula": "000000", "moon_size": 0.0, "sun_tint": "ffd8a0",
		"fog": "d8a47a", "fog_density": 0.008, "ambient": "b4aca8", "ambient_energy": 1.15,
		"sun": [-34.0, 235.0], "sun_color": "ffd49a", "sun_energy": 2.4, "exposure": 1.12, "saturation": 1.08,
		"ambience": "amb_mesopotamia",
	},
	# The Frostmarch (the snow territory): a low white sun over deep snow,
	# a pale cold sky, blue shadows and a light haze of blowing snow.
	"frost": {
		"layout": "islands", "floor": ["limestone", "c8ccd4"], "wall": ["plaster", "a8a294"], "accent": "8fd8ff",
		"props": "columns", "vista": "acropolis", "weather": "snow", "weather_color": "ffffff",
		"zenith": "3a6a9a", "horizon": "dce6ee", "ground": "2a3038", "cloud_cover": 0.45, "cloud_color": "f4f8ff", "cloud_shadow": "8a96a8",
		"stars": 0.1, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fff2e0",
		"fog": "c8d4e0", "fog_density": 0.012, "ambient": "8a9cb8", "ambient_energy": 1.05,
		"sun": [-22.0, 210.0], "sun_color": "ffeedd", "sun_energy": 1.7, "exposure": 0.92, "saturation": 0.92,
		"ambience": "amb_norse",
	},
	"egypt": {
		"layout": "ground", "floor": ["limestone", "e0c48a"], "wall": ["limestone", "c8a66a"], "accent": "e0b04a",
		"props": "obelisks", "vista": "pyramids", "weather": "sand", "weather_color": "e8c890",
		"zenith": "3a78b8", "horizon": "f0c88a", "ground": "6a4a28", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fff0c0",
		"fog": "e0c08a", "fog_density": 0.012, "ambient": "b0905a", "ambient_energy": 1.0,
		"sun": [-70.0, 200.0], "sun_color": "fff2d0", "sun_energy": 2.2, "exposure": 0.98, "saturation": 1.08,
		"ambience": "amb_egypt",
	},
	"norse": {
		"layout": "islands", "floor": ["rock", "d8dee6"], "wall": ["rock", "4a5058"], "accent": "8fd8ff",
		"props": "runestones", "vista": "fjords", "weather": "snow", "weather_color": "ffffff",
		"zenith": "0b1626", "horizon": "5a7a98", "ground": "0a1018", "cloud_cover": 0.35, "cloud_color": "8a9ab0", "cloud_shadow": "2a3442",
		"stars": 0.9, "nebula": "0f5a4a", "moon_size": 0.012, "sun_tint": "c8e0ff",
		"fog": "3a4a5c", "fog_density": 0.016, "ambient": "5a7090", "ambient_energy": 1.3,
		"sun": [-26.0, 300.0], "sun_color": "cfe0ff", "sun_energy": 1.1, "exposure": 1.05, "saturation": 0.95,
		"ambience": "amb_norse",
	},
	"persia": {
		"layout": "ground", "floor": ["plaster", "e6d8bc"], "wall": ["brick", "c09a70"], "accent": "1fa3a8",
		"props": "iwans", "vista": "domes", "weather": "motes", "weather_color": "ffe0a0",
		"zenith": "26306a", "horizon": "f0a070", "ground": "3a2418", "cloud_cover": 0.2, "cloud_color": "f8c8a0", "cloud_shadow": "6a4a5a",
		"stars": 0.2, "nebula": "000000", "moon_size": 0.008, "sun_tint": "ffc890",
		"fog": "a8786a", "fog_density": 0.012, "ambient": "8a7080", "ambient_energy": 1.1,
		"sun": [-18.0, 250.0], "sun_color": "ffc898", "sun_energy": 1.6, "exposure": 1.02, "saturation": 1.1,
		"ambience": "amb_persia", "mirror": true,
	},
	"celtic": {
		"layout": "ground", "floor": ["grass", "7aa860"], "wall": ["rock", "6a7068"], "accent": "5fd08a",
		"props": "stones", "vista": "hills", "weather": "motes", "weather_color": "c8ffd0",
		"zenith": "4a5a68", "horizon": "a8b8b0", "ground": "1a2418", "cloud_cover": 0.75, "cloud_color": "c8d0d0", "cloud_shadow": "5a6468",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "e0f0e0",
		"fog": "8a9a90", "fog_density": 0.024, "ambient": "6a7a70", "ambient_energy": 1.1,
		"sun": [-30.0, 120.0], "sun_color": "e8f0e0", "sun_energy": 1.0, "exposure": 1.05, "saturation": 1.0,
		"ambience": "amb_celtic",
	},
	"japan": {
		"layout": "ground", "floor": ["cobble", "a8a098"], "wall": ["wood", "4a3020"], "accent": "e0402a",
		"props": "torii", "vista": "mountains", "weather": "petals", "weather_color": "ffc8d8",
		"zenith": "4a6aa0", "horizon": "f0c8c8", "ground": "2a2028", "cloud_cover": 0.3, "cloud_color": "fff0f0", "cloud_shadow": "a88a98",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "ffe0d8",
		"fog": "d0b0b8", "fog_density": 0.013, "ambient": "9a8aa0", "ambient_energy": 1.1,
		"sun": [-24.0, 80.0], "sun_color": "ffe4d8", "sun_energy": 1.5, "exposure": 1.0, "saturation": 1.08,
		"ambience": "amb_japan",
	},
	"china": {
		"layout": "islands", "floor": ["slate", "b8c0b0"], "wall": ["rock", "4a6a5a"], "accent": "3ab8c8",
		"props": "pagodas", "vista": "karst", "weather": "motes", "weather_color": "e0f0e8",
		"zenith": "6a8aa0", "horizon": "e0e8e0", "ground": "6a7a78", "cloud_cover": 0.55, "cloud_color": "f0f4f0", "cloud_shadow": "8a9a98",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "f0fff8",
		"fog": "b8c8c0", "fog_density": 0.02, "ambient": "8aa0a0", "ambient_energy": 1.2,
		"sun": [-44.0, 110.0], "sun_color": "f0f8f0", "sun_energy": 1.3, "exposure": 1.0, "saturation": 0.9,
		"ambience": "amb_china",
	},
	"maya": {
		"layout": "ground", "floor": ["cobble", "8a8a6a"], "wall": ["limestone", "9a9a78"], "accent": "5fe0a0",
		"props": "stepped", "vista": "jungle", "weather": "motes", "weather_color": "a8ffb0",
		"zenith": "060c10", "horizon": "1e3a2c", "ground": "030605", "cloud_cover": 0.2, "cloud_color": "4a6a5a", "cloud_shadow": "0a140f",
		"stars": 1.1, "nebula": "0a2a1a", "moon_size": 0.022, "sun_tint": "c8e8ff",
		"fog": "14281e", "fog_density": 0.02, "ambient": "3a5a48", "ambient_energy": 1.1,
		"sun": [-48.0, 20.0], "sun_color": "a8c8e0", "sun_energy": 0.7, "exposure": 1.15, "saturation": 1.05,
		"ambience": "amb_maya", "lamps": true, "lightning": true,
	},
	"slavic": {
		"layout": "ground", "floor": ["grass", "8a9060"], "wall": ["wood", "5a4030"], "accent": "b8e04a",
		"props": "birches", "vista": "taiga", "weather": "leaves", "weather_color": "d89a40",
		"zenith": "2a2a38", "horizon": "9a8a70", "ground": "141410", "cloud_cover": 0.65, "cloud_color": "a89a88", "cloud_shadow": "3a3430",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "ffe0b0",
		"fog": "5a5448", "fog_density": 0.02, "ambient": "6a6050", "ambient_energy": 1.0,
		"sun": [-20.0, 260.0], "sun_color": "ffd8a8", "sun_energy": 1.2, "exposure": 1.05, "saturation": 0.95,
		"ambience": "amb_slavic", "lamps": true,
	},
	"first_gate": {
		"layout": "islands", "floor": ["plaster", "e8e0d0"], "wall": ["plaster", "2a2626"], "accent": "c8302a",
		"props": "exhibits", "vista": "stacks", "weather": "pages", "weather_color": "f0e8d8",
		"zenith": "050505", "horizon": "2a2420", "ground": "030303", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 0.4, "nebula": "3a0a0a", "moon_size": 0.012, "sun_tint": "ffe8c8",
		"fog": "1a1614", "fog_density": 0.016, "ambient": "5a4a40", "ambient_energy": 1.0,
		"sun": [-58.0, 190.0], "sun_color": "fff2dc", "sun_energy": 1.5, "exposure": 1.05, "saturation": 0.85,
		"ambience": "amb_gate", "lamps": true,
	},
}


## Ground cover around the arenas and along the paths, from the CC0
## nature kit: [kit mesh, count per arena, tint, min scale, max scale].
## Dry dimensions get stones and wispy dry grass; green ones grass, ferns
## and flowers. The library at the end of time has none.
const SCATTER := {
	"mesopotamia": [["Pebble_Round_1", 26, "d8c090", 0.7, 1.3], ["Grass_Wispy_Short", 40, "e0c07a", 0.8, 1.3], ["Rock_Medium_1", 5, "c8a878", 0.35, 0.7]],
	"greece": [["Grass_Wispy_Short", 50, "ffffff", 0.8, 1.3], ["Flower_3_Group", 14, "ffffff", 0.8, 1.2], ["Pebble_Round_2", 16, "f0ece0", 0.7, 1.2]],
	"egypt": [["Pebble_Round_1", 30, "e8c890", 0.7, 1.4], ["Rock_Medium_3", 7, "d8b880", 0.35, 0.8]],
	"norse": [["Rock_Medium_2", 8, "8a94a0", 0.4, 0.9], ["Pebble_Round_1", 24, "a8b0b8", 0.7, 1.3], ["Grass_Wispy_Short", 30, "c0ccd8", 0.7, 1.1]],
	"persia": [["Grass_Common_Short", 44, "ffffff", 0.8, 1.2], ["Flower_4_Group", 16, "ffffff", 0.8, 1.2], ["Pebble_Round_2", 14, "e8dcc8", 0.7, 1.1]],
	"celtic": [["Grass_Common_Tall", 50, "ffffff", 0.8, 1.3], ["Fern_1", 14, "ffffff", 0.7, 1.1], ["Flower_3_Group", 12, "ffffff", 0.8, 1.2], ["Rock_Medium_1", 5, "9aa890", 0.35, 0.8]],
	"japan": [["Grass_Common_Short", 40, "ffffff", 0.8, 1.2], ["Fern_1", 10, "ffffff", 0.7, 1.0], ["Pebble_Round_2", 18, "d0ccc4", 0.7, 1.2]],
	"china": [["Grass_Wispy_Short", 40, "ffffff", 0.8, 1.3], ["Fern_1", 12, "ffffff", 0.7, 1.1], ["Rock_Medium_3", 5, "8a9a90", 0.35, 0.8]],
	"maya": [["Fern_1", 30, "ffffff", 0.8, 1.3], ["Grass_Common_Tall", 40, "ffffff", 0.9, 1.4], ["Rock_Medium_1", 5, "8a9a78", 0.4, 0.9]],
	"ash": [["Pebble_Round_1", 30, "6a5e56", 0.7, 1.3], ["Rock_Medium_2", 8, "4a423e", 0.4, 0.9], ["Grass_Wispy_Short", 24, "8a7a5a", 0.7, 1.1]],
	"slavic": [["Grass_Common_Tall", 46, "ffffff", 0.8, 1.3], ["Fern_1", 14, "ffffff", 0.7, 1.1], ["Flower_3_Group", 10, "ffffff", 0.8, 1.1], ["Bush_Common", 4, "ffffff", 0.7, 1.0]],
}


static func scatter_of(dim: StringName) -> Array:
	return SCATTER.get(String(dim), [])


static func get_style(dim: StringName) -> Dictionary:
	return STYLES.get(String(dim), {})


static func accent(dim: StringName) -> Color:
	return Color(get_style(dim).get("accent", "58c8ff"))


static func has(dim: StringName) -> bool:
	return STYLES.has(String(dim))


static func environment(dim: StringName) -> Environment:
	var s := get_style(dim)
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	for k in ["zenith", "horizon", "ground", "cloud_color", "cloud_shadow", "nebula", "sun_tint"]:
		sm.set_shader_parameter(k, Color(s[k]))
	sm.set_shader_parameter("cloud_cover", s.cloud_cover)
	sm.set_shader_parameter("stars", s.stars)
	sm.set_shader_parameter("moon_size", s.moon_size)
	sm.set_shader_parameter("moon_dir", Vector3(-0.4, 0.5, -1.0))
	sky.sky_material = sm
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(s.ambient)
	e.ambient_light_energy = s.ambient_energy
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = s.exposure
	e.glow_enabled = Settings.get_value("graphics/quality") != "low"
	e.glow_intensity = 0.8
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	AdvancedGraphics.dress(e, Settings.get_value("graphics/quality"))
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(s.fog)
	e.fog_density = s.fog_density
	e.fog_sky_affect = 0.25
	e.fog_depth_begin = 8.0
	e.fog_depth_end = 110.0
	e.adjustment_enabled = true
	e.adjustment_saturation = s.saturation
	e.adjustment_contrast = 1.06
	return e


static func configure_sun(sun: DirectionalLight3D, dim: StringName) -> void:
	var s := get_style(dim)
	sun.shadow_enabled = Settings.get_value("graphics/quality") != "low"
	# Ultra: four cascades reaching further, softer edges
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if Settings.quality_at_least("ultra") \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = Settings.quality_value(30.0, 42.0, 60.0, 95.0)
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.rotation_degrees = Vector3(s.sun[0], s.sun[1], 0)
	sun.light_color = Color(s.sun_color)
	sun.light_energy = s.sun_energy
