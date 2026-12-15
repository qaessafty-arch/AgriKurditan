class_name TitanDB
extends RefCounted
## The six Titan forms as data, and the activation rules (pure, testable).
## Only the Stone Titan is playable in this build; the other five are
## designed (docs/ascension/05_TITANS.md) but have no moves or model yet,
## and `implemented` keeps them out of the game.

const HOLD_TIME := 0.4           # hold the Titan button this long
const RISE_TIME := 1.2           # transformation
const REVERT_TIME := 0.8
const ENEMY_SLOW := 0.3          # enemy time scale during the rise
const BROKEN_HEALTH := 0.25      # health fraction after Stability breaks

const FORMS := {
	"stone": {
		"name": "Stone Titan", "implemented": true, "unlock_chapter": 3,
		"scale": 3.2, "duration": 20.0, "cooldown": 90.0, "stability": 420.0,
		"speed": 5.2, "armor": 0.35, "color": "a89a84", "glow": "f2a24a",
		"camera": 2.3,
		"moves": {
			"punch": {"damage": 55.0, "reach": 3.4, "arc": 130.0, "knockback": 9.0, "stagger": 0.8, "interval": 0.62, "hit_t": 0.28, "chain": 3},
			"stomp": {"damage": 85.0, "radius": 7.0, "knockback": 15.0, "stun": 1.2, "cooldown": 4.0, "time_cost": 2.0, "hit_t": 0.45},
			"boulder": {"damage": 110.0, "speed": 24.0, "radius": 1.1, "range": 40.0, "cooldown": 6.0, "time_cost": 1.5, "hit_t": 0.4},
		},
		"weak_to": "storm",
	},
	"infernal": {"name": "Infernal Titan", "implemented": false, "unlock_chapter": 5, "weak_to": "water"},
	"frost": {"name": "Frost Titan", "implemented": false, "unlock_chapter": 5, "weak_to": "fire"},
	"storm": {"name": "Storm Titan", "implemented": false, "unlock_chapter": 10, "weak_to": "grounding"},
	"nature": {"name": "Nature Titan", "implemented": false, "unlock_chapter": 7, "weak_to": "fire"},
	"void": {"name": "Void Titan", "implemented": false, "unlock_chapter": 12, "weak_to": "none"},
}


static func form(id: String) -> Dictionary:
	return FORMS.get(id, {})


static func is_form(id: String) -> bool:
	return FORMS.has(id)


## Why a Titan cannot rise right now, or "" when it can. Reasons are short
## enough for the HUD button.
static func activation_error(id: String, unlocked: Array, energy: float, max_energy: float,
		cooldown_left: float, restricted: String, busy: bool, grounded: bool) -> String:
	var f := form(id)
	if f.is_empty() or not bool(f.get("implemented", false)):
		return "Unknown form"
	if not unlocked.has(id):
		return "Locked"
	if busy:
		return "Already a Titan"
	if restricted != "":
		return restricted
	if cooldown_left > 0.0:
		return "Recovering %ds" % int(ceil(cooldown_left))
	if not grounded:
		return "Need solid ground"
	if energy < max_energy - 0.01:
		return "Needs full energy"
	return ""


## Damage a Titan's Stability takes from a hit.
static func stability_damage(id: String, amount: float) -> float:
	return amount * (1.0 - float(form(id).get("armor", 0.0)))
