class_name Discovery
extends RefCounted
## What the player has found in each open region, kept in the world flags
## (so it saves with them): areas seen ("seen:<region>:<area>") and shrines
## attuned ("shrine:<region>:<area>"). Fast travel goes to the village or
## to any attuned shrine.

const VILLAGE := "village"


static func seen_key(region: String, area: String) -> String:
	return "seen:%s:%s" % [region, area]


static func shrine_key(region: String, area: String) -> String:
	return "shrine:%s:%s" % [region, area]


static func is_seen(region: String, area: String) -> bool:
	return bool(Campaign.world.flags.get(seen_key(region, area), false))


## Marks an area seen. True the first time.
static func mark_seen(region: String, area: String) -> bool:
	if area == "" or is_seen(region, area):
		return false
	Campaign.world.flags[seen_key(region, area)] = true
	return true


static func seen(region: String) -> Array:
	var out := []
	for id: String in RegionData.region(region).get("areas", {}):
		if is_seen(region, id):
			out.append(id)
	return out


static func shrines(region: String) -> Array:
	return RegionData.region(region).get("shrines", [])


static func is_attuned(region: String, area: String) -> bool:
	return bool(Campaign.world.flags.get(shrine_key(region, area), false))


## Attunes a shrine (and marks its area seen). True the first time.
static func attune(region: String, area: String) -> bool:
	if not shrines(region).has(area) or is_attuned(region, area):
		return false
	Campaign.world.flags[shrine_key(region, area)] = true
	mark_seen(region, area)
	return true


## Where fast travel can go: the village first, then attuned shrines.
## Each entry: {id, name, at (world XZ)}.
static func travel_points(region: String) -> Array:
	var d := RegionData.region(region)
	var out := []
	if d.has("spawn"):
		out.append({"id": VILLAGE, "name": "Village", "at": d.spawn})
	for a: String in shrines(region):
		if is_attuned(region, a) and d.areas.has(a):
			# the shrine stands at the area centre; arrive a step in front
			out.append({"id": a, "name": a.capitalize(), "at": Vector2(d.areas[a].center) + Vector2(0, 2.2)})
	return out


static func point(region: String, id: String) -> Dictionary:
	for t: Dictionary in travel_points(region):
		if t.id == id:
			return t
	return {}
