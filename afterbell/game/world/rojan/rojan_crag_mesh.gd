class_name RojanCragMesh
extends RefCounted
## Real ledges over one square of steep ground (F117). The ground's mesh has a point
## every 4 m, so a cliff was a smooth ramp whatever was painted on it. Here every
## bed of rock (RojanBeds) that a slope cuts through becomes a step: a face
## with a worn foot and a proud edge, and a shelf on top of it.
##
## The ground itself is not touched. The steps lie over it, and where the slope
## eases, or a road or a place is near, they sink into it, so there is no edge to see.
## No nodes and no engine state: it runs on a worker thread.

const COARSE := RojanChunks.NEAR_STEP    ## the ground's own grid
const STEEP := Vector2(0.68, 0.56)       ## the ground's normal.y: no ledges above x, whole ones below y
                                         ## (0.669 is the 48 degrees a player can walk up)
const SHEER := Vector2(0.10, 0.22)       ## and none on a wall nearly upright, one step of the grid high: they stood off it like doors
const SINK := 14.0                       ## more than the thickest bed
const ROAD := Vector2(11.0, 20.0)        ## metres from a road's middle: none, whole
const PLACE := 14.0                      ## and past a place's edge

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()           ## red tone, green softness, blue open sky, alpha a shelf's top

var _side: float
var _n: int
var _h := PackedFloat32Array()           # the ground as it is drawn, on the coarse grid
var _keep := PackedFloat32Array()        # how much ledge there is
var _down := PackedVector2Array()        # which way is downhill
var _corner: Vector2
var _centre: Vector3
var _fine := true


## Every step of the square of `side` metres whose low corner is `corner`, about
## `centre`. `fine`: 2 m pieces with shaped faces, else 4 m and flat ones.
static func build(t: RojanTerrain, corner: Vector2, side: float, centre: Vector3, fine: bool) -> RojanCragMesh:
	var m := RojanCragMesh.new()
	m._corner = corner
	m._centre = centre
	m._side = side
	m._fine = fine
	if m._survey(t):
		m._lay()
	return m


## The arrays of one surface, or [] when there is no steep ground here.
func arrays() -> Array:
	if verts.is_empty():
		return []
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	return arr


## Heights, steepness and downhill at every point of the ground's own grid.
func _survey(t: RojanTerrain) -> bool:
	_n = int(_side / COARSE) + 1
	# one ring more than the square for how much ledge there is, two for the
	# heights: a neighbour's square must find the same along their border
	var w := _n + 4
	var v := _n + 2
	var g := PackedFloat32Array()
	g.resize(w * w)
	for j in w:
		for i in w:
			g[j * w + i] = t.height(_corner.x + (i - 2) * COARSE, _corner.y + (j - 2) * COARSE)
	var rock := PackedFloat32Array()
	rock.resize(v * v)
	var some := false
	for j in v:
		for i in v:
			var k := (j + 1) * w + i + 1
			var d := Vector2(g[k + 1] - g[k - 1], g[k + w] - g[k - w]) / (2.0 * COARSE)
			var ny := 1.0 / sqrt(1.0 + d.length_squared())
			var keep := smoothstep(STEEP.x, STEEP.y, ny) * smoothstep(SHEER.x, SHEER.y, ny)
			# no post of rock on a crest: where the land falls away on every side
			keep *= 1.0 - smoothstep(0.6, 2.4, g[k] - (g[k - 1] + g[k + 1] + g[k - w] + g[k + w]) * 0.25)
			if keep > 0.0:
				keep *= room(t, _corner + Vector2(i - 1, j - 1) * COARSE)
			rock[j * v + i] = keep
			some = some or keep > 0.0
	if not some:
		return false
	var any := false
	for j in _n:
		for i in _n:
			var k := (j + 2) * w + i + 2
			var q := (j + 1) * v + i + 1
			# nor a post left standing alone: rock is at least a piece of the grid wide
			var wide := 0.0
			for o: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
				var c := q + o.y * v + o.x
				wide = maxf(wide, minf(minf(rock[c], rock[c + 1]), minf(rock[c + v], rock[c + v + 1])))
			var keep := minf(rock[q], wide)
			_h.append(g[k])
			_keep.append(keep)
			_down.append(-Vector2(g[k + 1] - g[k - 1], g[k + w] - g[k - w]).normalized())
			any = any or keep > 0.0
	return any


## 0 on a road, by the water and in a place, 1 well away from all of them.
static func room(t: RojanTerrain, p: Vector2) -> float:
	var r := smoothstep(ROAD.x, ROAD.y, t.road_distance(p)) * smoothstep(8.0, 16.0, t.river_distance(p)) \
			* smoothstep(3.0, 8.0, RojanTrails.distance(p, 12.0))
	if r > 0.0:
		for id: String in RojanTerrain.PLACES:
			var pl: Dictionary = RojanTerrain.PLACES[id]
			r *= smoothstep(0.0, PLACE, p.distance_to(pl.at) - float(pl.radius))
	return r


