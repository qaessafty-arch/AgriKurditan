class_name FieldClothes
extends RefCounted
## Clothes for Rojan's people, cut in code from the CC0 ranger outfit's own
## pieces (Quaternius) because no CC0 model of them exists:
##
##  - loose trousers gathered at the ankle, a plain field jacket, boots;
##  - Peshmerga: a wide wrapped sash and a wrapped headscarf;
##  - Varn Militia (fictional): straighter trousers, a belt, a field cap
##    and a neck scarf;
##  - ammunition pouches across the front.
##
## The cut is generic: no unit's uniform, badge or flag is copied, and the
## headscarf's weave is a plain two-colour check. A person who knows the
## dress should review it (docs/ASSETS.md).
##
## Everything is one cloth material coloured by vertex, so a soldier is one
## cloth draw plus skin, eyes and brows. LOOKS per side; CharacterModel
## builds each look once and shares it.

const LOOKS := 4
const RANGER_KEEP := ["Female_Ranger_Arms", "Female_Ranger_Body", "Female_Ranger_Feet_Boots", "Female_Ranger_Legs"]
const NORMAL := "res://assets/characters/outfit_ranger/T_Ranger_Normal.png"

## jacket, trousers, sash or belt, headwear, headwear's second colour, scarf.
## Written as seen (sRGB); worn, dyed cloth: nothing bright.
const DYES := {
	"peshmerga": [
		["6b6a4c", "66654a", "7d7360", "cdc4ae", "2b2a28", ""],
		["7c7052", "776b4f", "4b4a40", "c9bfa8", "7a2a24", ""],
		["5a5e47", "57593f", "8a7c62", "3b3a36", "8d8574", "8a7c62"],
		["736a58", "5f5a45", "5c3f33", "cbc1ab", "34322e", "4d4f3d"],
	],
	"militia": [
		["4a443c", "3f3b35", "2e2a26", "3a362f", "3a362f", "5b5346"],
		["564b3e", "45403a", "302c27", "4b4438", "4b4438", ""],
		["3f403c", "4a443a", "2b2926", "363733", "363733", "6a5a45"],
		["5a5042", "3c3a36", "2e2a26", "2f2d2a", "2f2d2a", "3a3632"],
	],
	# civilians: the same cut without pouches, in plain dyed cloth
	"villager": [
		["8a7a5e", "7f7056", "6f3a30", "d3cab4", "2b2a28", ""],
		["56616b", "4b535b", "b3a688", "cfc6b2", "54616e", ""],
		["7a4438", "5a4a3d", "3d3a36", "2f2d2b", "8d8574", "b9a27a"],
		["6f7258", "8a7f68", "8b5a35", "c4b99f", "5d3a30", ""],
	],
}
## Whose head each look wears: a man's (RojanMen), or "" for the women, who
## keep the base body's own.
const HEADS := {
	"peshmerga": ["adult", "bearded", "", "elder"],
	"militia": ["bearded", "young", "adult", "bearded"],
	"villager": ["elder", "", "adult", ""],
}
const WRIST := 0.645
const BOOT := Color("4a3a2b")
const POUCH := Color("5b5038")

static var _cloth: StandardMaterial3D


## The files every fighter and villager is made from, for reading in the
## background (RojanPreload).
static func files() -> Array:
	var out: Array = [CharacterModel.BODY, CharacterModel.ANIM_LIBRARY, NORMAL, RojanMen.HEADS, RojanMen.SKIN]
	for f: String in ResourceLoader.list_directory("res://assets/characters/outfit_ranger"):
		if f.get_extension() in ["gltf", "glb"]:
			out.append("res://assets/characters/outfit_ranger/" + f)
	return out


## Starts every look of `sides` on its way before anyone wears one: cut
## here, simplified for distance on a worker (CharacterModel.prewarm).
static func prewarm(sides: Array) -> void:
	for side: String in sides:
		for look in LOOKS:
			CharacterModel.prewarm(side, str(look), "", CharacterModel.HAIR_COLOR)
			await LoadPacer.breathe()


static func is_field(outfit: String) -> bool:
	return DYES.has(outfit) or RegionalDress.DYES.has(outfit)


static func dyes(side: String) -> Array:
	return DYES[side] if DYES.has(side) else RegionalDress.DYES[side]


static func cloth_material() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.roughness = 0.95
		_cloth.metallic_specular = 0.2
		if ResourceLoader.exists(NORMAL):
			_cloth.normal_enabled = true
			_cloth.normal_texture = load(NORMAL)
	return _cloth


