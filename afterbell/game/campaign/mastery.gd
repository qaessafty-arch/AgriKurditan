class_name Mastery
extends RefCounted
## Power mastery (Phase 6 progression): every power ranks up with use,
## from I to III. Each rank past the first takes STEP off the power's
## energy cost and cooldown. Kept in world flags ("mastery_<id>": uses),
## so saves need no new format.
##
## The audit found powers never level up (AUDIT_RPG_EXPANSION.md); this is
## the smallest step that changes that without new content.

const RANKS := [0, 25, 75]    # uses needed for rank I, II, III
const STEP := 0.1
const NUMERALS := ["", "I", "II", "III"]


static func key(id: String) -> String:
	return "mastery_" + id


static func uses(flags: Dictionary, id: String) -> int:
	return maxi(0, int(flags.get(key(id), 0)))


static func rank_for(n: int) -> int:
	var r := 0
	for i in RANKS.size():
		if n >= int(RANKS[i]):
			r = i + 1
	return r


static func rank(flags: Dictionary, id: String) -> int:
	return rank_for(uses(flags, id))


## Cost and cooldown multiplier at this rank (1.0 at rank I).
static func factor(flags: Dictionary, id: String) -> float:
	return 1.0 - STEP * float(rank(flags, id) - 1)


## Counts one use. Returns the new rank when it went up, else 0.
static func record(flags: Dictionary, id: String) -> int:
	if id == "":
		return 0
	var before := rank(flags, id)
	flags[key(id)] = uses(flags, id) + 1
	var after := rank(flags, id)
	return after if after > before else 0
