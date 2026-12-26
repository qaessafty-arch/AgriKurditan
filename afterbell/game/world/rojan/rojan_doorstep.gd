class_name RojanDoorstep
extends RefCounted
## What stands about a village's doors and its square: a broom against the
## wall, baskets of the season's food, a stool, tools for the garden, now and
## then a spinning wheel; and the well itself, laid stone by stone. Scans from
## Poly Haven, placed by a seed of their own, so nothing else in a village
## moves. RojanSettlements calls it for each house.

## Little scenes that belong together: [asset, along the wall, out from it, lean].
const SCENES := [
	[["wooden_broom", 0.0, -0.02, 0.16], ["wicker_basket_01", 0.55, 0.3, 0.0], ["yellow_onion", 0.95, 0.42, 0.0], ["yellow_onion", 1.02, 0.28, 0.0]],
	[["wooden_stool_01", 0.1, 0.35, 0.0], ["jug_01", 0.62, 0.22, 0.0], ["wicker_basket_02", 1.15, 0.36, 0.0]],
	[["rusted_spade_01", 0.0, 0.0, 0.14], ["watering_can_metal_01", 0.5, 0.32, 0.0], ["wooden_bucket_02", 1.05, 0.34, 0.0]],
	[["spinning_wheel_01", 0.4, 0.62, 0.0], ["wooden_stool_01", 1.25, 0.6, 0.0], ["wicker_basket_01", 1.8, 0.35, 0.0]],
	[["wicker_basket_02", 0.0, 0.34, 0.0], ["wicker_basket_01", 0.58, 0.32, 0.0], ["food_pomegranate_01", 0.98, 0.3, 0.0], ["food_pomegranate_01", 1.06, 0.42, 0.0], ["jug_01", 1.4, 0.2, 0.0]],
]


## The meshes these need, for the loading screen (RojanPreload).
static func paths() -> Array:
	var out := []
	for scene: Array in SCENES:
		for part: Array in scene:
			var path: String = HomesteadThings.SCAN % [part[0], part[0]]
			if not out.has(path):
				out.append(path)
	return out


## Sets one scene by the front wall of `hs` (its size (w, d)), on the side of
## the door with more room; `taken` are the things that stand there already.
static func furnish(hs: Node3D, w: float, d: float, terrain: RojanTerrain, taken: Array = [], chance := 0.75) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("doorstep %d %d" % [roundi(hs.position.x), roundi(hs.position.z)])
	if hs.get_meta("plan", "") == "yard" or not hs.has_meta("door") or rng.randf() > chance:
		return
	var door: Vector3 = hs.get_meta("door")
	var side := -1.0 if door.x > 0.0 else 1.0
	var from := door.x + side * 0.95
	var room := absf(side * w * 0.5 - from) - 0.2
	var scene: Array = SCENES[rng.randi() % SCENES.size()]
	for part: Array in scene:
		if float(part[1]) > room:
			continue
		var at := Vector3(from + side * float(part[1]), 0.0, d * 0.5 + 0.12 + float(part[2]))
		var world := hs.transform * at
		if taken.any(func(o: Node3D) -> bool: return Vector2(o.position.x - world.x, o.position.z - world.z).length() < 0.62):
			continue
		at.y = terrain.height(world.x, world.z) - hs.position.y
		if at.y < -1.0:
			continue     # the wall stands on its plinth here: nobody puts things so low
		var leans := float(part[3])
		HomesteadThings.scan(hs, part[0], at, PI if leans > 0.0 else rng.randf() * TAU, Vector2(leans, 0.0))


## A village well at `p`: the same dry-laid ring, frame and bucket a player builds.
static func well(p: Vector2, terrain: RojanTerrain) -> Node3D:
	return HomesteadThings.make({"kind": "well", "at": p, "turn": 0.4, "done": 9, "seed": hash("well %d %d" % [roundi(p.x), roundi(p.y)])}, terrain.height)
