class_name RojanYards
extends RefCounted
## What stands outside a village's houses: split wood stacked along a wall, a
## chopping block, a stone water trough, sacks, baskets and hand tools leaning by
## the wall. Plain farm things (docs/CULTURE_REVIEW.md: not reviewed). One mesh
## for the village, two draws; the stacks and troughs are solid and join the
## village's colliders. Seeded, so every co-op player sees the same yards.

const BARK := Color("42362b")
const CUT := Color("7c6242")
const STONE := Color("57524a")
const WATER := Color("1c2422")
const JUTE := Color("66563c")
const WICKER := Color("5e472c")
const IRON := Color("343331")
const HANDLE := Color("5a4630")
const ROOM := 0.95             ## metres kept free for walking past a thing

var v: RojanVillage
var things: Array = []         ## [kind, centre (map), half size, turn], for the checks
var _wares: RojanWares
var _rng := RandomNumberGenerator.new()
var _name := ""


func _init(village: RojanVillage, name: String) -> void:
	v = village
	_name = name
	_rng.seed = hash([v.at, "yards"])
	_wares = RojanWares.new(_rng.seed)


## Finds the walls with room beside them and puts things there.
func lay(solids: Array) -> void:
	# a village's yards are drawn in one go: a big place has things by fewer
	# of its walls, not more to draw (F115)
	var many := v.s.buildings.filter(func(b: Node3D) -> bool: return Vector2(b.position.x, b.position.z).distance_to(v.at) <= v.edge).size()
	var chance := 0.72 if many < 27 or not v.shares() else 0.72 * 25.0 / many
	for hs in v.s.buildings:
		if Vector2(hs.position.x, hs.position.z).distance_to(v.at) > v.edge or not hs.has_meta("size") \
				or hs.get_meta("kind", "") == "ruin":
			continue
		var size: Vector3 = hs.get_meta("size")
		# along the right side, and along the back: [middle, out of the wall]
		var walls: Array = [[Vector3(size.x * 0.5, 0, size.y * 0.12), Vector3.RIGHT, size.y], [Vector3(-size.x * 0.12, 0, -size.y * 0.5), Vector3.FORWARD, size.x]]
		if not hs.has_meta("stair"):
			walls.append([Vector3(-size.x * 0.5, 0, 0), Vector3.LEFT, size.y])
		var kinds := ["stack", "trough", "sacks", "tools"]
		for w: Array in walls:
			if _rng.randf() > chance:
				continue
			var kind: String = kinds[_rng.randi() % kinds.size()]
			if kind != "stack" and not things.any(func(t: Array) -> bool: return t[0] == "stack"):
				kind = "stack"
			_place(kind, hs, w[0], w[1], minf(float(w[2]) * 0.6, 2.4), solids)


func _place(kind: String, hs: Node3D, mid: Vector3, out: Vector3, long: float, solids: Array) -> void:
	var half := Vector2(long * 0.5, 0.25)
	match kind:
		"trough":
			half = Vector2(0.65, 0.27)
		"sacks":
			half = Vector2(0.6, 0.25)
		"tools":
			half = Vector2(0.5, 0.2)
	var c := hs.transform * (mid + out * (half.y + 0.08))
	var o := hs.transform.basis * out
	var p := Vector2(c.x, c.z)
	var d := Vector2(o.x, o.z).normalized()
	if not _free(p, d, half, hs):
		return
	# along the wall, x runs to the right of whoever faces it from outside
	var turn := atan2(d.x, d.y)
	var y := v.s.terrain.height(p.x, p.y)
	var at := Transform3D(Basis(Vector3.UP, turn), Vector3(p.x - v.at.x, y, p.y - v.at.y))
	things.append([kind, p, half, turn])
	match kind:
		"stack":
			_stack(at, half.x * 2.0, _rng.randf_range(0.75, 1.05))
			solids.append([at * Vector3(0, 0.45, 0), Vector3(half.x * 2.0, 0.95, 0.5), turn])
			if _rng.randf() < 0.6:
				_block(at * Transform3D(Basis.IDENTITY, Vector3(half.x * 0.4, 0, 0.72)))
		"trough":
			_trough(at)
			solids.append([at * Vector3(0, 0.22, 0), Vector3(1.3, 0.5, 0.54), turn])
		"sacks":
			_sacks(at)
		"tools":
			_tools(at)


