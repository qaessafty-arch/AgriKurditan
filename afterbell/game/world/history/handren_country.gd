class_name HandrenCountry
extends Node3D
## What grows and lies on Handren: oak woods on the slopes, open ground before
## the walls, fallen rock, willows by the stream, vines and mulberry round the
## village. Wooded in many places, says the officer who camped under it.

const V := HandrenLand.VILLAGE
const T := HandrenLand.TOWN
## Ground the walls look over: a band down the hill, thinly grown.
const OPEN := [Vector2(27, 150), Vector2(30, 118), Vector2(62, 84), Vector2(70, 40), Vector2(62, 4)]

var land: HandrenLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: HandrenLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
	green.phone_reach = 175.0        # oak woods on two slopes: the valley at dawn stood over the budget
	add_child(green)
	_plants()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


## Grass last: it knows where people walk.
func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


## 0..1: how open the ground before the walls is there.
static func open(p: Vector2) -> float:
	var least := INF
	for i in OPEN.size() - 1:
		least = minf(least, Geometry2D.get_closest_point_to_segment(p, OPEN[i], OPEN[i + 1]).distance_to(p))
	return 1.0 - smoothstep(26.0, 46.0, least)


func _free(p: Vector2, r: float) -> bool:
	if p.distance_to(V) < 34.0 + r or absf(p.x - T.x) < 30.0 + r and absf(p.y - T.y) < 46.0 + r:
		return false
	if p.distance_to(HandrenLand.CAVE) < 11.0 + r or p.distance_to(HandrenLand.OUTPOST) < 13.0 + r or p.distance_to(HandrenLand.HEAD_TENT) < 22.0 + r:
		return false
	if Vector2((p.x - HandrenLand.CAMP.x) * 0.55, p.y - HandrenLand.CAMP.y).length() < 44.0 + r:
		return false
	for w: String in land.ways:
		if EraLand.along(land.ways[w], p.x, p.y).x < 2.6 + r:
			return false
	for w: Array in HandrenWar.WALLS:
		for q: Vector2 in w:
			if q.distance_to(p) < 4.0 + r:
				return false
	for q: Vector2 in HandrenWar.BITS:
		if q.distance_to(p) < 2.6 + r:
			return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return EraLand.along(land.valley, p.x, p.y).x > 6.0 + r


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1966
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.4, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	const ROCKS := ["rock_07", "rock_09", "boulder_01"]
	for i in int(5200 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.4):
			continue
		var s := land.slope(p.x, p.y)
		var patch := 0.5 + 0.5 * HandrenLand._fine.get_noise_2d(p.x * 0.24 + 90.0, p.y * 0.24)
		var up := EraLand.along(land.valley, p.x, p.y).x
		var wood := smoothstep(0.34, 0.60, patch) * smoothstep(50.0, 90.0, up) * (1.0 - 0.93 * open(p))
		if s < 0.40 and rng.randf() < 0.05 * (1.0 - open(p)) + wood * 0.72:
			list.append(["oak" if rng.randf() < 0.78 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.35), rng.randf() * TAU])
		elif s > 0.05 and s < 0.55 and rng.randf() < 0.20 + 0.20 * open(p):
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.5, 2.6), rng.randf() * TAU])
	# blocks a man can lie behind, all the way down the open ground
	for i in 90:
		var k := rng.randf() * (OPEN.size() - 1.01)
		var p := (OPEN[int(k)] as Vector2).lerp(OPEN[int(k) + 1], fposmod(k, 1.0)) + Vector2(rng.randf_range(-40, 40), rng.randf_range(-9, 9))
		if p.y < 160.0 and _free(p, 1.0) and land.slope(p.x, p.y) < 0.6:
			stones.append([ROCKS[1 + rng.randi() % 2], at(p), rng.randf_range(1.7, 3.2), rng.randf() * TAU])
	# round the village: fruit, walnut, mulberry by the water
	for i in int(70 * share):
		var p := V + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(36.0, 84.0)
		if land.slope(p.x, p.y) < 0.35 and _free(p, 1.2):
			list.append([["pear", "walnut", "pear", "poplar"][rng.randi() % 4], at(p, -0.1), rng.randf_range(0.75, 1.1), rng.randf() * TAU])
	for q: Array in [["walnut", V + Vector2(-10.5, -2.5), 1.0], ["pear", V + Vector2(9.0, -12.0), 0.9], ["walnut", V + Vector2(29.0, 14.0), 1.05], ["walnut", T + Vector2(6.2, -9.0), 1.05], ["poplar", T + Vector2(-13.5, -14.0), 1.0], ["poplar", T + Vector2(-14.0, 3.0), 0.9]]:
		list.append([q[0], at(q[1], -0.1), q[2], (q[1] as Vector2).x])
	# willows by the stream
	for i in int(150 * share):
		var j := 1 + rng.randi() % (land.valley.size() - 3)
		var a := land.valley[j].lerp(land.valley[j + 1], rng.randf())
		var p := Vector2(a.x, a.z + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(7.5, 15.0))
		if absf(p.x) < 496.0 and _free(p, 1.0):
			list.append(["poplar" if rng.randf() < 0.6 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.1), rng.randf() * TAU])
	green.plant(list)
	# the beds of the side valleys
	for i in int(200 * share):
		var g: PackedVector2Array = HandrenLand.GULLIES[i % 2]
		var j := rng.randi() % (g.size() - 1)
		var p := g[j].lerp(g[j + 1], rng.randf()) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-5, 5))
		if _free(p, 0.8) and land.slope(p.x, p.y) < 0.6:
			stones.append([ROCKS[rng.randi() % 3], at(p, -0.1), rng.randf_range(0.8, 3.0), rng.randf() * TAU])
	green.rocks(stones)


func _walked(p: Vector2) -> bool:
	for q: Array in [[V, 74.0], [T, 62.0], [HandrenLand.CAVE, 30.0], [HandrenLand.CAMP, 86.0], [HandrenLand.HEAD_TENT, 40.0]]:
		if p.distance_to(q[0]) < float(q[1]):
			return true
	if absf(p.x - 28.0) < 80.0 and p.y > 0.0 and p.y < 205.0:
		return true
	for w: String in ["mule", "cave", "down", "village"]:
		if EraLand.along(land.ways[w], p.x, p.y).x < 26.0:
			return true
	return false


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.1) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.40, land.slope(p.x, p.y)))


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