func _lay() -> void:
	var cut := 2 if _fine else 1
	var step := COARSE / cut
	for j in (_n - 1) * cut:
		for i in (_n - 1) * cut:
			var ci := i / cut
			var cj := j / cut
			var k := cj * _n + ci
			if maxf(maxf(_keep[k], _keep[k + 1]), maxf(_keep[k + _n], _keep[k + _n + 1])) <= 0.0:
				continue
			# the same corners and the same diagonal as the ground's own mesh
			var a := _point(i, j, cut, step)
			var b := _point(i + 1, j, cut, step)
			var c := _point(i, j + 1, cut, step)
			var d := _point(i + 1, j + 1, cut, step)
			_triangle(a, b, c)
			_triangle(b, d, c)


## A point of the fine grid: [where (x, z), place among the beds, fold,
## downhill, the ground's own place among the beds].
func _point(i: int, j: int, cut: int, step: float) -> Array:
	var ci := mini(i / cut, _n - 2)
	var cj := mini(j / cut, _n - 2)
	var fx := float(i) / cut - ci
	var fz := float(j) / cut - cj
	var k := cj * _n + ci
	# on the ground's two triangles, not on a curved sheet between its corners
	var w := PackedFloat32Array([1.0 - fx - fz, fx, fz, 0.0]) if fx + fz <= 1.0 \
			else PackedFloat32Array([0.0, 1.0 - fz, 1.0 - fx, fx + fz - 1.0])
	var at := PackedInt32Array([k, k + 1, k + _n, k + _n + 1])
	var h := 0.0
	var keep := 0.0
	var down := Vector2.ZERO
	for q in 4:
		h += _h[at[q]] * w[q]
		keep += _keep[at[q]] * w[q]
		down += _down[at[q]] * w[q]
	var p := _corner + Vector2(i, j) * step
	var f := RojanBeds.fold(p)
	return [p, h + f + buttress(p) * keep - (1.0 - keep) * SINK, f, down, h + f]


## Metres added where the face swells into a buttress; between two of them is a
## gully, and there the ground itself shows.
static func buttress(p: Vector2) -> float:
	var wide := absf(RojanBeds.noise(p / 26.0 + Vector2(3.0, 40.0)) * 2.0 - 1.0)
	var small := absf(RojanBeds.noise(p / 9.0 + Vector2(17.0, 5.0)) * 2.0 - 1.0)
	return wide * 6.0 + small * 2.6 - 2.2


## A point on the way from one corner to the next.
static func _between(a: Array, b: Array, t: float) -> Array:
	return [(a[0] as Vector2).lerp(b[0], t), lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), (a[3] as Vector2).lerp(b[3], t), lerpf(a[4], b[4], t)]


## The part of a triangle at or above (`up`) or below `level`, corners in order.
static func _cut(poly: Array, level: float, up: bool) -> Array:
	var out := []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var ia := float(a[1]) >= level if up else float(a[1]) <= level
		var ib := float(b[1]) >= level if up else float(b[1]) <= level
		if ia:
			out.append(a)
		if ia != ib:
			# always worked out from the lower corner, so that both triangles of
			# an edge find the very same point
			var low: Array = a if float(a[1]) < float(b[1]) else b
			var high: Array = b if float(a[1]) < float(b[1]) else a
			var c := _between(low, high, (level - float(low[1])) / (float(high[1]) - float(low[1])))
			c[1] = level
			out.append(c)
	return out


func _triangle(a: Array, b: Array, c: Array) -> void:
	var tri := [a, b, c]
	var low := minf(minf(a[1], b[1]), c[1])
	var high := maxf(maxf(a[1], b[1]), c[1])
	var ground := minf(minf(a[4], b[4]), c[4])
	for bed in range(RojanBeds.bed_at(low), RojanBeds.bed_at(high) + 1):
		var under := RojanBeds.floor_of(bed)
		var over := RojanBeds.floor_of(bed + 1)
		if over < ground:
			continue               # wholly inside the ground
		var part := tri
		if low < under:
			part = _cut(part, under, true)
		if high > over:
			part = _cut(part, over, false)
		if part.size() < 3:
			continue
		_shelf(part, bed, under, over)
		if low < under:
			_face(part, bed, under, over)


