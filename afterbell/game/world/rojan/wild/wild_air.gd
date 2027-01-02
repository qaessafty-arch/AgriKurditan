class_name WildAir
extends RefCounted
## What the hour and the weather do to an animal's senses and to what it
## leaves on the ground. Pure functions; RojanWildlife keeps `hour`, `weather`
## and `snow` as they are on the map.

static var hour := 10.0
static var weather := "clear"
static var snow := 0.0              ## snow lying, 0..1
static var cloak := false           ## the player wears the felt cloak: seen and heard from nearer
static var made := 0.0              ## how far the noise the player makes now carries to a deer, metres


## How much of its range an animal sees. Hunters of the night lose little.
static func sight(species: String, p_hour := hour, p_weather := weather) -> float:
	var dark := 1.0 - smoothstep(4.5, 6.5, p_hour) * (1.0 - smoothstep(18.5, 20.5, p_hour))
	var night := 0.9 if species in ["wolf", "fox"] else (0.6 if species in ["boar", "hare"] else 0.45)
	return lerpf(1.0, night, dark) * float({"fog": 0.35, "mist": 0.5, "rain": 0.75, "storm": 0.55, "snow": 0.7}.get(p_weather, 1.0))


## How far a hunter moving at `speed` is heard by a deer, in metres.
static func noise(speed: float, low: bool, p_weather := weather, wind := 0.0) -> float:
	if speed < 0.4:
		return 0.0
	var far := lerpf(7.0, 52.0, clampf((speed - 1.0) / 6.0, 0.0, 1.0)) * (0.55 if low else 1.0)
	return far * (1.0 - 0.45 * clampf(wind, 0.0, 1.0)) * float({"rain": 0.6, "storm": 0.4, "snow": 0.7}.get(p_weather, 1.0))


## A scent lies longer in still, damp air and is washed down by rain.
static func scent(p_weather := weather) -> float:
	return float({"rain": 0.55, "storm": 0.4, "snow": 0.7, "fog": 1.15, "mist": 1.1}.get(p_weather, 1.0))


## How many times faster than in dry weather a sign on open ground wears away.
static func wear(kind: String, p_weather := weather) -> float:
	if p_weather in ["rain", "storm"]:
		return 1.5 if kind in ["twig", "hair", "dug", "bed"] else (6.0 if p_weather == "storm" else 4.0)
	return 2.5 if p_weather == "snow" and not kind in ["twig", "hair"] else 1.0


## How clear a print is on this ground: snow and wet soil take it well, hard
## dry soil and rock hardly. 0 where none is left.
static func print_in(steep: float, height: float, by_water: float, lying := snow, wet := false) -> float:
	if lying > 0.15 or height > 820.0:
		return 1.0
	if steep > 0.75:
		return 0.0
	return clampf((1.0 if by_water < 30.0 else 0.62) + (0.3 if wet else 0.0) - steep * 0.5, 0.0, 1.0)
