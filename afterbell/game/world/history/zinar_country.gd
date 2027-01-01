class_name ZinarCountry
extends Node3D
## What grows and lies about Zinar and the city: scrub oak on the hills,
## walnuts and poplars by the houses, black blocks of basalt on the plain, and
## the gardens under the Mardin gate: mulberries on the terraces, willows and
## poplars by the water.

const V := ZinarLand.VILLAGE
## Ground that is looked over or fought over, thinly grown: a line and how wide.
const OPEN := [
	[[Vector2(66, -24), Vector2(80, -60), Vector2(96, -100)], 20.0], [[Vector2(-330, 84), Vector2(-328, 190)], 46.0],
	[[Vector2(232, -196), Vector2(232, -150)], 26.0], [[Vector2(-330, -100), Vector2(-330, -140)], 40.0]]

var land: ZinarLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: ZinarLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
	green.phone_reach = 175.0
	add_child(green)
	_plants()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


## Grass last: it knows where people walk.
func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


static func open(p: Vector2) -> float:
	var most := 0.0
	for o: Array in OPEN:
		var line: Array = o[0]
		for i in line.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p)
			most = maxf(most, 1.0 - smoothstep(float(o[1]), float(o[1]) + 18.0, d))
	return most


func _free(p: Vector2, r: float) -> bool:
	if land.from_water(p.x, p.y) < 1.5 + r or land.near_way(p, 0.8 + r) or ZinarLand.in_city(p, -12.0 - r):
		return false
	for q: Array in [[V, 46.0], [ZinarLand.SCHOOL, 15.0], [ZinarLand.MEDRESE, 16.0], [ZinarLand.HIGH, 15.0], [ZinarLand.CUT, 7.0], [Vector2(-330, 84), 14.0], [Vector2(-330, -112), 16.0]]:
		if p.distance_to(q[0]) < float(q[1]) + r:
			return false
	if absf(p.x - ZinarLand.BRIDGE.x) < 7.0 + r and absf(p.y - ZinarLand.BRIDGE.y) < ZinarLand.BRIDGE_HALF + 8.0:
		return false
	for w: Array in ZinarWar.BY_ROAD + ZinarWar.IN_GAP + ZinarWar.OVER_HOUSES:
		for q: Vector2 in w:
			if q.distance_to(p) < 3.2 + r:
				return false
	for row in ZinarWar.TERRACES.size():
		if p.x > -392.0 and p.x < -234.0 and absf(p.y - ZinarWar.wall_z(row, p.x)) < 1.6 + r:
			return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return true


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.42, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	const ROCKS := ["rock_07", "rock_09", "boulder_01"]
	for i in int(5200 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.4):
			continue
		var s := land.slope(p.x, p.y)
		var patch := 0.5 + 0.5 * land._fine.get_noise_2d(p.x * 0.24 + 90.0, p.y * 0.24)
		var up := EraLand.along(land.valley, p.x, p.y).x
		var bare := open(p)
		var hills := smoothstep(330.0, 400.0, up)           # the plain about the city is bare
		var wood := smoothstep(0.36, 0.62, patch) * hills * (1.0 - smoothstep(560.0, 650.0, up)) * (1.0 - 0.95 * bare)
		if s < 0.45 and up < 660.0 and rng.randf() < (0.006 + 0.04 * hills) * (1.0 - bare) + wood * 0.62:
			list.append(["oak" if rng.randf() < 0.68 else "bush", at(p, -0.1), rng.randf_range(0.6, 1.2), rng.randf() * TAU])
		elif s < 0.6 and rng.randf() < 0.20 + 0.14 * bare:
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.4, 2.4), rng.randf() * TAU])
	# blocks to lie behind where it is fought
	for o: Array in [[OPEN[0], 30, 18.0], [OPEN[2], 30, 24.0]]:
		var line: Array = o[0][0]
		for i in int(o[1]):
			var k := rng.randf() * (line.size() - 1.01)
			var p := (line[int(k)] as Vector2).lerp(line[int(k) + 1], fposmod(k, 1.0)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(o[2])
			if _free(p, 1.0) and land.slope(p.x, p.y) < 0.6:
				stones.append([ROCKS[1 + rng.randi() % 2], at(p), rng.randf_range(1.6, 3.0), rng.randf() * TAU])
	# mulberries between the garden walls, pollarded, so one sees under them
	for i in int(210 * lerpf(0.75, 1.0, share)):
		var p := Vector2(rng.randf_range(-430, -236), rng.randf_range(112, 204))
		if p.distance_to(Vector2(-330, 108)) > 18.0 and _free(p, 0.9):
			list.append(["pear" if rng.randf() < 0.86 else "walnut", at(p, -0.1), rng.randf_range(0.7, 1.05), rng.randf() * TAU])
	for i in int(60 * share):
		var p := V + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(46.0, 78.0)
		if land.slope(p.x, p.y) < 0.4 and _free(p, 1.2):
			list.append([["pear", "walnut", "pear", "poplar"][rng.randi() % 4], at(p, -0.1), rng.randf_range(0.75, 1.1), rng.randf() * TAU])
	for q: Array in [["walnut", V + Vector2(-13.0, 12.0), 1.05], ["walnut", ZinarLand.SCHOOL + Vector2(-9.0, 6.0), 1.0], ["pear", V + Vector2(16.0, 15.0), 0.9], ["walnut", ZinarLand.MEDRESE + Vector2(6.0, 4.6), 0.95]]:
		list.append([q[0], at(q[1], -0.1), q[2], (q[1] as Vector2).x])
	# along the river and the brooks
	for i in int(320 * share):
		var j := 1 + rng.randi() % (land.valley.size() - 3)
		var a := land.valley[j].lerp(land.valley[j + 1], rng.randf())
		var p := Vector2(a.x, a.z + (1.0 if rng.randf() < 0.4 else -1.0) * rng.randf_range(land.river.x + 3.0, land.river.x + 22.0))
		if absf(p.x) < 496.0 and _free(p, 0.8):
			list.append(["poplar" if rng.randf() < 0.62 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.2), rng.randf() * TAU])
	for i in int(220 * share):
		var g: PackedVector2Array = land.gullies[i % 3][0]
		var j := rng.randi() % (g.size() - 1)
		var p := g[j].lerp(g[j + 1], rng.randf()) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 5))
		if _free(p, 0.8) and land.slope(p.x, p.y) < 0.6:
			stones.append([ROCKS[rng.randi() % 3], at(p, -0.1), rng.randf_range(0.8, 2.6), rng.randf() * TAU])
	green.plant(list)
	green.rocks(stones)


func _grassy(p: Vector2) -> float:
	if ZinarLand.in_city(p, -3.0):
		return 0.0
	var c := land.paint(p.x, p.y)
	var high := smoothstep(620.0, 700.0, EraLand.along(land.valley, p.x, p.y).x)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.1) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.42, land.slope(p.x, p.y))) * (1.0 - 0.75 * high) * smoothstep(0.5, 3.0, land.from_water(p.x, p.y))


func _walked(p: Vector2) -> bool:
	for id: String in land.ways:
		if EraLand.along(land.ways[id], p.x, p.y).x < 26.0:
			return true
	return p.distance_to(V) < 70.0 or (p.x > -400.0 and p.x < -236.0 and p.y > 76.0 and p.y < 214.0) or p.distance_to(ZinarLand.HIGH) < 30.0 or p.distance_to(ZinarLand.GAP) < 50.0


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
