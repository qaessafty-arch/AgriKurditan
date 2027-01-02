class_name Demo
extends RefCounted
## The demo for the public (owner, 2027-01-02): the same game, with a part of
## each thing in it. A package made from an export preset with the feature
## "demo" is one; nothing else changes. It has its own name, package id and
## save folder (project.godot, the `.demo` lines), so it can stand beside the
## full game.
##
##  - Rojan: the western valley and the way to the Militia Outpost, with the
##    first mission from beginning to end (DemoGuard keeps the edge).
##  - What Remains: the first chapter.
##  - History: the Emir of Rawanduz.
##
## Not in it: co-op, clans, the owner's code and the performance test.

const FEATURE := "demo"
const CHAPTER := "road_home"
const HISTORY := "rawanduz"
const MENU: Array[String] = ["rojan", "saga", "history", "settings", "credits"]
const FULL := "In the full game"
## The land that can be walked in, in metres: the valley, and a wide strip
## along the road to the outpost.
const LAND: Array[Rect2] = [Rect2(-1750, -850, 1550, 1950), Rect2(-420, -640, 1370, 1200)]

## For tests: 1 on, 0 off, -1 as the package says.
static var forced := -1


static func on() -> bool:
	return OS.has_feature(FEATURE) if forced < 0 else forced == 1


## Metres from `p` to the edge of the demo's land: positive inside.
static func depth(p: Vector2) -> float:
	var best := -INF
	for r in LAND:
		best = maxf(best, minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)))
	return best


static func inside(p: Vector2) -> bool:
	return depth(p) >= 0.0


## Whether the place on Rojan's map can be gone to. Always so in the full game.
static func has_place(id: String) -> bool:
	return not on() or (RojanTerrain.PLACES.has(id) and inside(RojanTerrain.PLACES[id].at))


static func has_tale(id: String) -> bool:
	return not on() or id == CHAPTER


static func has_history(id: String) -> bool:
	return not on() or id == HISTORY
