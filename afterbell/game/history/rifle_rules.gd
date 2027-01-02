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
	"conscript": {"name": "Conscript", "health": 60.0, "damage": 17.0, "aim": 1.05, "burst": 1, "gap": 0.0, "pause": 1.4, "magazine": 5, "reload": 3.0, "spread": 0.85, "near": 17.0, "far": 80.0, "speed": 3.7, "gun": "carbine"},
	"regular": {"name": "Soldier", "health": 78.0, "damage": 11.0, "aim": 0.95, "burst": 3, "gap": 0.14, "pause": 1.4, "magazine": 18, "reload": 2.8, "spread": 0.95, "near": 14.0, "far": 80.0, "speed": 4.0, "gun": "automatic"},
	"sergeant": {"name": "Sergeant", "health": 120.0, "damage": 12.0, "aim": 0.8, "burst": 4, "gap": 0.13, "pause": 1.1, "magazine": 24, "reload": 2.5, "spread": 0.8, "near": 11.0, "far": 80.0, "speed": 4.4, "gun": "automatic"},
	"marksman": {"name": "Marksman", "health": 58.0, "damage": 46.0, "aim": 2.1, "burst": 1, "gap": 0.0, "pause": 2.6, "magazine": 5, "reload": 3.6, "spread": 0.22, "near": 46.0, "far": 120.0, "speed": 3.2, "gun": "rifle", "stays": true, "glints": true},
	"machine_gunner": {"name": "Machine gunner", "health": 88.0, "damage": 8.0, "aim": 1.0, "burst": 11, "gap": 0.10, "pause": 2.2, "magazine": 44, "reload": 4.4, "spread": 1.25, "near": 40.0, "far": 110.0, "speed": 3.0, "gun": "automatic", "stays": true},
	# the 1930s: bolt rifles on every side, and one light machine gun to a company
	"askar": {"name": "Soldier", "health": 60.0, "damage": 16.0, "aim": 1.05, "burst": 1, "gap": 0.0, "pause": 1.45, "magazine": 5, "reload": 3.0, "spread": 0.85, "near": 15.0, "far": 90.0, "speed": 3.9, "gun": "old_rifle"},
	"corporal": {"name": "Corporal", "health": 95.0, "damage": 19.0, "aim": 0.75, "burst": 1, "gap": 0.0, "pause": 1.0, "magazine": 10, "reload": 3.2, "spread": 0.6, "near": 11.0, "far": 90.0, "speed": 4.4, "gun": "old_rifle"},
	"raider": {"name": "Raider", "health": 58.0, "damage": 15.0, "aim": 0.95, "burst": 1, "gap": 0.0, "pause": 1.2, "magazine": 5, "reload": 3.0, "spread": 0.9, "near": 9.0, "far": 70.0, "speed": 4.7, "gun": "old_rifle"},
	"drum": {"name": "Machine gunner", "health": 84.0, "damage": 8.0, "aim": 1.0, "burst": 13, "gap": 0.11, "pause": 2.3, "magazine": 47, "reload": 4.8, "spread": 1.2, "near": 40.0, "far": 110.0, "speed": 3.0, "gun": "drum_gun", "stays": true},
	"comrade91": {"name": "Comrade", "health": 130.0, "damage": 11.0, "aim": 1.3, "burst": 3, "gap": 0.14, "pause": 2.3, "magazine": 24, "reload": 3.0, "spread": 1.7, "near": 9.0, "far": 90.0, "speed": 4.2, "gun": "automatic"},
	# 2014: the same automatic on every side; those in the town have less to fire with
	"fighter14": {"name": "Attacker", "health": 82.0, "damage": 11.0, "aim": 0.82, "burst": 3, "gap": 0.13, "pause": 1.5, "magazine": 18, "reload": 2.9, "spread": 1.0, "near": 15.0, "far": 80.0, "speed": 4.1, "gun": "automatic"},
	"rusher14": {"name": "Attacker", "health": 72.0, "damage": 11.0, "aim": 0.8, "burst": 3, "gap": 0.13, "pause": 1.3, "magazine": 15, "reload": 2.9, "spread": 1.1, "near": 8.0, "far": 60.0, "speed": 4.8, "gun": "automatic"},
	"emir14": {"name": "Leader", "health": 110.0, "damage": 11.0, "aim": 0.85, "burst": 4, "gap": 0.13, "pause": 1.2, "magazine": 24, "reload": 2.6, "spread": 0.85, "near": 12.0, "far": 80.0, "speed": 4.4, "gun": "automatic"},
	"comrade": {"name": "Comrade", "health": 130.0, "damage": 15.0, "aim": 1.4, "burst": 1, "gap": 0.0, "pause": 2.2, "magazine": 5, "reload": 3.2, "spread": 1.6, "near": 9.0, "far": 90.0, "speed": 4.0, "gun": "old_rifle"},
}
## What the player may be handed for one: a gun of Firearm.
const GUNS := {"carbine": "carbine", "bolt": "old_rifle", "kalash": "automatic"}
const COWED := 1.0             ## seconds a round that goes by keeps a man down
const NEAR_MISS := 1.5         ## metres that count as going by
const WILD := 2.4              ## how much wider they fire whose turn it is not to hit the player
const USED_TO := 3.0           ## seconds before near misses put the same man down again
const RANGED := 0.72           ## each time he fires at somebody who has not moved, he strays this much as far
const CLOSEST := 0.42
const MOVED := 2.2             ## metres that make him find the range again
const BOUND := Vector2(8.0, 15.0) ## metres of one rush from cover to cover
const SHOWS := 1.1            ## seconds whoever fires over a wall is seen above it, bent or not
const HEAR_AIM := 0.4          ## the last of an aim in which it no longer follows whoever runs


static func numbers(kind: String) -> Dictionary:
	var n: Dictionary = KINDS[kind].duplicate()
	# what EraFighter's body asks of everybody
	n.merge({"guard": 0.0, "poise": 1.0, "chain": 1, "steady": false, "reach": 1.4, "raise": n.aim, "rest": n.pause, "hand": "", "arm": ""})
	if kind.begins_with("comrade"):
		return n
	n.health *= Difficulty.value("health")
	n.damage *= Difficulty.value("damage")
	n.aim *= Difficulty.value("windup")
	n.pause *= lerpf(1.0, Difficulty.value("windup"), 0.6)
	return n


## How many may aim at the player at once.
static func at_once(more := 0) -> int:
	return maxi(1, int(Difficulty.value("tokens")) + more)


## The degrees a round may stray: more on whoever runs across it, less on whoever stands in the
## open, and less each of the `times` he has fired at somebody who stays where they are.
static func stray(n: Dictionary, across: float, low: bool, turn: bool, times := 0) -> float:
	return float(n.spread) * maxf(CLOSEST, pow(RANGED, times)) * (1.0 + clampf(across, 0.0, 7.0) * 0.28) * (1.25 if low else 1.0) * (1.0 if turn else WILD)


## How good a place is to go to next, more is better: near the line between
## `at` and `goal`, a rush away, behind something, able to fire from.
static func worth(at: Vector2, goal: Vector2, p: Vector2, covered: bool, sees: bool, others: float) -> float:
	var left := at.distance_to(goal)
	var gain := left - p.distance_to(goal)
	return gain * 0.55 + (6.0 if covered else 0.0) + (3.0 if sees else 0.0) - (5.0 if others < 2.6 else 0.0) - absf((p - at).length() - 11.0) * 0.2
