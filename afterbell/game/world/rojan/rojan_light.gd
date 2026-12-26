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

## The valley stands in thick mauve-grey air (F66, the owner's reference): a
## tree a hundred metres off is half gone, a mountain is a flat shape. The air
## never closes entirely (`haze_most`), so the ridges can still be read.
const DAY_HAZE := Color(0.475, 0.42, 0.40)
const CLEAR_HAZE := Color(0.56, 0.62, 0.70)
const DUSK_HAZE := Color(0.41, 0.345, 0.32)
const NIGHT_HAZE := Color(0.035, 0.05, 0.095)
const DUSK_AMBIENT := Color(0.50, 0.55, 0.70)
const NIGHT_AMBIENT := Color(0.42, 0.47, 0.56)
const MOON := Color(0.74, 0.80, 0.90)


## With `clear_noon` (graphics/clear_air) the thick air burns off in the
## middle of a clear day: blue distance, the far ridges and the photo's sky.
static func at(hour: float, weather: String, clear_noon := false) -> Dictionary:
	var sun := WorldClock.sun(hour)
	var k := clampf(float(sun.ambient), 0.0, 1.0)
	var night := bool(sun.night)
	var day := smoothstep(0.35, 0.75, k)      # 1 in daylight, 0 from dusk to dawn
	# dusk runs into night over the hour round sunset, not at one stroke
	var dark := smoothstep(-0.02, -0.25, sin((hour - 6.0) / 12.0 * PI))
	# morning and late afternoon: a warmer sun and more haze in the valley, so
	# one ridge stands before the next
	var low := day * smoothstep(0.92, 0.45, sin((hour - 6.0) / 12.0 * PI))
	var rainy := WorldSky.is_rainy(weather)
	var haze := DUSK_HAZE.lerp(NIGHT_HAZE, dark).lerp(DAY_HAZE, day)
	if weather != "clear":
		haze = haze.lerp(Color(0.55, 0.58, 0.62) * lerpf(0.12, 1.0, day), 0.55)
	var thin := smoothstep(8.0, 10.0, hour) * (1.0 - smoothstep(15.0, 17.0, hour)) if clear_noon and weather == "clear" else 0.0
	haze = haze.lerp(CLEAR_HAZE, thin)
	return {
		# the photographed sun stands high all day: at dusk a full orange on
		# every surface reads as another planet, so it is held back
		"sun_color": MOON if night else (sun.color as Color).lerp(Color(1.0, 0.86, 0.72), maxf(maxf(0.8 * (1.0 - day), 0.7 * low), 0.55)),
		"sun_energy": (0.78 if night else float(sun.energy) * lerpf(1.12, 1.28, day)) * WorldSky.sun_scale(weather),
		"ambient": lerpf(lerpf(1.15, 0.72, dark), 2.6, day) * (1.25 if rainy else 1.0),
		"ambient_color": DUSK_AMBIENT.lerp(NIGHT_AMBIENT, dark),
		# by day a part of it stays a plain sky blue: the photo's own light left
		# the shade under the trees nearly black
		"sky_share": day * 0.45,
		"exposure": 1.22 + 0.2 * (1.0 - day) * (1.0 - dark),      # the eye opens at dusk
		"dark": maxf(dark, 0.6 * (1.0 - day)),      # lamps in the windows
		# the photo is of a midday sky: at night hardly any of it may show
		"sky": lerpf(lerpf(0.25, 0.05, dark), 1.0, day),
		"colour": lerpf(1.05, 0.62, dark),      # the eye sees little colour by moonlight
		"day": day,      # daylight through the doors (RojanRooms.set_day)
		"haze": haze,
		# metres at which the air is as thick as it gets, and how thick that is
		"haze_end": (420.0 if rainy else (560.0 if weather != "clear" else 760.0)) * lerpf(1.0, 1.15, low) * lerpf(1.0, 3.2, thin),
		"haze_most": 0.93 if rainy else lerpf(lerpf(0.80, 0.84, day), 0.66, thin),
		"sky_cover": lerpf(maxf(WorldSky.sky_cover(weather, 1.0), lerpf(lerpf(0.92, 0.97, dark), 0.93, day)), 0.22, thin),
	}
