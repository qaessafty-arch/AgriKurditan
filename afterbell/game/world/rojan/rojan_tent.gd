class_name RojanTent
extends RefCounted
## One canvas ridge tent: a roof that hangs between its poles and is pulled
## into folds by the ropes, a flap along the eaves, walls that gather and are
## dusty at the foot, a way in with its two halves tied back, and a bed on
## legs inside. Everything is laid into the camp's one canvas mesh.

const WIDE := 2.1          ## half of it
const LONG := 2.7
const RIDGE := 2.5
const EAVE := 1.28
const ROPES := 5           ## to a side
const ALONG := 20
const DOWN := 7
const DUST := Color("8d7a5c")
const ROPE := Color("a89a7c")

var _st: SurfaceTool
var _xf: Transform3D
var _col: Color
var _own := 0.0            ## what makes this one hang unlike the next
var _group := 0


static func lay(st: SurfaceTool, xf: Transform3D, col: Color, own: float) -> void:
	var t := RojanTent.new()
	t._st = st
	t._xf = xf
	t._col = col
	t._own = own
	t._all()


func _all() -> void:
	for side: float in [-1.0, 1.0]:
		_sheet(ALONG, DOWN, _roof.bind(side), 1.0)
		_sheet(ALONG, 2, _flap.bind(side), 0.9)
		_sheet(ALONG, 3, _wall.bind(side), 0.92)
		for k in range(1, ROPES):
			_seam(side, float(k) / ROPES)
		for k in ROPES:
			_rope(side, (k + 0.5) / ROPES)
	_sheet(10, 6, _back, 0.9)
	for side: float in [-1.0, 1.0]:
		_sheet(5, 8, _front.bind(side), 0.95)
		_sheet(3, 6, _half.bind(side), 1.0)
		_bar(Vector3(0, RIDGE * 0.5, side * (LONG + 0.05)), Vector3(0.07, RIDGE + 0.16, 0.07), Color("5a4630"))
	_bar(Vector3(0, 0.07, 0), Vector3(WIDE * 1.94, 0.02, LONG * 1.94), Color("4a4636"))
	_bar(Vector3(-1.2, 0.42, -0.5), Vector3(0.74, 0.05, 1.9), Color("6a6548"))
	_bar(Vector3(-1.2, 0.48, -0.5), Vector3(0.7, 0.07, 1.8), Color("75604a"))
	_bar(Vector3(-1.2, 0.56, -1.2), Vector3(0.5, 0.1, 0.32), Color("a59a80"))
	for q: Vector2 in [Vector2(-1.5, -1.4), Vector2(-0.9, -1.4), Vector2(-1.5, 0.4), Vector2(-0.9, 0.4)]:
		_bar(Vector3(q.x, 0.2, q.y), Vector3(0.04, 0.42, 0.04), Color("5a4630"))


# --- how the cloth hangs: a point for u along and v down, both 0 to 1 -------

## 1 where a rope pulls, 0 half way to the next.
func _pull(u: float) -> float:
	return 0.5 - 0.5 * cos(u * ROPES * TAU)


func _roof(u: float, v: float, side: float) -> Vector3:
	var z := lerpf(-LONG - 0.14, LONG + 0.14, u)
	var hang := sin(u * PI)
	var p := Vector3(side * lerpf(0.0, WIDE + 0.16, v), lerpf(RIDGE, EAVE, v), z)
	p.y -= 0.09 * hang * (1.0 - v * 0.5) + 0.11 * sin(v * PI)
	p.y -= 0.055 * (1.0 - _pull(u)) * v * v
	# the folds that run up from each rope, and the weather's own unevenness
	p.y += 0.018 * sin(u * ROPES * TAU * 3.0 + v * 4.0 + _own) * v
	p.y += 0.012 * sin(u * 17.0 + _own * 3.0) * sin(v * 9.0 + _own)
	return p


func _flap(u: float, v: float, side: float) -> Vector3:
	var p := _roof(u, 1.0, side)
	p.x += side * (0.015 * v + 0.014 * sin(u * 61.0 + _own) * v)
	p.y -= 0.19 * v * (0.86 + 0.14 * absf(sin(u * ROPES * TAU)))
	return p


func _wall(u: float, v: float, side: float) -> Vector3:
	var z := lerpf(-LONG, LONG, u)
	var gather := 0.022 * sin(u * 74.0 + 1.3 * sin(u * 23.0 + _own)) * (1.0 - v * 0.6)
	var slack := 0.05 * sin(v * PI) * sin(u * ROPES * PI + _own)
	return Vector3(side * (WIDE + 0.05 * v + gather - slack), lerpf(EAVE - 0.09, 0.0, v), z)


