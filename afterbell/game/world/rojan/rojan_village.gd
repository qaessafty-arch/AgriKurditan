class_name RojanVillage
extends RefCounted
## Lays out a lived-in village: houses in rings round the square with lanes
## between them, then what a village lives from round it: walled orchards
## and gardens, a belt of poplars, washing on the line. RojanSettlements
## builds the houses; this decides where they stand and dresses the ground.
## Everything is seeded by the settlement's rng, so every co-op player has
## the same village.

const LANE := 5.0            ## width of a lane out from the square
const RING := 13.6           ## from one ring of houses to the next
const ORCHARD := Vector2(19.0, 15.0)
const WALL_H := 0.85
const TREES_NEAR := 260.0    ## planted trees are drawn in full to here
const TREES_FAR := 900.0
const CLOTHS := ["8d3b32", "c9bda2", "4f5f73", "a98a4b", "6d7355", "d5cdbb"]

static var _tree_meshes := {}
static var _cloth: StandardMaterial3D
static var _linen: StandardMaterial3D

var s: RojanSettlements
var rng: RandomNumberGenerator
var at: Vector2
var square: float
var lanes := PackedFloat32Array()   ## the lanes' angles
var edge := 0.0                     ## how far out the houses reach
var plots: Array = []               ## [centre, radius] of orchards and gardens
var _planted := {}                  ## tree kind -> [Array of Transform3D]
var style := {}             ## the community's way of building (RojanRegions)
var like := ""              ## whose shapes its houses share (RojanHousePool)
var share_from := 1 << 20   ## from this house on they share them; the first country's do not
var field_side := NAN       ## the angle its crops lie at (RojanFields); NAN: it has none
var keep: Array = []        ## [centre, radius] no house stands in


func _init(settlements: RojanSettlements, centre: Vector2, square_radius: float) -> void:
	s = settlements
	rng = settlements._rng
	at = centre
	square = square_radius
	edge = square_radius
	# a road that comes in is the first lane; the others share the circle
	var first := rng.randf() * TAU
	for seg: Array in s.terrain._road_segments:
		for i in 2:
			if (seg[i] as Vector2).distance_to(at) < 2.0:
				first = ((seg[1 - i] as Vector2) - at).angle()
	var n := 4 if square > 8.0 else 3
	for i in n:
		lanes.append(first + TAU * i / n + (rng.randf_range(-0.25, 0.25) if i > 0 else 0.0))


## Turns the lane nearest to `target` straight at it, so a way that comes
## down from there (the citadel's stones) runs into a lane, not a house.
func lane_to(target: Vector2) -> void:
	var a := (target - at).angle()
	var best := 1
	for i in range(1, lanes.size()):
		if absf(wrapf(lanes[i] - a, -PI, PI)) < absf(wrapf(lanes[best] - a, -PI, PI)):
			best = i
	lanes[best] = lanes[0] + fposmod(a - lanes[0], TAU)


## How far p is from the middle of the nearest lane, drawn on past the
## last house.
func off_lane(p: Vector2) -> float:
	var out := INF
	for l in lanes:
		out = minf(out, p.distance_to(Geometry2D.get_closest_point_to_segment(p, at, at + Vector2.from_angle(l) * 200.0)))
	return out


