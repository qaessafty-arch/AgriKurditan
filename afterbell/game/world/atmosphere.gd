class_name Atmosphere
extends RefCounted
## Lighting and environment presets for each reality. Mobile-safe: one
## shadowed directional light, glow, distance fog. Contact shading only in Windows' advanced mode.

static func environment(dimension: StringName) -> Environment:
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sm
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = Settings.get_value("graphics/quality") != "low"
	e.glow_intensity = 0.6
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	AdvancedGraphics.dress(e, Settings.get_value("graphics/quality"))
	e.fog_mode = Environment.FOG_MODE_DEPTH
	if dimension == &"veil":
		sm.set_shader_parameter("zenith", Color(0.05, 0.02, 0.12))
		sm.set_shader_parameter("horizon", Color(0.32, 0.14, 0.42))
		sm.set_shader_parameter("ground", Color(0.05, 0.02, 0.08))
		sm.set_shader_parameter("cloud_cover", 0.0)
		sm.set_shader_parameter("stars", 1.4)
		sm.set_shader_parameter("nebula", Color(0.35, 0.12, 0.55))
		sm.set_shader_parameter("moon_size", 0.004)
		sm.set_shader_parameter("moon_dir", Vector3(0.3, 0.45, -1.0))
		sm.set_shader_parameter("sun_tint", Color(0.6, 0.45, 1.0))
		e.ambient_light_energy = 2.0
		e.ambient_light_sky_contribution = 0.6
		e.ambient_light_color = Color(0.35, 0.2, 0.55)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.fog_light_color = Color(0.22, 0.1, 0.34)
		e.fog_density = 0.016
		e.fog_sky_affect = 0.35
		e.fog_depth_begin = 6.0
		e.fog_depth_end = 70.0
		e.glow_intensity = 1.0
		e.tonemap_exposure = 1.1
		e.adjustment_enabled = true
		e.adjustment_saturation = 1.15
		e.adjustment_contrast = 1.08
	else:
		e.ambient_light_energy = 0.9
		e.fog_light_color = Color(0.74, 0.8, 0.88)
		e.fog_density = 0.006
		e.fog_depth_begin = 30.0
		e.fog_depth_end = 140.0
		e.fog_sky_affect = 0.0
		e.tonemap_exposure = 1.05
		e.adjustment_enabled = true
		e.adjustment_saturation = 1.08
	return e


static func configure_sun(sun: DirectionalLight3D, dimension: StringName) -> void:
	sun.shadow_enabled = Settings.get_value("graphics/quality") != "low"
	# Ultra: four cascades reaching further, softer edges
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if Settings.quality_at_least("ultra") \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = Settings.quality_value(30.0, 42.0, 60.0, 95.0)
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	if dimension == &"veil":
		sun.rotation_degrees = Vector3(-30, 150, 0)
		sun.light_color = Color(0.7, 0.55, 1.0)
		sun.light_energy = 1.25
	else:
		sun.rotation_degrees = Vector3(-38, 205, 0)   # late afternoon, from the south-west
		sun.light_color = Color(1.0, 0.9, 0.76)
		sun.light_energy = 1.45
