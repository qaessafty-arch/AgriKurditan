class_name ChalkBoard
extends Node3D
## The school board of Gundê Bêdeng: "2 + 2 = ?" in chalk, stroke by stroke,
## and the answer the last picture of the chapter gives it (F142): the
## question mark is rubbed out and a 1 is written in its place. The strokes
## are drawn as far as they have been written, so the writing can be watched.

const HIGH := 0.40              ## metres, a figure on the board
const WIDE := 0.23
const GAP := 0.09
const LINE := 0.026             ## half as wide again as a real stick's line: it is read from afar
const FACE := 0.0235            ## just off the board
const MIDDLE := Vector2(-0.02, 1.30)
const SEEN := 45.0
const CHALK := Color(1.0, 0.95, 0.80)     ## warm: in the shade the sky makes it blue enough
## Each sign's strokes in a box 1 wide and 1 high, as a hand writes them.
const SIGNS := {
	"2": [[Vector2(0.06, 0.76), Vector2(0.16, 0.93), Vector2(0.42, 1.0), Vector2(0.72, 0.95), Vector2(0.86, 0.76), Vector2(0.78, 0.54), Vector2(0.5, 0.31), Vector2(0.04, 0.03), Vector2(0.5, 0.05), Vector2(0.95, 0.02)]],
	"+": [[Vector2(0.12, 0.5), Vector2(0.9, 0.52)], [Vector2(0.5, 0.82), Vector2(0.52, 0.18)]],
	"=": [[Vector2(0.1, 0.63), Vector2(0.92, 0.65)], [Vector2(0.1, 0.36), Vector2(0.92, 0.37)]],
	"?": [[Vector2(0.1, 0.78), Vector2(0.22, 0.95), Vector2(0.5, 1.0), Vector2(0.78, 0.92), Vector2(0.86, 0.72), Vector2(0.7, 0.52), Vector2(0.5, 0.4), Vector2(0.48, 0.24)], [Vector2(0.46, 0.06), Vector2(0.53, 0.02)]],
	"1": [[Vector2(0.14, 0.74), Vector2(0.52, 1.0), Vector2(0.52, 0.5), Vector2(0.5, 0.0)], [Vector2(0.16, 0.01), Vector2(0.88, 0.02)]],
}
const SUM := "2+2="
## The writing in the film: rubbing out, then the figure; shares of the whole.
const RUB := Vector2(0.10, 0.34)
const WRITE := Vector2(0.44, 0.80)

static var _grain: ImageTexture

var _ask: MeshInstance3D
var _answer: MeshInstance3D
var _smear: MeshInstance3D
var done := 0.0                 ## how much of the answer is written


func _init() -> void:
	name = "ChalkBoard"
	for i in SUM.length():
		_mesh(_strokes(SUM[i], i), 1.0)
	_ask = _mesh(_strokes("?", SUM.length()), 1.0)
	_answer = _mesh(_strokes("1", SUM.length()), 0.0)
	_smear = _mesh([], 0.0)


## Where place `i` of the sum begins: its lower left corner on the board.
static func corner(i: int) -> Vector2:
	var all := (SUM.length() + 1) * WIDE + SUM.length() * GAP
	return MIDDLE + Vector2(-all * 0.5 + i * (WIDE + GAP), -HIGH * 0.5)


static func _strokes(sign_: String, i: int) -> Array:
	var out := []
	for line: Array in SIGNS[sign_]:
		var pts := PackedVector2Array()
		for p: Vector2 in line:
			pts.append(corner(i) + p * Vector2(WIDE, HIGH))
		out.append(_rounded(pts))
	return out