## Houses in rings, doors to the square, until `count` stand.
func houses(count: int, wide: Vector2, deep: Vector2, high: Vector2, life: float) -> void:
	var made := 0
	for ring in 5:
		if made >= count or (share_from == 0 and ring > 1 and count - made < 3):
			break                # nobody builds alone beyond the last houses
		var r := square + 6.5 + ring * RING
		var a := lanes[0] + (LANE * 0.5) / r
		var end := lanes[0] + TAU - (LANE * 0.5) / r
		while a < end and made < count:
			var w := rng.randf_range(wide.x, wide.y)
			var d := rng.randf_range(deep.x, deep.y)
			var gap := rng.randf_range(0.7, 2.0)
			var one := {}
			if made >= share_from:
				one = s.pool.shape(like, wide.y > 7.5, rng.randi(), style)
				w = one.w
				d = one.d
			# the front is on the inner, tighter side of the ring
			var most := _bulge(ring)
			var half := (w * 0.5 + 0.9) / (r - most - d * 0.5)
			var mid := a + half
			if made >= share_from and ring > 1 and rng.randf() < 0.11 * ring:
				a = mid + half          # open ground here: a town grows as people build, not in a circle
				continue
			var out := r + (sin(mid * 2.0 + lanes[0]) * 0.6 + sin(mid * 3.0 + lanes[1]) * 0.4) * most
			var p := at + Vector2.from_angle(mid) * (out + rng.randf_range(-0.8, 0.8))
			var plan := RojanSettlements.plan_for(p, d)
			if style.has("yards"):
				# a community builds with yards or without them
				plan = "yard" if style.yards and ring > 0 else ("hall" if plan == "yard" else plan)
			if plan == "yard":
				if ring == 0:
					plan = "hall"        # a yard would stand in the square
				else:
					half = (w * 0.5 + 1.5) / (r - most - d * 0.5 - 4.0)
					mid = a + half
					p = at + Vector2.from_angle(mid) * (out + 0.4)
			var step := _past_lane(a, half, r)
			if step > 0.0:
				a += step
				continue
			a = mid + half + gap / r
			if not _stands(p, maxf(w, d) * 0.6):
				continue
			var face := RojanSettlements._face(p, at) + rng.randf_range(-0.07, 0.07)
			var kind := "stone" if rng.randf() < float(style.get("stone", 0.6)) else "plaster"
			var hs := s.house(kind, p, face, w, d, rng.randf_range(high.x, high.y), plan, style, one)
			if rng.randf() < life:
				s._house_life(hs, w, d)
			edge = maxf(edge, out + d * 0.5)
			made += 1
			await LoadPacer.breathe()


## How far a ring of the settled land's places swells in and out: more and
## more outward, so that the lanes between the rings stay open.
func _bulge(ring: int) -> float:
	return 0.8 + ring * 1.7 if share_from == 0 else 0.0


## Whether some of its houses share shapes (RojanHousePool): the places of F115.
func shares() -> bool:
	return share_from < 100000


## How far to turn on when a house from angle a (half-width `half`) would
## stand in a lane; 0 when it does not.
func _past_lane(a: float, half: float, r: float) -> float:
	for l in lanes:
		var off := wrapf(l - (a + half), -PI, PI)
		var need := half + LANE * 0.5 / r
		if absf(off) < need - 0.0001:
			return off + need + 0.001
	return 0.0


## Off the road and the soldiers' posts, on ground a house can stand on.
## (The rings already keep houses off each other.)
func _stands(p: Vector2, r: float) -> bool:
	return s.terrain.road_distance(p) > r + 3.0 and s.terrain.river_distance(p) > 14.0 \
		and s.terrain.inside(p, 60.0) and s._slope(p) < 0.25 and _off_posts(p, r + 2.0) \
		and not keep.any(func(k: Array) -> bool: return p.distance_to(k[0]) < float(k[1]) + r)


func _off_posts(p: Vector2, r: float) -> bool:
	if s.forces:
		for so in s.forces.soldiers:
			if Vector2(so.post.x, so.post.z).distance_to(p) < r:
				return false
	return true


