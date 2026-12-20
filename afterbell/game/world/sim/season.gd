class_name Season
extends RefCounted
## The seasons (ROJAN_SLICE.md, S2). Pure functions, like WorldClock: the
## season follows from the campaign's day (already saved, so the calendar is
## saved with it), and a map reads these values into its shaders. Nothing is
## rebuilt when the season turns.
##
## Day 1 is the first day of spring. Each season lasts DAYS in-game days
## (a map may pass its own length); over the last part of a season the
## values blend into the next one, so the land turns gradually.

const NAMES := ["spring", "summer", "autumn", "winter"]
## In-game days per season (16 real minutes a day: about two hours a season).
const DAYS := 7
## How far through a season the turn to the next begins.
const BLEND_FROM := 0.75

## What each season does to the land:
##  dryness       0 green .. 1 dry gold (terrain grass and the blades)
##  grass_height  how tall the blades stand, 1 = full
##  bloom         how many blades flower, 0..1
##  snow_line     metres above which the ground lies under snow
##  dormant       how far the grass has gone dull brown-grey for the cold
##  leaves        how many leaves the (deciduous) trees carry, 0..1
##  turn          how far the leaves have turned gold and brown, 0..1
const LAND := {
	"spring": {"dryness": 0.0, "grass_height": 1.0, "bloom": 1.0, "snow_line": 700.0, "dormant": 0.0, "leaves": 0.85, "turn": 0.0},
	"summer": {"dryness": 0.8, "grass_height": 0.85, "bloom": 0.0, "snow_line": 1000.0, "dormant": 0.0, "leaves": 1.0, "turn": 0.1},
	"autumn": {"dryness": 0.5, "grass_height": 0.7, "bloom": 0.0, "snow_line": 820.0, "dormant": 0.25, "leaves": 0.7, "turn": 0.85},
	"winter": {"dryness": 0.3, "grass_height": 0.45, "bloom": 0.0, "snow_line": 300.0, "dormant": 0.65, "leaves": 0.0, "turn": 1.0},
}


## The season's index (0 spring .. 3 winter) for a day.
static func index(day: int, days := DAYS) -> int:
	return floori(float(maxi(day - 1, 0)) / float(maxi(days, 1))) % NAMES.size()


static func name_of(day: int, days := DAYS) -> String:
	return NAMES[index(day, days)]


## How far through its season a day and hour is, 0..1.
static func progress(day: int, hour: float, days := DAYS) -> float:
	var d := maxi(days, 1)
	var into := float(maxi(day - 1, 0) % d) + clampf(hour, 0.0, 24.0) / 24.0
	return clampf(into / float(d), 0.0, 1.0)


## The land's values for a day and hour: the season's own, blended into the
## next season's near the end. Holds "name" (the current season) as well.
static func land(day: int, hour: float, days := DAYS) -> Dictionary:
	var i := index(day, days)
	var here: Dictionary = LAND[NAMES[i]]
	var next: Dictionary = LAND[NAMES[(i + 1) % NAMES.size()]]
	var t := smoothstep(BLEND_FROM, 1.0, progress(day, hour, days))
	var out := {"name": NAMES[i]}
	for key: String in here:
		out[key] = lerpf(float(here[key]), float(next[key]), t)
	return out


## Whether rain or a storm falls as snow: always in winter, and in any
## season at heights near the snow line.
static func falls_as_snow(season: String, altitude: float, snow_line: float) -> bool:
	return season == "winter" or altitude > snow_line - 150.0
