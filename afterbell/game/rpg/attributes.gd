class_name Attributes
extends RefCounted
## The five core attributes and what each point is worth. Pure data and
## rules: no scene access, unit-tested.
##
## Points come from levelling (POINTS_PER_LEVEL each level) and from gear
## affixes. Derived values use the same stat names as the skill tree, so
## Campaign.stat() can simply add skills, attributes and gear together.

const POINTS_PER_LEVEL := 2
const MAX_SPENT := 40          # points the player can put into one attribute

const KEYS := ["str", "agi", "vit", "int", "dim"]

const INFO := {
	"str": {"name": "Strength", "short": "STR", "color": "e0624a",
		"desc": "Blade damage.", "per_point": {"blade_damage": 0.015}},
	"agi": {"name": "Agility", "short": "AGI", "color": "8fd06a",
		"desc": "Attack speed and critical chance.", "per_point": {"attack_speed": 0.006, "crit_chance": 0.003}},
	"vit": {"name": "Vitality", "short": "VIT", "color": "e8c36a",
		"desc": "Health and armour.", "per_point": {"max_health": 4.0, "armor": 0.004}},
	"int": {"name": "Intellect", "short": "INT", "color": "6aa8f0",
		"desc": "Power damage and shorter cooldowns.", "per_point": {"power_damage": 0.02, "cooldown": 0.004}},
	"dim": {"name": "Dimensional", "short": "DIM", "color": "b07ae8",
		"desc": "Energy, energy regeneration and Toll charge.", "per_point": {"max_energy": 2.5, "energy_regen": 0.02, "toll_gain": 0.02}},
}


static func empty() -> Dictionary:
	var d := {}
	for k: String in KEYS:
		d[k] = 0
	return d


static func is_key(k: String) -> bool:
	return KEYS.has(k)


## Points earned by reaching `level` (none at level 1).
static func points_for_level(level: int) -> int:
	return maxi(0, level - 1) * POINTS_PER_LEVEL


## Why a point cannot go into `key` ("" = it can).
static func spend_error(key: String, spent: Dictionary, free_points: int) -> String:
	if not is_key(key):
		return "unknown"
	if free_points <= 0:
		return "points"
	if int(spent.get(key, 0)) >= MAX_SPENT:
		return "maxed"
	return ""


## Derived stats for total attribute values (spent + gear).
static func derived(totals: Dictionary) -> Dictionary:
	var out := {}
	for k: String in KEYS:
		var n := float(totals.get(k, 0))
		if n == 0.0:
			continue
		var per: Dictionary = INFO[k].per_point
		for stat: String in per:
			out[stat] = float(out.get(stat, 0.0)) + float(per[stat]) * n
	return out