## Orchards and gardens in walled plots round the houses, poplars beyond
## the last house, a shade tree on the square, and the washing.
func surround(orchards: int, name: String) -> void:
	var walls := RojanBuilder.new()
	var solids: Array = []
	var start := rng.randf() * TAU
	for i in orchards * 8:
		if plots.size() >= orchards:
			break
		var a := start + i * 2.4
		var c := at + Vector2.from_angle(a) * (edge + ORCHARD.y * 0.5 + 5.0)
		if _plot_fits(c, a):
			_plot(c, a, plots.size() % 3 == 1, walls, solids)
	# poplars stand in short rows, as people plant them along ditches
	var r := edge + 4.0
	var steps := int(TAU * r / 4.2)
	for i in steps:
		var a := TAU * i / steps
		var p := at + Vector2.from_angle(a) * (r + rng.randf_range(-0.5, 0.5))
		if sin(a * 3.0 + start) < 0.1 or not _tree_fits(p, 3.0):
			continue
		_tree("poplar", p, rng.randf_range(0.6, 0.95))
	var shade := at + Vector2.from_angle(lanes[1] + 0.7) * square * 0.62
	if _tree_fits(shade, 1.5, false):
		_tree("walnut", shade, 0.62)
	var fields: RojanFields = null
	if not is_nan(field_side):
		fields = RojanFields.new(self)
		fields.lay(field_side, walls, solids)
	var yards := RojanYards.new(self, name)
	yards.lay(solids)
	_dress(walls, solids, name)
	s.add_child(yards.node())
	if fields:
		var crops := fields.grow()
		if name != "old_village":
			crops.name = "Fields_%s" % name
		s.add_child(crops)
	_washing(name)


func _plot_fits(c: Vector2, _a: float) -> bool:
	for q: Array in plots:
		if c.distance_to(q[0]) < ORCHARD.x + 3.0:
			return false
	return off_lane(c) > ORCHARD.x * 0.5 + 3.0 and RojanTrails.distance(c) > ORCHARD.x * 0.5 + 3.0 and s.terrain.road_distance(c) > ORCHARD.x * 0.5 + 6.0 and s.terrain.river_distance(c) > 24.0 \
		and s._slope(c) < 0.12 and s.is_free(c, ORCHARD.y * 0.36) and _off_posts(c, ORCHARD.x * 0.5 + 4.0)


func _tree_fits(p: Vector2, room: float, off_square := true) -> bool:
	if RojanTrails.distance(p) < 2.0 or s.terrain.road_distance(p) < 6.0 or s.terrain.river_distance(p) < 8.0 or not _off_posts(p, 2.5):
		return false
	if off_square and off_lane(p) < LANE * 0.5 + 1.0:
		return false
	for q: Array in plots:
		if p.distance_to(q[0]) < ORCHARD.x * 0.62:
			return false
	for k: Array in s.clear:
		if off_square and p.distance_to(k[0]) < float(k[1]) + room - 2.0:
			return false
	return true


## One plot: a dry-stone wall with a way in on the village side, and
## fruit trees or rows of low growth inside.
func _plot(c: Vector2, a: float, garden: bool, walls: RojanBuilder, solids: Array) -> void:
	plots.append([c, ORCHARD.x * 0.5])
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var hx := ORCHARD.x * 0.5
	var hy := ORCHARD.y * 0.5
	var corners := [c - side * hx - out * hy, c - side * 1.5 - out * hy, c + side * 1.5 - out * hy, c + side * hx - out * hy,
		c + side * hx + out * hy, c - side * hx + out * hy, c - side * hx - out * hy]
	for i in corners.size() - 1:
		if i != 1:      # the way in
			_wall(corners[i], corners[i + 1], walls, solids)
	if garden:
		for row in 5:
			for k in 9:
				var p := c + out * (row * 2.6 - 5.2) + side * (k * 1.8 - 7.2 + rng.randf_range(-0.2, 0.2))
				if rng.randf() < 0.9:
					_tree("bush", p, rng.randf_range(0.34, 0.5))
	else:
		var fruit := str(style.get("fruit", "pear"))
		for row in 3:
			for k in 4:
				var p := c + out * (row * 4.6 - 4.6) + side * (k * 4.5 - 6.75) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				if rng.randf() < 0.92:
					_tree(fruit, p, rng.randf_range(0.5, 0.72) * (0.62 if fruit == "walnut" else 1.0))


