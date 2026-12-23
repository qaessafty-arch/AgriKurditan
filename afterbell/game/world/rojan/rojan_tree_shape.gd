class_name RojanTreeShape
extends RefCounted
## The shape of every Rojan tree, built in code: a trunk that forks into
## limbs, limbs that fork into branches, and leaf sprays that grow from the
## branches, with sky between them (the crowns were a few round balls of
## leaves before, 2026-12-22).
##
## A tree has two meshes on one skeleton, so one can stand in for the other:
##  build(kind, v)  bark and leaves, under 400 triangles, for the woods;
##  fine_arrays(kind, v)   thin twigs and many small sprays, for the trees within
##                  a few steps (RojanNearTrees), drawn over the first's bark
##                  in place of its leaves.

## trunk: bare height; r: its radius; limbs: how many; wide / tall: half
## the crown's width and height; low: how far down the limbs start, as a
## share of the trunk; rise: how steeply limbs climb; forks: branches a
## limb; sprays: leaf cards of the light mesh; size: a spray's length (m).
const KINDS := {
	"oak": {"trunk": Vector2(1.5, 2.3), "r": Vector2(0.2, 0.28), "limbs": 5, "wide": 3.2, "tall": 2.7, "low": 0.8, "rise": 0.75, "forks": 3, "sprays": 92, "size": 1.65},
	"walnut": {"trunk": Vector2(3.0, 4.0), "r": Vector2(0.27, 0.35), "limbs": 5, "wide": 4.3, "tall": 4.1, "low": 0.75, "rise": 0.85, "forks": 3, "sprays": 92, "size": 2.3},
	"maple": {"trunk": Vector2(2.0, 2.8), "r": Vector2(0.17, 0.23), "limbs": 5, "wide": 2.7, "tall": 2.7, "low": 0.7, "rise": 0.8, "forks": 3, "sprays": 92, "size": 1.6},
	"pear": {"trunk": Vector2(1.1, 1.6), "r": Vector2(0.1, 0.14), "limbs": 4, "wide": 1.4, "tall": 2.0, "low": 0.7, "rise": 1.1, "forks": 2, "sprays": 72, "size": 1.05},
	"olive": {"trunk": Vector2(0.8, 1.2), "r": Vector2(0.22, 0.3), "limbs": 4, "wide": 2.1, "tall": 1.6, "low": 0.85, "rise": 0.7, "forks": 3, "sprays": 84, "size": 1.05},
	"poplar": {"trunk": Vector2(2.2, 3.0), "r": Vector2(0.16, 0.22), "limbs": 17, "wide": 1.0, "tall": 5.4, "low": 1.0, "rise": 2.6, "forks": 0, "sprays": 128, "size": 1.35, "leader": true},
	"sapling": {"trunk": Vector2(0.8, 1.2), "r": Vector2(0.04, 0.055), "limbs": 4, "wide": 0.75, "tall": 1.3, "low": 0.8, "rise": 1.2, "forks": 0, "sprays": 34, "size": 0.85, "leader": true},
	"bush": {"trunk": Vector2(0.05, 0.1), "r": Vector2(0.035, 0.05), "limbs": 7, "wide": 1.0, "tall": 0.8, "low": 1.0, "rise": 0.9, "forks": 1, "sprays": 72, "size": 0.62, "stems": true},
}
## The fine mesh: this many times the sprays, each this much of the size.
const FINE := 5.0
const FINE_SIZE := 0.6
const ROOTS := 6

