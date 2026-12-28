class_name RojanForest
extends RefCounted
## Rojan's closed forest (docs/claude/ENVIRONMENT_AUDIT.md §5-6): stands of
## Zagros woodland on the valley sides, and flowering meadows on flat
## ground beside some of them. The first stand and meadow are the forest
## slice's, north-west of the Peshmerga base; plan() adds the rest across
## the map from the terrain's seed (the same on every machine). Pure rules,
## no scene: where the stands and meadows are (with a ragged edge, not a
## circle), which species grows where in a stand, and the shapes of the
## new species. RojanTrees plants them, RojanMeadow grows the meadows, and
## the ground shader reads mask() for the leaf litter and the meadows'
## colour.
##
## Species, all native to the Zagros oak woodland:
##  oak      Persian oak (Quercus brantii), most of the stand
##  maple    the Montpellier-type maples, higher up the slope; red in autumn
##  walnut   low down and near water, a tall trunk under a broad crown
##  pear     wild pear (Pyrus), small trees at the stand's edge
##  sapling  young trees where light comes in: the edge and gaps
##  bush     a low understorey of leafy clumps
## These are generic shapes, not botanical models of a named tree.

## [centre, radius] of the forest slice's stand and meadow (metres, map
## x/z): always the first of stands and meadows.
## The second of each is the Old Village's own wood and meadow, west of it.
const STANDS := [[Vector2(-1600.0, 380.0), 260.0], [Vector2(-1418.0, -580.0), 145.0]]
const MEADOWS := [[Vector2(-1180.0, 380.0), 170.0], [Vector2(-1312.0, -440.0), 58.0]]
## plan(): one try for a stand per GRID-metre square of the map; a stand's
## radius; the most meadows
const GRID := 360.0
const STAND_R := Vector2(140.0, 230.0)
const MEADOW_R := Vector2(100.0, 140.0)
const MAX_MEADOWS := 16
## weight() looks only at the stands that reach its BUCKET-metre square
const BUCKET := 256.0
## metres over which the stand thins out into open ground
const EDGE := 70.0
const KINDS := ["walnut", "pear", "maple", "sapling", "bush"]
## leaf tint per kind (rgb) and how red it turns in autumn (a)
const TINT := {
	"oak": Color(1.0, 1.0, 1.0, 0.0),
	"poplar": Color(1.0, 1.0, 1.0, 0.0),
	"walnut": Color(1.2, 1.18, 0.82, 0.0),
	"pear": Color(1.1, 1.12, 1.05, 0.15),
	"maple": Color(1.05, 1.05, 0.9, 1.0),
	"sapling": Color(1.25, 1.2, 0.85, 0.1),
	"bush": Color(0.9, 0.95, 0.85, 0.3),
	"olive": Color(1.12, 1.2, 1.5, 0.0),     # grey-green; planted only, never wild
}


static var _far: ShaderMaterial
static var _far_card: ArrayMesh
## every stand and meadow, [centre, radius]: the slice's until plan() runs
## How far beyond a newer place its wood is thinned, metres.
const CLEARED := 30.0
## The places of the settled land (F115).
const NEWER := [
	"valley_town", "hills_town", "wheat_village", "orchard_village", "meadow_village", "scarp_village", "gate_hamlet",
	"lower_hills_hamlet", "reed_hamlet", "poplar_hamlet", "shepherd_hamlet", "threshing_hamlet", "pass_hamlet", "ford_hamlet",
	"walnut_hamlet", "ridge_hamlet", "bend_hamlet",
]
static var stands: Array = STANDS.duplicate(true)
## The newer places a wood reaches: [middle, radius]. People cut the trees round them (F115).
static var clearings: Array = []
static var meadows: Array = MEADOWS.duplicate(true)
static var _planned := -1
static var _buckets := {}        ## Vector2i -> Array of indices in stands