## Clear of the other houses, the lanes and paths, the doors' ways and the
## soldiers' posts, with room to walk past.
func _free(p: Vector2, d: Vector2, half: Vector2, own: Node3D) -> bool:
	var side := d.orthogonal()
	if v.off_lane(p) < RojanVillage.LANE * 0.5 + 0.6 or RojanTrails.distance(p) < 2.0 or v.s.terrain.road_distance(p) < 5.5 \
			or not v._off_posts(p, 2.0) or p.distance_to(v.at) < v.square:
		return false
	if absf(v.s.terrain.height(p.x, p.y) - own.position.y) > 0.45:
		return false
	for q: Array in v.plots:
		if p.distance_to(q[0]) < RojanVillage.ORCHARD.x * 0.62:
			return false
	for hs in v.s.buildings:
		if hs == own or not hs.has_meta("size") or hs.position.distance_to(Vector3(p.x, hs.position.y, p.y)) > 14.0:
			continue
		var size: Vector3 = hs.get_meta("size")
		# a yard reaches four metres out before its house
		var front := 4.6 if hs.has_meta("gate") else 1.6
		for k: Vector2 in [p, p + d * (half.y + ROOM), p + d * half.y + side * half.x, p + d * half.y - side * half.x]:
			var l := hs.transform.affine_inverse() * Vector3(k.x, hs.position.y, k.y)
			if absf(l.x) < size.x * 0.5 + 1.0 and l.z > -size.y * 0.5 - 0.3 and l.z < size.y * 0.5 + front:
				return false
	return true


func node() -> Node3D:
	var mi := _wares.node("Yards_%s" % _name)
	mi.position = Vector3(v.at.x, 0.0, v.at.y)
	mi.set_meta("things", things)
	return mi


## Split logs laid end-on, in rows a little uneven at the top.
func _stack(at: Transform3D, long: float, high: float) -> void:
	const R := 0.082
	_wares.slab(at * Vector3(0, high * 0.45, -0.03), Vector3(long - 0.1, high * 0.84, 0.36), at.basis.get_euler().y, BARK.darkened(0.45))
	var across := int(long / (R * 2.05))
	var rows := int(high / (R * 1.8))
	for k in rows:
		for i in across:
			if k == rows - 1 and _rng.randf() < 0.3:
				continue
			var x := (i + 0.5 + 0.5 * (k % 2)) * R * 2.05 - long * 0.5
			if x > long * 0.5 - R * 0.6:
				continue
			var r := R * _rng.randf_range(0.8, 1.06)
			var z := _rng.randf_range(0.19, 0.25)
			_log(at, Vector3(x, R + k * R * 1.78, 0.0), r, z)


## One log lying across the stack, its cut end to the front.
func _log(at: Transform3D, c: Vector3, r: float, reach: float) -> void:
	const N := 7
	var spin := _rng.randf() * TAU
	var bark := BARK * _rng.randf_range(0.75, 1.2)
	var cut := CUT * _rng.randf_range(0.7, 1.1)
	var front := at * (c + Vector3(0, 0, reach))
	for i in N:
		var u := Vector3(cos(spin + TAU * i / N), sin(spin + TAU * i / N), 0) * r
		var w := Vector3(cos(spin + TAU * (i + 1) / N), sin(spin + TAU * (i + 1) / N), 0) * r
		var a := at * (c + u + Vector3(0, 0, reach))
		var b := at * (c + w + Vector3(0, 0, reach))
		_wares._tri(front, b, a, cut)
		_wares._tri(a, b, at * (c + w), bark)
		_wares._tri(a, at * (c + w), at * (c + u), bark)


