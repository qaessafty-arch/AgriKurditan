class_name RojanForest
extends RefCounted
## The forest slice (docs/claude/ENVIRONMENT_AUDIT.md §5): one closed stand
## of Zagros woodland on the valley side north-west of the Peshmerga base,
## and a flowering meadow on the valley floor beside it. Pure rules, no
## scene: where the stand and the meadow are (with a ragged edge, not a
## circle), which species grows where in the stand, and the shapes of the
## new species. RojanTrees plants them, RojanMeadow grows the meadow, and
## the ground shader reads mask() for the leaf litter and the meadow's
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

## [centre, radius] of each closed stand and each meadow (metres, map x/z).
const STANDS := [[Vector2(-1600.0, 380.0), 260.0]]
const MEADOWS := [[Vector2(-1180.0, 380.0), 170.0]]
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
}


static var _far: ShaderMaterial


## The stand's ragged radius in direction `a` (radians): a few slow waves,
## so the edge has bays and tongues.
static func _ragged(r: float, a: float, k: int) -> float:
	return r * (1.0 + 0.16 * sin(3.0 * a + 1.3 + k) + 0.09 * sin(7.0 * a + 2.1 * k) + 0.05 * sin(13.0 * a + 0.4))


## 1 deep in a stand, falling to 0 across its edge; 0 outside every stand.
static func weight(p: Vector2) -> float:
	var best := 0.0
	for i in STANDS.size():
		var s: Array = STANDS[i]
		var d := p - (s[0] as Vector2)
		var r := _ragged(float(s[1]), d.angle(), i)
		best = maxf(best, 1.0 - smoothstep(r - EDGE, r, d.length()))
	return best


## 1 in the middle of a meadow, 0 outside.
static func meadow(p: Vector2) -> float:
	var best := 0.0
	for i in MEADOWS.size():
		var m: Array = MEADOWS[i]
		var d := p - (m[0] as Vector2)
		var r := _ragged(float(m[1]), d.angle(), i + 5)
		best = maxf(best, 1.0 - smoothstep(r * 0.7, r, d.length()))
	return best


## Whether a square (origin, size) may hold any of a stand.
static func touches(origin: Vector2, size: float) -> bool:
	for s: Array in STANDS:
		var c: Vector2 = s[0]
		var q := Vector2(clampf(c.x, origin.x, origin.x + size), clampf(c.y, origin.y, origin.y + size))
		if q.distance_to(c) < float(s[1]) * 1.3:
			return true
	return false


## Whether a square may hold any meadow.
static func touches_meadow(origin: Vector2, size: float) -> bool:
	for m: Array in MEADOWS:
		var c: Vector2 = m[0]
		var q := Vector2(clampf(c.x, origin.x, origin.x + size), clampf(c.y, origin.y, origin.y + size))
		if q.distance_to(c) < float(m[1]) * 1.3:
			return true
	return false


## The species at a spot in a stand: `w` its weight(), `height` the
## ground's height, `river` the distance to the river, `roll` 0..1.
## Young trees and pears where the stand thins out; walnut low and near
## water; maple up the slope; oak everywhere else.
static func species(w: float, height: float, river: float, roll: float) -> String:
	if w < 0.55:
		if roll < 0.35:
			return "sapling"
		if roll < 0.6:
			return "pear"
		return "oak"
	if (height < 170.0 or river < 60.0) and roll < 0.25:
		return "walnut"
	if height > 200.0 and roll < 0.3:
		return "maple"
	if roll > 0.95:
		return "pear"
	return "oak"


## Where the forest's trees and bushes may stand: not on cliffs, not above
## the oak line, not in the water.
static func ground_fits(slope: float, height: float, river: float) -> bool:
	return slope < RojanTrees.OAK_SLOPE + 0.08 and height < RojanTrees.OAK_TOP and river > 12.0