## A dry-stone wall from a to b, in short lengths that follow the ground.
func _wall(a: Vector2, b: Vector2, walls: RojanBuilder, solids: Array) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 2.4))
	var len := a.distance_to(b) / n
	var turn := -(b - a).angle()
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var top := WALL_H + rng.randf_range(-0.12, 0.12)
		var y := s.terrain.height(p.x, p.y)
		var q := Vector3(p.x - at.x, y + (top - 0.5) * 0.5, p.y - at.y)
		var size := Vector3(len + 0.12, top + 0.5, 0.5)
		walls.box("stone", q, size, turn)
		solids.append([q, size, turn])


func _tree(kind: String, p: Vector2, scale: float) -> void:
	if not _planted.has(kind):
		_planted[kind] = [[]]
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
	(_planted[kind][0] as Array).append(Transform3D(b, Vector3(p.x - at.x, s.terrain.height(p.x, p.y) - 0.1, p.y - at.y)))


## Puts the walls, the trees and their colliders in the scene.
func _dress(walls: RojanBuilder, solids: Array, name: String) -> void:
	var node := Node3D.new()
	node.name = "Green_%s" % name
	node.position = Vector3(at.x, 0, at.y)
	var body := StaticBody3D.new()
	if not solids.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "Walls"
		mi.mesh = walls.mesh()
		mi.visibility_range_end = 500.0
		node.add_child(mi)
		for spec: Array in solids:
			var shape := BoxShape3D.new()
			shape.size = spec[1]
			var own := body.create_shape_owner(body)
			body.shape_owner_add_shape(own, shape)
			body.shape_owner_set_transform(own, Transform3D(Basis(Vector3.UP, spec[2]), spec[0]))
	var trees_near: float = Settings.phone_value(80.0, TREES_NEAR)
	for kind: String in _planted:
		var list: Array = _planted[kind][0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tree_mesh(kind)
		mm.instance_count = list.size()
		for i in list.size():
			var xf: Transform3D = list[i]
			mm.set_instance_transform(i, xf)
			if kind != "bush":
				var own := body.create_shape_owner(body)
				body.shape_owner_add_shape(own, RojanTrees.trunk_shape(xf.basis.get_scale().x))
				body.shape_owner_set_transform(own, Transform3D(Basis.IDENTITY, xf.origin + Vector3(0, 1.5, 0)))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Planted_%s" % kind
		RojanNearTrees.source(mi, kind, 0, list)
		mi.multimesh = mm
		mi.visibility_range_end = trees_near
		if kind == "bush":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	var far := RojanForest.far_batch(_planted, TREES_FAR)
	if far:
		far.name = "Planted_far"
		far.visibility_range_begin = trees_near
		node.add_child(far)
	node.set_meta("trees", _planted)
	node.set_meta("plots", plots)
	node.add_child(body)
	s.add_child(node)


static func tree_mesh(kind: String) -> Mesh:
	if not _tree_meshes.has(kind):
		_tree_meshes[kind] = RojanTrees.tree_mesh(kind, 0)
	return _tree_meshes[kind]


## Washing on a line from some house walls to a post: plain dyed cloth and
## a flat-woven rug being aired. One mesh for the settlement.
func _washing(name: String) -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := RojanBuilder.new()
	var lines := 0
	for hs in s.buildings:
		var p := Vector2(hs.position.x, hs.position.z)
		if p.distance_to(at) > edge or not hs.has_meta("size") or hs.has_meta("gate") or rng.randf() > 0.4:
			continue
		var size: Vector3 = hs.get_meta("size")
		# along the front, clear of the door
		var door: Vector3 = hs.get_meta("door")
		var dirx := -1.0 if door.x > 0.0 else 1.0
		var a := Vector3(dirx * size.x * 0.5, 2.1, size.y * 0.5 + 0.25)
		var b := a + Vector3(-dirx * minf(3.0, size.x * 0.5), 0.0, 1.5)
		if absf(b.x - door.x) < 0.9:
			continue
		var base := Transform3D(Basis.IDENTITY, -Vector3(at.x, 0, at.y)) * hs.transform
		var wa := base * a
		var wb := base * b
		for e: Vector3 in [wa, wb]:
			var g := s.terrain.height(e.x + at.x, e.z + at.y)
			wood.box("wood", Vector3(e.x, (g + e.y) * 0.5, e.z), Vector3(0.08, e.y - g + 0.1, 0.08))
		var turn := -Vector2(wb.x - wa.x, wb.z - wa.z).angle()
		wood.box("wood", (wa + wb) * 0.5, Vector3(wa.distance_to(wb), 0.025, 0.025), turn)
		var t := 0.08
		while t < 0.85:
			var w := rng.randf_range(0.16, 0.27)
			_cloth_on(cloth, wa.lerp(wb, t), wa.lerp(wb, minf(t + w, 0.96)), rng.randf_range(0.55, 1.15), Color(CLOTHS[rng.randi() % CLOTHS.size()]))
			t += w + 0.03
		lines += 1
	if lines == 0:
		return
	cloth.generate_normals()
	var mesh := wood.mesh()
	cloth.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, washing_material())
	var mi := MeshInstance3D.new()
	mi.name = "Washing_%s" % name
	mi.mesh = mesh
	mi.position = Vector3(at.x, 0, at.y)
	mi.visibility_range_end = 160.0
	s.add_child(mi)


