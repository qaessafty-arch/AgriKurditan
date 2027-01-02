class_name EraWear
extends RefCounted
## What feet, hooves and households have done to the ground of a chapter's
## place: a picture of it from above, about half a metre a pixel, that
## era_ground.gdshader lays over the land. Red: a trodden way. Green: the dirt
## of a yard and of a wall's foot. Blue: spilt straw. Alpha: damp.
##
## The land's own vertices are 4 m apart, too far for a footpath.

const SIDE := 1024

var area := Rect2()
var wide := SIDE
var high := SIDE
var bytes := PackedByteArray()
var feet: Array = []             ## the buildings: [Vector2 middle, Vector2 half size, turn]
var kept: Array = []             ## circles nothing may be put in: [Vector2, radius]
var _px := 1.0


func _init(p_area: Rect2) -> void:
	area = p_area
	_px = maxf(area.size.x, area.size.y) / SIDE
	wide = ceili(area.size.x / _px)
	high = ceili(area.size.y / _px)
	area.size = Vector2(wide, high) * _px
	bytes.resize(wide * high * 4)


## Adds to one channel (0 .. 3) round a line from a to b: `r` metres each way,
## strongest in the middle.
func line(a: Vector2, b: Vector2, r: float, channel: int, much: float) -> void:
	var from := Vector2(minf(a.x, b.x) - r, minf(a.y, b.y) - r) - area.position
	var to := Vector2(maxf(a.x, b.x) + r, maxf(a.y, b.y) + r) - area.position
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	for j in range(maxi(1, floori(from.y / _px)), mini(high - 1, ceili(to.y / _px) + 1)):
		for i in range(maxi(1, floori(from.x / _px)), mini(wide - 1, ceili(to.x / _px) + 1)):
			var p := area.position + Vector2(i + 0.5, j + 0.5) * _px
			var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			if d < r:
				var at := (j * wide + i) * 4 + channel
				var k := int(255.0 * much * (1.0 - smoothstep(r * 0.35, r, d)))
				if k > bytes[at]:
					bytes[at] = k


func spot(p: Vector2, r: float, channel: int, much: float) -> void:
	line(p, p, r, channel, much)


## A way as people make it, not quite straight.
func way(a: Vector2, b: Vector2, r := 1.1, much := 0.8) -> void:
	var n := maxi(1, int(a.distance_to(b) / 5.0))
	var side := (b - a).orthogonal().normalized()
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + side * (sin(t * 5.1 + a.x) * 0.9 + sin(t * 11.0 + b.y) * 0.35) * sin(t * PI) * minf(1.0, n * 0.25)
		line(last, p, r * (0.9 + 0.2 * sin(i * 2.7)), 0, much)
		last = p


## A building stands here: the earth at its foot is dark, and nothing is put in it.
func building(at: Vector2, size: Vector2, turn: float) -> void:
	var h := size * 0.5
	feet.append([at, h, turn])
	var q: Array[Vector2] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		q.append(at + (c * h).rotated(-turn))
	for i in 4:
		line(q[i], q[(i + 1) % 4], 1.9, 1, 0.9)


func keep(p: Vector2, r: float) -> void:
	kept.append([p, r])


## Whether something `r` metres wide each way can be put at `p`.
func room(p: Vector2, r: float) -> bool:
	for k: Array in kept:
		if p.distance_to(k[0]) < float(k[1]) + r:
			return false
	for f: Array in feet:
		var q := (p - (f[0] as Vector2)).rotated(f[2]).abs() - (f[1] as Vector2)
		if maxf(q.x, q.y) < r:
			return false
	return true


## 0 .. 1 of a channel at a place.
func much(p: Vector2, channel: int) -> float:
	var q := (p - area.position) / _px
	if q.x < 0.0 or q.y < 0.0 or q.x >= wide or q.y >= high:
		return 0.0
	return bytes[(int(q.y) * wide + int(q.x)) * 4 + channel] / 255.0


func give(land: EraLand) -> void:
	var im := Image.create_from_data(wide, high, false, Image.FORMAT_RGBA8, bytes)
	im.generate_mipmaps()
	land.material.set_shader_parameter("wear_map", ImageTexture.create_from_image(im))
	land.material.set_shader_parameter("wear_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
