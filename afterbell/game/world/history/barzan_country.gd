class_name BarzanCountry
extends Node3D
## What grows and lies about Barzan: oaks on the slopes, poplars and willows
## by the water, pear and pomegranate and walnut behind the orchard's walls,
## bare grass and fallen rock toward the pass.

const V := BarzanLand.VILLAGE
const O := BarzanLand.ORCHARD
## Ground that is looked over or fought over, thinly grown: a line and how wide.
const OPEN := [
	[[Vector2(44, 20), Vector2(44, 116)], 13.0], [[Vector2(250, 126), Vector2(380, 122)], 26.0], [[Vector2(-20, -340), Vector2(20, -396), Vector2(24, -372), Vector2(40, -318)], 34.0],
	[[Vector2(-352, 104), Vector2(-250, 100)], 40.0], [[Vector2(-20, -112), Vector2(0, -96)], 36.0], [[Vector2(-100, 60), Vector2(-170, -40)], 14.0]]

var land: BarzanLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: BarzanLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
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
	if land.from_water(p.x, p.y) < 1.5 + r or land.near_way(p, 0.8 + r) or BarzanLand.rice(p.x, p.y) > 0.05:
		return false
	for q: Array in [[V, 46.0], [BarzanLand.LODGE, 17.0], [BarzanLand.CAVE, 11.0], [BarzanLand.BORDER, 17.0], [BarzanLand.MILL, 7.0], [BarzanLand.FERRY, 9.0], [BarzanLand.FAR_SIDE, 8.0]]:
		if p.distance_to(q[0]) < float(q[1]) + r:
			return false
	for w: Array in BarzanWar.BROOK + BarzanWar.OVER_ROAD + BarzanWar.ON_PASS:
		for q: Vector2 in w:
			if q.distance_to(p) < 3.6 + r:
				return false
	for w: Array in BarzanHomes.WALLS:
		for i in w.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p - O, w[i], w[i + 1]).distance_to(p - O) < 1.1 + r:
				return false
	for q: Vector2 in BarzanWar.BITS:
		if q.distance_to(p) < 2.6 + r:
			return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return true


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.5, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	const ROCKS := ["rock_07", "rock_09", "boulder_01"]
	for i in int(5600 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.4) or p.distance_to(O) < 56.0:
			continue
		var s := land.slope(p.x, p.y)
		var patch := 0.5 + 0.5 * land._fine.get_noise_2d(p.x * 0.24 + 90.0, p.y * 0.24)
		var up := EraLand.along(land.valley, p.x, p.y).x
		var bare := open(p)
		var wood := smoothstep(0.36, 0.62, patch) * smoothstep(60.0, 110.0, up) * (1.0 - smoothstep(470.0, 590.0, up)) * (1.0 - 0.95 * bare)
		if s < 0.40 and up < 600.0 and rng.randf() < 0.05 * (1.0 - bare) + wood * 0.70:
			list.append(["oak" if rng.randf() < 0.76 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.35), rng.randf() * TAU])
		elif s > 0.05 and s < 0.55 and rng.randf() < 0.16 + 0.12 * bare + 0.3 * smoothstep(520.0, 620.0, up):
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.5, 2.6), rng.randf() * TAU])
	# blocks to lie behind where it is fought
	for o: Array in [[OPEN[2], 70, 26.0], [OPEN[1], 26, 16.0], [OPEN[3], 26, 30.0], [OPEN[4], 14, 26.0]]:
		var line: Array = o[0][0]
		for i in int(o[1]):
			var k := rng.randf() * (line.size() - 1.01)
			var p := (line[int(k)] as Vector2).lerp(line[int(k) + 1], fposmod(k, 1.0)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(o[2])
			if _free(p, 1.0) and land.slope(p.x, p.y) < 0.6:
				stones.append([ROCKS[1 + rng.randi() % 2], at(p), rng.randf_range(1.6, 3.0), rng.randf() * TAU])
	# the orchard, in rows that have grown out of line
	for row in 7:
		for i in 10:
			var p := O + Vector2(-34.0 + i * 8.2 + rng.randf_range(-1.3, 1.3), -30.0 + row * 9.4 + rng.randf_range(-1.3, 1.3))
			if rng.randf() < 0.86 * lerpf(0.7, 1.0, share) and _free(p, 0.9):
				list.append(["walnut" if (i * 3 + row) % 9 == 0 else "pear", at(p, -0.1), rng.randf_range(0.72, 1.0), rng.randf() * TAU])
	for i in int(60 * share):
		var p := V + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(48.0, 84.0)
		if land.slope(p.x, p.y) < 0.35 and _free(p, 1.2) and p.distance_to(O) > 60.0:
			list.append([["pear", "walnut", "pear", "poplar"][rng.randi() % 4], at(p, -0.1), rng.randf_range(0.75, 1.1), rng.randf() * TAU])
	for q: Array in [["walnut", V + Vector2(-15.0, 12.5), 1.05], ["walnut", BarzanLand.LODGE + Vector2(2.4, 4.4), 1.1], ["pear", V + Vector2(16.0, 15.0), 0.9], ["poplar", V + Vector2(-40.0, 22.0), 1.0]]:
		list.append([q[0], at(q[1], -0.1), q[2], (q[1] as Vector2).x])
	# along the river and the brooks
	for i in int(300 * share):
		var j := 1 + rng.randi() % (land.valley.size() - 3)
		var a := land.valley[j].lerp(land.valley[j + 1], rng.randf())
		var p := Vector2(a.x, a.z + (1.0 if rng.randf() < 0.45 else -1.0) * rng.randf_range(land.river.x + 3.0, land.river.x + 15.0))
		if absf(p.x) < 496.0 and _free(p, 0.8) and p.distance_to(BarzanLand.NARROWS) > 60.0:
			list.append(["poplar" if rng.randf() < 0.5 else "bush", at(p, -0.1), rng.randf_range(0.7, 1.15), rng.randf() * TAU])
	for i in int(220 * share):
		var g: PackedVector2Array = land.gullies[i % 3][0]
		var j := rng.randi() % (g.size() - 1)
		var p := g[j].lerp(g[j + 1], rng.randf()) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 5))
		if _free(p, 0.8) and land.slope(p.x, p.y) < 0.6:
			stones.append([ROCKS[rng.randi() % 3], at(p, -0.1), rng.randf_range(0.8, 2.6), rng.randf() * TAU])
	green.plant(list)
	green.rocks(stones)


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	var high := smoothstep(560.0, 660.0, EraLand.along(land.valley, p.x, p.y).x)
	return clampf(1.0 - maxf(c.r * 1.6, c.g * 1.1) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.40, land.slope(p.x, p.y))) * (1.0 - 0.75 * high) * smoothstep(0.5, 3.0, land.from_water(p.x, p.y))


func _walked(p: Vector2) -> bool:
	for id: String in land.ways:
		if EraLand.along(land.ways[id], p.x, p.y).x < 26.0:
			return true
	return p.distance_to(V) < 70.0 or p.distance_to(O) < 60.0 or p.distance_to(BarzanLand.PASTURE) < 50.0


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