## Places stands across the map for terrain t, once per terrain seed: one
## try per GRID square at a seeded spot and size, kept where it is a valley
## side in the oak belt (not the floor, not a cliff, not above the oak
## line), clear of the river, the roads' middle and every place, and not
## mostly on top of a stand already kept. Near a stand, a meadow goes on
## flat open ground beside it where there is any, up to MAX_MEADOWS.
static func plan(t: RojanTerrain) -> void:
	if _planned == t.seed:
		return
	_planned = t.seed
	stands = STANDS.duplicate(true)
	meadows = MEADOWS.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.seed, "forest-plan"])
	# the first country's woods are where they were (RojanWoods), but for the
	# new roads through them; then a try per square of the land beyond (F113)
	for s: Array in RojanWoods.STANDS:
		if t.road_distance(s[0]) > 45.0:
			stands.append(s)
	meadows.append_array(RojanWoods.MEADOWS)
	var squares: Array[Vector2] = []
	var n := int(RojanTerrain.SIZE / GRID)
	for gx in n:
		for gz in n:
			var o := Vector2(gx, gz) - Vector2.ONE * RojanTerrain.HALF / GRID
			var m := o + Vector2.ONE * 0.5
			if maxf(absf(m.x), absf(m.y)) * GRID > RojanOutland.OLD_HALF:
				squares.append(o)
	for o in squares:
		var c := (o + Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8))) * GRID
		var r := rng.randf_range(STAND_R.x, STAND_R.y)
		var side := rng.randf()
		if stand_fits(t, c, r):
			stands.append([c, r])
			if side < 0.5 and meadows.size() < MAX_MEADOWS:
				_meadow_beside(t, c, r, rng.randf())
	_index()


## Whether p is in one of the slice's own stands (STANDS).
static func in_slice(p: Vector2) -> bool:
	for s: Array in STANDS:
		if p.distance_to(s[0]) < float(s[1]) + EDGE:
			return true
	return false


## Whether a stand of radius r may stand at c (plan()).
static func stand_fits(t: RojanTerrain, c: Vector2, r: float) -> bool:
	if not t.inside(c, r * 0.7 + 60.0) or t.road_distance(c) < 45.0 or t.river_distance(c) < r * 0.5 + 30.0:
		return false
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		if c.distance_to(pl.at) < float(pl.radius) + r * 0.75 + 40.0:
			return false
	for m: Array in meadows:
		if c.distance_to(m[0]) < float(m[1]) + r * 0.7:
			return false
	for s: Array in stands:
		if c.distance_to(s[0]) < (float(s[1]) + r) * 0.6:
			return false
	# (closer than that, stands join into one wood)
	# most of it on ground a tree may stand on, and not the valley floor
	var fit := 0
	var steep := 0.0
	for i in 9:
		var q := c + (Vector2.from_angle(TAU * i / 8.0) * r * 0.6 if i < 8 else Vector2.ZERO)
		var h := t.height(q.x, q.y)
		var slope := 1.0 - t.normal(q.x, q.y, 3.0).y
		steep += slope / 9.0
		if h > 110.0 and ground_fits(slope, h, t.river_distance(q)):
			fit += 1
	return fit >= 6 and steep > 0.03


## A meadow beside the stand at c (radius r), on the flattest open ground
## round it, if any fits; `turn` turns where the search starts.
static func _meadow_beside(t: RojanTerrain, c: Vector2, r: float, turn: float) -> void:
	var mr := lerpf(MEADOW_R.x, MEADOW_R.y, turn)
	for i in 8:
		var m := c + Vector2.from_angle(TAU * (turn + i / 8.0)) * (r + mr * 0.6)
		if not t.inside(m, mr + 40.0) or t.road_distance(m) < 25.0 or t.river_distance(m) < mr * 0.5 + 20.0:
			continue
		if 1.0 - t.normal(m.x, m.y, 6.0).y > 0.12 or t.height(m.x, m.y) > RojanTrees.OAK_TOP:
			continue
		var clear := true
		for id: String in RojanTerrain.PLACES:
			var pl: Dictionary = RojanTerrain.PLACES[id]
			clear = clear and m.distance_to(pl.at) > float(pl.radius) + mr + 60.0
		for s: Array in stands:
			clear = clear and m.distance_to(s[0]) > float(s[1]) * 0.8 + mr * 0.5
		for o: Array in meadows:
			clear = clear and m.distance_to(o[0]) > float(o[1]) + mr
		if clear:
			meadows.append([m, mr])
			return


