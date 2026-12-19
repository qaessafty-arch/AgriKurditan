class_name Factions
extends RefCounted
## Factions and the player's standing with each, -100 to 100. Kept in the
## campaign's world flags ("standing_<id>"), so saves need no new format.
##
## Phase 4 (IMPLEMENTATION_ROADMAP.md). The two factions here come from
## the game as it is (the people of the open lands and the Hollow). Rojan's
## own factions wait on Phase 3's region and its cultural review; they are
## added as data in FACTIONS.

const MIN := -100
const MAX := 100
const FACTIONS := {
	"villagers": {"name": "Villagers", "start": 0,
		"desc": "The people of the open lands. Help them and they trust you."},
	"hollow": {"name": "The Hollow", "start": -100, "fixed": true,
		"desc": "What the bell's silence left behind. Never at peace with you."},
}
## Upper bounds (inclusive) of each tier.
const TIERS := [[-50, "hostile"], [-11, "wary"], [10, "neutral"], [49, "friendly"], [MAX, "trusted"]]
## Standing a side quest gives its giver's faction when its data names none.
const QUEST_DEFAULT := 5


static func key(id: String) -> String:
	return "standing_" + id


static func is_faction(id: String) -> bool:
	return FACTIONS.has(id)


static func standing(flags: Dictionary, id: String) -> int:
	if not is_faction(id):
		return 0
	return clampi(int(flags.get(key(id), FACTIONS[id].start)), MIN, MAX)


## Moves standing by `delta` (fixed factions do not move). Returns the new
## standing.
static func change(flags: Dictionary, id: String, delta: int) -> int:
	if not is_faction(id):
		return 0
	if FACTIONS[id].get("fixed", false):
		return standing(flags, id)
	var v := clampi(standing(flags, id) + delta, MIN, MAX)
	flags[key(id)] = v
	return v


static func tier(v: int) -> String:
	for t: Array in TIERS:
		if v <= int(t[0]):
			return str(t[1])
	return "trusted"


static func tier_of(flags: Dictionary, id: String) -> String:
	return tier(standing(flags, id))


static func is_hostile(flags: Dictionary, id: String) -> bool:
	return tier_of(flags, id) == "hostile"


## True when every {faction: minimum} in `req` is met.
static func meets(flags: Dictionary, req: Dictionary) -> bool:
	for id: String in req:
		if standing(flags, id) < int(req[id]):
			return false
	return true


## Applies a quest's standing reward ({faction: delta}). Returns the
## changes made, {faction: [old, new]}.
static func apply(flags: Dictionary, deltas: Dictionary) -> Dictionary:
	var out := {}
	for id: String in deltas:
		if not is_faction(id):
			continue
		var old := standing(flags, id)
		var now := change(flags, id, int(deltas[id]))
		if now != old:
			out[id] = [old, now]
	return out
