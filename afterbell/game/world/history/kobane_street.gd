class_name KobaneStreet
extends RefCounted
## What makes houses in a row a street of Kobanê: pavements, yard walls of
## blocks from house to house with iron gates in them, and on the ground floors
## shops with a shutter and a cloth over it. No sign carries writing.

const SHUTTERS := ["green_iron", "grey_iron", "green_iron", "blue_cloth"]
const AWNINGS := ["ochre_cloth", "green_cloth", "red_cloth", "white_cloth"]


## A shop on the front of a house beside its door.
static func shop(m: EraMason, house: Transform3D, size: Vector3, door: Vector3, number: int) -> void:
	var front := house * Transform3D(Basis.IDENTITY, Vector3(0, 0, size.z * 0.5))
	var at_door := (house.affine_inverse() * door).x
	var x := -signf(at_door if absf(at_door) > 0.3 else 1.0) * (size.x * 0.25 + 0.3)
	var yaw := house.basis.get_euler().y
	var key: String = SHUTTERS[number % 3]
	var wide := 3.0
	m.box("cement", front * Vector3(x, 1.5, 0.05), Vector3(wide + 0.5, 3.1, 0.28), yaw, false)
	m.box(key, front * Vector3(x, 1.25, 0.20), Vector3(wide, 2.4, 0.05), yaw, false)
	for i in 7:
		m.box(key, front * Vector3(x, 0.22 + i * 0.35, 0.235), Vector3(wide, 0.05, 0.03), yaw, false, Color(0.72, 0.72, 0.72))
	if number % 2 == 0:
		var cloth: String = AWNINGS[(number / 2) % 4]
		for i in 3:
			m.box(cloth, front * Vector3(x, 2.86 - i * 0.16, 0.42 + i * 0.44), Vector3(wide + 0.6, 0.035, 0.50), yaw, false)
		for s: float in [-1.0, 1.0]:
			m.box("iron", front * Vector3(x + s * (wide * 0.5 + 0.2), 1.25, 1.5), Vector3(0.05, 2.6, 0.05), yaw, false)


## Walls of blocks round a whole block of houses, from corner to corner: the
## houses' own fronts are part of it. In the ruined east they stand in pieces.
static func yards(town: KobaneTown, m: EraMason, g: EraMason, area: Rect2, step: float, houses: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(area.position.x * 7.0 + area.position.y * 3.0)
	var lines: Array = []                 # [from, to]
	for z: float in [area.position.y + 1.5, area.end.y - 1.5]:
		for k in houses + 1:              # only the gaps between two fronts
			var x := area.position.x + k * step
			lines.append([Vector2(maxf(x - 1.7, area.position.x), z), Vector2(minf(x + 1.7, area.end.x), z)])
	for x: float in [area.position.x + 0.8, area.end.x - 0.8]:
		var k := 0
		var z := area.position.y + 9.6
		while z + 7.0 < area.end.y - 9.6:
			if k % 3 != 2:                # every third piece is a way in
				lines.append([Vector2(x, z), Vector2(x, z + 7.0)])
			k += 1
			z += 7.0
	for l: Array in lines:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var mid := (a + b) * 0.5
		if KobaneTown.kept_free(mid, 2.5) or mid.y < -242.0:
			continue
		var along := (b - a).length()
		var yaw := atan2(-(b - a).y, (b - a).x)
		var key := "block" if rng.randf() < 0.5 else "coat"
		var tint := Color(0.96, 0.92, 0.86) * rng.randf_range(0.86, 1.0)
		m.box(key, town.at(mid, 0.9), Vector3(along, 2.5, 0.2), yaw, true, tint)
		m.box("cement", town.at(mid, 2.19), Vector3(along, 0.08, 0.3), yaw, false)
		if along > 5.0 and rng.randf() < 0.5:
			m.box("green_iron" if rng.randf() < 0.6 else "grey_iron", town.at(mid, 1.05), Vector3(2.5, 2.1, 0.26), yaw, false)
		if g == null:
			continue
		var n := maxi(1, roundi(along / 1.75))
		for i in n:
			if rng.randf() < 0.34:
				continue
			var high := rng.randf_range(0.35, 2.3)
			g.box(key, town.at(a.lerp(b, (i + 0.5) / n), high * 0.5 - 0.3), Vector3(along / n, high + 0.3, 0.2), yaw, true, tint * 0.88)


## Strips of cement before the fronts, with a kerb; two fingers high, so that nobody stumbles.
static func pavements(town: KobaneTown) -> void:
	for along: Array in [[Vector2(-116, KobaneLand.BREAD_Z), Vector2(1, 0), 264.0], [Vector2(-116, KobaneLand.EAST_Z), Vector2(1, 0), 264.0], [Vector2(KobaneLand.MAIN_X, -232), Vector2(0, 1), 276.0]]:
		var way: Vector2 = along[1]
		var side := Vector2(way.y, way.x)
		var off := 4.5 if way.x > 0.5 else 5.3
		var n := int(along[2] / 6.0)
		var m: EraMason = null
		for i in n:
			if i % 8 == 0:
				if m:
					m.done()
				m = EraMason.new(town, "Pavement")
				m.seen = Settings.phone_value(110.0, 260.0)
			var c: Vector2 = along[0] + way * (i + 0.5) * 6.0
			if _crossing(c, way.x > 0.5):
				continue
			for s: float in [-1.0, 1.0]:
				var q := c + side * s * off
				var size := Vector3(5.98, 0.3, 2.0) if way.x > 0.5 else Vector3(2.0, 0.3, 5.98)
				m.box("cement_floor", town.at(q, -0.09), size, 0.0, false, Color(0.92, 0.92, 0.90) * (0.94 + 0.06 * sin(i * 2.3)))
				var k := c + side * s * (off - 1.06)
				m.box("cement", town.at(k, -0.07), Vector3(5.98, 0.3, 0.16) if way.x > 0.5 else Vector3(0.16, 0.3, 5.98), 0.0, false)
		m.done()


static func _crossing(p: Vector2, east: bool) -> bool:
	if east:
		return absf(p.x - KobaneLand.MAIN_X) < 9.0 or absf(p.x + 40.0) < 8.0 or absf(p.x - 81.0) < 8.0
	return absf(p.y - KobaneLand.BREAD_Z) < 8.5 or absf(p.y - KobaneLand.EAST_Z) < 8.5