## Which stands reach each BUCKET square (a ragged edge reaches at most
## 1.3 times the radius out).
static func _index() -> void:
	_buckets.clear()
	clearings.clear()
	for id: String in NEWER:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		if stands.any(func(s: Array) -> bool:
				return (s[0] as Vector2).distance_to(pl.at) < float(s[1]) * 1.3 + float(pl.radius) + CLEARED):
			clearings.append([pl.at, float(pl.radius)])
	for i in stands.size():
		var c: Vector2 = stands[i][0]
		var reach := float(stands[i][1]) * 1.3
		var a := _bucket(c - Vector2.ONE * reach)
		var b := _bucket(c + Vector2.ONE * reach)
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				var k := Vector2i(x, y)
				if not _buckets.has(k):
					_buckets[k] = []
				(_buckets[k] as Array).append(i)


static func _bucket(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / BUCKET), floori(p.y / BUCKET))


## The stand's ragged radius in direction `a` (radians): a few slow waves
## with phases of the stand's own (k), so the edge has bays and tongues
## and the stand is drawn out one way; the same waves on every stand made
## the stands into stars seen from the air.
static func _ragged(r: float, a: float, k: int) -> float:
	var f := float(k) * 2.399
	return r * (1.0 + 0.15 * sin(2.0 * a + f) + 0.1 * sin(3.0 * a + 1.3 + f * 1.7) + 0.06 * sin(5.0 * a + f * 2.3) + 0.035 * sin(11.0 * a + 0.4 + f))


## 1 deep in a stand, falling to 0 across its edge; 0 outside every stand.
static func weight(p: Vector2) -> float:
	if _buckets.is_empty():
		_index()
	var best := 0.0
	for i: int in _buckets.get(_bucket(p), []):
		var s: Array = stands[i]
		var d := p - (s[0] as Vector2)
		var r := _ragged(float(s[1]), d.angle(), i)
		best = maxf(best, 1.0 - smoothstep(r - EDGE, r, d.length()))
	if best > 0.0:
		for c: Array in clearings:
			best *= smoothstep(float(c[1]), float(c[1]) + CLEARED, p.distance_to(c[0]))
	return best


## 1 in the middle of a meadow, 0 outside.
static func meadow(p: Vector2) -> float:
	var best := 0.0
	for i in meadows.size():
		var m: Array = meadows[i]
		var d := p - (m[0] as Vector2)
		var r := _ragged(float(m[1]), d.angle(), i + 5)
		best = maxf(best, 1.0 - smoothstep(r * 0.7, r, d.length()))
	return best


## Whether a square (origin, size) may hold any of a stand.
static func touches(origin: Vector2, size: float) -> bool:
	for s: Array in stands:
		var c: Vector2 = s[0]
		var q := Vector2(clampf(c.x, origin.x, origin.x + size), clampf(c.y, origin.y, origin.y + size))
		if q.distance_to(c) < float(s[1]) * 1.3:
			return true
	return false


## Whether a square may hold any meadow.
static func touches_meadow(origin: Vector2, size: float) -> bool:
	for m: Array in meadows:
		var c: Vector2 = m[0]
		var q := Vector2(clampf(c.x, origin.x, origin.x + size), clampf(c.y, origin.y, origin.y + size))
		if q.distance_to(c) < float(m[1]) * 1.3:
			return true
	return false


## The species at a spot in a stand: `w` its weight(), `height` the
## ground's height, `river` the distance to the river, `roll` 0..1.
## Young trees and pears where the stand thins out; walnut low and near
## water; maple up the slope; oak everywhere else.
## `grove` (0-1, see grove()) gathers walnut and maple into patches, as a
## real wood is: at 0.5 their shares are the plain ones (25% and 30%),
## towards 1 walnut takes up to 45% and maple falls to 5%, towards 0 the
## other way round.
static func species(w: float, height: float, river: float, roll: float, grove_at := 0.5) -> String:
	if w < 0.55:
		if roll < 0.35:
			return "sapling"
		if roll < 0.6:
			return "pear"
		return "oak"
	if (height < 170.0 or river < 60.0) and roll < 0.25 + (grove_at - 0.5) * 0.4:
		return "walnut"
	if height > 200.0 and roll < 0.3 - (grove_at - 0.5) * 0.5:
		return "maple"
	if roll > 0.95:
		return "pear"
	return "oak"


