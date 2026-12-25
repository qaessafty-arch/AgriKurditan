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

const DAY_HAZE := Color(0.66, 0.74, 0.85)
const DUSK_HAZE := Color(0.55, 0.46, 0.42)
const NIGHT_HAZE := Color(0.035, 0.05, 0.095)
const DUSK_AMBIENT := Color(0.50, 0.55, 0.70)
const NIGHT_AMBIENT := Color(0.41, 0.50, 0.66)


static func at(hour: float, weather: String) -> Dictionary:
	var sun := WorldClock.sun(hour)
	var k := clampf(float(sun.ambient), 0.0, 1.0)
	var night := bool(sun.night)
	var day := smoothstep(0.35, 0.75, k)      # 1 in daylight, 0 from dusk to dawn
	# dusk runs into night over the hour round sunset, not at one stroke
	var dark := smoothstep(-0.02, -0.25, sin((hour - 6.0) / 12.0 * PI))
	var rainy := WorldSky.is_rainy(weather)
	var haze := DUSK_HAZE.lerp(NIGHT_HAZE, dark).lerp(DAY_HAZE, day)
	if weather != "clear":
		haze = haze.lerp(Color(0.55, 0.58, 0.62) * lerpf(0.12, 1.0, day), 0.55)
	return {
		# the photographed sun stands high all day: at dusk a full orange on
		# every surface reads as another planet, so it is held back
		"sun_color": (sun.color as Color).lerp(Color(1.0, 0.86, 0.72), 0.0 if night else 0.8 * (1.0 - day)),
		"sun_energy": (0.78 if night else float(sun.energy) * lerpf(1.12, 1.5, day)) * WorldSky.sun_scale(weather),
		"ambient": lerpf(lerpf(1.0, 0.72, dark), 2.2, day) * (1.25 if rainy else 1.0),
		"ambient_color": DUSK_AMBIENT.lerp(NIGHT_AMBIENT, dark),
		# by day a part of it stays a plain sky blue: the photo's own light left
		# the shade under the trees nearly black
		"sky_share": day * 0.7,
		"exposure": 1.22,
		"dark": maxf(dark, 0.6 * (1.0 - day)),      # lamps in the windows
		"sky": lerpf(0.25, 1.0, day),
		"haze": haze,
		"haze_density": 0.00026 if rainy else (0.00014 if weather != "clear" else 0.0001),
		"sky_cover": maxf(WorldSky.sky_cover(weather, 1.0), lerpf(lerpf(0.62, 0.97, dark), 0.0, day)),
	}
