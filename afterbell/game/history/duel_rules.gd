class_name DuelRules
extends RefCounted
## Who is met in a chapter's fights, and what they can do. Pure numbers and
## rules: EraFighter moves the body by them and EraFight says how many come.
##
## They are meant to be beaten by looking, not by hammering. A shield stops
## light blows and is answered at once; the full blow beats it down. A raised
## arm is seen before it falls, and a guard put up as it falls turns it and
## leaves its owner open. A spear reaches further than a sabre and is helpless
## once passed. A matchlock goes through a shield, is seen being aimed, and
## takes long to load.

## health, damage; `raise` seconds an arm is up before it falls, `rest` open
## after it; `reach` metres; `guard` the chance a light blow is stopped and
## `poise` what the shield arm bears; `chain` blows in a row; `steady` a light
## blow does not stop theirs; `speed` metres a second.
const KINDS := {
	"footman": {"name": "Footman", "health": 72.0, "damage": 20.0, "raise": 0.52, "rest": 0.60, "reach": 1.95, "guard": 0.6, "poise": 40.0, "chain": 1, "steady": false, "speed": 4.2, "hand": "sabre", "arm": "shield", "feints": 0.12},
	"rider": {"name": "Rider", "health": 76.0, "damage": 22.0, "raise": 0.52, "rest": 0.70, "reach": 1.95, "guard": 0.45, "poise": 34.0, "chain": 1, "steady": false, "speed": 3.9, "hand": "sabre", "arm": "", "mounted": true},
	"spearman": {"name": "Spearman", "health": 60.0, "damage": 23.0, "raise": 0.58, "rest": 0.80, "reach": 2.75, "guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "speed": 3.9, "hand": "levelled_spear", "arm": "", "thrusts": true},
	"veteran": {"name": "Veteran", "health": 112.0, "damage": 22.0, "raise": 0.45, "rest": 0.50, "reach": 2.0, "guard": 0.7, "poise": 56.0, "chain": 2, "steady": true, "speed": 4.5, "hand": "sabre", "arm": "shield", "feints": 0.22},
	"gunner": {"name": "Gunner", "health": 40.0, "damage": 34.0, "raise": 0.75, "rest": 1.1, "reach": 1.7, "guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "speed": 3.2, "hand": "matchlock", "arm": "", "aim": 2.0, "load": 6.5, "far": 26.0, "near": 7.0, "butt": 11.0},
	"captain": {"name": "Captain", "health": 320.0, "damage": 25.0, "raise": 0.44, "rest": 0.70, "reach": 2.1, "guard": 0.7, "poise": 80.0, "chain": 3, "steady": true, "speed": 4.4, "hand": "sabre", "arm": "shield", "feints": 0.3, "alone": true},
	# the 1830s: flintlocks load faster than a matchlock and show no burning
	# match; the new army fires once and then comes on with the bayonet
	"hillman": {"name": "Hillman", "health": 46.0, "damage": 32.0, "raise": 0.70, "rest": 1.0, "reach": 1.7, "guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "speed": 3.6, "hand": "flintlock", "arm": "", "aim": 1.8, "load": 6.5, "far": 26.0, "near": 7.0, "butt": 11.0},
	"soldier": {"name": "Soldier", "health": 60.0, "damage": 32.0, "raise": 0.56, "rest": 0.80, "reach": 2.55, "guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "speed": 3.6, "hand": "musket", "arm": "", "thrusts": true, "aim": 1.8, "load": 11.0, "far": 24.0, "near": 8.0, "butt": 20.0},
	"bayonet": {"name": "Infantryman", "health": 66.0, "damage": 22.0, "raise": 0.54, "rest": 0.76, "reach": 2.55, "guard": 0.25, "poise": 24.0, "chain": 1, "steady": false, "speed": 4.0, "hand": "musket", "arm": "", "thrusts": true},
	"grenadier": {"name": "Grenadier", "health": 106.0, "damage": 22.0, "raise": 0.47, "rest": 0.58, "reach": 2.6, "guard": 0.5, "poise": 48.0, "chain": 2, "steady": true, "speed": 4.2, "hand": "musket", "arm": "", "thrusts": true, "feints": 0.15},
	"officer": {"name": "Officer", "health": 295.0, "damage": 24.0, "raise": 0.44, "rest": 0.66, "reach": 2.05, "guard": 0.75, "poise": 70.0, "chain": 3, "steady": true, "speed": 4.6, "hand": "sabre", "arm": "", "feints": 0.35, "alone": true},
	# 1187: the Franks' foot behind long shields, the crossbow (silent, and slower
	# still), and riders in mail, whom light blows do not stop
	"serjeant": {"name": "Serjeant", "health": 64.0, "damage": 17.0, "raise": 0.66, "rest": 0.95, "reach": 2.6, "guard": 0.42, "poise": 34.0, "chain": 1, "steady": false, "speed": 3.6, "hand": "levelled_spear", "arm": "long_shield", "thrusts": true},
	"swordsman": {"name": "Man-at-arms", "health": 74.0, "damage": 19.0, "raise": 0.54, "rest": 0.64, "reach": 1.95, "guard": 0.58, "poise": 40.0, "chain": 1, "steady": false, "speed": 4.0, "hand": "straight_sword", "arm": "long_shield", "feints": 0.12},
	"crossbowman": {"name": "Crossbowman", "health": 44.0, "damage": 28.0, "raise": 0.70, "rest": 1.0, "reach": 1.7, "guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "speed": 3.2, "hand": "crossbow", "arm": "", "aim": 2.0, "load": 8.5, "far": 26.0, "near": 7.0, "butt": 11.0, "quiet": true},
	"charger": {"name": "Knight", "health": 88.0, "damage": 20.0, "raise": 0.52, "rest": 0.66, "reach": 2.0, "guard": 0.55, "poise": 46.0, "chain": 1, "steady": true, "speed": 3.8, "hand": "straight_sword", "arm": "long_shield", "mounted": true},
	"knight": {"name": "Knight", "health": 112.0, "damage": 21.0, "raise": 0.47, "rest": 0.56, "reach": 2.0, "guard": 0.7, "poise": 58.0, "chain": 2, "steady": true, "speed": 4.0, "hand": "straight_sword", "arm": "long_shield", "feints": 0.2},
	"baron": {"name": "Knight of the tent", "health": 265.0, "damage": 23.0, "raise": 0.45, "rest": 0.68, "reach": 2.1, "guard": 0.72, "poise": 84.0, "chain": 3, "steady": true, "speed": 4.2, "hand": "straight_sword", "arm": "long_shield", "feints": 0.3, "alone": true},
	"friend": {"name": "Defender", "health": 120.0, "damage": 11.0, "raise": 0.6, "rest": 0.9, "reach": 1.95, "guard": 0.5, "poise": 60.0, "chain": 1, "steady": false, "speed": 4.0, "hand": "sabre", "arm": "shield"},
	"partner": {"name": "Partner", "health": 130.0, "damage": 12.0, "raise": 0.66, "rest": 0.95, "reach": 1.95, "guard": 0.85, "poise": 34.0, "chain": 1, "steady": false, "speed": 3.4, "hand": "practice_stick", "arm": "shield"},
}
const WISE := 0.17             ## each light blow taken makes the next one likelier to be stopped
const WISE_MOST := 0.95
const ARC := 140.0             ## what a shield covers, degrees
const ANSWER := 0.16           ## seconds from a stopped blow to the blow back
const BEATEN := 1.15           ## open this long once the shield is beaten down
const OPEN_COSTS := 1.6        ## what a blow counts for on someone who cannot answer
const GAP := 0.32              ## between two of them striking at one person
const BREATH := Vector2(0.28, 0.75) ## seconds between two blows of the same man
const SEEN := 0.22             ## a full blow being drawn back is seen after this long, and answered
const REELS := 2               ## blows in a row that stop them; then they stand it
const STANDS := 2.2            ## and for so long


## Their numbers at the player's difficulty (Difficulty): friends are the same
## at all of them.
static func numbers(kind: String) -> Dictionary:
	var n: Dictionary = KINDS[kind].duplicate()
	if kind == "friend":
		return n
	n.health *= Difficulty.value("health")
	n.damage *= Difficulty.value("damage")
	n.raise *= Difficulty.value("windup")
	return n


## How many may strike at the player at once, `more` of them by this fight.
static func at_once(more := 0) -> int:
	return maxi(1, int(Difficulty.value("tokens")) + more)


## What a blow does to someone who may have a shield up.
##   s: {guard, poise, wise, up (may guard now), open (cannot answer)}
## -> {result: "stopped" | "beaten" | "lands", damage, poise, wise}
static func struck(s: Dictionary, amount: float, heavy: bool, in_front: bool, chance: float) -> Dictionary:
	var out := {"result": "lands", "damage": amount, "poise": s.poise, "wise": s.wise}
	if s.open:
		out.damage = amount * OPEN_COSTS
		return out
	if not s.up or not in_front or float(s.guard) <= 0.0:
		out.wise = minf(WISE_MOST, float(s.wise) + (0.0 if heavy else WISE))
		return out
	if heavy:
		out.merge({"result": "beaten", "damage": amount * 0.4, "poise": 0.0, "wise": 0.0}, true)
		return out
	if chance < minf(WISE_MOST, float(s.guard) + float(s.wise)):
		out.poise = float(s.poise) - amount
		out.damage = 0.0
		out.wise = maxf(0.0, float(s.wise) - WISE)
		out.result = "stopped" if out.poise > 0.0 else "beaten"
		return out
	out.wise = minf(WISE_MOST, float(s.wise) + WISE)
	return out


## Where someone waits their turn: the `i`th of `n`, spread round `at` on the
## side they came from, so that they come from more than one side.
static func place_round(at: Vector2, from: Vector2, i: int, n: int, far: float) -> Vector2:
	var back := (from - at).angle()
	var wide := minf(TAU * 0.72, 0.85 * maxi(0, n - 1))
	return at + Vector2.from_angle(back + (0.0 if n < 2 else wide * (float(i) / (n - 1) - 0.5))) * far