## Groves: a smooth field over the map (about GROVE metres across a
## patch), the same on every machine and cell, that species() reads.
const GROVE := 90.0
## Glades: small openings inside a stand, about GLADE metres across.
const GLADE := 38.0


static func grove(p: Vector2) -> float:
	return _smooth_noise(p / GROVE, 41)


## How much of a candidate tree is kept for the glades: 1 in most of the
## stand, falling to 0 in the middle of a glade (about one tenth of the
## stand's floor is open).
static func glade_keep(p: Vector2) -> float:
	return 1.0 - smoothstep(0.7, 0.82, _smooth_noise(p / GLADE, 57))


## A tree's size from where it stands: smaller at the stand's edge (young
## growth), full in the heart; one tree in thirty is a veteran, a quarter
## larger. `base` is the tree's own random size (0.95-1.4).
static func tree_scale(w: float, base: float, roll: float) -> float:
	return base * lerpf(0.82, 1.0, clampf(w, 0.0, 1.0)) * (1.25 if roll > 0.967 else 1.0)


## How likely a bush is at a spot of weight `w`: a shrub belt along the
## stand's margin (highest where w is about 0.5), fewer in the shade of the
## closed heart, none outside.
static func bush_chance(w: float) -> float:
	if w <= 0.02:
		return 0.0
	return clampf(0.45 * w + 1.6 * w * (1.0 - w), 0.0, 0.9)


## Smooth value noise in 0-1 over a grid of unit cells; pure, so the worker
## threads that plant the cells can call it.
static func _smooth_noise(q: Vector2, salt: int) -> float:
	var i := Vector2i(floori(q.x), floori(q.y))
	var f := q - Vector2(i)
	var u := f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a := _lattice(i, salt)
	var b := _lattice(i + Vector2i(1, 0), salt)
	var c := _lattice(i + Vector2i(0, 1), salt)
	var d := _lattice(i + Vector2i(1, 1), salt)
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y)


static func _lattice(i: Vector2i, salt: int) -> float:
	return float(hash(Vector3i(i.x, i.y, salt)) & 0xFFFF) / 65535.0


## Where the forest's trees and bushes may stand: not on cliffs, not above
## the oak line, not in the water.
static func ground_fits(slope: float, height: float, river: float) -> bool:
	return slope < RojanTrees.OAK_SLOPE + 0.08 and height < RojanTrees.OAK_TOP and river > 12.0


## The map's forest mask for the ground shader: R the stands' weight, G
## the meadows'. `metres` per pixel.
## 16 m a pixel: the ground blends between pixels, and the whole map's
## stands at 8 m took 0.8 s of the load.
static func mask(metres := 16.0) -> ImageTexture:
	var n := int(RojanTerrain.SIZE / metres)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var lo := Vector2.ONE * RojanTerrain.HALF
	var done := PackedByteArray()
	done.resize(n * n)
	# only the squares round each stand and meadow (a ragged edge reaches
	# at most 1.3 times the radius out), each pixel once
	for s: Array in stands + meadows:
		var c: Vector2 = s[0]
		var r := float(s[1]) * 1.3 + metres
		var a := ((c - Vector2.ONE * r + lo) / metres).floor()
		var b := ((c + Vector2.ONE * r + lo) / metres).ceil()
		for py in range(maxi(0, int(a.y)), mini(n, int(b.y))):
			for px in range(maxi(0, int(a.x)), mini(n, int(b.x))):
				if done[py * n + px] == 1:
					continue
				done[py * n + px] = 1
				var w := Vector2(px + 0.5, py + 0.5) * metres - lo
				img.set_pixel(px, py, Color(weight(w), meadow(w), 0.0))
	return ImageTexture.create_from_image(img)


## A far stand-in for a tree (RojanTrees' far cells): a crown as three
## crossed cards of a solid crown texture, no trunk, one unit wide and two
## high. Every kind shares it: far_fit() sizes and lifts it per kind and the
## instance colour (TINT, times the white vertex colour) tints it, so a far
## cell is one batch.
static func far_mesh() -> ArrayMesh:
	if _far_card != null:
		return _far_card
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := PI * i / 3.0
		var side := Vector3(cos(a), 0.0, sin(a))
		var q := [-side, side, side + Vector3(0, 2, 0), -side + Vector3(0, 2, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1, 1))
			st.set_uv(uv[k])
			# lit as one round crown, not as three boards
			var v: Vector3 = q[k]
			st.set_normal(Vector3(v.x * 0.8, 0.25 + v.y * 0.5, v.z * 0.8).normalized())
			st.add_vertex(v)
	_far_card = st.commit()
	_far_card.surface_set_material(0, far_material())
	return _far_card