## How far the edge of a bed stands out of the slope at p: hard beds proud,
## soft ones worn back, both broken along their length.
static func reach(p: Vector2, bed: int) -> float:
	var along := RojanBeds.noise(p / 7.0 + Vector2(bed * 3.7, bed * 1.9)) * 0.6 + RojanBeds.noise(p / 2.3 + Vector2(bed * 5.1, 9.0)) * 0.4
	# along its joints a bed breaks off in blocks: a piece is there or gone
	var broken := smoothstep(0.62, 0.68, RojanBeds.noise(p / 4.1 + Vector2(bed * 2.3, bed * 7.7)))
	return lerpf(1.7, 0.1, RojanBeds.soft(bed)) * (lerpf(-0.3, 1.3, along) - broken * 0.7)


func _at(p: Array, height: float, out_by: float) -> Vector3:
	var d: Vector2 = (p[3] as Vector2).normalized() * out_by
	var q: Vector2 = p[0]
	return Vector3(q.x + d.x, height - float(p[2]), q.y + d.y) - _centre


## The top of the step.
func _shelf(part: Array, bed: int, under: float, over: float) -> void:
	var pts := PackedVector3Array()
	for p: Array in part:
		var edge := is_equal_approx(float(p[1]), under)
		pts.append(_at(p, over, _lip(p[0], bed) if edge else 0.0))
	var col := Color(RojanBeds.tone(bed), RojanBeds.soft(bed), 1.0, 1.0)
	for i in range(1, pts.size() - 1):
		var n := (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
		if n.length_squared() < 0.0001:
			continue
		_put(pts[0], pts[i], pts[i + 1], n.normalized(), col, col, col)


## The edge of the shelf, a little behind the proudest part of the face.
func _lip(p: Vector2, bed: int) -> float:
	return reach(p, bed) - (0.22 if _fine else 0.0)


## The face of the step, along the line where the slope enters this bed.
func _face(part: Array, bed: int, under: float, over: float) -> void:
	var ends := []
	for p: Array in part:
		if is_equal_approx(float(p[1]), under):
			ends.append(p)
	if ends.size() < 2:
		return
	var a: Array = ends[0]
	var b: Array = ends[-1]
	var along := (b[0] as Vector2) - (a[0] as Vector2)
	if along.length_squared() < 0.0001:
		return
	# seen from below the slope, its corners go clockwise
	if Vector2(along.y, -along.x).dot((a[3] as Vector2) + (b[3] as Vector2)) < 0.0:
		var c := a
		a = b
		b = c
	var ra := reach(a[0], bed)
	var rb := reach(b[0], bed)
	var tall := over - under
	# [how high, how far out of its reach, how open to the sky]
	var rows := [[0.0, 0.0, 0.5], [1.0, 1.0, 1.0]]
	if _fine:
		rows = [[0.0, 0.0, 0.42], [0.28, 0.45, 0.62], [0.88, 1.0, 0.95], [1.0, 1.0, 1.0]] if tall < 5.0 \
				else [[0.0, 0.0, 0.42], [0.12, 0.35, 0.60], [0.38, 0.75, 0.80], [0.66, 0.85, 0.9], [0.93, 1.0, 0.95], [1.0, 1.0, 1.0]]
	for r in rows.size() - 1:
		var lo: Array = rows[r]
		var hi: Array = rows[r + 1]
		var back := 0.22 if _fine and r == rows.size() - 2 else 0.0
		var a0 := _at(a, under + tall * float(lo[0]), ra * float(lo[1]) + _rough(a[0], bed, r, rows.size()))
		var b0 := _at(b, under + tall * float(lo[0]), rb * float(lo[1]) + _rough(b[0], bed, r, rows.size()))
		var a1 := _at(a, under + tall * float(hi[0]), ra * float(hi[1]) - back + _rough(a[0], bed, r + 1, rows.size()))
		var b1 := _at(b, under + tall * float(hi[0]), rb * float(hi[1]) - back + _rough(b[0], bed, r + 1, rows.size()))
		var c0 := Color(RojanBeds.tone(bed), RojanBeds.soft(bed), lo[2], 0.0)
		var c1 := Color(RojanBeds.tone(bed), RojanBeds.soft(bed), hi[2], 0.0)
		var n := (a1 - a0).cross(b0 - a0) + (b1 - b0).cross(b0 - a0)
		n = n.normalized()
		if n == Vector3.ZERO:
			continue
		_put(a0, b0, a1, n, c0, c0, c1)
		_put(b0, b1, a1, n, c0, c1, c1)


## A tall face is not one plane: every row but its foot and its top is knocked in or out.
static func _rough(p: Vector2, bed: int, row: int, rows: int) -> float:
	if rows < 6 or row == 0 or row >= rows - 2:
		return 0.0
	return (RojanBeds.noise(p / 3.1 + Vector2(row * 6.3 + bed, row * 2.9)) - 0.5) * 1.5


func _put(a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	verts.append_array([a, b, c])
	norms.append_array([n, n, n])
	cols.append_array([ca, cb, cc])
