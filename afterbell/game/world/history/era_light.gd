class_name EraLight
extends Node3D
## The sun, sky and air of a history chapter: the numbers of RojanLight for an
## hour and a weather, and a grade for the light alone. Rojan's own RojanLook
## also grades by Rojan's places, which mean nothing here.

const FAR := 9000.0

var env: Environment
var sun: DirectionalLight3D
var hour := 9.0
var weather := "clear"
var snow := 0.0                    ## lying, 0..1
var now := {}
var rain: GPUParticles3D
var flakes: GPUParticles3D
var _roof_t := 0.0
var _choke := 0.0
var haze := 1.0                    ## the air's reach: above 1 clearer
var _tex := LookGrade.texture()


func _init() -> void:
	name = "Light"


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Rojan.make_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 30.0
	env.fog_depth_curve = 0.70
	env.fog_aerial_perspective = 0.0
	env.adjustment_enabled = true
	env.adjustment_color_correction = _tex
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = Settings.get_value("graphics/quality") != "low"
	sun.directional_shadow_mode = Settings.phone_value(DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	sun.directional_shadow_max_distance = Settings.phone_value(40.0, Settings.quality_value(60.0, 100.0, 150.0, 220.0))
	sun.shadow_bias = 0.04
	sun.shadow_blur = 0.35
	sun.shadow_normal_bias = 2.0
	add_child(sun)
	rain = WorldSky.make_rain()
	add_child(rain)
	flakes = WorldSky.make_snowfall()
	add_child(flakes)
	AdvancedGraphics.dress(env, Settings.get_value("graphics/quality"))
	apply()


## `weather`: clear, cloudy, rain, storm; "snow" is rain that falls as snow.
func put(p_hour: float, p_weather: String, p_snow := 0.0) -> void:
	hour = p_hour
	weather = p_weather
	snow = p_snow
	if is_inside_tree():
		apply()


func apply() -> void:
	var w := "rain" if weather == "snow" else weather
	now = RojanLight.at(hour, w, Settings.get_value("graphics/clear_air"))
	var l := now
	var from := RojanLight.where(hour, Rojan.SKY_SUN_ELEVATION)
	sun.basis = Basis.looking_at(-Rojan.sun_direction(from.x, from.y), Vector3.UP)
	sun.light_color = l.sun_color
	sun.light_energy = l.sun_energy
	sun.shadow_opacity = l.shadow
	env.ambient_light_energy = l.ambient
	env.ambient_light_color = l.ambient_color
	env.ambient_light_sky_contribution = l.sky_share
	env.background_energy_multiplier = l.sky
	env.fog_depth_begin = 30.0
	env.fog_light_color = l.haze
	env.fog_density = l.haze_most
	env.fog_depth_end = float(l.haze_end) * 2.4 * haze
	env.fog_sky_affect = l.sky_cover
	env.fog_sun_scatter = l.glow_round_sun
	env.fog_height_density = 0.0
	var h: Color = (l.haze as Color).srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"air_colour", Vector4(h.r, h.g, h.b, l.sky_cover))
	RenderingServer.global_shader_parameter_set(&"snow_lying", snow)
	var g := RojanLook.grade_for(l, {}, snow) if Settings.get_value("graphics/grading") else LookGrade.new()
	env.tonemap_exposure = float(l.exposure) * g.exposure
	env.adjustment_contrast = RojanLook.CONTRAST * g.contrast
	env.adjustment_saturation = float(l.colour) * g.saturation * float(Settings.get_value("graphics/colour"))
	g.write(_tex, Settings.get_value("graphics/brightness"))
	RojanSurfaces.set_night(l.dark)
	RojanFire.set_air(l.dark, l.haze, WorldSky.is_rainy(w))
	var falls := weather == "snow"
	rain.emitting = WorldSky.is_rainy(w) and not falls
	flakes.emitting = falls
	rain.amount_ratio = WorldSky.rain_amount(w)


## Smoke round the eyes, 0 .. 1: the air itself closes in.
func choke(share: float) -> void:
	if is_equal_approx(share, _choke):
		return
	_choke = share
	apply()
	if share <= 0.0:
		return
	env.fog_depth_begin = lerpf(30.0, 0.4, share)
	env.fog_depth_end = lerpf(env.fog_depth_end, 13.0, minf(1.0, share * 1.6))
	env.fog_density = lerpf(env.fog_density, 0.93, share)
	env.fog_light_color = env.fog_light_color.lerp(Color(0.50, 0.48, 0.43), share)


func _process(delta: float) -> void:
	Weather.step(WorldSky.is_rainy(weather), delta)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_roof_t -= delta
		if _roof_t <= 0.0:
			_roof_t = 0.35
			_under_roof(cam.global_position)
		rain.global_position = cam.global_position + Vector3.UP * 8.0
		flakes.global_position = cam.global_position + Vector3.UP * 4.0


## Nothing falls inside a house.
func _under_roof(at: Vector3) -> void:
	var up := PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 12.0, 1)
	var dry := not get_world_3d().direct_space_state.intersect_ray(up).is_empty()
	var falls := weather == "snow"
	rain.emitting = WorldSky.is_rainy(weather) and not falls and not dry
	flakes.emitting = falls and not dry
	flakes.visible = not dry
	rain.visible = not dry


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"snow_lying", 0.0)
	Weather.set_wetness(0.0)