## A far cell's trees (kind -> Array per variant of Transform3D) as one
## batch, one draw call: far_mesh() for every kind, sized and lifted by
## its instance transform (far_fit) and tinted by its instance colour.
## Null when the cell has none. Seen out to `reach` metres.
static func far_batch(per: Dictionary, reach: float) -> MultiMeshInstance3D:
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for kind: String in per:
		var fit := far_fit(kind)
		for l: Array in per[kind]:
			for xf: Transform3D in l:
				xfs.append(xf * fit)
				cols.append(TINT.get(kind, Color(1, 1, 1, 0)))
	if xfs.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = far_mesh()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "far_0"
	mi.multimesh = mm
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## far_mesh()'s fit for one kind: its crown's half-width and half-height,
## lifted to where the crown starts.
static func far_fit(kind: String) -> Transform3D:
	var size := {"oak": Vector2(4.6, 3.4), "walnut": Vector2(5.4, 4.0), "maple": Vector2(4.0, 3.6),
			"pear": Vector2(2.0, 3.4), "sapling": Vector2(1.2, 1.6), "bush": Vector2(1.2, 1.0), "olive": Vector2(2.6, 1.8),
			"poplar": Vector2(1.8, 7.0)}
	var low := {"oak": 2.2, "walnut": 4.4, "maple": 2.6, "pear": 1.6, "sapling": 1.6, "bush": 0.0, "olive": 1.1, "poplar": 3.0}
	var s: Vector2 = size.get(kind, Vector2(4.0, 3.4))
	return Transform3D(Basis.from_scale(Vector3(s.x, s.y, s.x)), Vector3(0, low.get(kind, 2.0), 0))


## The far crowns' material: the leaves' shader on a solid crown texture
## (a leaf card's alpha thins out in the small mips, so far crowns drawn
## with it would fade away).
static func far_material() -> ShaderMaterial:
	if _far == null:
		_far = ShaderMaterial.new()
		_far.shader = RojanLeaves.leaf_material().shader
		_far.set_shader_parameter("leaf_tex", ImageTexture.create_from_image(crown_image()))
		_far.set_shader_parameter("sway", 0.0)
		_far.set_shader_parameter("relief", load(Rojan.RELIEF))
		_far.set_shader_parameter("flat_cards", 0.0)
	return _far


## A crown's silhouette for far trees: a few boughs of leaves with sky
## between them, ragged at the edge, the red channel shading each bough
## lighter on top. Drawn in code; 128 x 128.
static func crown_image() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var boughs: Array[Vector3] = []   # x, y, radius
	for i in 9:
		var a := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var out := sqrt((i + 0.6) / 9.0)
		boughs.append(Vector3(N * 0.5 + cos(a) * out * N * 0.33, N * 0.5 + sin(a) * out * N * 0.3, N * rng.randf_range(0.13, 0.18)))
	boughs.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y > q.y)
	for b in boughs:
		for i in 60:
			# small tufts, thinner towards the bough's edge
			var a := rng.randf() * TAU
			var out := pow(rng.randf(), 0.6)
			var c := Vector2(b.x + cos(a) * out * b.z * 1.15, b.y + sin(a) * out * b.z * 0.85)
			var r := lerpf(6.0, 2.6, out) * rng.randf_range(0.8, 1.3)
			var tone := clampf(0.42 - sin(a) * out * 0.42 + (0.5 - b.y / N) * 0.35 + rng.randf_range(-0.12, 0.12), 0.0, 1.0)
			for y in range(maxi(0, int(c.y - r)), mini(N, int(c.y + r) + 1)):
				for x in range(maxi(0, int(c.x - r)), mini(N, int(c.x + r) + 1)):
					if Vector2(x, y).distance_to(c) <= r:
						img.set_pixel(x, y, Color(tone, 0, 0, 1))
	img.generate_mipmaps()
	return img
