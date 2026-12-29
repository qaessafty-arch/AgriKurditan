class_name EagleTrust
extends RefCounted
## How the wild giant eagle is won over (F117): the rules alone. It lives in
## the hunting country round the lodge, and is nobody's until it has been fed
## with game often enough to trust the hunter, and has let itself be touched.
## It eats once and is then full for hours, so it cannot be won in one visit.
## WildEagle does what is decided here.

const WON := 100.0
## What one head of game is worth to it.
const MEALS := {"hare": 18.0, "doe": 30.0, "stag": 36.0}
const FULL_FOR := 4.5            ## hours of the game's clock before it eats again
const FRIGHT := 5.0              ## trust lost when it is driven off
const HURT := 25.0               ## and when it is wounded
const REACH := 30.0              ## metres: meat laid nearer than this is seen
const NEAR := Vector2(16.0, 3.0) ## how near an upright hunter may come: a stranger, a friend
const LOW := 0.5                 ## of that, crouching
const RUN := 3.4                 ## m/s: from here on it is running at it
const RUN_FAR := Vector2(34.0, 12.0)
const SHOT_FAR := Vector2(150.0, 45.0)

var trust := 0.0
var meals := 0
var full_until := 0.0            ## hours since the first day
var tame := false


## The game's clock as one number.
static func hours(day: int, hour: float) -> float:
	return float(day) * 24.0 + hour


func share() -> float:
	return clampf(trust / WON, 0.0, 1.0)


## Trusts enough to be touched.
func ready() -> bool:
	return not tame and trust >= WON


func hungry(now_h: float) -> bool:
	return now_h >= full_until


## How near a hunter may come before it leaves.
func keep_off(crouching: bool) -> float:
	if tame or trust >= WON:
		return 0.0
	return lerpf(NEAR.x, NEAR.y, share()) * (LOW if crouching else 1.0)


## Whether somebody `d` metres off, going at `speed`, drives it away.
func frightened(d: float, speed: float, crouching: bool) -> bool:
	if tame:
		return false
	return d < keep_off(crouching) or (speed > RUN and d < lerpf(RUN_FAR.x, RUN_FAR.y, share()))


func frightened_by_shot(d: float) -> bool:
	return not tame and d < lerpf(SHOT_FAR.x, SHOT_FAR.y, share())


## It has eaten; what that was worth. Nothing while it is still full.
func eat(species: String, now_h: float) -> float:
	if tame or not MEALS.has(species) or not hungry(now_h):
		return 0.0
	var was := trust
	trust = minf(WON, trust + float(MEALS[species]))
	meals += 1
	full_until = now_h + FULL_FOR
	return trust - was


func lose(n: float) -> void:
	if not tame:
		trust = maxf(0.0, trust - n)


func befriend() -> void:
	tame = true
	trust = WON


## What it thinks of the hunter, in a word.
func mood() -> String:
	if tame:
		return "Yours"
	if trust >= WON:
		return "Trusts you"
	if trust >= 60.0:
		return "Calm near you"
	return "Curious" if trust >= 25.0 else "Wary"


# --- the save ------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"trust": trust, "meals": meals, "full": full_until, "tame": tame}


func from_dict(d: Dictionary) -> void:
	trust = float(d.get("trust", 0.0))
	meals = int(d.get("meals", 0))
	full_until = float(d.get("full", 0.0))
	tame = bool(d.get("tame", false))


## The save's field, checked: {} from before the eagle was wild (it is then
## still to be won), null when it is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	if (v as Dictionary).is_empty():
		return {}
	for k: Array in [["trust", WON], ["meals", 100000.0], ["full", 24.0 * 1000002.0]]:
		var n: Variant = v.get(k[0])
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(n)) or float(n) < 0.0 or float(n) > float(k[1]):
			return null
	if typeof(v.get("tame")) != TYPE_BOOL:
		return null
	return {"trust": float(v.trust), "meals": int(v.meals), "full": float(v.full), "tame": v.tame}