## The corners of a stroke rounded off, as a wrist does.
static func _rounded(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var c := Curve2D.new()
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.16
		c.add_point(pts[i], -t, t)
	c.bake_interval = 0.012
	return c.get_baked_points()


static func _length(lines: Array) -> float:
	var n := 0.0
	for pts: PackedVector2Array in lines:
		for i in pts.size() - 1:
			n += pts[i].distance_to(pts[i + 1])
	return n


## The strokes written up to `part` of their length, as a flat band of chalk.
static func _band(lines: Array, part: float, half := LINE * 0.5) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var left := _length(lines) * part
	for pts: PackedVector2Array in lines:
		for i in pts.size() - 1:
			if left <= 0.0:
				break
			var a := pts[i]
			var b := pts[i + 1]
			var d := a.distance_to(b)
			if d < 0.0001:
				continue
			if d > left:
				b = a.lerp(b, left / d)
			left -= d
			var along := (b - a).normalized()
			var side := along.orthogonal() * half * (0.86 + 0.14 * sin((a.x + a.y) * 90.0))
			a -= along * half * 0.35
			b += along * half * 0.35
			for p: Vector2 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				v.append(Vector3(p.x, p.y, 0.0))
				uv.append(p * 9.0)
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.BACK)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _mesh(lines: Array, part: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _band(lines, part)
	mi.material_override = _chalk(0.92)
	mi.position.z = FACE
	mi.visibility_range_end = SEEN
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Chalk on a rough board: the grain lets the board through.
static func _chalk(strong: float) -> StandardMaterial3D:
	if _grain == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 22
		var img := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(rng.randf_range(0.5, 1.35), 0.0, 1.0)))
		img.generate_mipmaps()
		_grain = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _grain
	m.albedo_color = Color(CHALK, strong)
	m.roughness = 1.0
	return m


## Wiped chalk: thick in the middle, gone at the edge, in the hand's streaks.
static func _cloud() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var streak := 0.75 + 0.25 * sin((x * 0.45 + y) * 0.55)
			img.set_pixel(x, y, Color(1, 1, 1, smoothstep(1.0, 0.25, d) * streak))
	return ImageTexture.create_from_image(img)


## The picture of the answer at `k` (0..1): asked, rubbed out, written.
func show_answer(k: float) -> void:
	var gone := smoothstep(RUB.x, RUB.y, k)
	_ask.visible = gone < 1.0
	(_ask.material_override as StandardMaterial3D).albedo_color.a = 0.92 * (1.0 - gone)
	var at := corner(SUM.length()) + Vector2(WIDE, HIGH) * 0.5
	if gone > 0.0 and not _smear.mesh is QuadMesh:
		# what a hand leaves of it: a pale cloud
		var q := QuadMesh.new()
		q.size = Vector2(WIDE * 1.7, HIGH * 1.25)
		_smear.mesh = q
		_smear.position = Vector3(at.x, at.y, FACE - 0.0006)
		(_smear.material_override as StandardMaterial3D).albedo_texture = _cloud()
	(_smear.material_override as StandardMaterial3D).albedo_color.a = 0.20 * gone
	done = clampf(inverse_lerp(WRITE.x, WRITE.y, k), 0.0, 1.0)
	_answer.mesh = _band(_strokes("1", SUM.length()), done)


## Where the hand is at `k`, on the board's own face: rubbing, writing, down.
func hand_at(k: float) -> Vector3:
	var at := corner(SUM.length()) + Vector2(WIDE, HIGH) * 0.5
	if k < WRITE.x:
		var r := clampf(inverse_lerp(RUB.x, RUB.y, k), 0.0, 1.0)
		return Vector3(at.x + sin(r * TAU * 2.5) * 0.08, at.y + lerpf(0.13, -0.13, r), FACE)
	var lines := _strokes("1", SUM.length())
	var left := _length(lines) * clampf(inverse_lerp(WRITE.x, WRITE.y, k), 0.0, 1.0)
	for pts: PackedVector2Array in lines:
		for i in pts.size() - 1:
			var d := pts[i].distance_to(pts[i + 1])
			if d >= left:
				var p := pts[i].lerp(pts[i + 1], left / maxf(d, 0.0001))
				return Vector3(p.x, p.y, FACE)
			left -= d
	var end: Vector2 = lines[-1][lines[-1].size() - 1]
	return Vector3(end.x, end.y, FACE)
