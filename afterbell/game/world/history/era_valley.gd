class_name EraValley
extends EraLand
## The ground of a chapter that lies along a valley: a river or a stream, a
## profile up each side of it, side valleys cut into them, places made level,
## ways laid over it and ranges round it. A chapter's own land says only what
## is where (`lay`); the numbers' meaning is written beside each.
##
## HandrenLand came first and has its own copy of much of this; the chapters
## after it stand on this one.

## The valley's floor, or the water: a line of (x, height, z), west to east.
var valley := PackedVector3Array()
## [north side, south side], each points (metres from the line, height won).
var sides: Array = []
## Side valleys: [their bed from head to mouth, metres deep, half as wide].
var gullies: Array = []
## Places made level: [middle, height, level so far, natural from there, lean to the south].
var levels: Array = []
## Trodden ground: [middle, all of it so far, none from there].
var trodden: Array = []
## Where no ledge of rock may lie: [middle, so far].
var clear: Array = []
## name -> [points, half its width, how far its cutting reaches, how even]
var ways_of := {}
## Mountains beyond: [x, z, high, long, deep].
var ridges: Array = []
## The river: half its width, and how deep its bed lies under the line. (0: a stream)
var river := Vector2.ZERO
var stream := 2.6                   ## half the width of the water when there is no river
var sway := 13.0                    ## metres the steps of a side lean and wander
var beyond := 260.0                 ## metres the country past the edge goes up and down
var ribs := 5.0                     ## metres the ribs of rock stand out
var seed_of := 1
var ways := {}                      ## name -> the line as laid

var _ways: Array = []               ## [line, half its width, how far its cutting reaches]
var _by_way := {}
var _fine: FastNoiseLite
var _range: FastNoiseLite
var _broken: FastNoiseLite


func _init() -> void:
	lay()
	_fine = _noise(seed_of, 1.0 / 58.0, 4)
	_range = _noise(seed_of - 5, 1.0 / 2700.0, 4)
	_broken = _noise(seed_of + 1, 1.0 / 19.0, 2)
	for id: String in ways_of:
		var w: Array = ways_of[id]
		var at: Array[Vector2] = []
		at.assign(w[0])
		ways[id] = laid(at, w[3], _wild)
		_ways.append([ways[id], w[1], w[2]])
	for w in _ways.size():
		var line: PackedVector3Array = _ways[w][0]
		for i in line.size() - 1:
			for k in 3:
				var q := line[i].lerp(line[i + 1], k / 2.0)
				for c: int in 9:
					var key := Vector2i(floori(q.x / 32.0) + c % 3 - 1, floori(q.z / 32.0) + c / 3 - 1)
					if not _by_way.has(key):
						_by_way[key] = []
					if not (_by_way[key] as Array).has(w):
						(_by_way[key] as Array).append(w)


## The chapter's own numbers.
func lay() -> void:
	pass


## What a chapter's land has beside all this, on ground without its ways.
func own(_x: float, _z: float, y: float) -> float:
	return y


static func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


static func risen(by: Array, far: float) -> float:
	for i in by.size() - 1:
		if far < by[i + 1].x:
			var t := clampf((far - by[i].x) / (by[i + 1].x - by[i].x), 0.0, 1.0)
			return lerpf(by[i].y, by[i + 1].y, lerpf(t, t * t * (3.0 - 2.0 * t), 0.55))
	return by[-1].y


func shape(x: float, z: float) -> float:
	var y := _wild(x, z)
	if absf(x) < half + 28.0 and absf(z) < half + 28.0:
		for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
			var on := along(_ways[w][0], x, z)
			if on.x < float(_ways[w][2]):
				y = lerpf(on.y, y, smoothstep(float(_ways[w][1]), float(_ways[w][2]), on.x))
	return maxf(y, 0.02)


func _wild(x: float, z: float) -> float:
	var f := _fine.get_noise_2d(x, z)
	var rock := _broken.get_noise_2d(x, z)
	var v := along(valley, x, z)
	var south := z > line_z(x)
	# the steps are not ruled across the mountain: they rise and sink, and lean
	var swing := smoothstep(river.x + 14.0, river.x + 70.0, v.x)
	var far := v.x + swing * (sway * _fine.get_noise_2d(x * 0.5 + 400.0, 7.0) + 5.0 * f)
	var y := v.y + risen(sides[1 if south else 0], far)
	var rough := smoothstep(60.0, 150.0, v.x)
	y += rough * (2.6 * f + 1.1 * rock) + 0.5 * f * swing
	# ribs of rock running down the slope
	y += rough * ribs * maxf(0.0, sin(x * 0.045 + 2.0 * f) - 0.55) * smoothstep(90.0, 160.0, v.x)
	var out := maxf(absf(x), absf(z))
	var away := smoothstep(half - 82.0, 2300.0, out)
	var ridge := 1.0 - absf(_range.get_noise_2d(x, z)) * 2.4
	y += away * (30.0 + beyond * maxf(ridge, 0.0) * maxf(ridge, 0.0)) * smoothstep(40.0, 240.0, v.x)
	for m: Array in ridges:
		var q := Vector2(x - m[0], z - m[1]).rotated(-0.28)
		var over := maxf(0.0, 1.0 - Vector2(q.x / float(m[3]), q.y / float(m[4])).length())
		if over > 0.0:
			y += float(m[2]) * smoothstep(0.0, 0.85, over) * (0.66 + 0.5 * ridge * ridge + 0.10 * f + 0.10 * sin(q.x * 0.006 + m[0])) * smoothstep(half - 40.0, half + 420.0, out)
	for g: Array in gullies:
		y -= _gully(g, x, z, rock)
	y = own(x, z, y)
	var p := Vector2(x, z)
	for q: Array in levels:
		var d := p.distance_to(q[0])
		if d < float(q[3]):
			y = lerpf(float(q[1]) + (p.y - (q[0] as Vector2).y) * float(q[4]), y, smoothstep(float(q[2]), float(q[3]), d))
	if river.x > 0.0:
		# the bed, and a bank of shingle
		var bed := v.y - river.y * (1.0 - smoothstep(river.x * 0.45, river.x, v.x)) + 0.25 * f
		y = lerpf(bed, y, smoothstep(river.x * 0.86, river.x + 11.0, v.x))
	return y


