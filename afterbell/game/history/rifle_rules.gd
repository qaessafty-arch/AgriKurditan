class_name RifleRules
extends RefCounted
## The numbers of the history chapters' fights with rifles (docs/HISTORY.md,
## "Fights"), where DuelRules has those with the blade. Pure.
##
## A man with a rifle can be read: he is down behind something, he comes up and
## takes aim for as long as `aim`, he fires, he goes down again. Whoever
## is behind stone when he fires is not hit, and whoever fires while he
## aims makes him go down. Friends' numbers are the same at every difficulty.

## `aim` seconds up and aiming before the first round; `burst` rounds with
## `gap` between them, then `pause` down; `magazine` and `reload`; `spread`
## degrees; `near` how close he comes; `far` how far he fires; `stays` he does not leave his place;
## `gun` what is in his hands (GunModels); `glints` a glass that catches the light.
const KINDS := {
	"conscript": {"name": "Conscript", "health": 60.0, "damage": 13.0, "aim": 1.15, "burst": 1, "gap": 0.0, "pause": 1.7, "magazine": 5, "reload": 3.0, "spread": 1.5, "near": 17.0, "far": 80.0, "speed": 3.7, "gun": "carbine"},
	"regular": {"name": "Soldier", "health": 78.0, "damage": 9.0, "aim": 0.95, "burst": 3, "gap": 0.14, "pause": 1.6, "magazine": 18, "reload": 2.8, "spread": 1.35, "near": 14.0, "far": 80.0, "speed": 4.0, "gun": "automatic"},
	"sergeant": {"name": "Sergeant", "health": 120.0, "damage": 10.0, "aim": 0.8, "burst": 4, "gap": 0.13, "pause": 1.3, "magazine": 24, "reload": 2.5, "spread": 1.1, "near": 11.0, "far": 80.0, "speed": 4.4, "gun": "automatic"},
	"marksman": {"name": "Marksman", "health": 58.0, "damage": 40.0, "aim": 2.1, "burst": 1, "gap": 0.0, "pause": 2.6, "magazine": 5, "reload": 3.6, "spread": 0.35, "near": 46.0, "far": 120.0, "speed": 3.2, "gun": "rifle", "stays": true, "glints": true},
	"gunner": {"name": "Machine gunner", "health": 88.0, "damage": 7.0, "aim": 1.0, "burst": 11, "gap": 0.10, "pause": 2.6, "magazine": 44, "reload": 4.4, "spread": 1.9, "near": 40.0, "far": 110.0, "speed": 3.0, "gun": "automatic", "stays": true},
	"comrade": {"name": "Comrade", "health": 130.0, "damage": 9.0, "aim": 1.5, "burst": 1, "gap": 0.0, "pause": 2.4, "magazine": 5, "reload": 3.2, "spread": 1.6, "near": 9.0, "far": 90.0, "speed": 4.0, "gun": "carbine"},
}
## What the player may be handed for one: a gun of Firearm.
const GUNS := {"carbine": "carbine", "bolt": "rifle"}
const COWED := 1.3             ## seconds a round that goes by keeps a man down
const NEAR_MISS := 1.5         ## metres that count as going by
const WILD := 3.2              ## how much wider they fire whose turn it is not to hit the player
const BOUND := Vector2(8.0, 15.0) ## metres of one rush from cover to cover
const HEAR_AIM := 0.4          ## the last of an aim in which it no longer follows whoever runs


static func numbers(kind: String) -> Dictionary:
	var n: Dictionary = KINDS[kind].duplicate()
	# what EraFighter's body asks of everybody
	n.merge({"guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "reach": 1.4, "raise": n.aim, "rest": n.pause, "hand": "", "arm": ""})
	if kind == "comrade":
		return n
	n.health *= Difficulty.value("health")
	n.damage *= Difficulty.value("damage")
	n.aim *= Difficulty.value("windup")
	n.pause *= lerpf(1.0, Difficulty.value("windup"), 0.6)
	return n


## How many may aim at the player at once.
static func at_once(more := 0) -> int:
	return maxi(1, int(Difficulty.value("tokens")) + more)


## The degrees a round may stray: more on whoever runs across it, less on whoever stands in the open.
static func stray(n: Dictionary, across: float, low: bool, turn: bool) -> float:
	return float(n.spread) * (1.0 + clampf(across, 0.0, 7.0) * 0.28) * (1.25 if low else 1.0) * (1.0 if turn else WILD)


## How good a place is to go to next, more is better: near the line between
## `at` and `goal`, a rush away, behind something, able to fire from.
static func worth(at: Vector2, goal: Vector2, p: Vector2, covered: bool, sees: bool, others: float) -> float:
	var left := at.distance_to(goal)
	var gain := left - p.distance_to(goal)
	return gain * 0.55 + (6.0 if covered else 0.0) + (3.0 if sees else 0.0) - (5.0 if others < 2.6 else 0.0) - absf((p - at).length() - 11.0) * 0.2
