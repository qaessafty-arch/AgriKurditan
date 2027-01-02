class_name PackModel
extends RefCounted
## The backpack on the player's back, one shape for each size of pack: a
## stuffed canvas body, a lid with its own roll, pockets, webbing, buckles
## and the straps over the shoulders. Made here for this game (no scan of
## one is free to use), in the clothes' own cloth and material. The largest
## carries a small row of woven diamonds along the lid.

## The cloth's shade map takes about a third of the light: these are lighter
## than the canvas looks (they were near black beside the clothes).
const CANVAS := [Color("7b7857"), Color("6a714f"), Color("776849"), Color("5c6250")]
const WEB := Color("3d382a")
const STRAP := Color("6b6146")
const METAL := Color("8d8772")
const LEATHER := Color("5a3f2a")
const WOVEN := [Color("8a3a2c"), Color("cda75e")]
## width, height, depth of the body in metres, by level
const SIZES := [Vector3(0.27, 0.34, 0.12), Vector3(0.3, 0.42, 0.15), Vector3(0.32, 0.49, 0.17), Vector3(0.34, 0.55, 0.19)]
## Where the back of the jacket is, from the chest bone (model space: +Z ahead).
const BACK := Vector3(0.0, -0.02, -0.135)

static var _made := {}

var _st: SurfaceTool
var _shadows: Array[Rect2] = []     ## on the pack's back: what stands over the canvas there


## Puts the pack of this level on a model, on its chest bone.
static func wear(model: CharacterModel, level: int) -> Node3D:
	if model == null or model.skeleton == null:
		return null
	var sk := model.skeleton
	for c in sk.get_children():      # a look that has a small pack of its own
		if c is MeshInstance3D and str(c.name).begins_with("Pack"):
			(c as MeshInstance3D).visible = false
	var chest := "spine_03"
	var at := BoneAttachment3D.new()
	at.name = "Backpack"
	at.bone_name = chest
	sk.add_child(at)
	var skel := Transform3D.IDENTITY
	var n: Node = sk
	while n and n != model:
		if n is Node3D:
			skel = (n as Node3D).transform * skel
		n = n.get_parent()
	var i := sk.find_bone(chest)
	var rest := skel * (sk.get_bone_global_rest(i) if i >= 0 else Transform3D.IDENTITY)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh(level)
	mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + BACK)
	mi.layers = 1
	at.add_child(mi)
	return at


## Its middle at the height of the chest bone, its front (z = 0) on the back.
static func mesh(level: int) -> ArrayMesh:
	level = clampi(level, 0, SIZES.size() - 1)
	if not _made.has(level):
		_made[level] = PackModel.new()._build(level)
	return _made[level]


## The felt hunting cloak as it is carried and lies on the ground: rolled, two
## straps round it.
static func cloak() -> ArrayMesh:
	if not _made.has("cloak"):
		var p := PackModel.new()
		p._st = SurfaceTool.new()
		p._st.begin(Mesh.PRIMITIVE_TRIANGLES)
		p._roll(Vector3(0, 0.085, 0), 0.24, 0.085, Color("6f6552"))
		p._roll(Vector3(0, 0.085, 0), 0.245, 0.055, Color("5c5344"))        # the inner turns, seen at the ends
		for x: float in [-0.13, 0.13]:
			p._roll(Vector3(x, 0.085, 0), 0.013, 0.089, LEATHER)
			p._box(Vector3(x, 0.15, 0.062), Vector3(0.034, 0.026, 0.012), 0.003, METAL)
		var m := p._st.commit()
		m.surface_set_material(0, FieldClothes.cloth_material())
		_made["cloak"] = m
	return _made["cloak"]


