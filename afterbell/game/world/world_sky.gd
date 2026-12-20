class_name WorldSky
extends RefCounted
## Time of day and weather for the sky, the sun, the fog and the rain, in
## both open regions and Rojan (ROJAN_SLICE.md, S1). Pure functions: each
## scene owns its nodes and applies these numbers to them. The weather is a
## function of the day, the hour and a seed, so a client that has the host's
## clock has the same weather without being sent it.

const RAIN := ["rain", "storm"]


## The weather for a day and hour. An override (screenshots and tests) wins;
## then the clock decides. A region with snow has no rain: it snows instead.
static func weather_for(day: int, hour: float, seed_value: int, snowy: bool, override := "") -> String:
	var w := override if override != "" else WorldClock.weather_at(day, hour, seed_value)
	if snowy and w in RAIN:
		w = "snow"   # it does not rain on the Frostmarch
	return w


static func is_rainy(weather: String) -> bool:
	return weather in RAIN


## How much the sun counts for under each weather: overcast dims it.
static func sun_scale(weather: String) -> float:
	return {"rain": 0.3, "storm": 0.18, "snow": 0.4, "cloudy": 0.55}.get(weather, 1.0)


## How dark the sun's shadows are under each weather: overcast softens them.
static func shadow_opacity(weather: String) -> float:
	return {"rain": 0.35, "storm": 0.2, "snow": 0.45, "cloudy": 0.7}.get(weather, 1.0)


static func wind_for(weather: String) -> float:
	return {"rain": 2.2, "storm": Storm.WIND, "snow": 2.0, "clear": 0.8}.get(weather, 1.3)


## The sky's zenith and horizon for the sun's brightness k (0 to 1) and the
## weather. At night the sky goes to deep blue; at dusk the horizon warms.
static func sky_colours(base_zen: Color, base_hor: Color, k: float, night: bool, weather: String) -> Array:
	var night_zen := Color(0.02, 0.03, 0.08)
	var night_hor := Color(0.08, 0.1, 0.18)
	var dusk := Color(0.95, 0.55, 0.35)
	var hor := base_hor.lerp(dusk, 0.6 * (1.0 - smoothstep(0.0, 0.5, k))) if not night else night_hor
	var zen := base_zen.lerp(night_zen, 1.0 - k)
	if weather == "storm":   # low, dark slate cloud
		zen = zen.lerp(Color(0.24, 0.26, 0.3) * lerpf(0.15, 1.0, k), 0.85)
		hor = hor.lerp(Color(0.4, 0.42, 0.45) * lerpf(0.15, 1.0, k), 0.75)
	elif weather == "rain":
		zen = zen.lerp(Color(0.42, 0.45, 0.5) * lerpf(0.15, 1.0, k), 0.75)
		hor = hor.lerp(Color(0.62, 0.64, 0.67) * lerpf(0.15, 1.0, k), 0.6)
	elif weather == "snow":   # a white-out: pale, flat sky
		zen = zen.lerp(Color(0.62, 0.66, 0.72) * lerpf(0.15, 1.0, k), 0.7)
		hor = hor.lerp(Color(0.84, 0.86, 0.9) * lerpf(0.15, 1.0, k), 0.7)
	return [zen, hor]


## Rain particles: how many, and how hard they fall. A storm is heavier and
## driven more by the wind.
static func rain_amount(weather: String) -> float:
	return 1.0 if weather == "storm" else 0.625


static func rain_gravity(weather: String) -> Vector3:
	return Vector3(7.0, -34, 5.2) if weather == "storm" else Vector3(3.5, -30, 2.6)


## The rain: streaks falling round the viewer, slanted with the wind, bright
## enough to read against a dark sky. The scene places it above the camera
## each frame and turns it on in rain (is_rainy). 1.6x room so a storm can
## pour; ordinary rain uses 1/1.6 of it.
static func make_rain() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	p.amount = int(Settings.quality_value(480, 960, 1600))
	p.lifetime = 1.0
	p.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 4, 18)
	# Slanted with the wind that bends the trees (Foliage wind direction).
	pm.direction = Vector3(0.22, -1.0, 0.16).normalized()
	pm.spread = 4.0
	pm.gravity = rain_gravity("rain")
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 18.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.4)
	var m := VFX.additive(Color(0.75, 0.82, 0.95), 1.2)
	m.albedo_texture = VFX.soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


## How much of a photographed sky the fog covers: none on a clear day, grey
## cloud in rain, and the night's dark as the light goes. A photo sky cannot
## be recoloured, so this is how it turns overcast or dark.
static func sky_cover(weather: String, k: float) -> float:
	var w: float = {"cloudy": 0.3, "rain": 0.7, "storm": 0.85, "snow": 0.75}.get(weather, 0.0)
	return maxf(w, (1.0 - k) * 0.9)


## Snowfall: soft flakes drifting down and sideways with the wind, in a
## tight box round the camera (flakes are only seen up close). The count
## scales with the quality setting; amount_ratio thins it to flurries.
## Built off; the scene turns it on.
static func make_snowfall() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = int(Settings.quality_value(400, 800, 1400))
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 22, 32))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11, 4, 11)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(1.6, -1.2, 1.2)
	# flakes wander as they fall
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.albedo_texture = VFX.soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p