## A chopping block with an axe left in it, and chips round it.
func _block(at: Transform3D) -> void:
	_wares.turned(at.origin + Vector3.DOWN * 0.05, [[0.2, 0.0], [0.19, 0.42]], BARK, 9)
	_wares.turned(at.origin + Vector3.UP * 0.37, [[0.19, 0.0], [0.0, 0.005]], CUT, 9)
	_wares._bar(at * Vector3(0.02, 0.40, 0.0), at * Vector3(0.42, 0.78, 0.06), 0.014, HANDLE)
	_wares.slab(at * Vector3(0.03, 0.43, 0.0), Vector3(0.16, 0.12, 0.025), at.basis.get_euler().y, IRON)


func _trough(at: Transform3D) -> void:
	var turn := at.basis.get_euler().y
	_wares.slab(at * Vector3(0, 0.05, 0), Vector3(1.3, 0.3, 0.54), turn, STONE.darkened(0.15))
	for e: Array in [[Vector3(0, 0.3, 0.22), Vector3(1.3, 0.24, 0.1)], [Vector3(0, 0.3, -0.22), Vector3(1.3, 0.24, 0.1)], [Vector3(0.6, 0.3, 0), Vector3(0.1, 0.24, 0.36)], [Vector3(-0.6, 0.3, 0), Vector3(0.1, 0.24, 0.36)]]:
		_wares.slab(at * (e[0] as Vector3), e[1], turn, STONE * _rng.randf_range(0.9, 1.08))
	_wares.slab(at * Vector3(0, 0.31, 0), Vector3(1.1, 0.02, 0.34), turn, WATER)
	_wares.bucket(at * Vector3(0.9, 0.0, 0.05))


func _sacks(at: Transform3D) -> void:
	for i in 3:
		var x := (i - 1) * 0.38 + _rng.randf_range(-0.03, 0.03)
		var t := _rng.randf_range(0.82, 1.1)
		# full below, drawn in and tied at the neck
		_wares.turned(at * Vector3(x, 0.0, _rng.randf_range(-0.03, 0.05)), [[0.14, 0.0], [0.195, 0.07 * t], [0.2, 0.2 * t], [0.17, 0.36 * t],
			[0.09, 0.45 * t], [0.045, 0.48 * t], [0.085, 0.56 * t], [0.0, 0.53 * t]], JUTE * _rng.randf_range(0.7, 1.0), 9)
	_wares.turned(at * Vector3(0.1, 0.0, 0.42), [[0.15, 0.0], [0.21, 0.2], [0.19, 0.2], [0.14, 0.06], [0.0, 0.06]], WICKER, 11)


## A hoe, a rake and a broom leaning on the wall.
func _tools(at: Transform3D) -> void:
	for i in 3:
		var x := (i - 1) * 0.3
		var foot := at * Vector3(x + _rng.randf_range(-0.05, 0.05), 0.0, 0.16)
		var head := at * Vector3(x, 1.45 + _rng.randf_range(-0.1, 0.12), -0.2)
		_wares._bar(foot, head, 0.016, HANDLE * _rng.randf_range(0.8, 1.1))
		var turn := at.basis.get_euler().y
		match i:
			0:
				_wares.slab(head + Vector3.DOWN * 0.03, Vector3(0.17, 0.12, 0.02), turn, IRON)
			1:
				_wares.slab(head, Vector3(0.36, 0.035, 0.035), turn, HANDLE)
				for k in 6:
					_wares.slab(head + at.basis * Vector3((k - 2.5) * 0.06, -0.05, 0.02), Vector3(0.012, 0.09, 0.012), turn, IRON)
			2:
				_wares.turned(foot, [[0.13, 0.0], [0.05, 0.32], [0.0, 0.34]], WICKER, 8)
