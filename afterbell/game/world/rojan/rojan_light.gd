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

## By day the valley stands in warm dust, which lays ridge behind ridge and
## draws the painted land together (F63).
const DAY_HAZE := Color(0.74, 0.70, 0.67)
const DUSK_HAZE := Color(0.60, 0.54, 0.52)
const NIGHT_HAZE := Color(0.035, 0.05, 0.095)
const DUSK_AMBIENT := Color(0.50, 0.55, 0.70)
const NIGHT_AMBIENT := Color(0.42, 0.47, 0.56)
const MOON := Color(0.74, 0.80, 0.90)


static func at(hour: float, weather: String) -> Dictionary:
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
	return {
		# the photographed sun stands high all day: at dusk a full orange on
		# every surface reads as another planet, so it is held back
		"sun_color": MOON if night else (sun.color as Color).lerp(Color(1.0, 0.86, 0.72), maxf(maxf(0.8 * (1.0 - day), 0.55 * low), 0.3)),
		"sun_energy": (0.78 if night else float(sun.energy) * lerpf(1.12, 1.66, day)) * WorldSky.sun_scale(weather),
		"ambient": lerpf(lerpf(1.0, 0.72, dark), 2.0, day) * (1.25 if rainy else 1.0),
		"ambient_color": DUSK_AMBIENT.lerp(NIGHT_AMBIENT, dark),
		# by day a part of it stays a plain sky blue: the photo's own light left
		# the shade under the trees nearly black
		"sky_share": day * 0.7,
		"exposure": 1.22 + 0.2 * (1.0 - day) * (1.0 - dark),      # the eye opens at dusk
		"dark": maxf(dark, 0.6 * (1.0 - day)),      # lamps in the windows
		# the photo is of a midday sky: at night hardly any of it may show
		"sky": lerpf(lerpf(0.25, 0.05, dark), 1.0, day),
		"colour": lerpf(1.05, 0.62, dark),      # the eye sees little colour by moonlight
		"day": day,      # daylight through the doors (RojanRooms.set_day)
		"haze": haze,
		"haze_density": 0.0006 if rainy else (0.0004 if weather != "clear" else lerpf(0.0002, 0.00030, day) + 0.00022 * low),
		"sky_cover": maxf(WorldSky.sky_cover(weather, 1.0), lerpf(lerpf(0.62, 0.97, dark), 0.0, day)),
	}