func _build(level: int) -> ArrayMesh:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s: Vector3 = SIZES[level]
	var cloth: Color = CANVAS[level]
	var mid := Vector3(0.0, 0.06 - s.y * 0.5 + 0.12, -s.z * 0.5)
	var top := mid.y + s.y * 0.5
	var pock := Vector3(s.x * 0.72, s.y * 0.36, 0.05 + level * 0.008)
	var low := mid.y - s.y * 0.5 + pock.y * 0.5 + 0.03
	_shadows = [Rect2(-s.x * 0.43, top - 0.105, s.x * 0.86, 0.13), Rect2(-pock.x * 0.5, low - pock.y * 0.5, pock.x, pock.y)]
	_box(mid, s, 0.045, cloth, 0.026)
	_shadows = []
	# the lid, a little wider, and its lip coming down over the back
	_box(Vector3(0, top + 0.005, mid.z - 0.004), Vector3(s.x + 0.018, 0.075, s.z + 0.022), 0.03, cloth.darkened(0.12), 0.01)
	_box(Vector3(0, top - 0.055, -s.z - 0.008), Vector3(s.x * 0.86, 0.1, 0.016), 0.007, cloth.darkened(0.12), 0.003)
	# the big pocket and its flap
	_shadows = [Rect2(-pock.x * 0.49, low + pock.y * 0.19, pock.x * 0.98, pock.y * 0.34)]
	_box(Vector3(0, low, -s.z - pock.z * 0.4), pock, 0.02, cloth.lightened(0.04), 0.016)
	_shadows = []
	_box(Vector3(0, low + pock.y * 0.36, -s.z - pock.z * 0.92), Vector3(pock.x * 0.98, pock.y * 0.34, 0.014), 0.006, cloth.darkened(0.08), 0.003)
	# side pockets, from the second size on
	if level >= 1:
		for x: float in [-1.0, 1.0]:
			_box(Vector3(x * (s.x * 0.5 + 0.022), low - 0.01, mid.z), Vector3(0.058, s.y * 0.38, s.z * 0.68), 0.02, cloth.lightened(0.03), 0.01)
	# two straps down the lid, with their buckles
	for x: float in [-0.27, 0.27]:
		var sx := x * s.x
		_box(Vector3(sx, top + 0.046, mid.z), Vector3(0.024, 0.006, s.z * 0.9), 0.0025, WEB)
		_box(Vector3(sx, top - 0.07, -s.z - 0.022), Vector3(0.024, 0.19, 0.006), 0.0025, WEB)
		_box(Vector3(sx, top - 0.115, -s.z - 0.028), Vector3(0.034, 0.026, 0.009), 0.003, METAL)
	# webbing round the body
	_box(Vector3(0, mid.y + s.y * 0.1, mid.z), Vector3(s.x + 0.012, 0.02, s.z + 0.012), 0.008, WEB, 0.027)
	# the carrying loop
	_box(Vector3(0, top + 0.055, -0.012), Vector3(0.09, 0.016, 0.012), 0.005, LEATHER)
	# shoulder straps: from the top of the pack over the shoulder and down
	for x: float in [-1.0, 1.0]:
		_band([Vector3(x * 0.075, top - 0.03, -0.01), Vector3(x * 0.092, 0.178, 0.02), Vector3(x * 0.105, 0.196, 0.085), Vector3(x * 0.11, 0.165, 0.165),
			Vector3(x * 0.115, 0.08, 0.222), Vector3(x * 0.128, -0.03, 0.225), Vector3(x * 0.16, -0.12, 0.165), Vector3(x * 0.172, -0.17, 0.05), Vector3(x * 0.13, -0.19, -0.02)], 0.036, STRAP)
	if level >= 2:       # a blanket roll under it, held by two bands
		_roll(Vector3(0, mid.y - s.y * 0.5 - 0.052, mid.z), s.x * 0.62, 0.055, Color("6d5b45"))
		for x: float in [-0.13, 0.13]:
			_roll(Vector3(x, mid.y - s.y * 0.5 - 0.052, mid.z), 0.012, 0.059, WEB)
	if level >= 1:       # a flask at the side
		_box(Vector3(s.x * 0.5 + 0.03, low + s.y * 0.2, mid.z), Vector3(0.05, 0.13, 0.05), 0.024, METAL.darkened(0.45))
	if level == 3:       # the woven border along the lid
		var n := 9
		for k in n:
			var x := (k - (n - 1) * 0.5) * s.x * 0.86 / n
			_diamond(Vector3(x, top - 0.088, -s.z - 0.0175), 0.013, WOVEN[k % 2])
	var m := _st.commit()
	m.surface_set_material(0, FieldClothes.cloth_material())
	_st = null
	return m


