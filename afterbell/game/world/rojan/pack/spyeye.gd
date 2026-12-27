class_name Spyeye
extends RefCounted
## SPYEYE, the backpack's helper: a few short words about what is carried
## and what lies within reach. It knows only what the player could see for
## themselves by looking in the pack and at their feet; it never tells of
## enemies or of things out of sight. Pure rules.

const MOST := 3
const LOW_HEALTH := 0.5


## Most pressing first: [[words, urgent], ...]. `near` is what lies in reach,
## id -> how many; `guns` the guns carried.
static func advise(pack: Backpack, gun: String, loaded: int, health: float, guns: Array, near: Dictionary) -> Array:
	var out := []
	var feed := str(PackItems.FEEDS.get(gun, ""))
	if feed != "":
		var left := pack.count(feed)
		if left == 0 and loaded == 0:
			out.append(["The gun in your hands is empty and there are no rounds for it", true])
		elif left == 0:
			out.append(["No rounds left for the gun in your hands", true])
		elif left < int(Firearm.KINDS[gun].magazine):
			out.append(["Not enough rounds left to fill the gun in your hands", true])
	var heal := best_heal(pack, health)
	if health < LOW_HEALTH and heal != "":
		out.append(["You are hurt. %s would help" % PackItems.get_name_of(heal), true])
	elif pack.count("dressing") + pack.count("first_aid") + pack.count("painkillers") == 0:
		out.append(["Nothing left to treat a wound", health < LOW_HEALTH])
	if pack.burden() > 0.0:
		var first := drop_first(pack, guns)
		out.append(["The pack is heavy, so you tire sooner" if first == "" else "The pack is heavy. Leave this first: %s" % PackItems.get_name_of(first), false])
	for id: String in near:
		if PackItems.has(id) and pack.fits(id) > 0:
			out.append(["Within reach: %s" % PackItems.get_name_of(id), false])
			break
	return out.slice(0, MOST)


## What treats this much hurt best without wasting it; "" for nothing.
static func best_heal(pack: Backpack, health: float) -> String:
	var order := ["first_aid", "dressing", "painkillers"] if health < 0.45 else ["dressing", "painkillers"]
	for id: String in order:
		if pack.count(id) > 0:
			return id
	return "first_aid" if health < 0.7 and pack.count("first_aid") > 0 else ""


## What to leave behind first: rounds no gun of theirs takes, else the
## heaviest place they did not ask to keep.
static func drop_first(pack: Backpack, guns: Array) -> String:
	var fed := guns.map(func(g: Variant) -> String: return str(PackItems.FEEDS.get(g, "")))
	var worst := ""
	var most := 0.0
	for p in pack.places:
		if p.keep:
			continue
		if PackItems.ALL[p.id].kind == "ammo" and not fed.has(p.id):
			return p.id
		if PackItems.weight(p.id, p.n) > most:
			most = PackItems.weight(p.id, p.n)
			worst = p.id
	return worst
