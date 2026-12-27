class_name Weather
extends RefCounted
## What the weather does to the world besides the sky (quality milestone F).
##
## Wetness soaks in over WET_IN seconds of rain and dries over DRY_OUT. It
## is a global shader parameter (project.godot [shader_globals]) read by the
## ground, the house walls, vehicles and clothes; tyres and tracks read it too.
## Each machine reckons it from the shared clock's weather: nothing is sent.
## Height fog gathers in the low ground at dawn and in rain.

const WET_IN := 25.0
const DRY_OUT := 70.0
## Height (metres) below which height fog thickens.
const FOG_HEIGHT := 3.0

## The steady wind that bends smoke and moves flames: which way it blows, and
## how strong.
const WIND_DIR := Vector2(0.8, 0.6)
const WIND := 1.0

## Puddles stand after longer rain than it takes to wet a wall, and are the
## last to go.
const FILL_IN := 80.0
const DRAIN_OUT := 260.0

static var wetness := 0.0
static var puddles := 0.0
static var falling := 0.0       ## how hard it rains now, 0..1
static var _said := Vector3(-1, -1, -1)


## Advances wetness toward the weather and publishes it to shaders.
static func step(raining: bool, delta: float) -> float:
	var target := 1.0 if raining else 0.0
	wetness = move_toward(wetness, target, delta / (WET_IN if raining else DRY_OUT))
	puddles = move_toward(puddles, target, delta / (FILL_IN if raining else DRAIN_OUT))
	falling = move_toward(falling, target, delta / 4.0)
	publish()
	return wetness


## Sets wetness at once (region load, tests).
static func set_wetness(w: float) -> void:
	wetness = clampf(w, 0.0, 1.0)
	puddles = wetness
	falling = 1.0 if wetness >= 1.0 else 0.0
	publish()


static func publish() -> void:
	var now := Vector3(wetness, puddles, falling)
	if now == _said:
		return
	_said = now
	RenderingServer.global_shader_parameter_set(&"wetness", wetness)
	WetThings.soak(wetness)
	RenderingServer.global_shader_parameter_set(&"puddles", puddles)
	RenderingServer.global_shader_parameter_set(&"rain_now", falling)


## Height fog density for an hour and weather: a dawn mist in the valleys,
## heavier in rain, almost none at midday.
static func height_fog(hour: float, weather: String) -> float:
	var dawn := 1.0 - smoothstep(0.0, 2.6, absf(hour - 6.5))
	var dusk := 0.4 * (1.0 - smoothstep(0.0, 2.0, absf(hour - 19.5)))
	var night := 0.25 if hour < 5.0 or hour > 21.0 else 0.0
	var d := 0.008 + 0.05 * maxf(dawn, maxf(dusk, night))   # a faint haze in the low ground all day
	match weather:
		"rain":
			d += 0.03
		"storm":
			d += 0.045
		"cloudy":
			d += 0.01
	return d