func _v(p: Vector3, normal: Vector3, col: Color, uv: Vector2) -> void:
	_st.set_normal(normal)
	_st.set_color(col)
	_st.set_uv(PeopleKit.PLAIN)
	_st.set_uv2(uv)
	_st.set_tangent(Plane(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.BACK, 1.0))
	_st.add_vertex(p)


## A box with round edges, its faces pushed out by `stuffed` in the middle.
func _box(mid: Vector3, size: Vector3, r: float, col: Color, stuffed := 0.0) -> void:
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.49)
	var inner := size * 0.5 - Vector3(r, r, r)
	var n := (6 if Settings.phone_value(true, false) else 9) if stuffed > 0.009 else 3
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var pts := []
			for a in n + 1:
				for b in n + 1:
					var c := Vector3.ZERO
					c[axis] = side
					c[(axis + 1) % 3] = tan((float(a) / n - 0.5) * PI * 0.5)
					c[(axis + 2) % 3] = tan((float(b) / n - 0.5) * PI * 0.5)
					var on := Vector3(c.x * size.x, c.y * size.y, c.z * size.z) * 0.5
					var core := on.clamp(-inner, inner)
					var out := (on - core)
					var nor := out.normalized() if out.length() > 0.00001 else Vector3(c.x, c.y, c.z).normalized()
					var bulge := stuffed * (1.0 - pow(absf(c[(axis + 1) % 3]), 2.0)) * (1.0 - pow(absf(c[(axis + 2) % 3]), 2.0))
					var p := core + nor * r
					p[axis] += side * bulge
					if stuffed > 0.009:
						# canvas over things that are not all one shape: it sags, and pulls from its corners
						p += nor * _crease(mid + p)
						nor = (nor - _slope(mid + p, nor) * 0.9).normalized()
					if bulge > 0.0:
						nor = (nor + Vector3(c.x, c.y, c.z) * Vector3(0.35, 0.35, 0.35) * Vector3(float(axis != 0), float(axis != 1), float(axis != 2))).normalized()
					# worn at the edges, darker low down
					var shade := col.lightened(0.05 * clampf(1.0 - bulge / maxf(stuffed, 0.001), 0.0, 1.0)).darkened(0.12 * clampf(0.5 - on.y / size.y, 0.0, 1.0))
					if stuffed > 0.004:
						shade = _aged(mid + p, shade, clampf(0.5 - on.y / size.y, 0.0, 1.0), axis == 2 and side < 0.0)
					pts.append([mid + p, nor, shade, Vector2(p[(axis + 1) % 3], p[(axis + 2) % 3]) * 6.0])
			for a in n:
				for b in n:
					var q := [a * (n + 1) + b, a * (n + 1) + b + 1, (a + 1) * (n + 1) + b + 1, (a + 1) * (n + 1) + b]
					var order := [0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]
					for k: int in order:
						var v: Array = pts[q[k]]
						_v(v[0], v[1], v[2], v[3])


## How far the canvas stands out at p, metres.
static func _crease(p: Vector3) -> float:
	var a := sin(p.x * 31.0 + sin(p.y * 17.0) * 1.6 + p.z * 23.0) * sin(p.y * 27.0 + p.x * 9.0)
	var b := 1.0 - absf(sin(p.y * 39.0 + sin(p.x * 14.0 + p.z * 11.0) * 2.1))
	return a * 0.0036 + (b * b - 0.4) * 0.0046


static func _slope(p: Vector3, nor: Vector3) -> Vector3:
	var here := _crease(p)
	var g := Vector3(_crease(p + Vector3(0.004, 0, 0)) - here, _crease(p + Vector3(0, 0.004, 0)) - here, _crease(p + Vector3(0, 0, 0.004)) - here) / 0.004
	return g.slide(nor)


