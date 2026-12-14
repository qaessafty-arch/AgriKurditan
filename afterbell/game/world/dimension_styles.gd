class_name DimensionStyles
extends RefCounted
## Art direction for the eleven generated dimensions, as data that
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
	"echo_realm": {
		"layout": "islands", "floor": ["limestone", "b9b6d6"], "wall": ["rock", "6a64a0"], "accent": "9a86e6",
		"props": "crystals", "vista": "spires", "weather": "motes", "weather_color": "b9a8ff",
		"zenith": "120f2e", "horizon": "4a3f86", "ground": "07061a", "cloud_cover": 0.25, "cloud_color": "8a80c8", "cloud_shadow": "2a2556",
		"stars": 1.2, "nebula": "4a2f8a", "moon_size": 0.006, "sun_tint": "c8b8ff",
		"fog": "2a2456", "fog_density": 0.014, "ambient": "6a5ab0", "ambient_energy": 1.6,
		"sun": [-34.0, 140.0], "sun_color": "cbbcff", "sun_energy": 1.1, "exposure": 1.05, "saturation": 1.1,
		"ambience": "amb_echo",
	},
	"lost_garden": {
		"layout": "ground", "floor": ["grass", "9fc27a"], "wall": ["rock", "8a8a70"], "accent": "d1a548",
		"props": "trees", "vista": "canopy", "weather": "pollen", "weather_color": "ffe08a",
		"zenith": "3d7aa8", "horizon": "c7d9a8", "ground": "2a3a20", "cloud_cover": 0.4, "cloud_color": "fff8e8", "cloud_shadow": "a9b48a",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fff0c0",
		"fog": "a8c08a", "fog_density": 0.012, "ambient": "8aa86a", "ambient_energy": 1.0,
		"sun": [-48.0, 210.0], "sun_color": "ffe8b0", "sun_energy": 1.5, "exposure": 1.0, "saturation": 1.15,
		"ambience": "amb_garden",
	},
	"shattered_halls": {
		"layout": "ground", "floor": ["plaster", "d8d2c2"], "wall": ["plaster", "8c877c"], "accent": "b89a5a",
		"props": "slabs", "vista": "brutal", "weather": "dust", "weather_color": "e8dcc0",
		"zenith": "1a1a1a", "horizon": "8a857a", "ground": "0d0d0d", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "fff4dc",
		"fog": "3a3834", "fog_density": 0.01, "ambient": "4a4640", "ambient_energy": 0.7,
		"sun": [-55.0, 120.0], "sun_color": "fff2d6", "sun_energy": 2.2, "exposure": 1.0, "saturation": 0.75,
		"ambience": "amb_halls",
	},
	"forgotten_underground": {
		"layout": "ground", "floor": ["cobble", "6e6a66"], "wall": ["brick", "6a4a3a"], "accent": "d98a2b",
		"props": "pipes", "vista": "cavern", "weather": "embers", "weather_color": "ff9a3a",
		"zenith": "0a0909", "horizon": "2a1d14", "ground": "050404", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "ffb060",
		"fog": "24180f", "fog_density": 0.03, "ambient": "5a3a22", "ambient_energy": 0.9,
		"sun": [-70.0, 160.0], "sun_color": "ffae5a", "sun_energy": 0.7, "exposure": 1.1, "saturation": 1.05,
		"ambience": "amb_underground", "lamps": true,
	},
	"city_without_sun": {
		"layout": "ground", "floor": ["cobble", "5a6472"], "wall": ["brick", "4a4a58"], "accent": "f2b766",
		"props": "buildings", "vista": "skyline", "weather": "rain", "weather_color": "9fb4cc",
		"zenith": "03060d", "horizon": "1a2a42", "ground": "020305", "cloud_cover": 0.55, "cloud_color": "2a3448", "cloud_shadow": "0a0e16",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "6a7a9a",
		"fog": "142034", "fog_density": 0.022, "ambient": "2a3a58", "ambient_energy": 0.9,
		"sun": [-60.0, 30.0], "sun_color": "7d8fb8", "sun_energy": 0.45, "exposure": 1.15, "saturation": 1.0,
		"ambience": "amb_city", "lamps": true, "wet": true,
	},
	"crimson_frontier": {
		"layout": "ground", "floor": ["rock", "8a5a48"], "wall": ["rock", "6b2a1f"], "accent": "b8793a",
		"props": "spikes", "vista": "mesas", "weather": "ash", "weather_color": "b0a8a0",
		"zenith": "3a1410", "horizon": "d0603a", "ground": "1a0e0b", "cloud_cover": 0.3, "cloud_color": "e08a5a", "cloud_shadow": "6a2a1a",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "ff6a3a",
		"fog": "8a3a24", "fog_density": 0.016, "ambient": "8a4a34", "ambient_energy": 0.9,
		"sun": [-12.0, 250.0], "sun_color": "ff8a50", "sun_energy": 1.7, "exposure": 1.0, "saturation": 1.1,
		"ambience": "amb_frontier",
	},
	"silent_archive": {
		"layout": "islands", "floor": ["wood", "3a2a24"], "wall": ["wood", "1c1414"], "accent": "a32020",
		"props": "shelves", "vista": "stacks", "weather": "pages", "weather_color": "f0e8d8",
		"zenith": "050505", "horizon": "2a2420", "ground": "030303", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 0.3, "nebula": "3a0a0a", "moon_size": 0.012, "sun_tint": "ffe8c8",
		"fog": "1a1614", "fog_density": 0.02, "ambient": "4a3a30", "ambient_energy": 0.8,
		"sun": [-62.0, 190.0], "sun_color": "fff0d8", "sun_energy": 1.3, "exposure": 1.05, "saturation": 0.85,
		"ambience": "amb_archive", "lamps": true,
	},
	"mirror_kingdom": {
		"layout": "islands", "floor": ["slate", "c7ced8"], "wall": ["limestone", "8a96b0"], "accent": "dfe7f0",
		"props": "mirrors", "vista": "palace", "weather": "glints", "weather_color": "eaf2ff",
		"zenith": "0b1220", "horizon": "3a4a6a", "ground": "060a12", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 1.6, "nebula": "1a2a5a", "moon_size": 0.02, "sun_tint": "dfe7ff",
		"fog": "1b2740", "fog_density": 0.012, "ambient": "4a5a80", "ambient_energy": 1.3,
		"sun": [-40.0, 320.0], "sun_color": "dfe8ff", "sun_energy": 1.4, "exposure": 1.05, "saturation": 0.95,
		"ambience": "amb_mirror", "mirror": true,
	},
	"storm_above": {
		"layout": "islands", "floor": ["rock", "aab4bf"], "wall": ["slate", "5a6470"], "accent": "3fa9ff",
		"props": "rods", "vista": "clouds", "weather": "wind", "weather_color": "d8e4f0",
		"zenith": "2a3038", "horizon": "8a96a4", "ground": "3a4048", "cloud_cover": 0.85, "cloud_color": "b8c2cc", "cloud_shadow": "4a525c",
		"stars": 0.0, "nebula": "000000", "moon_size": 0.0, "sun_tint": "c8d8ff",
		"fog": "6a7480", "fog_density": 0.018, "ambient": "6a7a90", "ambient_energy": 1.1,
		"sun": [-50.0, 100.0], "sun_color": "d0dcf0", "sun_energy": 1.0, "exposure": 1.0, "saturation": 0.9,
		"ambience": "amb_storm", "lightning": true,
	},
	"first_gate": {
		"layout": "islands", "floor": ["rock", "4a4a4a"], "wall": ["rock", "1a1a1a"], "accent": "9fe8e0",
		"props": "monoliths", "vista": "rings", "weather": "stars", "weather_color": "c8fff8",
		"zenith": "000000", "horizon": "0a1414", "ground": "000000", "cloud_cover": 0.0, "cloud_color": "ffffff", "cloud_shadow": "888888",
		"stars": 2.2, "nebula": "0a3a38", "moon_size": 0.0, "sun_tint": "c8fff8",
		"fog": "050a0a", "fog_density": 0.008, "ambient": "2a4a48", "ambient_energy": 1.2,
		"sun": [-35.0, 60.0], "sun_color": "e0fffa", "sun_energy": 1.2, "exposure": 1.1, "saturation": 0.8,
		"ambience": "amb_gate",
	},
	"curators_domain": {
		"layout": "islands", "floor": ["limestone", "d9cfbd"], "wall": ["brick", "4a3a3a"], "accent": "e0b35a",
		"props": "exhibits", "vista": "fusion", "weather": "motes", "weather_color": "ffe0a0",
		"zenith": "100e14", "horizon": "5a4a3a", "ground": "08070a", "cloud_cover": 0.15, "cloud_color": "c8a878", "cloud_shadow": "3a2a20",
		"stars": 1.0, "nebula": "4a2a10", "moon_size": 0.008, "sun_tint": "ffe0a0",
		"fog": "2a2018", "fog_density": 0.012, "ambient": "6a5440", "ambient_energy": 1.2,
		"sun": [-42.0, 200.0], "sun_color": "ffe6b8", "sun_energy": 1.4, "exposure": 1.05, "saturation": 1.0,
		"ambience": "amb_domain", "lamps": true,
	},
}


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
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = Settings.quality_value(30.0, 42.0, 60.0)
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.rotation_degrees = Vector3(s.sun[0], s.sun[1], 0)
	sun.light_color = Color(s.sun_color)
	sun.light_energy = s.sun_energy
