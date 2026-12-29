class_name HudModes
extends RefCounted
## What the HUD shows when (owner's HUD brief, 2026-12-27). Pure rules: which
## of the eight presets fits what the player is doing, and how plainly each
## part stands in it. HudDirector carries them out.
##
## A part's number is how strongly it stands when nothing about it changes.
## Below 1 it comes up fully for a moment whenever it has news, and stays up
## while it is urgent (low health, an empty magazine). OFF never shows.

const OFF := -1.0
const AUTO := "auto"
const CUSTOM := "custom"

## Part -> its name in Settings.
const PARTS := {
	"compass": "Compass", "map": "Corner map", "vitals": "Health, armour, stamina", "weapon": "Weapon and rounds",
	"equipment": "Equipment", "squad": "Your people", "objective": "Objective", "ride": "Horse and vehicle",
	"party": "Friends and connection", "way": "The goal's sign in the world",
	"buttons": "Buttons used less often",
}
const NAMES := {
	"auto": "Automatic", "exploration": "Exploration", "combat": "Combat", "stealth": "Stealth", "driving": "Driving",
	"horseback": "Horseback", "cinematic": "Cinematic", "multiplayer": "Multiplayer", "custom": "Custom",
}
const TABLE := {
	"exploration": {"compass": 1.0, "map": 1.0, "vitals": 0.0, "weapon": 0.0, "equipment": 0.0, "squad": 0.6, "objective": 0.6, "ride": 1.0, "party": 0.7, "way": 1.0, "buttons": 0.3},
	"combat": {"compass": 0.8, "map": 0.9, "vitals": 1.0, "weapon": 1.0, "equipment": 1.0, "squad": 1.0, "objective": 0.0, "ride": 1.0, "party": 1.0, "way": 0.5, "buttons": 1.0},
	"stealth": {"compass": 1.0, "map": 1.0, "vitals": 0.0, "weapon": 0.7, "equipment": 0.7, "squad": 0.6, "objective": 0.0, "ride": 1.0, "party": 0.7, "way": 0.8, "buttons": 0.8},
	"driving": {"compass": 1.0, "map": 1.0, "vitals": 0.0, "weapon": 0.0, "equipment": 0.0, "squad": 0.0, "objective": 0.6, "ride": 1.0, "party": 0.7, "way": 1.0, "buttons": 0.4},
	"horseback": {"compass": 1.0, "map": 1.0, "vitals": 0.0, "weapon": 0.6, "equipment": 0.0, "squad": 0.0, "objective": 0.6, "ride": 1.0, "party": 0.7, "way": 1.0, "buttons": 0.4},
	"cinematic": {"compass": OFF, "map": OFF, "vitals": 0.0, "weapon": 0.0, "equipment": OFF, "squad": OFF, "objective": 0.0, "ride": 0.0, "party": OFF, "way": OFF, "buttons": 0.0},
	"multiplayer": {"compass": 1.0, "map": 1.0, "vitals": 0.7, "weapon": 0.6, "equipment": 0.0, "squad": 1.0, "objective": 0.6, "ride": 1.0, "party": 1.0, "way": 1.0, "buttons": 0.3},
}
## What a part of the player's own preset may be set to.
const CHOICES := {"always": 1.0, "when": 0.0, "off": OFF}
const CHOICE_NAMES := {"always": "Always", "when": "When it matters", "off": "Off"}
## Seconds a part stays up after news.
const HOLD := 5.0
## Seconds without a shot or a wound before a fight is over for the HUD.
const FIGHT := 7.0
## A part that is also a touch control never fades past finding.
const TOUCH_LEAST := 0.5
const TOUCHED := ["weapon", "squad"]
## The buttons used now and then stay as a trace the thumb can find (0.15.0zzb):
## nineteen discs at full strength covered the picture.
const TRACE := 0.3


## The preset for what the player does now. `now`: fight, ride ("", "car",
## "horse"), low, together.
static func fitting(now: Dictionary, chosen: String) -> String:
	if chosen != AUTO and NAMES.has(chosen):
		return chosen
	if now.get("fight", false):
		return "combat"
	match str(now.get("ride", "")):
		"car": return "driving"
		"horse": return "horseback"
	if now.get("low", false):
		return "stealth"
	return "multiplayer" if now.get("together", false) else "exploration"


## How strongly a part stands: `news` while it has some, `urgent` while it must
## be seen whatever the preset (never against the player's own Off).
static func strength(mode: String, part: String, news: bool, urgent: bool, touch: bool, own: Dictionary) -> float:
	var rest: float = custom(own).get(part, 1.0) if mode == CUSTOM else float((TABLE.get(mode, TABLE.exploration) as Dictionary).get(part, 1.0))
	if part == "buttons" and mode != "cinematic":
		return 1.0 if urgent or news else maxf(rest, TRACE)
	if rest < 0.0:
		return 1.0 if urgent and mode != CUSTOM else 0.0
	if urgent or news:
		return 1.0
	return maxf(rest, TOUCH_LEAST) if touch and part in TOUCHED and mode != "cinematic" else rest


## The player's own preset as numbers. What is unknown or missing is as in
## Exploration, so a damaged settings file still gives a whole HUD.
static func custom(own: Dictionary) -> Dictionary:
	var out := (TABLE.exploration as Dictionary).duplicate()
	for part: String in PARTS:
		var c: Variant = own.get(part)
		if c is String and CHOICES.has(c):
			out[part] = CHOICES[c]
	return out


## The word of the player's own preset for a part ("always", "when", "off").
static func choice(own: Dictionary, part: String) -> String:
	var c: Variant = own.get(part)
	if c is String and CHOICES.has(c):
		return c
	return "when" if is_zero_approx(float(TABLE.exploration.get(part, 1.0))) else "always"


## What a ride's state says it is (Events.ride_changed): a car has gears.
static func ride_kind(state: Dictionary) -> String:
	if state.is_empty():
		return ""
	return "car" if state.has("gear") else "horse"


## The objective without its distance and counts, so that walking towards a
## goal is not news and a new goal is.
static func goal_of(text: String) -> String:
	var first := text.get_slice("\n", 0)
	var out := ""
	for ch in first.get_slice(" (", 0):
		if not (ch >= "0" and ch <= "9"):
			out += ch
	return out
