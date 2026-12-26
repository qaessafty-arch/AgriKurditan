class_name FishingRules
extends RefCounted
## Fishing from a jetty (F77) as rules alone: how long a fish takes to come,
## what bites, and whether the pull was in time. No scene, so it is tested
## without one.

## name, how common, weight in kilograms from .. to, seconds it stays on
const FISH := {
	"carp": {"name": "Carp", "share": 5, "kilos": Vector2(0.8, 4.5), "holds": 1.7},
	"barbel": {"name": "Barbel", "share": 3, "kilos": Vector2(0.6, 3.2), "holds": 1.4},
	"trout": {"name": "Trout", "share": 2, "kilos": Vector2(0.3, 1.6), "holds": 1.1},
	"catfish": {"name": "Catfish", "share": 1, "kilos": Vector2(2.0, 9.0), "holds": 1.9},
}
const WAIT := Vector2(7.0, 20.0)
const EARLY := 0.6             ## of the wait, at dawn and dusk
const RAIN := 0.8
const NIBBLES := 2             ## tugs before it takes the bait


## Seconds until a fish takes, at `hour`, for a roll of 0..1.
static func wait(hour: float, rain: bool, roll: float) -> float:
	var t := lerpf(WAIT.x, WAIT.y, clampf(roll, 0.0, 1.0))
	if (hour > 4.5 and hour < 8.0) or (hour > 17.0 and hour < 20.0):
		t *= EARLY
	return t * (RAIN if rain else 1.0)


static func which(roll: float) -> String:
	var all := 0
	for id: String in FISH:
		all += int(FISH[id].share)
	var at := clampf(roll, 0.0, 0.9999) * all
	for id: String in FISH:
		at -= int(FISH[id].share)
		if at < 0.0:
			return id
	return FISH.keys()[0]


static func kilos(id: String, roll: float) -> float:
	var k: Vector2 = FISH[id].kilos
	return snappedf(lerpf(k.x, k.y, pow(clampf(roll, 0.0, 1.0), 1.8)), 0.1)


## What a pull does `on` seconds after the fish took (below 0: not yet).
static func pull(id: String, on: float) -> String:
	if on < 0.0:
		return "early"
	return "caught" if on <= float(FISH[id].holds) else "gone"
