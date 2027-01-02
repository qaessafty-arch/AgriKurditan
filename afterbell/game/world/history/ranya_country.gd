class_name RanyaCountry
extends Node3D
## What grows and lies about Ranya in March: a green plain with fields and
## poplars, oak on the lower slopes, above that stone. Nothing grows where the
## towns, the road and the walls are.

var land: RanyaLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: RanyaLand) -> void:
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


## Grass last: it knows where people walk.
func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


func _free(p: Vector2, r: float) -> bool:
	if absf(p.x - RanyaLand.TOWN.x) < 92.0 + r and p.y > 28.0 - r and p.y < 160.0 + r:
		return false
	if absf(p.x - RanyaLand.CITY.x) < 72.0 + r and p.y > -34.0 - r and p.y < 108.0 + r:
		return false
	if absf(p.x - RanyaLand.ARMY.x) < 46.0 + r and absf(p.y - RanyaLand.ARMY.y) < 32.0 + r:
		return false
	if p.distance_to(RanyaLand.HIGH) < 36.0 + r:
		return false
	for w: String in land.ways:
		if EraLand.along(land.ways[w], p.x, p.y).x < 4.4 + r:
			return false
	for w: Array in RanyaWar.BY_ROAD + RanyaWar.AT_PASS:
		for q: Vector2 in w:
			if q.distance_to(p) < 4.0 + r:
				return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return EraLand.along(land.valley, p.x, p.y).x > 6.0 + r


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 305
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.4, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	const ROCKS := ["rock_07", "rock_09", "boulder_01"]
	for i in int(4600 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.4):
			continue
		var s := land.slope(p.x, p.y)
		var patch := 0.5 + 0.5 * sin(p.x * 0.021 + 2.0 * sin(p.y * 0.013)) * cos(p.y * 0.019 + 1.3)
		var high := smoothstep(-20.0, -90.0, p.y)
		var bald := smoothstep(-250.0, -340.0, p.y)
		if high > 0.2 and s < 0.5 and rng.randf() < smoothstep(0.45, 0.75, patch) * 0.55 * (1.0 - bald):
			list.append(["oak" if rng.randf() < 0.6 else "bush", at(p, -0.1), rng.randf_range(0.6, 1.15), rng.randf() * TAU])
		elif s > 0.10 and s < 0.6 and rng.randf() < 0.12 + 0.3 * bald:
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.5, 2.8), rng.randf() * TAU])
	# beside the way up, near enough to lie behind when something flies over
	var way: PackedVector3Array = land.ways["pass"]
	for i in range(4, way.size() - 2):
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.5:
				var d := (way[i + 1] - way[i]).normalized()
				var p := Vector2(way[i].x, way[i].z) + Vector2(-d.z, d.x) * side * rng.randf_range(6.0, 9.5)
				if _free(p, 0.6) and land.slope(p.x, p.y) < 0.7:
					stones.append([ROCKS[1 + rng.randi() % 2], at(p, -0.1), rng.randf_range(2.0, 3.4), rng.randf() * TAU])
	# poplars in rows along the fields, fruit behind the houses
	for row: Array in [[Vector2(-330, 150), Vector2(-330, 226)], [Vector2(-120, 166), Vector2(-40, 196)], [Vector2(80, 196), Vector2(160, 190)], [Vector2(200, 130), Vector2(206, 210)], [Vector2(-60, 40), Vector2(20, 52)]]:
		var a: Vector2 = row[0]
		var b: Vector2 = row[1]
		for k in int(a.distance_to(b) / 5.0 * minf(1.0, share + 0.3)):
			var p := a.lerp(b, rng.randf()) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			if _free(p, 0.8):
				list.append(["poplar", at(p, -0.1), rng.randf_range(0.8, 1.15), rng.randf() * TAU])
	for q: Array in [["walnut", Vector2(-160.6, 117.5), 0.9], ["pear", Vector2(-174.5, 131.0), 0.8], ["walnut", Vector2(-221.5, 81.0), 0.95], ["pear", Vector2(-247.0, 73.0), 0.8], ["poplar", Vector2(-198.0, 50.0), 0.9], ["poplar", Vector2(-226.0, 52.0), 0.95], ["walnut", Vector2(318.0, 88.0), 0.9], ["pear", Vector2(302.0, 86.0), 0.8]]:
		list.append([q[0], at(q[1], -0.1), q[2], (q[1] as Vector2).x])
	for i in int(130 * share):
		var j := 1 + rng.randi() % (land.valley.size() - 3)
		var a := land.valley[j].lerp(land.valley[j + 1], rng.randf())
		var p := Vector2(a.x, a.z + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(7.5, 15.0))
		if absf(p.x) < 496.0 and _free(p, 1.0):
			list.append(["poplar" if rng.randf() < 0.6 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.1), rng.randf() * TAU])
	green.plant(list)
	green.rocks(stones)


func _walked(p: Vector2) -> bool:
	for q: Array in [[RanyaLand.TOWN, 100.0], [RanyaLand.CITY, 84.0], [RanyaLand.PASS, 56.0], [RanyaLand.HIGH, 70.0], [RanyaLand.DITCH, 76.0]]:
		if p.distance_to(q[0]) < float(q[1]):
			return true
	for w: String in ["main", "pass"]:
		if EraLand.along(land.ways[w], p.x, p.y).x < 26.0:
			return true
	return false


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.1) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.40, land.slope(p.x, p.y)))


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