## {limbs: [[a, b, ra, rb, sides]], forks: the same for the thinner
## branches off them, twigs: [[a, b]] (where leaves grow),
## mid: the crown's centre, half: its half size}.
static func skeleton(kind: String, v: int) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v, "shape"])
	var h := rng.randf_range(k.trunk.x, k.trunk.y)
	var r := rng.randf_range(k.r.x, k.r.y)
	var half := Vector3(k.wide * rng.randf_range(0.88, 1.12), k.tall * rng.randf_range(0.9, 1.12), k.wide * rng.randf_range(0.88, 1.12))
	var mid := Vector3(rng.randf_range(-0.12, 0.12) * k.wide, h + half.y * 0.86, rng.randf_range(-0.12, 0.12) * k.wide)
	if k.has("stems"):
		mid.y = half.y * 0.72
	var limbs: Array[Array] = []
	var twigs: Array[Array] = []
	var forks: Array[Array] = []
	var top := Vector3(mid.x * 0.4, h, mid.z * 0.4)
	if k.has("leader"):
		top = Vector3(mid.x * 0.6, mid.y + half.y * 0.82, mid.z * 0.6)
		twigs.append([top.lerp(Vector3(0, h, 0), 0.25), top + Vector3.UP * half.y * 0.1])
	var turn := rng.randf() * TAU
	for i in int(k.limbs):
		# round the trunk by the golden angle, no two limbs level
		var a := turn + i * 2.4 + rng.randf_range(-0.3, 0.3)
		var t := (i + 0.5) / float(k.limbs)
		var from := top * lerpf(k.low, 1.0, t)
		var out := Vector3(cos(a), 0, sin(a))
		if k.has("leader"):
			from = Vector3(0, h, 0).lerp(top, t * 0.92)
			var reach: float = sin(clampf(t * 0.85 + 0.15, 0.0, 1.0) * PI * 0.94) * 0.75 + 0.25
			var tip := from + (out * half.x * reach + Vector3.UP * float(k.rise) * half.x * reach * 0.8)
			limbs.append([from, tip, maxf(r * 0.32 * (1.0 - t * 0.6), 0.012), 0.008, 3])
			twigs.append([from.lerp(tip, 0.25), tip])
			continue
		if k.has("stems"):
			from = out * 0.08
		# where on the crown's edge this limb is heading; some reach further
		# limbs take turns: low and wide, middling, straight up
		var up: float = k.rise * [-0.25, 0.75, 2.6][i % 3] + rng.randf_range(-0.15, 0.3)
		var dir := (out + Vector3.UP * up).normalized()
		var far := rng.randf_range(0.82, 1.12)
		var bend := from.lerp(mid + dir * half * 0.42 * far, 0.62) + Vector3.DOWN * 0.1 * half.y
		var end := mid + dir * half * 0.8 * far
		var lr := r * rng.randf_range(0.5, 0.64)
		limbs.append([from, bend, lr, lr * 0.62, 5 if not k.has("stems") else 3])
		limbs.append([bend, end, lr * 0.62, lr * 0.16, 4 if not k.has("stems") else 3])
		twigs.append([bend.lerp(end, 0.1) if not k.has("stems") else from.lerp(bend, 0.25), end])
		for j in int(k.forks):
			var s := 1.0 if j % 2 == 0 else -1.0
			var b := rng.randf_range(0.0, 0.6)
			var start := bend.lerp(end, b)
			var way := (dir + out.cross(Vector3.UP) * s * rng.randf_range(0.7, 1.3) + Vector3.UP * rng.randf_range(-0.55, 0.75)).normalized()
			var tip := start.lerp(mid + way * half * rng.randf_range(0.82, 1.06), 0.86)
			forks.append([start, tip, lr * lerpf(0.5, 0.28, b), lr * 0.1, 3])
			twigs.append([start.lerp(tip, 0.3), tip])
	return {"limbs": limbs, "forks": forks, "twigs": twigs, "mid": mid, "half": half, "top": top, "r": r, "leader": k.has("leader"), "stems": k.has("stems")}


## The light mesh: surface 0 bark, surface 1 leaves.
static func build(kind: String, v: int) -> ArrayMesh:
	var sk := skeleton(kind, v)
	var k: Dictionary = KINDS[kind]
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	if sk.leader:
		RojanTrees._limb(wood, Vector3.DOWN * 0.1, sk.top, sk.r * 1.15, sk.r * 0.12)
	elif not sk.stems:
		RojanTrees._trunk(wood, sk.top, sk.r, sk.r * 0.78)
	# a phone leaves the inner branches to the near mesh: past that they
	# cannot be made out, and they are a quarter of the triangles
	var phone: bool = Settings.phone_value(true, not Settings.quality_at_least("medium"))
	for l: Array in sk.limbs + ([] if phone else sk.forks):
		RojanTrees._limb(wood, l[0], l[1], l[2], l[3], mini(l[4], 3 if phone else 9))
	wood.generate_tangents()
	var mesh := ArrayMesh.new()
	wood.commit(mesh)
	mesh.surface_set_material(0, RojanTrees.bark_material())
	# and has fewer, larger sprays for about the same cover
	var n := int(k.sprays * (0.7 if phone else 1.0))
	_leaves(sk, kind, v, n, float(k.size) * (1.18 if phone else 1.0)).commit(mesh)
	mesh.surface_set_material(1, RojanLeaves.near_material())
	return mesh


## The near mesh as arrays: thin twigs, then many small sprays. No scene and
## no renderer, so it can run on a worker thread.
static func fine_arrays(kind: String, v: int) -> Array[Array]:
	var sk := skeleton(kind, v)
	var k: Dictionary = KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v, "twigs"])
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: Vector3 = sk.half
	if Settings.phone_value(true, not Settings.quality_at_least("medium")):
		for l: Array in sk.forks:
			RojanTrees._limb(wood, l[0], l[1], l[2], l[3], 3)
	for t: Array in sk.twigs:
		for i in 4:
			var from: Vector3 = (t[0] as Vector3).lerp(t[1], rng.randf_range(0.0, 0.85))
			var way: Vector3 = ((t[1] as Vector3) - t[0]).normalized() + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.9), rng.randf_range(-1, 1)) * 0.9
			RojanTrees._limb(wood, from, from + way.normalized() * half.x * rng.randf_range(0.16, 0.3), 0.004 * half.x + 0.003, 0.002, 3)
	_roots(wood, sk, kind, v)
	wood.generate_tangents()
	return [wood.commit_to_arrays(), _leaves(sk, kind, v, int(k.sprays * FINE), float(k.size) * FINE_SIZE, 0.6).commit_to_arrays()]


