class_name RojanLight
extends RefCounted
## Rojan's light for an hour and a weather: the numbers `Rojan._apply_time`
## puts on its sun, sky, haze and exposure. A pure function, so the look can
## be tested and tuned in one place.
##
## The sky is a midday photo. It cannot be recoloured, so as the light goes
## it is covered by the haze's own colour (`sky_cover`): warm at dusk, deep
## blue at night. The land then needs its light from somewhere other than
## the darkened photo, so the ambient light moves from the sky to a plain
## colour (`sky_share`); without that the night ground was black.
##
## The air (F100, in place of F66's mauve): blue-grey distance by day, gold
## when the sun is low, never closed entirely (`haze_most`), so the ridges can
## always be read.

const DAY_HAZE := Color(0.47, 0.55, 0.65)
const CLEAR_HAZE := Color(0.50, 0.60, 0.73)
const WET_HAZE := Color(0.53, 0.555, 0.575)
const LOW_HAZE := Color(0.61, 0.51, 0.42)
const MIST_HAZE := Color(0.56, 0.60, 0.64)
const NIGHT_HAZE := Color(0.115, 0.150, 0.225)
## In daylight shade has the sky's blue and the sunlit ground's warmth in it; with
## the dusk's blue all day, stone, soil and clay in the shade were purple (F145).
const DAY_AMBIENT := Color(0.56, 0.58, 0.61)
const DUSK_AMBIENT := Color(0.49, 0.53, 0.65)
const GREY_AMBIENT := Color(0.56, 0.575, 0.59)      # under cloud the light has no colour of its own
const NIGHT_AMBIENT := Color(0.40, 0.47, 0.60)
const MOON := Color(0.74, 0.80, 0.90)
const LOW_SUN := Color(1.0, 0.70, 0.43)
const HIGH_SUN := Color(1.0, 0.94, 0.85)
## Degrees: how high the sun stands at its lowest, and how far round it has
## then gone from where it is in the photo.
const LOWEST := 9.0
const ROUND := 58.0
## Under this height of the sun (`height`) the moon gives the light.
const MOON_UNDER := -0.08


## How far the sun is above (or below) the horizon: 1 at noon, -1 at midnight.
static func height(hour: float) -> float:
	return sin((hour - 6.0) / 12.0 * PI)


## Where the light comes from: degrees round from the photo's sun, and degrees
## up. In the middle of the day it is the photo's own sun; toward evening the
## light sinks and goes round while the haze covers the photo. At night the
## moon stands where the sun did.
static func where(hour: float, photo_height: float) -> Vector2:
	var e := height(hour)
	if e < MOON_UNDER:
		return Vector2(-24.0, photo_height + 6.0)
	var side := -1.0 if hour < 12.0 else 1.0
	return Vector2(side * ROUND * (1.0 - smoothstep(0.2, 0.8, e)), lerpf(LOWEST, photo_height, smoothstep(0.0, 0.72, e)))


## Morning mist, 0..1: it lies in the valleys round sunrise and is gone by ten.
static func mist(hour: float, weather: String) -> float:
	var m := smoothstep(4.2, 6.0, hour) * (1.0 - smoothstep(7.2, 9.6, hour))
	return m * (0.35 if WorldSky.is_rainy(weather) else 1.0)