## One hanging cloth between a and b, `drop` long: gathered at its two pegs,
## sagging between them, its folds deeper towards the hem.
static func _cloth_on(st: SurfaceTool, a: Vector3, b: Vector3, drop: float, col: Color) -> void:
	const N := 16
	const M := 6
	var side := (b - a).cross(Vector3.UP).normalized()
	var wide := a.distance_to(b)
	var own := fposmod(a.x * 3.1 + a.z * 1.7, TAU)
	var at_ := func(i: int, j: int) -> Vector3:
		var u := float(i) / N
		var v := float(j) / M
		var peg := 1.0 - pow(absf(u * 2.0 - 1.0), 3.0)        # 0 at the pegs
		var down := drop * v + 0.035 * peg * (1.0 - v) + 0.018 * sin(u * 9.0 + own) * v
		var out := sin(u * 15.0 + own + v * 0.9) * 0.034 * (0.25 + 0.75 * v) + sin(u * 6.1 - own) * 0.05 * v
		return a.lerp(b, u) + Vector3.DOWN * down + side * out
	for i in N:
		for j in M:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + k.x) / N
				var v := float(j + k.y) / M
				# paler where the sun has it, a hem along the edges, damp at the foot
				var hem := 0.86 if (j + k.y == 0 or j + k.y == M or i + k.x == 0 or i + k.x == N) else 1.0
				st.set_color(col * hem * lerpf(1.04, 0.9, v) * (0.95 + 0.07 * sin(u * 15.0 + own + 1.2)))
				st.set_uv(Vector2(u * wide, v * drop) / 0.16)
				st.add_vertex(at_.call(i + k.x, j + k.y))


static func cloth_material() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth.roughness = 1.0
	return _cloth


## Washing hangs where people walk past it: the same cloth with its threads.
static func washing_material() -> StandardMaterial3D:
	if _linen == null:
		_linen = cloth_material().duplicate()
		_linen.albedo_texture = load("res://assets/characters/people/T_Weave.png")
		_linen.albedo_color = Color(1.12, 1.12, 1.12)
		_linen.backlight_enabled = true
		_linen.backlight = Color(0.16, 0.15, 0.13)
	return _linen


## Walks for the people: out from the square down a lane and back round to
## the next (RojanFolk). Lanes and the square are kept clear of houses.
func walks() -> Array:
	var out: Array = []
	for i in lanes.size():
		var walk := PackedVector2Array()
		var a := lanes[i]
		var b := lanes[(i + 1) % lanes.size()]
		if b < a:
			b += TAU
		walk.append(at + Vector2.from_angle(a) * (edge + 2.0))
		for k in 5:
			walk.append(at + Vector2.from_angle(lerpf(a, b, k / 4.0)) * (square - 0.8))
		walk.append(at + Vector2.from_angle(b) * (edge + 2.0))
		out.append(walk)
	return out