## The map's forest mask for the ground shader: R the stand's weight, G
## the meadow's. `metres` per pixel.
static func mask(metres := 8.0) -> ImageTexture:
	var n := int(RojanTerrain.SIZE / metres)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var lo := Vector2.ONE * RojanTerrain.HALF
	# only the squares round each stand and meadow (a ragged edge reaches
	# at most 1.3 times the radius out)
	for s: Array in STANDS + MEADOWS:
		var c: Vector2 = s[0]
		var r := float(s[1]) * 1.3 + metres
		var a := ((c - Vector2.ONE * r + lo) / metres).floor()
		var b := ((c + Vector2.ONE * r + lo) / metres).ceil()
		for py in range(maxi(0, int(a.y)), mini(n, int(b.y))):
			for px in range(maxi(0, int(a.x)), mini(n, int(b.x))):
				var w := Vector2(px + 0.5, py + 0.5) * metres - lo
				img.set_pixel(px, py, Color(weight(w), meadow(w), 0.0))
	return ImageTexture.create_from_image(img)


## The shape of one of KINDS (two surfaces, bark then leaves), from
## RojanTrees' limbs and leaf clumps.
static func tree_mesh(kind: String, v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v, "forest"])
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col: Color = TINT[kind]
	match kind:
		"walnut":
			# a tall clean trunk under a broad, high, open crown
			var h := rng.randf_range(4.0, 5.2)
			var r := rng.randf_range(0.26, 0.34)
			RojanTrees._limb(trunk, Vector3.ZERO, Vector3(0, h, 0), r, r * 0.75)
			var fork := Vector3(0, h, 0)
			for i in 4:
				var a := TAU * i / 4.0 + rng.randf_range(-0.3, 0.3)
				var tip := fork + Vector3(cos(a) * 3.2, rng.randf_range(2.0, 2.8), sin(a) * 3.2)
				RojanTrees._limb(trunk, fork, tip, r * 0.6, r * 0.2)
				RojanTrees._clump(crown, tip + Vector3(0, 0.4, 0), rng.randf_range(2.2, 2.7), rng, 0.8, col)
			RojanTrees._clump(crown, fork + Vector3(0, 3.4, 0), 2.6, rng, 0.8, col)
		"pear":
			# small, upright, an oval crown
			var h := rng.randf_range(1.3, 1.8)
			var r := rng.randf_range(0.11, 0.15)
			RojanTrees._limb(trunk, Vector3.ZERO, Vector3(0, h + 1.5, 0), r, r * 0.3)
			for i in 3:
				var y := h + 0.8 + i * 1.1
				RojanTrees._clump(crown, Vector3(rng.randf_range(-0.3, 0.3), y, rng.randf_range(-0.3, 0.3)), lerpf(1.3, 0.8, i / 2.0), rng, 1.2, col)
		"maple":
			# medium height, a rounded dense crown
			var h := rng.randf_range(2.4, 3.2)
			var r := rng.randf_range(0.17, 0.23)
			RojanTrees._limb(trunk, Vector3.ZERO, Vector3(0, h, 0), r, r * 0.8)
			var fork := Vector3(0, h, 0)
			for i in 3:
				var a := TAU * i / 3.0 + rng.randf_range(-0.4, 0.4)
				var tip := fork + Vector3(cos(a) * 1.6, rng.randf_range(1.8, 2.4), sin(a) * 1.6)
				RojanTrees._limb(trunk, fork, tip, r * 0.6, r * 0.25)
				RojanTrees._clump(crown, tip + Vector3(0, 0.4, 0), rng.randf_range(1.6, 2.0), rng, 1.0, col)
			RojanTrees._clump(crown, fork + Vector3(0, 3.0, 0), 2.0, rng, 1.0, col)
		"sapling":
			# a young tree: a thin stem and two small clumps
			var h := rng.randf_range(2.2, 3.4)
			RojanTrees._limb(trunk, Vector3.ZERO, Vector3(rng.randf_range(-0.2, 0.2), h, rng.randf_range(-0.2, 0.2)), 0.06, 0.02)
			RojanTrees._clump(crown, Vector3(0, h * 0.7, 0), 0.8, rng, 1.2, col)
			RojanTrees._clump(crown, Vector3(0, h, 0), 0.6, rng, 1.2, col)
		_:
			# bush: leafy clumps on the ground, a stub for the bark surface
			RojanTrees._limb(trunk, Vector3.ZERO, Vector3(0, 0.5, 0), 0.05, 0.03)
			for i in 3:
				var a := TAU * i / 3.0 + rng.randf_range(-0.5, 0.5)
				RojanTrees._clump(crown, Vector3(cos(a) * 0.6, 0.6, sin(a) * 0.6), rng.randf_range(0.7, 1.0), rng, 0.8, col)
	var mesh := ArrayMesh.new()
	trunk.generate_normals()
	trunk.generate_tangents()
	trunk.commit(mesh)
	mesh.surface_set_material(0, RojanTrees.bark_material())
	crown.generate_normals()
	crown.commit(mesh)
	mesh.surface_set_material(1, RojanTrees.leaf_material())
	return mesh