## With `clear_noon` (graphics/clear_air) the air is at its clearest in the
## middle of a clear day.
static func at(hour: float, weather: String, clear_noon := false) -> Dictionary:
	var s := WorldClock.sun(hour)
	var e := height(hour)
	var k := clampf(float(s.ambient), 0.0, 1.0)
	var night := bool(s.night)
	var day := smoothstep(0.35, 0.75, k)      # 1 in daylight, 0 from dusk to dawn
	# dusk runs into night over the hour round sunset, not at one stroke
	var dark := smoothstep(-0.02, -0.25, e)
	# a low sun: warm light, gold haze, long shadows; none left at night
	var low := smoothstep(0.62, 0.12, e) * (1.0 - dark)
	var rainy := WorldSky.is_rainy(weather)
	var grey := 0.0 if weather == "clear" else (0.6 if weather == "cloudy" else 1.0)
	var fog := mist(hour, weather)
	var haze := DAY_HAZE.lerp(LOW_HAZE, smoothstep(0.35, 1.0, low))      # blue holds until the sun is truly low, or the air goes grey between them
	haze = haze.lerp(MIST_HAZE * lerpf(0.75, 1.0, day), fog * 0.8)
	haze = haze.lerp(WET_HAZE * lerpf(0.55, 1.0, day), grey * 0.85).lerp(NIGHT_HAZE, dark)
	var thin := smoothstep(8.0, 10.0, hour) * (1.0 - smoothstep(15.0, 17.0, hour)) if clear_noon and weather == "clear" else 0.0
	haze = haze.lerp(CLEAR_HAZE, thin)
	# sun and moon change places while neither gives light
	var up := smoothstep(0.0, 0.07, absf(e + 0.08))
	return {
		"sun_color": MOON if night else HIGH_SUN.lerp(LOW_SUN, low * (1.0 - grey * 0.7) * (1.0 - fog * 0.35)),
		"sun_energy": (0.78 if night else lerpf(1.0, 2.05, smoothstep(0.0, 0.7, e))) * WorldSky.sun_scale(weather) * up,
		"ambient": lerpf(lerpf(1.6, 0.85, dark), 2.2, day) * (1.25 if rainy else 1.0),
		"ambient_color": DUSK_AMBIENT.lerp(DAY_AMBIENT, day).lerp(GREY_AMBIENT, grey).lerp(NIGHT_AMBIENT, dark),
		# by day a part of it stays a plain sky blue: the photo's own light left
		# the shade under the trees nearly black
		"sky_share": day * 0.45,
		"exposure": 1.16 + 0.26 * (1.0 - day) * (1.0 - dark) + 0.1 * dark,      # the eye opens at dusk
		"dark": maxf(dark, 0.6 * (1.0 - day)),      # lamps in the windows
		# the photo is of a midday sky: at night hardly any of it may show
		"sky": lerpf(lerpf(0.6, 0.05, dark), 1.0, day),
		"colour": lerpf(1.05, 0.62, dark),      # the eye sees little colour by moonlight
		"night": dark,      # for the grade (RojanLook): night, a low sun, rain, mist
		"low": low,
		"rain": 1.0 if rainy else 0.0,
		"mist": fog * (1.0 - grey * 0.5),
		"shadow": WorldSky.shadow_opacity(weather),
		"day": day,      # daylight through the doors (RojanRooms.set_day)
		"haze": haze,
		# metres at which the air is as thick as it gets, and how thick that is
		"haze_end": lerpf(lerpf(1700.0, 1150.0, maxf(low, dark)), 430.0 if rainy else 1000.0, grey) * lerpf(1.0, 0.6, fog) * lerpf(1.0, 1.8, thin),
		"haze_most": lerpf(lerpf(0.82, 0.84, low), 0.93 if rainy else 0.84, grey) * lerpf(1.0, 0.8, thin),
		"glow_round_sun": lerpf(0.04, 0.20, low) * (1.0 - grey) * (1.0 - dark),
		"sky_cover": lerpf(lerpf(0.22, 0.62, low), {"cloudy": 0.55, "rain": 0.88, "storm": 0.94}.get(weather, 0.88), grey) * (1.0 - dark) + 0.95 * dark,
	}

## The light on its way from one weather to another, t 0..1.
static func between(hour: float, was: String, now: String, t: float, clear_noon := false) -> Dictionary:
	var b := at(hour, now, clear_noon)
	if t >= 1.0 or was == now:
		return b
	var a := at(hour, was, clear_noon)
	for k: String in b:
		b[k] = lerp(a[k], b[k], t)
	return b