func line_z(x: float) -> float:
	for i in valley.size() - 1:
		if x < valley[i + 1].x:
			return lerpf(valley[i].z, valley[i + 1].z, clampf((x - valley[i].x) / (valley[i + 1].x - valley[i].x), 0.0, 1.0))
	return valley[-1].z


## How far down a side valley is cut there: deep in the middle, nothing at its ends.
func _gully(cut: Array, x: float, z: float, rock: float) -> float:
	var g: PackedVector2Array = cut[0]
	var wide: float = cut[2]
	var p := Vector2(x, z)
	var least := INF
	var share := 0.0
	for i in g.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, g[i], g[i + 1])
		var d := q.distance_to(p)
		if d < least:
			least = d
			share = (i + g[i].distance_to(q) / g[i].distance_to(g[i + 1])) / (g.size() - 1)
	if least > wide + 5.0:
		return 0.0
	var deep := float(cut[1]) * smoothstep(0.0, 0.28, share) * smoothstep(1.0, 0.80, share)
	return deep * (1.0 - smoothstep(wide * 0.14, wide + rock * 4.0, least))


## 0..1: how far inside one of the side valleys.
func in_gully(x: float, z: float) -> float:
	var most := 0.0
	for g: Array in gullies:
		most = maxf(most, _gully(g, x, z, 0.0) / float(g[1]))
	return most


## Metres from the edge of the water; less than nothing in it.
func from_water(x: float, z: float) -> float:
	return along(valley, x, z).x - (river.x if river.x > 0.0 else stream)


func paint(x: float, z: float) -> Color:
	var c := Color(0, 0, 0)
	for w: int in _by_way.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var wide := float(_ways[w][1])
		c.r = maxf(c.r, 1.0 - smoothstep(wide * 0.7, wide * 2.1, along(_ways[w][0], x, z).x))
	var p := Vector2(x, z)
	for q: Array in trodden:
		c.g = maxf(c.g, 1.0 - smoothstep(float(q[1]), float(q[2]), p.distance_to(q[0])))
	var off := from_water(x, z)
	c.b = 0.8 * (1.0 - smoothstep(0.0, 11.0 if river.x > 0.0 else 5.0, off))
	return c


## Where ledges of rock may lie: not on a path, not where people live or fight, not in the water.
func ledge_room(p: Vector2) -> float:
	var r := smoothstep(6.0, 16.0, from_water(p.x, p.y))
	for q: Array in clear:
		r *= smoothstep(float(q[1]), float(q[1]) + 7.0, p.distance_to(q[0]))
	for w: int in _by_way.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):
		var wide := float(_ways[w][2])
		r *= smoothstep(wide - 1.0, wide + 2.5, along(_ways[w][0], p.x, p.y).x)
	return r


## Whether a way runs within `r` metres of there.
func near_way(p: Vector2, r: float) -> bool:
	for id: String in ways:
		if along(ways[id], p.x, p.y).x < r + float(ways_of[id][1]):
			return true
	return false


## The river, or the valley's stream, and what comes down the side valleys named in `with`.
func water(with: Array = []) -> void:
	var wide := river.x + 5.0 if river.x > 0.0 else stream
	_sheet("River", valley, wide, 0.0 if river.x > 0.0 else 0.24, river.x <= 0.0, 10 if river.x > 0.0 else 4)
	for i: int in with:
		var g: PackedVector2Array = gullies[i][0]
		var line := PackedVector3Array()
		for p in g:
			line.append(Vector3(p.x, 0.0, p.y))
		_sheet("Brook%d" % i, line, 1.3, 0.16, true, 4)


## A sheet of water along a line; `lies`: its height is the ground's, not the line's.
func _sheet(called: String, line: PackedVector3Array, wide: float, up: float, lies: bool, across: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var run := 0.0
	for i in line.size() - 1:
		if maxf(absf(line[i].x), absf(line[i + 1].x)) > half + 500.0:
			continue
		var n := maxi(1, int(line[i].distance_to(line[i + 1]) / (12.0 if wide > 4.0 else 5.0)))
		for k in n + (1 if i == line.size() - 2 else 0):
			var p := line[i].lerp(line[i + 1], float(k) / n)
			p.y = (height(p.x, p.z) if lies else p.y) + up
			# the way it runs, evened over a bend
			var on := (line[i + 1] - line[i]).normalized()
			if k == 0 and i > 0:
				on = (on + (line[i] - line[i - 1]).normalized()).normalized()
			var side := Vector3(-on.z, 0, on.x).normalized()
			var row: Array = []
			for s in across + 1:
				var a := s * 2.0 / across - 1.0
				row.append([p + side * a * wide, Vector2(a * wide, run), 1.0 - absf(a)])
			rows.append(row)
			run += line[i].distance_to(line[i + 1]) / n
	for i in rows.size() - 1:
		for k in across:
			for v: Array in [rows[i][k], rows[i][k + 1], rows[i + 1][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(0, 0, 1, 1))
				st.set_uv(v[1])
				st.set_color(Color(clampf(float(v[2]) * (2.4 if wide > 4.0 else 0.8), 0.0, 1.0), 0.10 if wide < 4.0 else 0.25, 0.2))
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = st.commit()
	mi.material_override = EraWater.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