## A far stand-in for a tree (RojanTrees' far cells): its crown as three
## crossed cards of a solid crown texture, no trunk. `kind` sets the
## crown's height and size, and its tint.
static func far_mesh(kind: String) -> ArrayMesh:
	var size := {"oak": Vector2(4.6, 3.4), "walnut": Vector2(5.4, 4.0), "maple": Vector2(4.0, 3.6),
			"pear": Vector2(2.0, 3.4), "sapling": Vector2(1.2, 1.6), "bush": Vector2(1.2, 1.0),
			"poplar": Vector2(1.8, 7.0)}
	var low := {"oak": 2.2, "walnut": 4.4, "maple": 2.6, "pear": 1.6, "sapling": 1.6, "bush": 0.0, "poplar": 3.0}
	var s: Vector2 = size.get(kind, Vector2(4.0, 3.4))
	var y0: float = low.get(kind, 2.0)
	var col: Color = TINT.get(kind, Color(1, 1, 1, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := PI * i / 3.0
		var side := Vector3(cos(a), 0.0, sin(a)) * s.x
		var q := [Vector3(0, y0, 0) - side, Vector3(0, y0, 0) + side, Vector3(0, y0 + s.y * 2.0, 0) + side, Vector3(0, y0 + s.y * 2.0, 0) - side]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_uv(uv[k])
			st.add_vertex(q[k])
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, far_material())
	return mesh


## The far crowns' material: the leaves' shader on a solid crown texture
## (a leaf card's alpha thins out in the small mips, so far crowns drawn
## with it would fade away).
static func far_material() -> ShaderMaterial:
	if _far == null:
		_far = ShaderMaterial.new()
		_far.shader = RojanTrees.leaf_material().shader
		_far.set_shader_parameter("leaf_tex", ImageTexture.create_from_image(crown_image()))
		_far.set_shader_parameter("sway", 0.0)
	return _far


## A crown's silhouette for far trees: overlapping round puffs, filled,
## the red channel shading them lighter on top. Drawn in code; 64 x 64.
static func crown_image() -> Image:
	const N := 64
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 26:
		var c := Vector2(rng.randf_range(11, N - 11), rng.randf_range(10, N - 13))
		var r := rng.randf_range(8.0, 13.0)
		for y in range(maxi(0, int(c.y - r)), mini(N, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(N, int(c.x + r) + 1)):
				var d := Vector2(x, y).distance_to(c) / r
				if d <= 1.0:
					var shade := clampf(0.35 + (1.0 - float(y) / N) * 0.45 + (1.0 - d) * 0.25, 0.0, 1.0)
					var was := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(maxf(was.r, shade), 0, 0, 1))
	img.generate_mipmaps()
	return img
