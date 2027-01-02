class_name KobaneCountry
extends Node3D
## What grows about Kobanê: stubble and thistles in September, low green after
## the winter's rain; olives and pistachios in rows outside the town, a few
## trees in its yards. Nothing grows where streets, walls and houses are.

var land: KobaneLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: KobaneLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
	green.phone_reach = 150.0
	add_child(green)
	_plants()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


func _free(p: Vector2, r: float) -> bool:
	if land.in_town(p, r) or absf(p.y - KobaneLand.RAIL_Z) < 9.0 + r or p.distance_to(KobaneLand.HILL) < 24.0 + r:
		return false
	if absf(p.x - KobaneLand.GATE.x) < 96.0 and p.y > KobaneLand.RAIL_Z and p.y < -228.0:
		return false
	for w: String in land.ways:
		if EraLand.along(land.ways[w], p.x, p.y).x < 4.4 + r:
			return false
	for w: Array in KobaneWar.ON_HILL:
		for q: Vector2 in w:
			if q.distance_to(p) < 4.0 + r:
				return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return true


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2609
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.5, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	# groves in rows: x, z of a corner, rows, trees in a row
	for g: Array in [[-360, -120, 7, 12], [-300, 70, 6, 10], [210, -190, 7, 11], [230, 40, 6, 12], [-240, -360, 5, 12], [90, -390, 5, 14]]:
		for i in int(g[2]):
			for k in int(g[3]):
				var p := Vector2(float(g[0]) + k * 8.5 + rng.randf_range(-0.7, 0.7), float(g[1]) + i * 8.5 + rng.randf_range(-0.7, 0.7))
				if rng.randf() < 0.35 + 0.6 * share and _free(p, 1.0):
					list.append(["pear", at(p, -0.1), rng.randf_range(0.55, 0.8), rng.randf() * TAU])
	for i in int(700 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.2):
			continue
		if land.slope(p.x, p.y) > 0.14 or rng.randf() < 0.14:
			stones.append([["rock_07", "rock_09", "boulder_01"][rng.randi() % 3], at(p, -0.05), rng.randf_range(0.4, 1.5), rng.randf() * TAU])
		elif rng.randf() < 0.10:
			list.append(["bush", at(p, -0.1), rng.randf_range(0.4, 0.8), rng.randf() * TAU])
	# on the hill: something to lie behind on the way up, and for those who come from the south
	for i in 34:
		var a := rng.randf() * TAU
		var p := KobaneLand.HILL + Vector2(cos(a) * 1.5, sin(a)) * rng.randf_range(40.0, 92.0)
		if _free(p, 0.8):
			stones.append([["rock_09", "boulder_01"][i % 2], at(p, -0.15), rng.randf_range(1.6, 2.8), rng.randf() * TAU])
	for q: Array in [["walnut", Vector2(-93.0, -128.6), 0.8], ["pear", Vector2(-77.4, -129.0), 0.75], ["poplar", Vector2(-104, -96), 0.8], ["pear", Vector2(-8, -96), 0.8], ["poplar", Vector2(48, -98), 0.85], ["pear", Vector2(-96, -196), 0.8], ["walnut", Vector2(104, -196), 0.85]]:
		if not _near.any(func(n: Vector2) -> bool: return n.distance_to(q[1]) < 1.8):
			list.append([q[0], at(q[1], -0.1), q[2], (q[1] as Vector2).x])
	green.plant(list)
	green.rocks(stones)


func _walked(p: Vector2) -> bool:
	return land.in_town(p, 46.0) or p.distance_to(KobaneLand.HILL) < 96.0 or EraLand.along(land.ways["hill"], p.x, p.y).x < 26.0


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.15) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.45, land.slope(p.x, p.y)))


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
