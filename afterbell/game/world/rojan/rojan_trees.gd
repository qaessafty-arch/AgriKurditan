class_name RojanTrees
extends Node3D
## Rojan's trees (S5, docs/ROJAN_SLICE.md): open oak woodland on the
## valley sides, the Zagros oak belt; poplars by the river. Built in code:
## the tree scans Poly Haven offers are 150k to 17M triangles each, far
## over a phone's budget for a tree placed hundreds of times.
##
##  oak     a short trunk that forks into a few limbs under a broad, lumpy
##          crown: the low, round-crowned oaks of the Zagros woodland;
##  poplar  a tall, narrow crown on a straight trunk, the poplars grown
##          along streams (and cut for roof beams).
##
## Each kind comes in VARIANTS meshes (bark and leaves, about 300-450
## triangles). The map is cut into CELL-metre cells, filled from their own
## seed near the focus and dropped when far: one MultiMeshInstance3D per
## cell and variant. Trunks near the focus are solid (a cylinder each).
##
## The leaves are one ShaderMaterial shared by every tree: the season sets
## how many leaves there are (none in winter, the oaks are deciduous) and
## their colour (gold and brown in autumn), and the wind sways the crowns.
## Where trees grow is a pure rule (fits), tested on its own.

const CELL := 256.0
const RADIUS := 620.0           ## cells within this are filled
const SOLID := 120.0            ## cells within this get solid trunks
const VARIANTS := 3
## oak belt: from the valley floor up to here (m), on slopes up to this
const OAK_TOP := 520.0
const OAK_SLOPE := 0.42
## per cell at full density, before the woodland noise thins it
const OAKS := 70
const POPLARS := 26
## the forest slice (RojanForest): one candidate tree per SQUARE metres,
## the most trees a cell holds, the least room between two trunks (m), and
## understorey bushes tried per cell
const SQUARE := 4.0
const FOREST_CAP := 1400
const SPACING := 5.0
const BUSH_TRIES := 500
const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float leaf_amount = 1.0;   // 0 bare .. 1 full
uniform float turn = 0.0;          // 0 green .. 1 autumn
uniform vec3 green = vec3(0.2, 0.3, 0.11);
uniform vec3 gold = vec3(0.62, 0.43, 0.13);
uniform vec3 brown = vec3(0.38, 0.22, 0.1);
uniform vec3 red = vec3(0.62, 0.16, 0.08);
uniform float sway = 1.0;
varying float v_seed;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	v_seed = hash(floor(NODE_POSITION_WORLD.xz + MODEL_MATRIX[3].xz));
	float t = TIME * 1.3 + v_seed * 6.28;
	float k = max(VERTEX.y - 1.5, 0.0) * 0.012 * sway;
	VERTEX.x += sin(t + VERTEX.y * 0.4) * k;
	VERTEX.z += cos(t * 0.8 + VERTEX.x * 0.3) * k;
}
void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	float n = hash(floor(UV * 23.0) + v_seed);
	// a leaf stays while its own number is under the season's amount
	// far off a card's leaves thin out in the small mips: cut out less there,
	// so a crown stays a crown and does not break into specks
	float cut = mix(0.5, 0.12, smoothstep(30.0, 260.0, length(VERTEX)));
	if (tex.a < cut || n > leaf_amount) { discard; }
	float shade = 0.75 + tex.r * 0.45;
	vec3 autumn = mix(gold, brown, hash(floor(UV * 7.0) + v_seed));
	// the kind's own tint (vertex colour), and how red it turns (alpha)
	autumn = mix(autumn, red, COLOR.a * (0.5 + n * 0.5));
	ALBEDO = mix(green * COLOR.rgb * (0.85 + v_seed * 0.3), autumn, clamp(turn * (0.6 + n * 0.6), 0.0, 1.0)) * shade;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.12, 0.16, 0.05) * (1.0 - turn);
}
"""

var terrain: RojanTerrain
var focus: Node3D
var keep_clear: Array = []      ## [Vector2 centre, radius]: buildings
var density := 1.0
## Shapes per kind and fill radius, by quality preset (fewer meshes and a
## shorter reach are fewer draw calls on phones; S5 measurement).
var variants := VARIANTS
var reach := RADIUS
## Forest cells (RojanForest.touches) are drawn in full only within
## forest_full; past it, out to far_reach, their trees are far crowns (one
## card set a tree): a closed stand in full is too many triangles.
var forest_full := 300.0
var far_reach := 0.0
var meshes := {}                ## kind -> Array[Mesh]
var far_meshes := {}            ## kind -> Mesh (far forest cells)
var cells := {}                 ## Vector2i -> Node3D
var _last := Vector3(INF, 0, INF)
var _queue: Array[Vector2i] = []
var _noise := FastNoiseLite.new()

static var leaves: ShaderMaterial
static var bark: StandardMaterial3D


func setup(t: RojanTerrain) -> RojanTrees:
	terrain = t
	name = "Trees"
	density = Settings.quality_value(0.45, 0.7, 1.0, 1.25)
	variants = int(Settings.quality_value(1, 2, VARIANTS, VARIANTS))
	reach = Settings.quality_value(440.0, 540.0, RADIUS, RADIUS)
	forest_full = Settings.quality_value(150.0, 220.0, 320.0, 420.0)
	far_reach = Settings.quality_value(440.0, 1100.0, 1500.0, 1900.0)
	_noise.seed = t.seed + 11
	_noise.frequency = 1.0 / 420.0
	_noise.fractal_octaves = 3
	for kind: String in ["oak", "poplar"] + RojanForest.KINDS:
		var list: Array[Mesh] = []
		for v in variants:
			list.append(tree_mesh(kind, v))
		meshes[kind] = list
		far_meshes[kind] = RojanForest.far_mesh(kind)
	return self


## The leaves' shared material. The season changes it (set_season).
static func leaf_material() -> ShaderMaterial:
	if leaves == null:
		var sh := Shader.new()
		sh.code = LEAF_SHADER
		leaves = ShaderMaterial.new()
		leaves.shader = sh
		leaves.set_shader_parameter("leaf_tex", ImageTexture.create_from_image(leaf_image()))
	return leaves


static func bark_material() -> StandardMaterial3D:
	if bark == null:
		bark = RojanHouse.material("wood").duplicate()
		bark.albedo_color = Color(0.55, 0.5, 0.45)
		bark.uv1_scale = Vector3.ONE / 0.9
	return bark


## How many leaves the trees carry (0 bare .. 1 full) and how far they
## have turned (0 green .. 1 autumn brown).
static func set_season(leaf_amount: float, turn: float) -> void:
	for m: ShaderMaterial in [leaf_material(), RojanForest.far_material()]:
		m.set_shader_parameter("leaf_amount", leaf_amount)
		m.set_shader_parameter("turn", turn)


## A card of leaves: small oval leaves scattered over a square, alpha cut
## out, the red channel a little shading. Drawn in code; 128 x 128.
static func leaf_image() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 150:
		var c := Vector2(rng.randf_range(8, N - 8), rng.randf_range(8, N - 8))
		# denser toward the middle, so the card's edge is ragged
		if c.distance_to(Vector2(N, N) * 0.5) > N * 0.5 * rng.randf_range(0.7, 1.0):
			continue
		var a := rng.randf() * TAU
		var l := rng.randf_range(5.0, 9.0)
		var w := l * 0.45
		var shade := rng.randf_range(0.2, 1.0)
		var dir := Vector2.from_angle(a)
		for y in range(int(c.y - l), int(c.y + l) + 1):
			for x in range(int(c.x - l), int(c.x + l) + 1):
				if x < 0 or y < 0 or x >= N or y >= N:
					continue
				var d := Vector2(x, y) - c
				var u := d.dot(dir) / l
				var v := d.dot(dir.orthogonal()) / w
				if u * u + v * v <= 1.0:
					img.set_pixel(x, y, Color(shade, 0, 0, 1))
	img.generate_mipmaps()
	return img


## Where a kind grows: oaks on the valley sides below the oak line and not
## on cliffs, in the woodland patches (`wood` 0..1, from noise); poplars
## close by the water. `river` is the distance to the river's centre.
static func fits(kind: String, slope: float, height: float, river: float, wood: float, roll: float) -> bool:
	match kind:
		"oak":
			if height > OAK_TOP or slope > OAK_SLOPE or river < 18.0:
				return false
			# open woodland: thicker in the patches, a few trees between
			return roll < clampf((wood - 0.42) * 3.0, 0.04, 1.0)
		"poplar":
			return river > 9.5 and river < 26.0 and slope < 0.22
	return false


## One tree's mesh: two surfaces, bark then leaves. `v` picks a variant.
static func tree_mesh(kind: String, v: int) -> ArrayMesh:
	if kind in RojanForest.KINDS:
		return RojanForest.tree_mesh(kind, v)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, v])
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "oak":
		var h := rng.randf_range(1.8, 2.6)        # the trunk to the fork
		var r := rng.randf_range(0.18, 0.26)
		_limb(trunk, Vector3.ZERO, Vector3(rng.randf_range(-0.2, 0.2), h, rng.randf_range(-0.2, 0.2)), r, r * 0.8)
		var fork := Vector3(0, h, 0)
		var spread := rng.randf_range(2.6, 3.6)
		var limbs := rng.randi_range(3, 4)
		for i in limbs:
			var a := TAU * i / limbs + rng.randf_range(-0.4, 0.4)
			var tip := fork + Vector3(cos(a) * spread * 0.55, rng.randf_range(1.6, 2.4), sin(a) * spread * 0.55)
			_limb(trunk, fork, tip, r * 0.65, r * 0.25)
			_clump(crown, tip + Vector3(0, 0.5, 0), rng.randf_range(1.5, 2.1), rng)
		_clump(crown, fork + Vector3(0, 2.9, 0), rng.randf_range(1.8, 2.3), rng)
	else:
		var h := rng.randf_range(11.0, 15.0)
		var r := rng.randf_range(0.16, 0.22)
		_limb(trunk, Vector3.ZERO, Vector3(0, h, 0), r, r * 0.25)
		var n := 5
		for i in n:
			var y := lerpf(h * 0.3, h * 0.92, (i + 0.5) / n)
			var w := lerpf(1.4, 0.7, float(i) / n)
			_clump(crown, Vector3(rng.randf_range(-0.2, 0.2), y, rng.randf_range(-0.2, 0.2)), w, rng, 1.6)
	var mesh := ArrayMesh.new()
	trunk.generate_normals()
	trunk.generate_tangents()
	trunk.commit(mesh)
	mesh.surface_set_material(0, bark_material())
	crown.generate_normals()
	crown.commit(mesh)
	mesh.surface_set_material(1, leaf_material())
	return mesh


## A tapered six-sided limb from a to b.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	const SIDES := 6
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var up := axis.cross(side)
	for i in SIDES:
		var a0 := TAU * i / SIDES
		var a1 := TAU * (i + 1) / SIDES
		var o0 := side * cos(a0) + up * sin(a0)
		var o1 := side * cos(a1) + up * sin(a1)
		var p00 := a + o0 * ra
		var p01 := a + o1 * ra
		var p10 := b + o0 * rb
		var p11 := b + o1 * rb
		for p: Vector3 in [p00, p10, p01, p01, p10, p11]:
			st.set_uv(Vector2(float(i) / SIDES, p.y))
			st.add_vertex(p)


## A clump of leaves round c, radius r: crossed cards of the leaf texture
## facing out at random, enough to read as a rounded mass. `tall` stretches
## it upward (poplars).
static func _clump(st: SurfaceTool, c: Vector3, r: float, rng: RandomNumberGenerator, tall := 1.0, col := Color(1, 1, 1, 0)) -> void:
	var cards := 9
	for i in cards:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
		var at := c + Vector3(dir.x, dir.y * tall, dir.z) * r * rng.randf_range(0.35, 0.75)
		var n := (at - c).normalized() if at != c else Vector3.UP
		var s := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
		var u := s.cross(n).normalized()
		var size := r * rng.randf_range(0.9, 1.2)
		var ss := s * size
		var uu := u * size * tall
		var q := [at - ss - uu, at + ss - uu, at + ss + uu, at - ss + uu]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_uv(uv[k])
			st.add_vertex(q[k])


# --- streaming ----------------------------------------------------------

func _process(_delta: float) -> void:
	if focus == null or not is_instance_valid(focus):
		return
	var p := focus.global_position
	if Vector2(p.x - _last.x, p.z - _last.z).length() > 40.0:
		_last = p
		_refresh(p)
	if not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		if not cells.has(c) and _mode(c, _last) != "":
			_build(c)


## Fills the cells near `at` at once (first frame, tests); the rest are
## queued and built one a frame, so loading the map does not wait on them.
func build_all_now(at: Vector3, now_reach := 300.0) -> void:
	_last = at
	_refresh(at)
	while not _queue.is_empty() and _cell_distance(_queue[0], at) <= now_reach:
		_build(_queue.pop_front())


func _cell_distance(c: Vector2i, p: Vector3) -> float:
	var lo := _origin(c)
	var q := Vector2(clampf(p.x, lo.x, lo.x + CELL), clampf(p.z, lo.y, lo.y + CELL))
	return q.distance_to(Vector2(p.x, p.z))


func _origin(c: Vector2i) -> Vector2:
	return Vector2(c) * CELL - Vector2.ONE * RojanTerrain.HALF


## How cell `c` is drawn from `p`: "near" (full trees, solid trunks),
## "full", "far" (forest crowns only) or "" (empty). `built` is how it is
## drawn now: a built cell keeps its way half a cell longer, so walking
## along a border does not rebuild it back and forth.
func _mode(c: Vector2i, p: Vector3, built := "") -> String:
	var d := _cell_distance(c, p)
	var slack := CELL * 0.5 if built != "" else 0.0
	var forest := RojanForest.touches(_origin(c), CELL)
	if d <= SOLID:
		return "near"
	if d <= (minf(reach, forest_full) if forest else reach) + (slack if built == "full" else 0.0):
		return "full"
	if forest and d <= far_reach + (slack if built == "far" else 0.0):
		return "far"
	return ""


func _refresh(p: Vector3) -> void:
	for c: Vector2i in cells.keys():
		var built := str((cells[c] as Node3D).get_meta("mode", ""))
		if _mode(c, p, built) != built:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
	var n := int(RojanTerrain.SIZE / CELL)
	var want: Array[Vector2i] = []
	for x in n:
		for z in n:
			var c := Vector2i(x, z)
			if not cells.has(c) and _mode(c, p) != "":
				want.append(c)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _cell_distance(a, p) < _cell_distance(b, p))
	_queue = want


func _build(c: Vector2i) -> void:
	var mode := _mode(c, _last)
	var node := Node3D.new()
	node.name = "Trees_%d_%d" % [c.x, c.y]
	var origin := _origin(c)
	var centre := Vector3(origin.x + CELL * 0.5, 0.0, origin.y + CELL * 0.5)
	node.position = centre
	var near := mode == "near"
	node.set_meta("near", near)
	node.set_meta("mode", mode)
	add_child(node)
	cells[c] = node
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(c.x, c.y, terrain.seed + 5))
	var per := {}               ## kind -> Array (per variant) of Transform3D
	var spots := PackedVector3Array()
	# the open woodland (drawn as far crowns in a far cell)
	for kind: String in ["oak", "poplar"]:
		var count := int(round(float(OAKS if kind == "oak" else POPLARS) * density))
		var found := 0
		for t in count * 3:
			var p := origin + Vector2(rng.randf(), rng.randf()) * CELL
			var roll := rng.randf()
			var v := rng.randi() % variants
			var sc := rng.randf_range(0.8, 1.25)
			var yaw := rng.randf() * TAU
			if found >= 400 or not _open(p) or RojanForest.weight(p) > 0.3:
				continue
			var slope := 1.0 - terrain.normal(p.x, p.y, 3.0).y
			var h := terrain.height(p.x, p.y)
			if not fits(kind, slope, h, terrain.river_distance(p), _noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5, roll):
				continue
			_plant(per, kind, v, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.15, p.y) - centre))
			spots.append(Vector3(p.x, h - 0.15, p.y))
			found += 1
	if RojanForest.touches(origin, CELL):
		_forest(rng, origin, centre, mode, per, spots)
	var body: StaticBody3D = null
	for kind: String in per:
		var lists: Array = per[kind]
		if mode == "far":
			# one far crown for every variant: one batch a kind
			var all: Array = []
			for l: Array in lists:
				all.append_array(l)
			lists = [all]
		for v in lists.size():
			var list: Array = lists[v]
			if list.is_empty():
				continue
			if near and kind != "bush":
				if body == null:
					body = StaticBody3D.new()
					node.add_child(body)
				for xf: Transform3D in list:
					var cs := CollisionShape3D.new()
					var shape := CylinderShape3D.new()
					shape.radius = 0.3 * xf.basis.get_scale().x
					shape.height = 3.0
					cs.shape = shape
					cs.position = xf.origin + Vector3(0, 1.5, 0)
					body.add_child(cs)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = far_meshes[kind] if mode == "far" else meshes[kind][v]
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%d" % [kind, v]
			mi.multimesh = mm
			if mode == "far":
				mi.visibility_range_end = far_reach + 80.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mi.visibility_range_end = reach + 80.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near or _cell_distance(c, _last) < 260.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
	node.set_meta("spots", spots)


## Whether a tree may stand at p at all: on the map, off the roads, the
## places and the buildings.
func _open(p: Vector2) -> bool:
	return terrain.inside(p, 60.0) and terrain.road_distance(p) >= 8.0 and terrain.place_at(p) == "" and not _kept_clear(p)


## Adds one instance of `kind` (variant v) to `per`.
func _plant(per: Dictionary, kind: String, v: int, xf: Transform3D) -> void:
	if not per.has(kind):
		var lists: Array = []
		for i in variants:
			lists.append([])
		per[kind] = lists
	(per[kind][v] as Array).append(xf)


## The closed stand (RojanForest) in this cell: one candidate tree per
## SQUARE-metre square of the map, at a spot and with a priority from the
## square's own hash; a living candidate (the stand's weight and the
## density let it, the ground fits) is kept unless a living neighbour
## within SPACING has a higher priority. That depends on the squares only,
## not on the cell, so trunks keep SPACING apart across cell borders too,
## and a far crown stands where the full tree will. Bushes go beneath;
## far cells leave out saplings and bushes.
func _forest(rng: RandomNumberGenerator, origin: Vector2, centre: Vector3, mode: String, per: Dictionary, spots: PackedVector3Array) -> void:
	var cand := {}
	var n := int(CELL / SQUARE)
	var g0 := Vector2i(floori(origin.x / SQUARE), floori(origin.y / SQUARE))
	var found := 0
	for gx in n:
		for gz in n:
			var g := g0 + Vector2i(gx, gz)
			var me: Array = _candidate(cand, g)
			if me.is_empty() or found >= FOREST_CAP:
				continue
			var beaten := false
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if (dx != 0 or dz != 0) and not beaten:
						var o: Array = _candidate(cand, g + Vector2i(dx, dz))
						beaten = not o.is_empty() and float(o[1]) > float(me[1]) and (o[0] as Vector2).distance_to(me[0]) < SPACING
			if beaten:
				continue
			found += 1
			var p: Vector2 = me[0]
			var h := terrain.height(p.x, p.y)
			var kind := RojanForest.species(RojanForest.weight(p), h, terrain.river_distance(p), float(me[2]))
			var at := Vector3(p.x, h - 0.15, p.y)
			spots.append(at)
			if mode == "far" and kind == "sapling":
				continue
			var xf := Transform3D(Basis(Vector3.UP, float(me[3])).scaled(Vector3.ONE * float(me[4])), at - centre)
			_plant(per, kind, int(me[5]) % variants, xf)
	if mode == "far":
		return
	for t in int(BUSH_TRIES * density):
		var p := origin + Vector2(rng.randf(), rng.randf()) * CELL
		var roll := rng.randf()
		var v := rng.randi() % variants
		var sc := rng.randf_range(0.8, 1.5)
		var yaw := rng.randf() * TAU
		if roll > RojanForest.weight(p) * 0.9 or not _open(p):
			continue
		var h := terrain.height(p.x, p.y)
		if not RojanForest.ground_fits(1.0 - terrain.normal(p.x, p.y, 3.0).y, h, terrain.river_distance(p)):
			continue
		_plant(per, "bush", v, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.1, p.y) - centre))


func _kept_clear(p: Vector2) -> bool:
	for k: Array in keep_clear:
		if p.distance_to(k[0]) < float(k[1]) + 3.0:
			return true
	return false


## Square g's living candidate as [spot, priority, species roll, yaw,
## scale, variant], or [] when it holds no tree. Cached in `cache`.
func _candidate(cache: Dictionary, g: Vector2i) -> Array:
	if cache.has(g):
		return cache[g]
	var out: Array = []
	var hs := hash(Vector3i(g.x, g.y, terrain.seed + 23))
	var r := RandomNumberGenerator.new()
	r.seed = hs
	var p := (Vector2(g) + Vector2(r.randf(), r.randf())) * SQUARE
	var roll := r.randf()
	var w := RojanForest.weight(p)
	if roll < w * minf(1.25 * density, 1.0) and _open(p):
		var h := terrain.height(p.x, p.y)
		if RojanForest.ground_fits(1.0 - terrain.normal(p.x, p.y, 3.0).y, h, terrain.river_distance(p)):
			out = [p, r.randf(), r.randf(), r.randf() * TAU, r.randf_range(0.95, 1.4), r.randi()]
	cache[g] = out
	return out


## Every tree's base within `r` of p (tests).
func trees_near(p: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2i in cells:
		for s: Vector3 in (cells[c] as Node3D).get_meta("spots", PackedVector3Array()):
			if Vector2(s.x, s.z).distance_to(p) <= r:
				out.append(s)
	return out
