class_name ClothShape
extends RefCounted
## What makes the men's clothes look worn and not cast (0.15.0zzb): the
## library's jackets have some nine hundred triangles, so their outline is
## rounded where it is a polygon; sash and trousers get folds of their own; and cloth is
## darker where it lies deep. Done once per part, on the shared arrays
## (RealMen), before a person is put together; people far off still draw the
## merged body's coarser copies.

const ROUND := ["Jacket", "Coat", "Sash", "Boots", "Cap"]
const BEND := 0.62                 ## how far an edge's middle goes out to the curve


static func shaped(part: String, a: Array) -> Array:
	if part in ROUND or (part.begins_with("Trousers") and Settings.quality_at_least("high")):
		a = rounder(a, fine())
	if part == "Sash" or part.begins_with("Trousers") or part.begins_with("Fitted") or part in ["Slacks", "Jacket", "Coat"]:
		_fold(part, a)
	return a


## How little an edge may stand off its curve before it is cut in two, metres.
static func fine() -> float:
	return 0.0006 if Settings.quality_at_least("high") else 0.0016


## The same surface with the edges that cut a corner off its curve split, the
## new corners lifted onto the curve the old ones' normals make (Phong
## tessellation). What is flat stays as it was, so the cost goes where the
## outline needs it. Corners at one place share one normal for this, so no
## seam opens; at a hard edge there is no lift.
## `edges`: filled with each edge split (its two corners) -> the corner made there.
static func rounder(a: Array, least: float, edges: Variant = null) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var col: Variant = a[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var shared := _shared_normals(v, n)
	v = v.duplicate()
	n = n.duplicate()
	t = t.duplicate()
	uv = uv.duplicate()
	bones = bones.duplicate()
	weights = weights.duplicate()
	var cols := (col as PackedColorArray).duplicate() if col != null else PackedColorArray()
	var made := {}
	var out := PackedInt32Array()
	for f in range(0, idx.size(), 3):
		var mid: Array[int] = [-1, -1, -1]
		for k in 3:
			var i := idx[f + k]
			var j := idx[f + (k + 1) % 3]
			var key := Vector2i(mini(i, j), maxi(i, j))
			if not made.has(key):
				var ni: Vector4 = shared[_place(v[i])]
				var nj: Vector4 = shared[_place(v[j])]
				var m := (v[i] + v[j]) * 0.5
				var pi := m - Vector3(ni.x, ni.y, ni.z) * (m - v[i]).dot(Vector3(ni.x, ni.y, ni.z))
				var pj := m - Vector3(nj.x, nj.y, nj.z) * (m - v[j]).dot(Vector3(nj.x, nj.y, nj.z))
				var to := m.lerp((pi + pj) * 0.5, BEND * minf(ni.w, nj.w))
				# decided by place alone, so both sides of a seam decide the same
				if to.distance_to(m) < least:
					made[key] = -1
				else:
					made[key] = v.size()
					v.append(to)
					n.append((n[i] + n[j]).normalized())
					var tan := Vector3(t[i * 4] + t[j * 4], t[i * 4 + 1] + t[j * 4 + 1], t[i * 4 + 2] + t[j * 4 + 2]).normalized()
					t.append_array([tan.x, tan.y, tan.z, t[i * 4 + 3]])
					uv.append((uv[i] + uv[j]) * 0.5)
					if col != null:
						cols.append(cols[i].lerp(cols[j], 0.5))
					_blend(bones, weights, i, j)
			mid[k] = made[key]
		_cut(out, [idx[f], idx[f + 1], idx[f + 2]], mid)
	if edges != null:
		for e: Vector2i in made:
			if made[e] >= 0:
				edges[e] = made[e]
	var r := a.duplicate()
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_NORMAL] = n
	r[Mesh.ARRAY_TANGENT] = t
	r[Mesh.ARRAY_TEX_UV] = uv
	r[Mesh.ARRAY_BONES] = bones
	r[Mesh.ARRAY_WEIGHTS] = weights
	r[Mesh.ARRAY_INDEX] = out
	if col != null:
		r[Mesh.ARRAY_COLOR] = cols
	return r