## Dresses a base body: re-cuts the ranger `parts` (skinned to `sk`) and
## adds the made pieces. `look` picks the colours, 0 .. LOOKS - 1.
static func wear(sk: Skeleton3D, parts: Array[MeshInstance3D], side: String, look: int) -> void:
	var dye: Array = dyes(side)[posmod(look, LOOKS)]
	var cut := RegionalDress.cut(side)
	var pesh := side != "militia"
	var man := man_of(side, look)
	var body_pts := PackedVector3Array()
	var head_pts := _head_points(sk)
	if man == "":
		_darken_brows(sk)
	for m in parts:
		if not String(m.name) in RANGER_KEEP:
			sk.remove_child(m)
			m.free()
			continue
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var col := BOOT
		if m.name == &"Female_Ranger_Legs":
			col = Color(str(dye[1]))
			_cut_trousers(v, n, 1.0 if pesh else 0.45, 0.13 if cut.has("fitted") else 0.0)
		elif m.name != &"Female_Ranger_Feet_Boots":
			col = Color(str(dye[0]))
			if cut.has("sleeve") and man != "" and m.name != &"Female_Ranger_Body":
				col = Color(str(cut.sleeve))
			var ease := 0.014 if m.name == &"Female_Ranger_Body" else 0.007
			var even := _even_normals(v, n)
			for i in v.size():
				v[i] += even[i] * ease
			if man != "":
				RojanMen.broaden(v, n, m.name == &"Female_Ranger_Body")
			if m.name == &"Female_Ranger_Body":
				body_pts = v
			else:
				a[Mesh.ARRAY_INDEX] = _bare_hands(v, a[Mesh.ARRAY_INDEX])
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = _worn(v, col)
		for ch in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]:
			a[ch] = null
		_set_mesh(m, a)
	var made := _Made.new(sk)
	var waist := _outline(body_pts, 1.07, 1.14)
	if pesh:
		_sash(made, waist, Color(str(dye[2])))
	else:
		_belt(made, waist, Color(str(dye[2])))
	if not side.begins_with("villager"):
		_pouches(made, _outline(body_pts, 1.14, 1.2), 4)
	if man == "":
		_cropped_hair(made, head_pts)
	if man == "" and str(cut.get("women", "scarf")) != "scarf":
		RegionalDress.hat(made, 0.062 if cut.women == "hat" else 0.105, Color(str(dye[3])), Color(str(dye[4])))
	elif pesh:
		_headscarf(made, Color(str(dye[3])), Color(str(dye[4])), cut.has("check"))
	else:
		_cap(made, Color(str(dye[3])))
	if str(dye[5]) != "":
		_neck_scarf(made, Color(str(dye[5])))
	sk.add_child(made.finish())
	if man != "":
		RojanMen.wear_head(sk, man)