## The height of the roof over x, at the ends.
func _gable(x: float) -> float:
	var v := clampf(absf(x) / (WIDE + 0.16), 0.0, 1.0)
	return lerpf(RIDGE, EAVE, v) - 0.11 * sin(v * PI) - 0.02


func _back(u: float, v: float) -> Vector3:
	var x := lerpf(-WIDE, WIDE, u) * (1.0 + 0.024 * v)
	return Vector3(x, lerpf(_gable(x), 0.0, v), -LONG - 0.03 * sin(v * PI) - 0.02 * sin(x * 21.0 + _own) * (1.0 - v * 0.5))


## Beside the way in: from its edge, which leans outward, to the corner.
func _front(u: float, v: float, side: float) -> Vector3:
	var x := lerpf(lerpf(0.04, 0.62, sqrt(v)), WIDE * (1.0 + 0.024 * v), u)
	return Vector3(side * x, lerpf(_gable(x), 0.0, v), LONG + 0.03 * sin(v * PI) + 0.02 * sin(x * 23.0 + _own) * (1.0 - v * 0.5))


## The half of the way in, rolled back and tied to the wall beside it.
func _half(u: float, v: float, side: float) -> Vector3:
	var a := u * PI * 1.25
	var thick := 0.05 + 0.05 * v - 0.055 * exp(-pow((v - 0.55) * 9.0, 2.0))
	var x := lerpf(0.06, 0.66, sqrt(v))
	return Vector3(side * (x + thick * (1.0 - cos(a))), lerpf(RIDGE - 0.16, 0.05, v), LONG + 0.03 + thick * sin(a) + 0.012 * sin(v * 30.0 + _own))


# --- laying it -----------------------------------------------------------

func _sheet(nu: int, nv: int, at: Callable, light: float) -> void:
	_group += 1
	_st.set_smooth_group(_group)
	for i in nu:
		for k in nv:
			var c: Array[Vector2] = [Vector2(i, k), Vector2(i + 1, k), Vector2(i + 1, k + 1), Vector2(i, k + 1)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				var q := Vector2(c[j].x / nu, c[j].y / nv)
				_point(at.call(q.x, q.y), light, q)


func _point(p: Vector3, light: float, q: Vector2) -> void:
	var c := _col * (light * (1.0 + 0.05 * sin(p.z * 3.1 + _own) + 0.04 * sin(p.x * 5.3 + p.y * 4.0 + _own * 2.0)))
	c = c.lerp(DUST, 0.55 * (1.0 - smoothstep(0.0, 0.55, p.y)))
	_st.set_color(Color(c.r, c.g, c.b))
	_st.set_uv(q * 4.0)
	_st.add_vertex(_xf * p)


## Where two widths of canvas are sewn together.
func _seam(side: float, u: float) -> void:
	_group += 1
	_st.set_smooth_group(_group)
	for k in DOWN:
		var v := [float(k) / DOWN, float(k + 1) / DOWN]
		var e: Array[Vector3] = []
		for c: Array in [[-0.005, v[0]], [0.005, v[0]], [0.005, v[1]], [-0.005, v[1]]]:
			e.append(_roof(u + c[0], c[1], side) + Vector3(side * 0.006, 0.014, 0))
		for j: int in [0, 1, 2, 0, 2, 3]:
			_point(e[j], 0.72, Vector2(0.2, 0.2))


func _rope(side: float, u: float) -> void:
	var a := _roof(u, 1.0, side)
	var b := Vector3(side * (WIDE + 1.05), 0.06, a.z * 1.12)
	_group += 1
	_st.set_smooth_group(_group)
	var along := (b - a).normalized()
	var x := along.cross(Vector3.UP).normalized() * 0.011
	var y := along.cross(x).normalized() * 0.011
	var ring: Array[Vector3] = [x, y - x * 0.5, -y - x * 0.5]
	for k in 3:
		var r := ring[k]
		var s := ring[(k + 1) % 3]
		for p: Vector3 in [a + r, a + s, b + s, a + r, b + s, b + r]:
			_st.set_color(ROPE)
			_st.set_uv(Vector2.ZERO)
			_st.add_vertex(_xf * p)
	_bar(b + Vector3(side * 0.02, 0.03, 0), Vector3(0.035, 0.24, 0.035), Color("5a4630"))


func _bar(at: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			_group += 1
			_st.set_smooth_group(_group)
			var n := Vector3.ZERO
			n[axis] = s * h[axis]
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = h[(axis + 1) % 3]
			var b := Vector3.ZERO
			b[(axis + 2) % 3] = h[(axis + 2) % 3] * s
			for p: Vector3 in [-a - b, -a + b, a + b, -a - b, a + b, a - b]:
				_st.set_color(col)
				_st.set_uv(Vector2.ZERO)
				_st.add_vertex(_xf * (at + n + p))