## A triangle `c` with some of its edges split at `mid` (-1: not split).
static func _cut(out: PackedInt32Array, c: Array[int], mid: Array[int]) -> void:
	var n := mid.count(-1)
	if n == 3:
		out.append_array(c)
	elif n == 0:
		out.append_array([c[0], mid[0], mid[2], mid[0], c[1], mid[1], mid[2], mid[1], c[2], mid[0], mid[1], mid[2]])
	else:
		# turned so that the odd edge is the first
		var k := mid.find(-1) if n == 1 else (0 if mid[0] >= 0 else (1 if mid[1] >= 0 else 2))
		var p := [c[k], c[(k + 1) % 3], c[(k + 2) % 3]]
		if n == 2:
			out.append_array([p[0], mid[k], p[2], mid[k], p[1], p[2]])
		else:
			var q := mid[(k + 1) % 3]
			var r := mid[(k + 2) % 3]
			out.append_array([p[0], p[1], q, p[0], q, r, r, q, p[2]])


## A head with its outline rounded, and the same things its face can do.
static func round_head(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var edges := {}
	var r := rounder(a, fine(), edges)
	var base: PackedVector3Array = r[Mesh.ARRAY_VERTEX]
	var old: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var shapes: Array[Array] = []
	for s: Array in m.surface_get_blend_shape_arrays(0):
		var v: PackedVector3Array = (s[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var n: PackedVector3Array = (s[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		var t: PackedFloat32Array = (s[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
		for e: Vector2i in edges:       # in the order their corners were made
			var at: int = edges[e]
			v.append(base[at] + ((v[e.x] - old[e.x]) + (v[e.y] - old[e.y])) * 0.5)
			n.append((n[e.x] + n[e.y]).normalized())
			for k in 3:
				t.append((t[e.x * 4 + k] + t[e.y * 4 + k]) * 0.5)
			t.append(t[e.x * 4 + 3])
		var one := []
		one.resize(3)
		one[Mesh.ARRAY_VERTEX] = v
		one[Mesh.ARRAY_NORMAL] = n
		one[Mesh.ARRAY_TANGENT] = t
		shapes.append(one)
	var out := ArrayMesh.new()
	out.blend_shape_mode = m.blend_shape_mode
	for i in m.get_blend_shape_count():
		out.add_blend_shape(m.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, shapes)
	return out


## The middle of an edge hangs by the four strongest bones of its two ends.
static func _blend(bones: PackedInt32Array, weights: PackedFloat32Array, i: int, j: int) -> void:
	var by := {}
	for c: int in [i, j]:
		for k in 4:
			if weights[c * 4 + k] > 0.0:
				by[bones[c * 4 + k]] = float(by.get(bones[c * 4 + k], 0.0)) + weights[c * 4 + k]
	var order := by.keys()
	order.sort_custom(func(p: int, q: int) -> bool: return by[p] > by[q] or (by[p] == by[q] and p < q))
	var all := 0.0
	for k in mini(4, order.size()):
		all += float(by[order[k]])
	for k in 4:
		bones.append(order[k] if k < order.size() else 0)
		weights.append(float(by[order[k]]) / all if k < order.size() else 0.0)


static func _place(p: Vector3) -> Vector3i:
	return Vector3i((p * 4000.0).round())


## place -> the mean normal there, and in w how smooth it is: 0 at a hard edge.
static func _shared_normals(v: PackedVector3Array, n: PackedVector3Array) -> Dictionary:
	var sum := {}
	for i in v.size():
		var key := _place(v[i])
		sum[key] = (sum.get(key, Vector3.ZERO) as Vector3) + n[i]
	var least := {}
	for i in v.size():
		var key := _place(v[i])
		least[key] = minf(least.get(key, 1.0), (sum[key] as Vector3).normalized().dot(n[i]))
	var out := {}
	for key: Vector3i in sum:
		var m := (sum[key] as Vector3).normalized()
		out[key] = Vector4(m.x, m.y, m.z, smoothstep(0.55, 0.85, least[key]))
	return out


## How far the cloth stands out from its even shape at p, metres. By place
## and not by corner, so a seam's two sides move together.
static func fold(part: String, p: Vector3) -> float:
	var turn := atan2(p.x, p.z)
	if part == "Sash":
		# wound round and round, each turn over the last, a little askew
		var wind := p.y * 210.0 + turn * 0.9 + sin(turn * 2.0 + 0.7) * 1.3 + sin(turn * 5.0) * 0.35
		return (absf(sin(wind)) - 0.55) * 0.0062 + sin(turn * 3.0 + p.y * 24.0) * 0.0040
	var side := 1.0 if p.x > 0.0 else -1.0
	if part.begins_with("Trousers") or part.begins_with("Fitted"):
		var leg := atan2(p.x - side * 0.115, p.z)
		var gathered := 1.0 - smoothstep(0.17, 0.50, p.y)      # it falls over itself above the boot
		var hang := smoothstep(0.92, 0.80, p.y)
		# long folds that fall from the sash, wander and die out one into another
		var way := leg + sin(p.y * 6.5 + side * 1.3) * 0.34
		var long := (1.0 - absf(sin(way * 3.5 + side))) * 0.9 + sin(way * 7.0 - p.y * 5.0) * 0.35 - 0.35
		# slack across the shin, a different heap on each leg
		var heap := p.y * 43.0 + sin(leg * 1.0 + side * 2.0) * 1.9 + sin(leg * 3.0) * 0.6
		var over := (1.0 - absf(sin(heap * 0.5))) * 1.3 - 0.45 + sin(p.y * 27.0 - leg * 2.0) * 0.35
		var knee := exp(-pow((p.y - 0.53) / 0.09, 2.0)) * smoothstep(-0.3, 0.5, cos(leg))
		return hang * (long * lerpf(0.017, 0.005, gathered) + over * (0.015 * gathered + 0.007 * knee) + 0.006 * gathered)
	if part == "Slacks":
		return sin(p.y * 46.0 + turn * 2.0) * 0.003 * (1.0 - smoothstep(0.2, 0.6, p.y))
	# a jacket: loose at the elbows, blousing over the belt
	var elbow := exp(-pow((absf(p.x) - 0.40) / 0.07, 2.0))
	var waist := (1.0 - smoothstep(1.02, 1.16, p.y)) * (1.0 - smoothstep(0.17, 0.21, absf(p.x)))
	return sin(absf(p.x) * 95.0 + p.y * 40.0 + side) * 0.0035 * elbow + (0.006 + sin(turn * 8.0 + p.y * 20.0) * 0.0045) * waist


static func _fold(part: String, a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var shared := _shared_normals(v, n)
	var out := v.duplicate()
	for i in v.size():
		var s: Vector4 = shared[_place(v[i])]
		out[i] = v[i] + Vector3(s.x, s.y, s.z) * fold(part, v[i]) * s.w
	# the light must know of the folds: turn each normal as its triangles turned
	var before := _faces(v, v, a[Mesh.ARRAY_INDEX])
	var after := _faces(v, out, a[Mesh.ARRAY_INDEX])
	var nn := n.duplicate()
	for i in v.size():
		var key := _place(v[i])
		nn[i] = (n[i] + (after[key] as Vector3) - (before[key] as Vector3)).normalized()
	a[Mesh.ARRAY_VERTEX] = out
	a[Mesh.ARRAY_NORMAL] = nn


## place (by the corners in `at`) -> the direction the triangles there face, with corners at `v`.
static func _faces(at: PackedVector3Array, v: PackedVector3Array, idx: PackedInt32Array) -> Dictionary:
	var out := {}
	for f in range(0, idx.size(), 3):
		var c := (v[idx[f + 2]] - v[idx[f]]).cross(v[idx[f + 1]] - v[idx[f]])
		for k in 3:
			var key := _place(at[idx[f + k]])
			out[key] = (out.get(key, Vector3.ZERO) as Vector3) + c
	for key: Vector3i in out:
		out[key] = (out[key] as Vector3).normalized()
	return out


## How much light reaches the cloth at p where the body itself is in the
## way, 0..1: under the arms, below the sash, between the legs, in a fold.
static func shade(part: String, p: Vector3) -> float:
	var s := 1.0
	if part.begins_with("Trousers") or part.begins_with("Fitted") or part == "Slacks":
		s *= lerpf(0.62, 1.0, smoothstep(0.0, 0.10, 0.925 - p.y))
		s *= lerpf(0.66, 1.0, smoothstep(0.01, 0.10, absf(p.x)))
		s *= lerpf(0.80, 1.0, smoothstep(0.16, 0.26, p.y))
	elif part == "Sash":
		s *= lerpf(0.72, 1.0, smoothstep(0.905, 0.945, p.y)) * lerpf(0.80, 1.0, smoothstep(0.0, 0.035, 1.105 - p.y))
	elif part in ["Jacket", "Coat"]:
		s *= lerpf(0.70, 1.0, smoothstep(1.0, 1.10, p.y))
		# the side under the arm, and the arm's own underside
		s *= lerpf(0.72, 1.0, clampf(absf(absf(p.x) - 0.185) / 0.06, 0.0, 1.0)) if p.y < 1.42 and p.y > 1.1 else 1.0
	if part != "Boots":
		s *= clampf(1.0 + fold(part, p) * (30.0 if part in ["Sash", "Jacket", "Coat"] else 9.0), 0.7, 1.1)
	return s
