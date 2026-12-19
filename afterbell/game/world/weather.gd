class_name Weather
extends RefCounted
## What the weather does to the world besides the sky (quality milestone F).
##
## Wetness soaks in over WET_IN seconds of rain and dries over DRY_OUT. It
## is a global shader parameter (project.godot [shader_globals]) read by
## the terrain and foliage shaders. Built materials, such as plaster, stone
## and cobble, are darkened and glossed through wet_material. Height fog
## gathers in the low ground at dawn and in rain.

const WET_IN := 25.0
const DRY_OUT := 70.0
## Height (metres) below which height fog thickens.
const FOG_HEIGHT := 3.0

static var wetness := 0.0
## How much the world lies under snow, 0..1: a global shader parameter like
## wetness (terrain, foliage and the snow_cover overlay read it). Set by
## the region on load from its data ("snow"), so leaving a snowy region
## clears it.
static var snow := 0.0


## Advances wetness toward the weather and publishes it to shaders.
static func step(raining: bool, delta: float) -> float:
	var target := 1.0 if raining else 0.0
	wetness = move_toward(wetness, target, delta / (WET_IN if raining else DRY_OUT))
	publish()
	return wetness


## Sets wetness at once (region load, tests).
static func set_wetness(w: float) -> void:
	wetness = clampf(w, 0.0, 1.0)
	publish()


static func publish() -> void:
	RenderingServer.global_shader_parameter_set(&"wetness", wetness)


## Sets the snow cover at once and publishes it.
static func set_snow(s: float) -> void:
	snow = clampf(s, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set(&"snow_cover", snow)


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


## A built material at wetness w: darker and glossier. `base` holds the
## dry albedo colour and roughness, captured once.
static func wet_material(m: BaseMaterial3D, base: Array, w: float) -> void:
	var c: Color = base[0]
	m.albedo_color = Color(c.r, c.g, c.b, c.a).darkened(0.32 * w)
	m.roughness = lerpf(float(base[1]), 0.28, w)
