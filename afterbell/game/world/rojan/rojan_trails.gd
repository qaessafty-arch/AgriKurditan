class_name RojanTrails
extends RefCounted
## Footpaths trodden across country (not roads: no car, no levelled
## ground). The one so far leaves the Old Village by its fields, goes
## through the village wood, comes out by its meadow and turns home. Pure
## rules: where the paths run. The ground shader wears them into the grass
## (mask), and nothing is planted on them.

## bends of each path (metres, map x/z)
const PATHS := [
	[Vector2(-1202, -566), Vector2(-1240, -590), Vector2(-1296, -582), Vector2(-1350, -604), Vector2(-1414, -590),
		Vector2(-1450, -540), Vector2(-1424, -480), Vector2(-1362, -446), Vector2(-1300, -436), Vector2(-1238, -470), Vector2(-1190, -512)],
]
const REACH := 12.0          ## the mask holds distances up to this

static var _lines: Array = []   ## PackedVector2Array each, smoothed


## The paths as smooth lines, a point every few metres.
static func lines() -> Array:
	if _lines.is_empty():
		var out: Array = []
		for path: Array in PATHS:
			var line := PackedVector2Array()
			for i in path.size() - 1:
				var a: Vector2 = path[maxi(i - 1, 0)]
				var b: Vector2 = path[i]
				var c: Vector2 = path[i + 1]
				var d: Vector2 = path[mini(i + 2, path.size() - 1)]
				var n := maxi(1, int(b.distance_to(c) / 5.0))
				for k in n:
					line.append(b.cubic_interpolate(c, a, d, float(k) / n))
			line.append(path[-1])
			out.append(line)
		_lines = out
	return _lines


## Metres from p to the middle of the nearest path (INF when none is near).
static func distance(p: Vector2, within := 60.0) -> float:
	var best := INF
	for line: PackedVector2Array in lines():
		for i in line.size() - 1:
			if absf(line[i].x - p.x) > within or absf(line[i].y - p.y) > within:
				continue
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best


## The distance to the nearest path as a picture (0 on it .. 1 at REACH
## metres), a texel a metre over just the ground the paths cross: on the
## 4 m road mask a path 2 m wide fell between texels and came out dashed.
## Returns [ImageTexture, Rect2 of the ground it covers].
static func mask() -> Array:
	var box := Rect2((lines()[0] as PackedVector2Array)[0], Vector2.ZERO)
	for line: PackedVector2Array in lines():
		for p in line:
			box = box.expand(p)
	box = box.grow(REACH + 2.0)
	box = Rect2(box.position.floor(), box.size.ceil())
	var n := Vector2i(box.size)
	var data := PackedByteArray()
	data.resize(n.x * n.y)
	data.fill(255)
	for line: PackedVector2Array in lines():
		for i in line.size() - 1:
			var seg := Rect2(line[i], Vector2.ZERO).expand(line[i + 1]).grow(REACH)
			# at both ends it is less worn, and fades into the village's ground
			var faint := 1.7 * (1.0 - minf(mini(i, line.size() - 2 - i) / 4.0, 1.0))
			var lo := Vector2i(seg.position - box.position)
			var hi := Vector2i(seg.end - box.position)
			for y in range(maxi(lo.y, 0), mini(hi.y + 1, n.y)):
				for x in range(maxi(lo.x, 0), mini(hi.x + 1, n.x)):
					var p := box.position + Vector2(x + 0.5, y + 0.5)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]))
					var at := y * n.x + x
					data[at] = mini(data[at], int(clampf((d + faint) / REACH, 0.0, 1.0) * 255.0))
	return [ImageTexture.create_from_image(Image.create_from_data(n.x, n.y, false, Image.FORMAT_L8, data)), box]