## The ranger's gloves come off at the wrist (arms straight out along X):
## under them are the body's own hands.
static func _bare_hands(v: PackedVector3Array, idx: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if (absf(v[idx[t]].x) + absf(v[idx[t + 1]].x) + absf(v[idx[t + 2]].x)) / 3.0 < WRIST:
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	return out


static func man_of(side: String, look: int) -> String:
	return (HEADS[side] if HEADS.has(side) else RegionalDress.HEADS[side])[posmod(look, LOOKS)]


## Normals averaged over every vertex at the same spot: moved along its own
## normals, a hard edge's split vertices part and the cloth tears open.
static func _even_normals(v: PackedVector3Array, n: PackedVector3Array) -> PackedVector3Array:
	var sum := {}
	for i in v.size():
		var k := Vector3i(v[i] * 4000.0)
		sum[k] = (sum.get(k, Vector3.ZERO) as Vector3) + n[i]
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = (sum[Vector3i(v[i] * 4000.0)] as Vector3).normalized()
	return out


static func _head_points(sk: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var body := sk.get_node_or_null("Superhero_Female") as MeshInstance3D
	if body:
		for p: Vector3 in body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.55:
				out.append(p - Vector3(0, 0, HEAD_C.z))
	return out


static var _brow: StandardMaterial3D

## The brows' material is white, meant to be tinted with the hair.
static func _darken_brows(sk: Skeleton3D) -> void:
	var m := sk.get_node_or_null("Eyebrows") as MeshInstance3D
	if m == null:
		return
	if _brow == null:
		_brow = (m.get_active_material(0) as StandardMaterial3D).duplicate()
		_brow.albedo_color = Color("2a211b")
	m.set_surface_override_material(0, _brow)


## Short dark hair at the back and sides, below the headwear.
static func _cropped_hair(m: _Made, head: PackedVector3Array) -> void:
	const ROWS := 5
	var rings: Array[PackedFloat32Array] = []
	for j in ROWS:
		var y := lerpf(1.605, 1.735, float(j) / (ROWS - 1))
		rings.append(_outline(head, y - 0.018, y + 0.018))
	m.tube(28, ROWS, func(u: float, t: float) -> Array:
		var ang := u * TAU
		# it stops in front of the ears: there the band dips into the head
		var face := smoothstep(-0.25, 0.15, sin(ang))
		var r := _at(rings[roundi(t * (ROWS - 1))], ang) + lerpf(0.004, -0.03, face)
		return [Vector3(cos(ang) * r, lerpf(1.605, 1.735, t), HEAD_C.z + sin(ang) * r), Color("2a211b"), "Head"])


static func _set_mesh(m: MeshInstance3D, a: Array) -> void:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	am.surface_set_material(0, cloth_material())
	m.mesh = am
	m.set_surface_override_material(0, null)


## Cloth that has been worn: lighter over the shoulders, dusty at the hem.
static func _worn(v: PackedVector3Array, col: Color) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(v.size())
	var dust := Color("8b7a60")
	for i in v.size():
		var p := v[i]
		var c := col * (0.93 + 0.1 * sin(p.x * 37.0 + p.y * 23.0) * sin(p.z * 31.0 - p.y * 17.0))
		c = c.lerp(dust, 0.4 * (1.0 - smoothstep(0.0, 0.42, p.y)))
		out[i] = Color(c.r, c.g, c.b, 1.0)
	return out


## The ranger's tight breeches let out: full from the thigh to the calf,
## brought down over the boot and gathered at the ankle. `full` 0..1;
## `close` metres of the lower leg stay narrow.
static func _cut_trousers(v: PackedVector3Array, n: PackedVector3Array, full: float, close := 0.0) -> void:
	for i in v.size():
		var p := v[i]
		if p.y < 0.56:
			p.y = 0.56 - (0.56 - p.y) * 2.75
		var axis := Vector2(0.111 * signf(p.x), -0.045)
		var leg := 1.0 - smoothstep(0.78, 0.96, p.y)     # 0 at the hips, 1 down the leg
		var bag := smoothstep(0.92, 0.6, p.y) * smoothstep(0.13 + close, 0.26 + close, p.y)
		var o := Vector2(p.x, p.z) - axis
		var ang := o.angle()
		var fold := sin(ang * 5.0 + p.y * 9.0) * 0.007 * bag
		var r := o.length()
		# a close leg still has to clear the boot inside it
		var want := maxf(r, 0.066 + 0.013 * smoothstep(0.05, 0.12, close)) + bag * lerpf(0.012, 0.036, full) + fold + 0.008
		o = o.normalized() * lerpf(r + 0.012, want, leg)
		v[i] = Vector3(axis.x + o.x, p.y, axis.y + o.y)
		n[i] = (n[i] + Vector3(-sin(ang), 0, cos(ang)) * cos(ang * 5.0 + p.y * 9.0) * 0.25 * bag).normalized()


## How far cloth reaches from the body's middle, by direction (32 parts of
## a turn), between two heights.
static func _outline(pts: PackedVector3Array, y0: float, y1: float) -> PackedFloat32Array:
	const N := 32
	var r := PackedFloat32Array()
	r.resize(N)
	for p in pts:
		if p.y >= y0 and p.y <= y1:
			var k := posmod(roundi(Vector2(p.x, p.z).angle() / TAU * N), N)
			r[k] = maxf(r[k], Vector2(p.x, p.z).length())
	var sm := PackedFloat32Array()
	sm.resize(N)
	for pass_i in 2:      # fill gaps, then round off
		for k in N:
			var a := r[posmod(k - 1, N)]
			var c := r[(k + 1) % N]
			sm[k] = maxf(r[k], (a + c) * 0.5) if pass_i == 0 else (a + r[k] * 2.0 + c) * 0.25
		r = sm.duplicate()
	for k in N:
		r[k] = maxf(r[k], 0.05)
	return r


static func _at(r: PackedFloat32Array, ang: float) -> float:
	var f := fposmod(ang / TAU, 1.0) * r.size()
	return lerpf(r[int(f) % r.size()], r[(int(f) + 1) % r.size()], fposmod(f, 1.0))


## A wide sash wound several times: folds run round it at a slant.
static func _sash(m: _Made, waist: PackedFloat32Array, col: Color) -> void:
	m.tube(40, 11, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var y := lerpf(0.985, 1.125, t)
		var wrap := absf(fposmod(t * 4.0 + sin(ang) * 0.35, 1.0) - 0.5) * 2.0
		var r := _at(waist, ang) + 0.012 + 0.014 * (1.0 - t) + 0.008 * sin(t * PI) + 0.007 * wrap
		var c := col * lerpf(1.08, 0.72, wrap * wrap)
		return [Vector3(cos(ang) * r, y, sin(ang) * r), c, "pelvis" if t < 0.35 else "spine_01"])


static func _belt(m: _Made, waist: PackedFloat32Array, col: Color) -> void:
	m.tube(32, 4, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var r := _at(waist, ang) + (0.014 if t > 0.05 and t < 0.95 else 0.004)
		return [Vector3(cos(ang) * r, lerpf(1.01, 1.06, t), sin(ang) * r), col, "spine_01"])


static func _pouches(m: _Made, chest: PackedFloat32Array, count: int) -> void:
	for i in count:
		var ang := PI * 0.5 + (i - (count - 1) * 0.5) * 0.56
		var r := _at(chest, ang) + 0.02
		var b := Basis(Vector3.UP, PI * 0.5 - ang)
		var at := Vector3(cos(ang) * r, 1.17, sin(ang) * r)
		m.box(Transform3D(b, at), Vector3(0.056, 0.088, 0.034), POUCH, "spine_02")
		m.box(Transform3D(b, at + Vector3(0, 0.03, 0) + b.z * 0.004), Vector3(0.06, 0.036, 0.037), POUCH * 0.85, "spine_02")
	# the strap that carries them
	m.tube(32, 3, func(u: float, t: float) -> Array:
		var a := u * TAU
		var r := _at(chest, a) + 0.008
		return [Vector3(cos(a) * r, lerpf(1.155, 1.195, t), sin(a) * r), POUCH * 0.8, "spine_02"])


const HEAD_C := Vector3(0.0, 1.69, -0.012)

## A scarf wound round the head: turns that cross at the brow, a soft
## crown, and the loose end hanging behind.
static func _headscarf(m: _Made, a_col: Color, b_col: Color, check := false) -> void:
	var weave := func(u: float, t: float, shade: float) -> Color:
		var c := a_col if int(u * 44.0) % 3 != 0 or int(t * 11.0) % 3 != 0 else a_col.lerp(b_col, 0.75)
		if check:
			c = a_col if (int(u * 44.0) + int(t * 11.0)) % 2 == 0 else b_col
		return c * shade
	m.tube(44, 12, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var tilt := 0.018 * sin(ang)          # higher at the brow, lower behind
		var y := HEAD_C.y + lerpf(-0.006, 0.1, t) + tilt
		var wrap := absf(fposmod(t * 2.5 + sin(ang + 0.6) * 0.3, 1.0) - 0.5) * 2.0
		var rx := 0.087 + 0.025 * sin(clampf(t, 0.0, 1.0) * PI) - 0.012 * t
		var rz := 0.107 + 0.024 * sin(clampf(t, 0.0, 1.0) * PI) - 0.018 * t
		var k := 0.012 * (1.0 - wrap)
		return [Vector3(cos(ang) * (rx + k), y, HEAD_C.z + sin(ang) * (rz + k)), weave.call(u, t, lerpf(1.0, 0.72, wrap * wrap)), "Head"])
	# the crown inside the turns
	m.tube(24, 5, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var s := cos(t * PI * 0.5)
		return [Vector3(cos(ang) * 0.085 * s, HEAD_C.y + 0.08 + 0.036 * sin(t * PI * 0.5) + 0.016 * sin(ang), HEAD_C.z + sin(ang) * 0.098 * s),
			weave.call(u, t, 0.9), "Head"])
	# the loose end
	m.strip(9, func(t: float, s: float) -> Array:
		var w := lerpf(0.022, 0.05, t)
		return [Vector3(0.03 + s * w, lerpf(HEAD_C.y + 0.02, 1.47, t), -0.118 - 0.03 * sin(t * PI) - 0.02 * t),
			weave.call(s * 0.1 + 0.5, t, 0.88 + 0.1 * s), "Head" if t < 0.6 else "neck_01"])


## A soft field cap with a short peak.
static func _cap(m: _Made, col: Color) -> void:
	m.tube(28, 8, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var up := minf(t * 1.6, 1.0)
		var inn := 1.0 if t < 0.62 else cos((t - 0.62) / 0.38 * PI * 0.5)
		var rx := (0.088 + 0.006 * up) * inn
		var rz := (0.108 + 0.004 * up) * inn
		return [Vector3(cos(ang) * rx, HEAD_C.y + 0.018 + 0.075 * up + (0.012 if t > 0.62 else 0.0), HEAD_C.z + sin(ang) * rz),
			col * (0.8 if t < 0.14 else 1.0), "Head"])
	m.strip(6, func(t: float, s: float) -> Array:
		var a := PI * 0.5 + s * 0.75
		var r := lerpf(0.105, 0.165, t) * lerpf(1.0, 0.94, absf(s))
		return [Vector3(cos(a) * r * 0.86, HEAD_C.y + 0.022 - 0.022 * t, HEAD_C.z + sin(a) * r), col * 0.85, "Head"], 9)


## A scarf round the neck, loose over the collar.
static func _neck_scarf(m: _Made, col: Color) -> void:
	m.tube(28, 7, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var front := maxf(sin(ang), 0.0)
		var y := lerpf(1.44, 1.545, t) - 0.045 * front * (1.0 - t)
		var r := 0.082 + 0.02 * sin(t * PI) + 0.018 * front * (1.0 - t) + 0.006 * sin(ang * 6.0 + t * 7.0)
		return [Vector3(cos(ang) * r, y, -0.03 + sin(ang) * r), col * (0.82 + 0.2 * absf(sin(t * 8.0 + ang))), "neck_01" if t > 0.4 else "spine_03"])


## Collects made pieces, each vertex tied to one bone, into a skinned mesh.
class _Made:
	const BONES := ["Head", "neck_01", "spine_03", "spine_02", "spine_01", "pelvis"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var b := PackedInt32Array()
	var idx := PackedInt32Array()
	var sk: Skeleton3D

	func _init(s: Skeleton3D) -> void:
		sk = s

	func _add(e: Array) -> void:
		v.append(e[0])
		var col: Color = e[1]
		c.append(Color(col.r, col.g, col.b, 1.0))
		b.append(BONES.find(e[2]))

	## A closed band: f(u 0..1 round, t 0..1 up) -> [position, colour, bone].
	func tube(round_n: int, rows: int, f: Callable) -> void:
		grid(round_n + 1, rows, func(i: int, j: int) -> Array:
			return f.call(fposmod(float(i) / round_n, 1.0), float(j) / (rows - 1)), true)

	## An open strip seen from both sides: f(t 0..1 along, s -1..1 across).
	func strip(rows: int, f: Callable, across := 3) -> void:
		for flip in [false, true]:
			grid(across, rows, func(i: int, j: int) -> Array:
				return f.call(float(j) / (rows - 1), (float(i) / (across - 1) * 2.0 - 1.0) * (-1.0 if flip else 1.0)), false)

	func grid(w: int, h: int, f: Callable, closed: bool) -> void:
		var base := v.size()
		for j in h:
			for i in w:
				_add(f.call(i, j))
		var nn := PackedVector3Array()
		nn.resize(w * h)
		for j in h - 1:
			for i in w - 1:
				var q := [base + j * w + i, base + j * w + i + 1, base + (j + 1) * w + i, base + (j + 1) * w + i + 1]
				for tri: Array in [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]:
					idx.append_array(tri)
					var fn := (v[tri[2]] - v[tri[0]]).cross(v[tri[1]] - v[tri[0]])
					for k: int in tri:
						nn[k - base] += fn
		if closed:      # one normal across the seam
			for j in h:
				var s := nn[j * w] + nn[j * w + w - 1]
				nn[j * w] = s
				nn[j * w + w - 1] = s
		for k in nn.size():
			n.append(nn[k].normalized() if nn[k].length_squared() > 0.0 else Vector3.UP)

	func box(xf: Transform3D, size: Vector3, col: Color, bone: String) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		var a := bm.get_mesh_arrays()
		var base := v.size()
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			_add([xf * (a[Mesh.ARRAY_VERTEX][i] as Vector3), col, bone])
			n.append(xf.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3))
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + i)

	func finish() -> MeshInstance3D:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		# a plain spot of the normal map: these folds are real geometry
		var uv := PackedVector2Array()
		uv.resize(v.size())
		a[Mesh.ARRAY_TEX_UV] = uv
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in v.size():
			bones.append_array([b[i], 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = idx
		var mi := MeshInstance3D.new()
		mi.name = "FieldClothes"
		FieldClothes._set_mesh(mi, a)
		var skin := Skin.new()
		for bone: String in BONES:
			skin.add_named_bind(bone, sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse())
		mi.skin = skin
		mi.skeleton = NodePath("..")
		return mi
