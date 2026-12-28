class_name MapSpace
extends RefCounted
## The one place where world metres become the map's: the picture's uv, the
## grid's squares, the country's parts, and the look down at it from a
## height (Eye). The world is RojanTerrain.SIZE metres to a side, x to the
## east and z to the south, its middle at (0, 0).

const HEIGHTS := preload("res://assets/rojan/map/map_heights.png")
const PICTURE := "res://assets/rojan/map/map_land.webp"
const N := 257                  ## heights to a side of map_heights.png
## The country's parts: a name and a point in it; what is nearest to it is of
## it. Made up for this map: no real region is meant by any of them.
const PARTS := [["The White Peaks", Vector2(700, -1900)], ["Varn Heights", Vector2(1150, -950)], ["The High Woods", Vector2(-300, -1250)],
	["The Old Valley", Vector2(-1250, -350)], ["The River Country", Vector2(-150, 150)], ["Forward Hills", Vector2(-1350, 850)],
	["The Lake Plain", Vector2(150, 850)], ["Lodge Woods", Vector2(1150, 750)], ["The Southern Rim", Vector2(0, 1750)], ["The Snow Wall", Vector2(1850, 200)],
	["The Long Valley", Vector2(-2350, 700)], ["The Herding Grounds", Vector2(-2250, -1100)], ["The Far Hills", Vector2(-1150, 2350)], ["The Broken Hills", Vector2(450, 2250)],
	["The Dry Gorge", Vector2(2330, -500)], ["The Cliff Country", Vector2(2300, 900)], ["The High Shelf", Vector2(1200, -2350)], ["The Cold Saddle", Vector2(-200, -2250)]]

static var _h: PackedByteArray


static func on_map(p: Vector2) -> bool:
	return p.is_finite() and absf(p.x) <= RojanTerrain.HALF and absf(p.y) <= RojanTerrain.HALF


static func uv(p: Vector2) -> Vector2:
	return p / RojanTerrain.SIZE + Vector2(0.5, 0.5)


static func world(at_uv: Vector2) -> Vector2:
	return (at_uv - Vector2(0.5, 0.5)) * RojanTerrain.SIZE


static func part_of(p: Vector2) -> String:
	var best := ""
	var d := INF
	for r: Array in PARTS:
		if p.distance_squared_to(r[1]) < d:
			d = p.distance_squared_to(r[1])
			best = r[0]
	return best


## The ground's height as the map's relief has it (16 m apart, smooth between).
static func height(p: Vector2) -> float:
	var q := (uv(p) * (N - 1)).clamp(Vector2.ZERO, Vector2.ONE * (N - 1.001))
	var i := int(q.x)
	var j := int(q.y)
	var f := q - Vector2(i, j)
	return lerpf(lerpf(_at(i, j), _at(i + 1, j), f.x), lerpf(_at(i, j + 1), _at(i + 1, j + 1), f.x), f.y)


static func _at(i: int, j: int) -> float:
	if _h.is_empty():
		var img := HEIGHTS.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		_h = img.get_data()
	var k := (j * N + i) * 3
	return (_h[k] * 256 + _h[k + 1]) / 32.0 - 100.0


## Looking down at the map: at a point, from a distance, leaning `lean`
## radians from straight above. The camera of the relief is set from the same
## numbers, so signs drawn by `see` stand where the ground is drawn.
class Eye:
	const FOV := 34.0
	var centre := Vector2.ZERO
	var far := 5000.0
	var lean := 0.0
	var tall := 0.0             ## how much the heights are raised; 0 is a flat sheet
	var size := Vector2(1280, 720)

	func basis() -> Basis:
		return Basis(Vector3.RIGHT, -PI * 0.5 + lean)

	func origin() -> Vector3:
		return Vector3(centre.x, 0.0, centre.y) + basis().z * far

	func ground(p: Vector2) -> Vector3:
		return Vector3(p.x, MapSpace.height(p) * tall, p.y)

	## Where a world point is on the screen, or INF behind the eye.
	func see(p: Vector2, up := 0.0) -> Vector2:
		var q := basis().inverse() * (ground(p) + Vector3.UP * up - origin())
		if q.z > -1.0:
			return Vector2.INF
		var k := size.y * 0.5 / tan(deg_to_rad(FOV) * 0.5) / -q.z
		return size * 0.5 + Vector2(q.x, -q.y) * k

	## Pixels a metre at the middle of the view.
	func scale() -> float:
		return size.y * 0.5 / tan(deg_to_rad(FOV) * 0.5) / far

	## The ground under a point of the screen: along the ray by steps, then
	## closer and closer. INF past the map's horizon.
	func hit(at: Vector2) -> Vector2:
		var t := tan(deg_to_rad(FOV) * 0.5) / (size.y * 0.5)
		var d := (basis() * Vector3((at.x - size.x * 0.5) * t, -(at.y - size.y * 0.5) * t, -1.0)).normalized()
		var o := origin()
		if d.y > -0.02:
			return Vector2.INF
		var a := maxf(0.0, (o.y - 1300.0 * tall) / -d.y)
		var b := o.y / -d.y
		var step := (b - a) / 80.0
		var k := a
		while k < b:
			k += step
			var q := o + d * k
			if q.y <= _clear(q):
				var lo := k - step
				for i in 14:
					var mid := (lo + k) * 0.5
					q = o + d * mid
					if q.y <= _clear(q):
						k = mid
					else:
						lo = mid
				break
		var got := o + d * k
		return Vector2(got.x, got.z)

	func _clear(q: Vector3) -> float:
		return MapSpace.height(Vector2(q.x, q.z)) * tall if absf(q.x) <= RojanTerrain.HALF and absf(q.z) <= RojanTerrain.HALF else 0.0