## The canvas's colour where it has been carried: darker in its folds and
## under what lies over it, bleached on top, dusty where it is set down.
func _aged(p: Vector3, col: Color, down: float, behind: bool) -> Color:
	var k := clampf(1.0 + _crease(p) * 42.0, 0.68, 1.16)
	k *= 0.94 + 0.10 * sin(p.x * 47.0 + p.y * 13.0) * sin(p.y * 38.0 - p.x * 21.0)
	if behind:
		for r in _shadows:
			var q := Vector2(p.x, p.y)
			var off := q.distance_to(q.clamp(r.position, r.end))
			k *= lerpf(0.50, 1.0, smoothstep(0.0, 0.030, off))
	var c := Color(col.r * k, col.g * k, col.b * k)
	return c.lerp(Color("8b7a60"), 0.42 * smoothstep(0.72, 1.0, down)).lightened(0.05 * smoothstep(0.35, 0.0, down))


## A flat strap along points, seen from both sides.
func _band(pts: Array, wide: float, col: Color) -> void:
	var smooth := []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for k in 4:
			smooth.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], p0, p3, k / 4.0))
	smooth.append(pts[-1])
	var mid := Vector3(0.0, 0.02, 0.05)
	for i in smooth.size() - 1:
		var a: Vector3 = smooth[i]
		var b: Vector3 = smooth[i + 1]
		var along := (b - a).normalized()
		var out := (a - Vector3(mid.x, mid.y, mid.z)).slide(along).normalized()
		var side := along.cross(out).normalized() * wide * 0.5
		var nxt := (smooth[mini(i + 2, smooth.size() - 1)] as Vector3) - b
		var al2 := nxt.normalized() if nxt.length() > 0.0001 else along
		var out2 := (b - mid).slide(al2).normalized()
		var side2 := al2.cross(out2).normalized() * wide * 0.5
		var lift := 0.019            # over the webbing a fighter wears, not half sunk in it
		var q := [a - side + out * lift, a + side + out * lift, b + side2 + out2 * lift, b - side2 + out2 * lift]
		for flip in 2:
			for k: int in ([0, 2, 1, 0, 3, 2] if flip == 0 else [0, 1, 2, 0, 2, 3]):
				var nor := out if k < 2 else out2
				_v(q[k] - nor * lift * flip, nor * (1.0 if flip == 0 else -1.0), col, Vector2(i * 0.12, 0.25 * float(k == 1 or k == 2)))


## A roll lying across, with its ends.
func _roll(mid: Vector3, half: float, r: float, col: Color) -> void:
	var n := 14
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var na := Vector3(0, cos(a), sin(a))
		var nb := Vector3(0, cos(b), sin(b))
		var q := [mid + na * r - Vector3(half, 0, 0), mid + na * r + Vector3(half, 0, 0), mid + nb * r + Vector3(half, 0, 0), mid + nb * r - Vector3(half, 0, 0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			_v(q[i], na if i < 2 else nb, col, Vector2((-half if i in [0, 3] else half) * 6.0, (k if i < 2 else k + 1) * 0.12))
		for x: float in [-1.0, 1.0]:
			var end := mid + Vector3(half * x, 0, 0)
			var tri := [end, end + na * r, end + nb * r] if x < 0.0 else [end, end + nb * r, end + na * r]
			for p: Vector3 in tri:
				_v(p, Vector3(x, 0, 0), col.darkened(0.2), Vector2(p.y, p.z) * 6.0)


func _diamond(at: Vector3, r: float, col: Color) -> void:
	var q := [at + Vector3(0, r, 0), at + Vector3(r * 0.8, 0, 0), at - Vector3(0, r, 0), at - Vector3(r * 0.8, 0, 0)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		_v(q[i], Vector3(0, 0, -1), col, Vector2(q[i].x, q[i].y) * 6.0)