## Roots that swell out of the trunk's foot and go down into the ground, close
## in and steep: further out they stood in the air on the downhill side.
static func _roots(st: SurfaceTool, sk: Dictionary, kind: String, v: int) -> void:
	var r: float = sk.r
	if sk.stems or r < 0.08:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v, "roots"])   # its own, so no twig moves
	var turn := rng.randf() * TAU
	for i in ROOTS:
		var a := turn + TAU * (i + rng.randf_range(-0.28, 0.28)) / ROOTS
		var out := Vector3(cos(a), 0, sin(a))
		var bent := out.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
		var thick := r * rng.randf_range(0.42, 0.62)
		var from := out * r * 0.62 + Vector3.UP * r * rng.randf_range(1.9, 3.2)
		var knee := out * r * rng.randf_range(1.35, 1.7) + Vector3.UP * r * 0.2
		var tip := knee + bent * r * rng.randf_range(0.7, 1.3) + Vector3.DOWN * r * 2.6
		# one tube bent at the knee, in the bark of the trunk behind it
		var across := out.cross(Vector3.UP)
		var ring := func(at: Vector3, r2: float, k: int) -> Array:
			var t := TAU * k / 6.0
			var n := across * cos(t) + (out + Vector3.UP * 0.5).normalized() * sin(t)
			var p := at + n * r2
			return [p, n, Vector2(fposmod(-atan2(out.z, out.x) / TAU, 1.0) + cos(t) * r2 / r * 0.16, (p.y + 0.1) * 0.5)]
		for part: Array in [[from, thick * 0.45, knee, thick], [knee, thick, tip, thick * 0.6]]:
			for k in 6:
				var a0: Array = ring.call(part[0], part[1], k)
				var a1: Array = ring.call(part[0], part[1], k + 1)
				var b0: Array = ring.call(part[2], part[3], k)
				var b1: Array = ring.call(part[2], part[3], k + 1)
				for c: Array in [a0, a1, b0, a1, b1, b0]:
					st.set_normal(c[1])
					st.set_uv(c[2])
					st.add_vertex(c[0])


## `n` leaf sprays of length `size`, shared out over the twigs by length.
static func _leaves(sk: Dictionary, kind: String, v: int, n: int, size: float, own := 0.4) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v, n])
	var col: Color = RojanForest.TINT[kind]
	var mid: Vector3 = sk.mid
	var half: Vector3 = sk.half
	var total := 0.0
	for t: Array in sk.twigs:
		total += (t[0] as Vector3).distance_to(t[1])
	var made := 0
	for ti in sk.twigs.size():
		var a: Vector3 = sk.twigs[ti][0]
		var b: Vector3 = sk.twigs[ti][1]
		var share := roundi(n * a.distance_to(b) / total) if ti < sk.twigs.size() - 1 else n - made
		share = mini(share, n - made)
		made += share
		var along := (b - a).normalized()
		for i in share:
			var at := a.lerp(b, sqrt(rng.randf()))
			if own > 0.5:   # small sprays sit on side twigs, not on one line
				at += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 1), rng.randf_range(-1, 1)) * size * 0.45
			var out := (at - mid) / half
			# sprays leave the branch sideways and out to the light, and
			# hang a little under their own weight
			var side := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1))
			var way := (along * 0.55 + side.normalized() * 0.9 + out.normalized() * 0.55 + Vector3.DOWN * 0.12).normalized()
			var long := size * rng.randf_range(0.72, 1.2)
			_card(st, at - way * long * 0.12, way, long, mid, half, rng, col, own)
	return st


## One spray: a card that starts at `at` and grows along `way`, lit partly
## as itself (`own`) and partly as a piece of the round crown.
static func _card(st: SurfaceTool, at: Vector3, way: Vector3, long: float, mid: Vector3, half: Vector3, rng: RandomNumberGenerator, col: Color, own: float) -> void:
	var face := way.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
	if face == Vector3.ZERO:
		face = way.cross(Vector3.RIGHT).normalized()
	var s := way.cross(face).normalized() * long * 0.5
	var centre := at + way * long * 0.5
	var out := (centre - mid) / half
	if face.dot(out + Vector3.UP * 0.5) < 0.0:
		face = -face
	# deep in the crown and under it there is less sky
	var dark := clampf(0.62 - out.length() * 0.5 - out.y * 0.22 + rng.randf_range(-0.14, 0.18), 0.0, 0.75)
	var cell := Vector2(rng.randi() % 2, rng.randi() % 2) * 0.5
	var flip := rng.randf() < 0.5
	var q := [at - s, at + s, at + s + way * long, at - s + way * long]
	var uv := [Vector2(0.004, 0.496), Vector2(0.496, 0.496), Vector2(0.496, 0.004), Vector2(0.004, 0.004)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = q[k]
		var ball := ((p - mid) / half + Vector3.UP * 0.3).normalized()
		st.set_normal((ball * (1.0 - own) + face * own).normalized())
		st.set_uv2(Vector2(dark, 0.0))
		st.set_color(col)
		st.set_uv(cell + (Vector2(0.5 - uv[k].x, uv[k].y) if flip else uv[k] as Vector2))
		st.add_vertex(p)
