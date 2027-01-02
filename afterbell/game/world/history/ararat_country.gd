class_name AraratCountry
extends Node3D
## What grows and lies between the two mountains: grass and herbs on the green
## belt, blocks of black lava along the streams of stone that came down, a few
## stunted birches under the small mountain, and no other tree.

## Ground that is looked over or fought over: a line and how wide.
const OPEN := [
	[[Vector2(300, 190), Vector2(310, 60)], 34.0], [[Vector2(124, -322), Vector2(66, -210)], 26.0], [[Vector2(-20, -400), Vector2(150, -412)], 30.0],
	[[Vector2(74, 8), Vector2(130, 30)], 24.0], [[Vector2(16, -140), Vector2(-20, -170)], 30.0]]
## The scans are limestone: what lies here is black and brown.
const LAVA := Color(0.74, 0.78, 0.84)
## No block lies on ground steeper than this: it hung in the wall like a picture.
const LIES := 0.26
const ROCKS := ["rock_07", "rock_09", "boulder_01"]

var land: AraratLand
var green: EraGreen
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: AraratLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
	green.rock_shade = LAVA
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
	if p.distance_to(AraratLand.POOL) < 8.5 + r or land.near_way(p, 0.8 + r):
		return false
	for q: Array in [[AraratLand.PASTURE, 38.0], [AraratLand.CAMP, 17.0], [AraratLand.CAVE, 7.0], [AraratLand.SPRING, 6.0], [AraratLand.STONES, 7.0], [AraratLand.STONE, 6.0], [AraratLand.LOW, 9.0]]:
		if p.distance_to(q[0]) < float(q[1]) + r:
			return false
	for w: Array in AraratWar.ALL:
		for q: Vector2 in w:
			if q.distance_to(p) < 3.4 + r:
				return false
	for q in _near:
		if q.distance_to(p) < 1.6 + r:
			return false
	return true


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.5, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	# the lava: block on block along its back and its edges
	for l: Array in AraratLand.LAVA:
		var line: Array = l[0]
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			for k in int(a.distance_to(b) * 0.62 * share):
				var p := a.lerp(b, rng.randf()) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(l[1]) * 1.15
				var on := AraratLand.lava(p)
				if absf(p.x) > 500.0 or absf(p.y) > 500.0 or not _free(p, 1.2) or land.slope(p.x, p.y) > LIES + 0.06:
					continue
				if on > 0.3:
					stones.append([ROCKS[rng.randi() % 3], at(p, -0.3), rng.randf_range(2.2, 6.5), rng.randf() * TAU])
				elif rng.randf() < 0.55:
					stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.5, 2.4), rng.randf() * TAU])
	# what has rolled down lies about in the grass, more of it higher up
	for i in int(2300 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.2) or AraratLand.lava(p) > 0.1 or land.slope(p.x, p.y) > LIES:
			continue
		var up := EraLand.along(land.valley, p.x, p.y).x
		if rng.randf() < 0.10 + 0.30 * smoothstep(300.0, 800.0, up) + 0.2 * open(p):
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.4, 2.0) * (1.0 + 0.4 * smoothstep(500.0, 800.0, up)), rng.randf() * TAU])
	# blocks to lie behind where it is fought
	for o: Array in OPEN:
		var line: Array = o[0]
		for i in 26:
			var k := rng.randf() * (line.size() - 1.01)
			var p := (line[int(k)] as Vector2).lerp(line[int(k) + 1], fposmod(k, 1.0)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(o[1])
			if _free(p, 1.0):
				stones.append([ROCKS[1 + rng.randi() % 2], at(p), rng.randf_range(1.6, 2.9), rng.randf() * TAU])
	# the birches under the small mountain
	for i in int(70 * share):
		var p := Vector2(rng.randf_range(330, 470), rng.randf_range(-330, -210))
		if _free(p, 1.0) and land.slope(p.x, p.y) < 0.4 and AraratLand.lava(p) < 0.1:
			list.append(["bush" if rng.randf() < 0.6 else "poplar", at(p, -0.1), rng.randf_range(0.35, 0.62), rng.randf() * TAU])
	green.plant(list)
	green.rocks(stones)


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	var up := EraLand.along(land.valley, p.x, p.y).x
	var belt := smoothstep(150.0, 240.0, up) * (1.0 - 0.5 * smoothstep(620.0, 800.0, up))
	return clampf(1.0 - maxf(maxf(c.r * 1.6, c.g * 1.1), c.b * 1.5) - _wear.much(p, 0) * 0.9 - _wear.much(p, 1) * 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.40, land.slope(p.x, p.y))) * lerpf(0.25, 1.0, belt)


func _walked(p: Vector2) -> bool:
	for id: String in land.ways:
		if EraLand.along(land.ways[id], p.x, p.y).x < 26.0:
			return true
	return p.distance_to(AraratLand.PASTURE) < 76.0 or p.distance_to(AraratLand.MEADOW) < 56.0 or p.distance_to(AraratLand.SADDLE) < 50.0


func set_season(s: Dictionary) -> void:
	land.set_season(s)
	green.set_season(s)
