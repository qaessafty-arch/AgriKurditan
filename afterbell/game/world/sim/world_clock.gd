class_name WorldClock
extends RefCounted
## Time of day and weather for open regions. Pure functions; the region
## scene owns the numbers (saved in Campaign.world) and applies them to the
## sun, sky and particles.

const DAY_MINUTES := 16.0        # real minutes for one in-game day
const NIGHT_START := 19.5
const NIGHT_END := 5.5
const WEATHERS := ["clear", "clear", "cloudy", "rain"]
## Every weather weather_at can give: a third of the rainy slots are storms.
const KINDS := ["clear", "cloudy", "rain", "storm"]


## Advances the clock. Returns {hour, day}.
static func advance(hour: float, day: int, delta: float, day_minutes := DAY_MINUTES) -> Dictionary:
	var h := hour + delta * 24.0 / (day_minutes * 60.0)
	while h >= 24.0:
		h -= 24.0
		day += 1
	return {"hour": h, "day": day}


static func is_night(hour: float) -> bool:
	return hour >= NIGHT_START or hour < NIGHT_END


static func phase(hour: float) -> String:
	if is_night(hour):
		return "night"
	if hour < 8.0:
		return "dawn"
	if hour >= 17.5:
		return "dusk"
	return "day"


static func label(hour: float) -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


## Sun (or moon) parameters: elevation in degrees (always above the
## horizon, the moon takes over at night), light energy and colour.
static func sun(hour: float) -> Dictionary:
	var e := sin((hour - 6.0) / 12.0 * PI)          # 1 at noon, -1 at midnight
	if e > -0.08:
		var k := clampf(e, 0.0, 1.0)
		var warm := Color(1.0, 0.6, 0.36).lerp(Color(1.0, 0.95, 0.88), smoothstep(0.0, 0.7, k))
		return {"elevation": lerpf(6.0, 68.0, k), "energy": lerpf(0.35, 1.5, k), "color": warm,
			"ambient": lerpf(0.35, 1.0, k), "night": false}
	var m := clampf(-e, 0.0, 1.0)
	return {"elevation": lerpf(10.0, 45.0, m), "energy": 0.22, "color": Color(0.6, 0.7, 1.0),
		"ambient": 0.22, "night": true}


## Deterministic weather for one six-hour slot of one day.
static func weather_at(day: int, hour: float, seed_value := 7) -> String:
	# The first day is always clear: the player's first look at a region.
	if day <= 1:
		return "clear"
	var slot := day * 4 + int(hour / 6.0)
	var h := hash(slot * 7919 + seed_value)
	var w: String = WEATHERS[absi(h) % WEATHERS.size()]
	if w == "rain" and (absi(h) / WEATHERS.size()) % 3 == 0:
		return "storm"
	return w
