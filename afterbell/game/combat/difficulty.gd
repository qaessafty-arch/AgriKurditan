class_name Difficulty
extends RefCounted
## The player's chosen difficulty (Settings: gameplay/difficulty). Scales
## enemy health and damage, how long attacks take to wind up (reaction
## time), and how many enemies may attack at once.

const LEVELS := {
	"easy": {"name": "Story", "health": 0.75, "damage": 0.65, "windup": 1.3, "tokens": 1},
	"normal": {"name": "Normal", "health": 1.0, "damage": 1.0, "windup": 1.0, "tokens": 2},
	"hard": {"name": "Hard", "health": 1.3, "damage": 1.35, "windup": 0.8, "tokens": 3},
}


static func current() -> String:
	var v := String(Settings.get_value("gameplay/difficulty"))
	return v if LEVELS.has(v) else "normal"


static func value(key: String) -> float:
	return float(LEVELS[current()][key])
