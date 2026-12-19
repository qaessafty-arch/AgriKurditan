class_name RegionBuilder
extends RefCounted
## Builds an open region from RegionData: heightmap terrain (mesh and
## collision from the same height function), the sea, the settlement
## (houses, temple, forge, agora), the olive grove, hillside ruins, the
## watchtower and the sea gate.

const SEA_LEVEL := 0.0
const MESH_STEP := 2.0           # metres between terrain mesh vertices
const SETTLE_HEIGHT := 1.6

var data: Dictionary
var root: Node3D
var body: StaticBody3D
var mats := {}
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var spawn := Vector3.ZERO
var spawn_facing := Vector3.FORWARD
var gate_pos := Vector3.ZERO
var _flat: Array = []            # [Vector2 center, radius, height]
var _rng := RandomNumberGenerator.new()
var sea_material: ShaderMaterial
var horizon_material: ShaderMaterial
## Dry albedo colour and roughness of the built materials, for wetness.
var _dry := {}
## One entry per house: [Vector2 house centre, Vector3 point just outside
## its door]. Villagers walk to these to go home.
var doors: Array = []
## Benches placed for villagers' "sit" activities: [Vector3 seat, Vector3 facing].
var benches: Array = []
## This realm's id and its land passes to the neighbouring realms
## (Continent.passes_of), empty for a realm off the continent.
var region_id := ""
## Detailed set pieces standing on the land: [Vector2 centre, radius]
## (EnvProps); trees and bushes keep off them.
var prop_spots: Array = []
var passes: Array = []


func _init(p_data: Dictionary) -> void:
	data = p_data
	noise.seed = int(data.seed)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.018
	noise.fractal_octaves = 3
	detail.seed = int(data.seed) + 7
	detail.frequency = 0.09
	_rng.seed = int(data.seed)
	region_id = Continent.id_of(data)
	passes = Continent.passes_of(region_id, float(data.island_radius))
	var st: Dictionary = data.settlement
	_flat.append([st.center, float(st.radius), SETTLE_HEIGHT])
	for id: String in data.areas:
		var a: Dictionary = data.areas[id]
		var c: Vector2 = a.center
		_flat.append([c, float(a.radius), maxf(_raw(c.x, c.y), SETTLE_HEIGHT + 0.6)])


## Unflattened island height.
func _raw(x: float, z: float) -> float:
	var relief: float = data.relief
	var h := relief * (0.55 + 0.45 * noise.get_noise_2d(x, z)) + 0.35 * detail.get_noise_2d(x, z)
	var r := Vector2(x, z).length()
	var ir: float = data.island_radius
	var edge := smoothstep(ir - 16.0, ir + 6.0, r)
	h = lerpf(h, -7.0, edge)
	# The passes: a neck of land at PASS_HEIGHT out to the border, its
	# shoulders falling to the seabed. At the border it depends only on the
	# distance from the road, so the land on the other side meets it.
	for ps: Dictionary in passes:
		var q := Vector2(x, z)
		var e: Vector2 = ps.edge + ps.dir * 12.0
		var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, ps.from, e))
		var m := 1.0 - smoothstep(Continent.PASS_HALF, Continent.PASS_HALF + 10.0, d)
		if m <= 0.0:
			continue
		var t := smoothstep(ir - Continent.PASS_INLAND, ir - 8.0, r)
		h = lerpf(h, Continent.PASS_HEIGHT, m * t)
	return h


## Ground height at X/Z: the island, with plateaus for the settlement and
## each named area. Once the one-metre height grid is filled (build step)
## this reads it, bilinearly, at a fraction of the cost: the terrain mesh,
## its collision and the sea's depth map are all made from that grid.
func height_at(x: float, z: float) -> float:
	if grid_rows < grid_w:
		return height_exact(x, z)
	var half := float(data.size) * 0.5
	var gx := x + half
	var gz := z + half
	if gx < 0.0 or gz < 0.0 or gx > grid_w - 1 or gz > grid_w - 1:
		return height_exact(x, z)
	var x0 := mini(int(gx), grid_w - 2)
	var z0 := mini(int(gz), grid_w - 2)
	var fx := gx - x0
	var fz := gz - z0
	var i := z0 * grid_w + x0
	var a := lerpf(grid[i], grid[i + 1], fx)
	var b := lerpf(grid[i + grid_w], grid[i + grid_w + 1], fx)
	return lerpf(a, b, fz)


## The height grid: one sample per metre over the land's square.
var grid := PackedFloat32Array()
var grid_w := 0
var grid_rows := 0      # rows filled so far (the grid is in use once full)


func _grid_begin() -> void:
	grid_w = int(data.size) + 1
	grid.resize(grid_w * grid_w)
	grid_rows = 0


## Fills up to `count` rows of the grid; true when it is full.
func _grid_fill(count: int) -> bool:
	var half := float(data.size) * 0.5
	var end := mini(grid_rows + count, grid_w)
	for zi in range(grid_rows, end):
		for xi in grid_w:
			grid[zi * grid_w + xi] = height_exact(-half + xi, -half + zi)
	grid_rows = end
	return grid_rows >= grid_w


## Ground height from the height function itself (no grid).
func height_exact(x: float, z: float) -> float:
	var h := _raw(x, z)
	for f: Array in _flat:
		var d := Vector2(x, z).distance_to(f[0])
		var t := 1.0 - smoothstep(float(f[1]), float(f[1]) + 10.0, d)
		h = lerpf(h, float(f[2]), t)
	return h


func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.y), p.y)


func area_center(id: String) -> Vector3:
	return ground(data.areas[id].center)


func area_radius(id: String) -> float:
	return float(data.areas[id].radius)


## Which named area a point is in ("" if none).
func area_at(p: Vector3) -> String:
	for id: String in data.areas:
		if Vector2(p.x, p.z).distance_to(data.areas[id].center) <= area_radius(id):
			return id
	return ""


func build(parent: Node3D) -> Node3D:
	for st: Callable in build_steps(parent):
		st.call()
	return root


## The land's build as small steps, in order, each a few milliseconds, so a
## streamer can run them over several frames while you walk (RegionStreamer).
## build() runs them all at once. `far` adds the continent's other lands
## (the active land does it; a streamed neighbour has no need).
func build_steps(parent: Node3D, far := true) -> Array[Callable]:
	var steps: Array[Callable] = [_step_begin.bind(parent)]
	for i in ceili((float(data.size) + 1.0) / GRID_ROWS_PER_STEP):
		steps.append(_grid_fill.bind(GRID_ROWS_PER_STEP))
	steps.append(_terrain)
	steps.append(_sea)
	steps.append(_horizon)
	if far:
		steps.append(_far_lands)
	steps.append(_step_kits)
	var hs: Array = data.houses
	for i in range(0, hs.size(), HOUSES_PER_STEP):
		steps.append(_step_houses.bind(i))
	steps.append(_step_village)
	steps.append(_step_landmarks)
	steps.append(_step_structures)
	steps.append(_step_props)
	steps.append(_vegetation)
	for i in VEG_KINDS_MAX:
		steps.append(_veg_scatter_next)
	steps.append(_step_finish)
	return steps


func _step_begin(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Region"
	parent.add_child(root)
	body = StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_make_materials()
	_grid_begin()


func _step_kits() -> void:
	_kit = MeshKit.new()
	_kit.set_scale(&"plaster", 2.2)
	_kit.set_scale(&"stone", 2.4)
	_kit.set_scale(&"floor", 2.6)
	_timber = str(data.get("house_style", "")) == "timber"
	# All timber houses share one kit and become one mesh with one surface
	# per material: the village costs ~10 draws per pass instead of ~10 per
	# house (the village is compact, so per-house culling would save little).
	_houses_kit = ModuleKit.new() if _timber else null


func _step_houses(from: int) -> void:
	for h: Array in (data.houses as Array).slice(from, from + HOUSES_PER_STEP):
		if _timber:
			_timber_house(h, _houses_kit)
		else:
			var type: String = h[2] if h.size() > 2 and h[2] is String else \
				GreekHouse.type_for((data.houses as Array).find(h), int(data.seed))
			_house(_kit, h[0], float(h[1]), type)


func _step_village() -> void:
	if _timber:
		var mi := MeshInstance3D.new()
		mi.name = "Houses"
		mi.mesh = _houses_kit.commit()
		root.add_child(mi)
		VillageDressing.build(self)
	for f: Array in _footings:
		var fb: Vector3 = f[0]
		var fs: Vector3 = f[1]
		_kit.block(&"stone", fb - Vector3(0, 1.2, 0), Vector3(fs.x + 0.4, 1.25, fs.z + 0.4))
	_benches(_kit)


func _step_landmarks() -> void:
	match str(data.get("kit", "greece")):
		"ash":
			AshKit.build(self, _kit)
		"frost":
			FrostKit.build(self, _kit)
		"echo":
			_lighthouse(_kit, data.lighthouse)
			_echo_stones(_kit)
			_ruins(_kit, "drowned_choir", 8, 6.5)
			_tide_steps(_kit)
			_crystals(_kit)
		"wild":
			WildKit.build(self, _kit)
		_:
			_temple(_kit, data.temple)
			_forge(_kit, data.forge)
			_agora(_kit, data.agora)
			_ruins(_kit, "ruins", 7, 9.0)
			_watchtower(_kit)
			_sea_gate(_kit)


func _step_structures() -> void:
	for pd: Dictionary in data.get("portals", []):
		_waystone(_kit, pd)
	_paths(_kit)
	_wear_paths()
	_lava_pools(_kit)
	var mi := MeshInstance3D.new()
	mi.name = "Structures"
	mi.mesh = _kit.commit(mats)
	root.add_child(mi)
	_kit = null
	_houses_kit = null
	_lamps()


## Cliffs and arches on the outskirts, once the roads are known.
func _step_props() -> void:
	match str(data.get("kit", "greece")):
		"wild":
			EnvProps.outskirts(self, 5, ["cliff_b", "cliff_c", "stone_arch", "cliff_a"])
		"frost":
			EnvProps.outskirts(self, 4, ["cliff_a", "cliff_c", "cliff_b"])
		"ash":
			EnvProps.outskirts(self, 3, ["cliff_a", "stone_arch", "cliff_c"])
		"echo":
			EnvProps.outskirts(self, 2, ["stone_arch", "cliff_c"])
		_:
			EnvProps.outskirts(self, 3, ["cliff_c", "cliff_b", "stone_arch"])


func _step_finish() -> void:
	while not _veg.is_empty() and not (_veg.kinds as Array).is_empty():
		_veg_scatter_next()   # more kinds than steps: finish them here
	_veg = {}
	if snowy() and snow_detail():
		_snow_cover()
	spawn = ground(data.spawn) + Vector3.UP * 0.2
	var sf: Vector2 = data.spawn_facing
	spawn_facing = Vector3(sf.x, 0, sf.y).normalized()


const GRID_ROWS_PER_STEP := 12
const HOUSES_PER_STEP := 2
var _kit: MeshKit
var _houses_kit: ModuleKit
var _timber := false


# --------------------------------------------------------------------------

func _tex(set_name: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base := "res://assets/materials/%s/%s_%s.jpg"
	m.albedo_texture = load(base % [set_name, set_name, "color"])
	m.normal_enabled = true
	m.normal_texture = load(base % [set_name, set_name, "normalgl"])
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## A colour from the region's palette (Greek defaults).
func _pal(key: String, fallback: Color) -> Color:
	var p: Dictionary = data.get("palette", {})
	return Color(p[key]) if p.has(key) else fallback


func _make_materials() -> void:
	mats[&"plaster"] = _tex("plaster", _pal("plaster", Color(0.95, 0.93, 0.88)))
	mats[&"stone"] = _tex("limestone", _pal("stone", Color(0.92, 0.9, 0.84)))
	mats[&"floor"] = _tex("cobble", _pal("floor", Color(0.85, 0.82, 0.76)))
	mats[&"marble"] = DimensionBuilder._plain(_pal("marble", Color(0.93, 0.91, 0.87)), 0.45)
	mats[&"roof"] = DimensionBuilder._plain(_pal("roof", Color(0.68, 0.3, 0.18)), 0.75)
	mats[&"crystal"] = DimensionBuilder._glow(_pal("glow", Color(0.55, 0.7, 1.0)), 0.9)
	mats[&"shard"] = DimensionBuilder.crystal_material(_pal("glow", Color(0.55, 0.7, 1.0)), 1.6, 0.78)
	mats[&"portal"] = DimensionBuilder._glow(_pal("glow", Color(0.55, 0.7, 1.0)), 3.0)
	mats[&"door"] = DimensionBuilder._plain(_pal("door", Color(0.16, 0.32, 0.5)), 0.6)
	mats[&"wood"] = _tex("wood", Color(0.62, 0.46, 0.3))
	mats[&"trunk"] = DimensionBuilder._plain(Color(0.32, 0.25, 0.18), 0.9)
	mats[&"olive"] = DimensionBuilder._plain(Color(0.38, 0.45, 0.28), 0.9)
	mats[&"metal"] = DimensionBuilder._plain(Color(0.15, 0.15, 0.16), 0.35, 0.85)
	mats[&"ember"] = DimensionBuilder._glow(Color(1.0, 0.36, 0.1), 1.4)
	mats[&"water"] = DimensionBuilder._plain(Color(0.2, 0.5, 0.65), 0.1, 0.2)
	mats[&"gate"] = DimensionBuilder._glow(Color(0.83, 0.64, 0.29), 2.4)


func _terrain() -> void:
	var size: float = data.size
	var n := int(size / MESH_STEP)
	var half := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass := _pal("grass", Color(0.62, 0.66, 0.42))
	var dry := _pal("dry", Color(0.78, 0.7, 0.5))
	var sand := _pal("sand", Color(0.92, 0.85, 0.66))
	var rock := _pal("rock", Color(0.7, 0.68, 0.64))
	for zi in n + 1:
		for xi in n + 1:
			var x := -half + xi * MESH_STEP
			var z := -half + zi * MESH_STEP
			# from the grid: vertex (xi, zi) is grid sample (2xi, 2zi); the
			# normal from the neighbouring samples one metre either side
			var gx := xi * 2
			var gz := zi * 2
			var h := grid[gz * grid_w + gx]
			var hx := (grid[gz * grid_w + mini(gx + 1, grid_w - 1)] - grid[gz * grid_w + maxi(gx - 1, 0)]) / float(mini(gx + 1, grid_w - 1) - maxi(gx - 1, 0))
			var hz := (grid[mini(gz + 1, grid_w - 1) * grid_w + gx] - grid[maxi(gz - 1, 0) * grid_w + gx]) / float(mini(gz + 1, grid_w - 1) - maxi(gz - 1, 0))
			var nrm := Vector3(-hx, 1.0, -hz).normalized()
			var c := grass.lerp(dry, clampf(0.5 + detail.get_noise_2d(x * 0.4, z * 0.4), 0.0, 1.0))
			# Rock on slopes and sand at the shore are blended in the shader
			# (shaders/terrain.gdshader) from these two weights.
			var rock_w := smoothstep(0.82, 0.62, nrm.y)
			var sand_w := 1.0 - smoothstep(0.5 + 0.4 * detail.get_noise_2d(x * 0.9, z * 0.9), 1.6, h)
			st.set_color(c)
			st.set_normal(nrm)
			st.set_uv(Vector2(x, z) / 3.0)
			st.set_uv2(Vector2(rock_w, sand_w))
			st.add_vertex(Vector3(x, h, z))
	for zi in n:
		for xi in n:
			var i := zi * (n + 1) + xi
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + n + 1)
			st.add_index(i + 1)
			st.add_index(i + n + 2)
			st.add_index(i + n + 1)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/terrain.gdshader")
	var tp := "res://assets/materials/%s/%s_%s.jpg"
	m.set_shader_parameter("grass_tex", load(tp % ["grass", "grass", "color"]))
	m.set_shader_parameter("grass_nrm", load(tp % ["grass", "grass", "normalgl"]))
	m.set_shader_parameter("rock_tex", load(tp % ["rock", "rock", "color"]))
	m.set_shader_parameter("rock_nrm", load(tp % ["rock", "rock", "normalgl"]))
	m.set_shader_parameter("rock_tint", rock)
	m.set_shader_parameter("sand_tint", sand)
	m.set_shader_parameter("sea_level", SEA_LEVEL)
	var pn := NoiseTexture2D.new()
	pn.seamless = true
	pn.width = 256
	pn.height = 256
	pn.noise = FastNoiseLite.new()
	(pn.noise as FastNoiseLite).seed = int(data.seed) + 3
	(pn.noise as FastNoiseLite).frequency = 0.035
	m.set_shader_parameter("puddle_noise", pn)
	mi.material_override = m
	terrain_material = m
	terrain_node = mi
	root.add_child(mi)
	# Collision: one-metre heightmap from the same function.
	var w := int(size) + 1
	var hm := HeightMapShape3D.new()
	hm.map_width = w
	hm.map_depth = w
	hm.map_data = grid   # the same one-metre grid
	assert(w == grid_w)
	var cs := CollisionShape3D.new()
	cs.shape = hm
	body.add_child(cs)


## The sea: a large plane whose shader knows the island's depth from a
## baked height map (shaders/sea.gdshader), for shallows, a shore foam line
## and an opaque deep that hides the terrain mesh's square edge.
func _sea() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	# ~4.5 m between vertices: enough for the long swell (13 to 31 m waves)
	pm.subdivide_width = 199
	pm.subdivide_depth = 199
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sea.gdshader")
	var deep := _pal("sea", Color(0.1, 0.36, 0.55))
	m.set_shader_parameter("deep", deep.darkened(0.25))
	m.set_shader_parameter("shelf", deep.lerp(Color(0.12, 0.5, 0.55), 0.45))
	m.set_shader_parameter("shallow", deep.lerp(Color(0.25, 0.75, 0.7), 0.55))
	m.set_shader_parameter("height_map", height_texture())
	m.set_shader_parameter("map_size", float(data.size))
	var wn := NoiseTexture2D.new()
	wn.seamless = true
	wn.as_normal_map = true
	wn.bump_strength = 6.0
	wn.width = 256
	wn.height = 256
	wn.noise = FastNoiseLite.new()
	(wn.noise as FastNoiseLite).frequency = 0.03
	m.set_shader_parameter("wave_nrm", wn)
	var fn := NoiseTexture2D.new()
	fn.seamless = true
	fn.width = 128
	fn.height = 128
	fn.noise = FastNoiseLite.new()
	(fn.noise as FastNoiseLite).frequency = 0.06
	m.set_shader_parameter("foam_noise", fn)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = SEA_LEVEL
	# the swell lifts the surface a little past its own box
	mi.extra_cull_margin = 2.0
	root.add_child(mi)
	sea_material = m
	sea_node = mi
	# A seabed under the whole sea: the terrain ends at the map's edge, and
	# a diver out past it must not sink forever.
	_box_collider(Vector3(0, -8.05, 0), Vector3(900, 2.0, 900))


## The island heights on the same grid as the terrain, as a float texture
## (one texel per metre) for the sea shader. Half float (RH), not RF: Vulkan
## only guarantees linear filtering of 16-bit floats, and phone GPUs (Mali,
## Adreno) read an RF texture as 0 when filtered, so the sea took itself for
## 0 m deep and drew shore foam over its whole surface (a white sea on
## Android). Half float keeps a centimetre of precision at these heights.
func height_texture() -> ImageTexture:
	var size: float = data.size
	var w := int(size) + 1
	var half := size * 0.5
	var img := Image.create_empty(w, w, false, Image.FORMAT_RH)
	if grid_rows >= grid_w and grid_w == w:
		for zi in w:
			for xi in w:
				img.set_pixel(xi, zi, Color(grid[zi * w + xi], 0, 0))
	else:
		for zi in w:
			for xi in w:
				img.set_pixel(xi, zi, Color(height_at(-half + xi * size / (w - 1), -half + zi * size / (w - 1)), 0, 0))
	return ImageTexture.create_from_image(img)


## Distant islands on the horizon for depth: low, flat-shaded ridges far
## past the playable area, hazed by their own shader (horizon.gdshader).
func _horizon() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.seed) + 31
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/horizon.gdshader")
	mat.set_shader_parameter("rock", _pal("rock", Color(0.7, 0.68, 0.64)).darkened(0.6))
	if snowy():
		mat.set_shader_parameter("snow_line", 6.0)   # the far islands are white to the shore
	horizon_material = mat
	var count := 9
	for i in count:
		var ang := TAU * (float(i) + rng.randf_range(0.1, 0.8)) / float(count)
		var dist := rng.randf_range(260.0, 380.0)
		if _over_land(Vector2(cos(ang), sin(ang)) * dist):
			continue
		var mi := MeshInstance3D.new()
		mi.name = "HorizonIsland%d" % i
		mi.mesh = _ridge_mesh(rng, rng.randf_range(70.0, 150.0), rng.randf_range(22.0, 58.0))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(ang) * dist, SEA_LEVEL - 1.0, sin(ang) * dist)
		mi.rotation.y = -ang + PI * 0.5
		root.add_child(mi)
		horizon_nodes.append(mi)


## True where a point (this realm's coordinates) is over another land of
## the continent, where a made-up horizon island must not stand.
func _over_land(p: Vector2) -> bool:
	if region_id == "":
		return false
	var w := p + Continent.offset(region_id)
	for id: String in Continent.OFFSET:
		if id != region_id and w.distance_to(Continent.offset(id)) < Continent.HALF + 70.0:
			return true
	return false


## The continent's other lands, drawn where they lie: each a coarse
## terrain from its own height function and palette, no collision (you
## never stand on one: crossing a border loads that land). Their passes
## meet ours at the border at the same height.
const FAR_STEP := 5.0
var far_lands: Array[MeshInstance3D] = []
var far_material: ShaderMaterial


func _far_lands() -> void:
	if region_id == "" or not far_lands.is_empty():
		return
	far_material = ShaderMaterial.new()
	far_material.shader = preload("res://shaders/far_land.gdshader")
	for id: String in Continent.OFFSET:
		# beyond two tiles a land is lost in the haze; not drawn at all
		if id == region_id or Continent.tiles_apart(id, region_id) > 2:
			continue
		if not _far_mesh_cache.has(id):
			_far_mesh_cache[id] = RegionBuilder.new(RegionData.region(id)).far_mesh()
		var mi := MeshInstance3D.new()
		mi.name = "FarLand_" + id
		mi.mesh = _far_mesh_cache[id]
		mi.material_override = far_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at := Continent.offset(id) - Continent.offset(region_id)
		mi.position = Vector3(at.x, 0, at.y)
		root.add_child(mi)
		far_lands.append(mi)


## Each land's far mesh, made once per run (they never change).
static var _far_mesh_cache := {}
var sea_node: MeshInstance3D
var horizon_nodes: Array[MeshInstance3D] = []


## The land you stand in shows its sea, horizon and the far lands round
## it; a streamed neighbour shows only its ground (the active land's sea
## and sky are the ones in view).
func activate(on: bool) -> void:
	if on:
		_far_lands()
	if sea_node:
		sea_node.visible = on
	for h: MeshInstance3D in horizon_nodes:
		h.visible = on
	for f: MeshInstance3D in far_lands:
		f.visible = on


## Hides or shows one far land (a neighbour streamed in full replaces it).
func set_far_visible(id: String, on: bool) -> void:
	for f: MeshInstance3D in far_lands:
		if f.name == "FarLand_" + id:
			f.visible = on


## This land as a coarse, vertex-coloured terrain mesh (for far views).
func far_mesh() -> ArrayMesh:
	var n := int(Continent.TILE / FAR_STEP) + 1
	var half := Continent.HALF
	var grass := _pal("grass", Color(0.45, 0.5, 0.28))
	var sand := _pal("sand", Color(0.76, 0.7, 0.55))
	var rock := _pal("rock", Color(0.5, 0.48, 0.45))
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for zi in n:
		for xi in n:
			hs[zi * n + xi] = height_at(-half + xi * FAR_STEP, -half + zi * FAR_STEP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in n:
		for xi in n:
			var h := hs[zi * n + xi]
			var x := -half + xi * FAR_STEP
			var z := -half + zi * FAR_STEP
			var c := grass.lerp(_pal("dry", grass), clampf(0.5 + detail.get_noise_2d(x * 0.4, z * 0.4), 0.0, 1.0))
			# woods: darker patches where this land grows its trees
			var wood := smoothstep(0.05, 0.35, noise.get_noise_2d(x * 2.1 + 40.0, z * 2.1))
			if snowy():
				c = Color(0.8, 0.83, 0.88).lerp(Color(0.2, 0.27, 0.25), wood * 0.85)
			else:
				c = c.lerp(c.darkened(0.45), wood * 0.8)
			if h < SEA_LEVEL + 1.2:
				c = sand.lerp(sand.darkened(0.5), clampf(-h / 4.0, 0.0, 1.0))
			elif h > float(data.relief) * 0.95:
				c = c.lerp(rock, 0.55)
			var hx := hs[zi * n + mini(xi + 1, n - 1)] - hs[zi * n + maxi(xi - 1, 0)]
			var hz := hs[mini(zi + 1, n - 1) * n + xi] - hs[maxi(zi - 1, 0) * n + xi]
			st.set_normal(Vector3(-hx, 2.0 * FAR_STEP, -hz).normalized())
			st.set_color(c.srgb_to_linear())   # the shader takes COLOR as linear
			st.add_vertex(Vector3(-half + xi * FAR_STEP, h, -half + zi * FAR_STEP))
	for zi in n - 1:
		for xi in n - 1:
			var i := zi * n + xi
			# skip quads wholly under the sea: they are never seen
			if maxf(maxf(hs[i], hs[i + 1]), maxf(hs[i + n], hs[i + n + 1])) < SEA_LEVEL - 1.5:
				continue
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + n)
			st.add_index(i + 1)
			st.add_index(i + n + 1)
			st.add_index(i + n)
	return st.commit()


## A long, low island ridge: a grid along its length with a noisy crest.
static func _ridge_mesh(rng: RandomNumberGenerator, length: float, peak: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 22
	var nz := 4
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = 0.08
	var pts := []
	for zi in nz + 1:
		var row := []
		var fz := float(zi) / nz * 2.0 - 1.0
		for xi in nx + 1:
			var fx := float(xi) / nx * 2.0 - 1.0
			var crest := pow(1.0 - absf(fx), 1.4) * (0.55 + 0.75 * absf(n.get_noise_1d(xi * 4.0)))
			var h := peak * crest * (1.0 - absf(fz))
			if zi == 0 or zi == nz or xi == 0 or xi == nx:
				h = -2.0
			row.append(Vector3(fx * length * 0.5, h, fz * length * 0.18 * (1.0 - fx * fx * 0.5)))
		pts.append(row)
	for zi in nz:
		for xi in nx:
			var a: Vector3 = pts[zi][xi]
			var b: Vector3 = pts[zi][xi + 1]
			var c: Vector3 = pts[zi + 1][xi]
			var d: Vector3 = pts[zi + 1][xi + 1]
			for tri in [[a, c, b], [b, c, d]]:
				var nrm: Vector3 = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				for v: Vector3 in tri:
					st.set_normal(nrm)
					st.add_vertex(v)
	return st.commit()


func _box_collider(center: Vector3, size: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = center
	cs.rotation.y = yaw
	body.add_child(cs)


func _cyl_collider(center: Vector3, radius: float, height: float) -> void:
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	cs.shape = s
	cs.position = center
	body.add_child(cs)


var house_types: Array = []   # the GreekHouse type of each house, in order


## Aegean stone house modelled in Sculta (GreekHouse): the type the land's
## data names (or the three in turn), its long side along X (yaw 0) or Z
## (yaw PI/2) as the layout says, its door on the long side facing the
## settlement centre.
## Merged into the region's kit, so it adds no draw calls.
func _house(kit: MeshKit, at: Vector2, yaw_hint: float, type: String) -> void:
	house_types.append(type)
	var t: Dictionary = GreekHouse.TYPES[type]
	var fp: Vector2 = t.size
	var sideways := absf(yaw_hint) > 0.1
	var to: Vector2 = (data.settlement.center as Vector2) - at
	var yaw := (PI * 0.5 if to.x >= 0.0 else -PI * 0.5) if sideways else (0.0 if to.y >= 0.0 else PI)
	var height := float(t.eaves) + float(t.ridge)
	var sz := Vector3(fp.y, height, fp.x) if sideways else Vector3(fp.x, height, fp.y)
	var base := ground(at)
	# the footprint's lowest corner sets the floor so no wall floats; the
	# footing fills the slope below
	for cx: float in [-0.5, 0.5]:
		for cz: float in [-0.5, 0.5]:
			base.y = minf(base.y, height_at(base.x + cx * sz.x, base.z + cz * sz.z))
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	# an off-centre door goes on the side nearer the square: mirror the
	# house when the model's door side points away from it
	if float(t.door_x) != 0.0:
		var door_side := xf.basis * Vector3(signf(float(t.door_x)), 0, 0)
		if door_side.dot(Vector3(to.x, 0, to.y)) < 0.0:
			xf.basis = xf.basis * Basis.from_scale(Vector3(-1, 1, 1))
	GreekHouse.add(kit, type, xf)
	_box_collider(base + Vector3(0, sz.y * 0.5, 0), sz)
	for post: Vector2 in t.get("posts", []):
		var pp := xf * Vector3(post.x, 0, post.y)
		_box_collider(pp + Vector3(0, 1.3, 0), Vector3(0.2, 2.6, 0.2))
	_footing(base, Vector3(sz.x, 0, sz.z))
	var dn := xf.basis * Vector3(0, 0, 1)
	var door_c := xf * Vector3(float(t.door_x), 0, fp.y * 0.5)
	_house_props(kit, xf, fp, door_c, dn)
	var outside := door_c + dn * 1.1
	outside.y = height_at(outside.x, outside.z)
	doors.append([at, outside])


## Signs of life round a house, in materials the village already uses (no
## draw calls of their own): amphorae by the door and a woodpile against
## the gable wall.
func _house_props(kit: MeshKit, xf: Transform3D, fp: Vector2, door_c: Vector3, dn: Vector3) -> void:
	var side := Vector3(dn.z, 0, -dn.x)
	for sgn: float in [-1.0, 1.0]:
		var a := door_c + dn * 0.7 + side * sgn * 1.15
		a.y = height_at(a.x, a.z)
		kit.cylinder(&"roof", a, 0.16, 0.3, 0.45, 10, false)
		kit.cylinder(&"roof", a + Vector3(0, 0.45, 0), 0.3, 0.12, 0.35, 10, false)
		kit.cylinder(&"roof", a + Vector3(0, 0.8, 0), 0.1, 0.13, 0.12, 8)
	# woodpile: split logs stacked against the gable end away from the door
	var keep := kit.xform
	kit.xform = xf
	var gx := fp.x * 0.5 + 0.45
	for row in 3:
		for i in 4 - row:
			var z := -fp.y * 0.25 + (float(i) - (3 - row) * 0.5) * 0.3
			kit.block(&"wood", Vector3(gx, 0.14 + row * 0.24, z), Vector3(0.75, 0.22, 0.26))
	kit.xform = keep


## Half-timbered house from the Medieval Village MegaKit (VillageHouse),
## turned so its door faces the settlement centre. Entry: [XZ, yaw (unused),
## cells across, cells deep, floors] (cells are 2 m; defaults 2 x 3 x 2).
func _timber_house(h: Array, mk: ModuleKit) -> void:
	var at: Vector2 = h[0]
	var w: int = h[2] if h.size() > 2 else 2
	var d: int = h[3] if h.size() > 3 else 3
	var floors: int = h[4] if h.size() > 4 else 2
	var c: Vector2 = data.settlement.center
	var to := (c - at)
	# snap the door direction to the nearest axis
	var yaw := snappedf(atan2(to.x, to.y), PI * 0.5)
	var base := ground(at)
	# the footprint's lowest corner decides the floor so no wall floats
	var half := Vector2(w, d)
	var low := base.y
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var p := Vector3(cx * half.x, 0, cz * half.y).rotated(Vector3.UP, yaw)
			low = minf(low, height_at(base.x + p.x, base.z + p.z))
	base.y = low
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	var info := VillageHouse.build(mk, xf, w, d, floors, _rng, _rng.randf() < 0.7)
	var sz: Vector3 = info.size
	if absf(sin(yaw)) > 0.5:
		sz = Vector3(sz.z, sz.y, sz.x)
	_box_collider(base + Vector3(0, sz.y * 0.5, 0), sz)
	# stone footing down into the slope
	_footing(base, sz)
	var outside: Vector3 = xf * (info.door as Vector3)
	outside.y = height_at(outside.x, outside.z)
	doors.append([at, outside])


var _footings: Array = []


func _footing(base: Vector3, sz: Vector3) -> void:
	_footings.append([base, sz])


## A plain stone bench at each spot a villager's schedule says they sit,
## its back to the settlement edge so the sitter looks into the square.
func _benches(kit: MeshKit) -> void:
	for id: String in data.get("npcs", {}):
		for e: Array in data.npcs[id].schedule:
			if e.size() < 3 or str(e[2]) != "sit":
				continue
			var at: Vector2 = e[1]
			var face2 := (-at).normalized() if at.length() > 0.5 else Vector2(0, 1)
			var face := Vector3(face2.x, 0, face2.y)
			var seat := ground(at)
			var side := Vector3(face.z, 0, -face.x)
			var along_x := absf(side.x) > absf(side.z)
			var sz := Vector3(1.8, 0.42, 0.55) if along_x else Vector3(0.55, 0.42, 1.8)
			var c := seat - face * 0.12
			kit.block(&"stone", c + Vector3(0, 0.32, 0), sz * Vector3(1, 0, 1) + Vector3(0, 0.12, 0))
			for sg: float in [-0.65, 0.65]:
				var leg := Vector3(0.22, 0.34, 0.45) if along_x else Vector3(0.45, 0.34, 0.22)
				kit.block(&"stone", c + side * sg, leg)
			_box_collider(c + Vector3(0, 0.22, 0), sz)
			benches.append([seat, face])


## Cobbled paths from the village to every named area: a bent strip that
## follows the ground, in the village's paving material (no extra draw).
## Stops at the shore. Vegetation keeps off them (see path_distance).
var paths: Array = []   # Array of PackedVector2Array


func _paths(kit: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.seed) * 13 + 5
	var st: Dictionary = data.settlement
	var c0: Vector2 = st.center
	for id: String in data.areas:
		var ac: Vector2 = data.areas[id].center
		var dir := (ac - c0).normalized()
		var a := c0 + dir * (float(st.radius) + 0.5)
		var b := ac - dir * maxf(area_radius(id) * 0.5, 2.0)
		if a.distance_to(b) < 6.0:
			continue
		var mid := (a + b) * 0.5 + Vector2(-dir.y, dir.x) * rng.randf_range(-0.12, 0.12) * a.distance_to(b)
		var pts := PackedVector2Array()
		var n := int(a.distance_to(b) / 1.2) + 1
		for i in n + 1:
			var t := float(i) / n
			var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			if height_at(p.x, p.y) < SEA_LEVEL + 0.9:
				break
			pts.append(p)
		if pts.size() < 3:
			continue
		# footpaths to the named areas are trodden earth (_wear_paths), not
		# paved; the roads below keep their cobbles
		paths.append(pts)
	# A wild tile's roads run from its waycamp to each pass.
	if data.get("roads_to_passes", false):
		for ps: Dictionary in passes:
			var a: Vector2 = c0 + (ps.from as Vector2).normalized() * (float(st.radius) + 0.5)
			var b: Vector2 = ps.from
			var dir := (b - a).normalized()
			var mid := (a + b) * 0.5 + Vector2(-dir.y, dir.x) * rng.randf_range(-0.15, 0.15) * a.distance_to(b)
			var pts := PackedVector2Array()
			var n := int(a.distance_to(b) / 1.5) + 1
			for i in n + 1:
				var t := float(i) / n
				pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
			paths.append(pts)
			_path_strip(kit, pts, 1.6)
	# The pass roads, wider, from inland out to the border; the land on the
	# other side carries the same road on.
	for ps: Dictionary in passes:
		var a: Vector2 = ps.from
		var b: Vector2 = ps.edge - ps.dir * 0.3
		var pts := PackedVector2Array()
		var n := int(a.distance_to(b) / 1.5) + 1
		for i in n + 1:
			pts.append(a.lerp(b, float(i) / n))
		paths.append(pts)
		_path_strip(kit, pts, 1.8)
		_pass_marker(kit, ps)


var terrain_node: MeshInstance3D
const WEAR_INNER := 1.2   # metres from a path's line: fully trodden
const WEAR_OUTER := 3.4   # where the grass takes over again


## Worn earth along every path and road: the terrain's vertex alpha drops
## near a path's line (1 - wear), and the terrain shader turns that into
## packed earth with the grass trodden away. Stamped from the path points,
## so it costs a few thousand vertex updates, not a search per vertex.
func _wear_paths() -> void:
	if paths.is_empty() or terrain_node == null:
		return
	var size: float = data.size
	var half := size * 0.5
	var n := int(size / MESH_STEP)
	var wear := PackedFloat32Array()
	wear.resize((n + 1) * (n + 1))
	var reach := ceili(WEAR_OUTER / MESH_STEP)
	for pts: PackedVector2Array in paths:
		for i in pts.size():
			# fill between points so long road segments wear evenly
			var a := pts[i]
			var b := pts[mini(i + 1, pts.size() - 1)]
			var steps := maxi(1, ceili(a.distance_to(b) / 0.8))
			for k in steps:
				var p := a.lerp(b, float(k) / steps)
				var cx := roundi((p.x + half) / MESH_STEP)
				var cz := roundi((p.y + half) / MESH_STEP)
				for zi in range(maxi(cz - reach, 0), mini(cz + reach, n) + 1):
					for xi in range(maxi(cx - reach, 0), mini(cx + reach, n) + 1):
						var d := p.distance_to(Vector2(-half + xi * MESH_STEP, -half + zi * MESH_STEP))
						var w := 1.0 - smoothstep(WEAR_INNER, WEAR_OUTER, d)
						var gi := zi * (n + 1) + xi
						if w > wear[gi]:
							wear[gi] = w
	var arr := terrain_node.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in v.size():
		var xi := clampi(roundi((v[i].x + half) / MESH_STEP), 0, n)
		var zi := clampi(roundi((v[i].z + half) / MESH_STEP), 0, n)
		col[i].a = 1.0 - wear[zi * (n + 1) + xi]
	arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	terrain_node.mesh = m


## How trodden the ground is at XZ, 0..1, as _wear_paths left it on the
## terrain (nearest vertex).
func wear_at(p: Vector2) -> float:
	if terrain_node == null:
		return 0.0
	var size: float = data.size
	var n := int(size / MESH_STEP)
	var xi := clampi(roundi((p.x + size * 0.5) / MESH_STEP), 0, n)
	var zi := clampi(roundi((p.y + size * 0.5) / MESH_STEP), 0, n)
	var arr := terrain_node.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in v.size():
		if roundi((v[i].x + size * 0.5) / MESH_STEP) == xi and roundi((v[i].z + size * 0.5) / MESH_STEP) == zi:
			return 1.0 - col[i].a
	return 0.0


func _path_strip(kit: MeshKit, pts: PackedVector2Array, half: float) -> void:
	var prev_l := Vector3.ZERO
	var prev_c := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in pts.size():
		var p := pts[i]
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-d.y, d.x) * half
		var l := Vector3(p.x + side.x, 0, p.y + side.y)
		var r := Vector3(p.x - side.x, 0, p.y - side.y)
		var c := Vector3(p.x, 0, p.y)
		l.y = height_at(l.x, l.z) + 0.05
		r.y = height_at(r.x, r.z) + 0.05
		c.y = height_at(c.x, c.z) + 0.06
		if i > 0:
			kit.quad(&"floor", prev_l, l, c, prev_c)
			kit.quad(&"floor", prev_c, c, r, prev_r)
		prev_l = l
		prev_c = c
		prev_r = r


## Two stone posts where a pass road meets the border, a lintel across.
func _pass_marker(kit: MeshKit, ps: Dictionary) -> void:
	var dir: Vector2 = ps.dir
	var side := Vector2(-dir.y, dir.x)
	var at: Vector2 = ps.edge - dir * 6.0
	for k in [-1.0, 1.0]:
		var q: Vector2 = at + side * 3.2 * k
		var g := ground(q)
		kit.block(&"stone", g + Vector3(0, -0.4, 0), Vector3(0.8, 4.6, 0.8))
		_box_collider(g + Vector3(0, 1.9, 0), Vector3(0.8, 4.6, 0.8))
	var mid := ground(at)
	var len_v := Vector3(side.x, 0, side.y) * 7.2 + Vector3(dir.x, 0, dir.y) * 0.9
	kit.block(&"stone", mid + Vector3(0, 4.0, 0), Vector3(absf(len_v.x) + 0.0, 0.6, absf(len_v.z)))


## Where the fire went (the Kingdom of Ash's burned areas and their edges).
func is_burned(p: Vector2) -> bool:
	for id: String in data.get("burned_areas", []):
		if p.distance_to(data.areas[id].center) < area_radius(id) + 14.0:
			return true
	return false


## How much the terrain is sand at (x, z), 0..1: the same weight the
## terrain shader blends with (see _terrain).
func sand_weight(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.5 + 0.4 * detail.get_noise_2d(x * 0.9, z * 0.9), 1.6, height_at(x, z))


## What a foot on the ground at `pos` steps in, for footprints
## (Reactions.ground_at): &"" on stone, paths, buildings and rock slopes;
## &"sand" on beaches; &"ash" where the fire went; &"mud" on earth in the
## rain (`wet` 0..1). In a snowy region (the Frostmarch) all open ground
## above the tide line is &"snow", and frozen ponds are &"ice".
func ground_kind(pos: Vector3, wet: float) -> StringName:
	var g := height_at(pos.x, pos.z)
	if absf(pos.y - g) > 0.3 or pos.y < SEA_LEVEL - 0.1:
		return &""          # on a floor, a bridge or a step; or under water
	var p := Vector2(pos.x, pos.z)
	if pond_at(p) >= 0:
		return &"ice"
	if path_distance(p) < 1.2:
		return &""          # paved path (trodden snow holds no prints)
	var slope := Vector3(height_at(pos.x - 0.5, pos.z) - height_at(pos.x + 0.5, pos.z), 1.0,
		height_at(pos.x, pos.z - 0.5) - height_at(pos.x, pos.z + 0.5)).normalized().y
	if slope < 0.72:
		return &""          # bare rock
	if snowy():
		# the terrain shader's snow line (terrain.gdshader) starts ~0.6 m
		# above the sea; below it is wet shingle
		return &"snow" if g > SEA_LEVEL + 0.6 else &""
	if sand_weight(pos.x, pos.z) > 0.5:
		return &"sand"
	if is_burned(p):
		return &"ash"
	if wet > 0.4:
		return &"mud"
	return &""


## Snow on buildings and rocks (a second, transparent pass) is skipped on
## low quality; the ground and the trees still carry snow in their own pass.
static func snow_detail() -> bool:
	return Settings.get_value("graphics/quality") != "low"


## The region lies under snow (data "snow" > 0).
func snowy() -> bool:
	return float(data.get("snow", 0.0)) > 0.0


## Index of the frozen pond whose ice covers p (data "ponds"), or -1.
func pond_at(p: Vector2) -> int:
	var ponds: Array = data.get("ponds", [])
	for i in ponds.size():
		if p.distance_to(ponds[i][0]) < float(ponds[i][1]):
			return i
	return -1


## Snow on everything built: a second pass (shaders/snow_cover.gdshader)
## over the region's own materials whitens what faces the sky (roofs, wall
## tops, ledges, the well's roof). Glowing and icy materials are left bare.
## The village kit's materials are shared with other regions, so meshes
## using them get their own copies.
var snow_pass: ShaderMaterial


func _snow_cover() -> void:
	snow_pass = ShaderMaterial.new()
	snow_pass.shader = preload("res://shaders/snow_cover.gdshader")
	var own := {}
	for k: StringName in mats:
		var m := mats[k] as BaseMaterial3D
		if m == null or k in [&"crystal", &"shard", &"portal", &"ember", &"gate", &"water"]:
			continue
		m.next_pass = snow_pass
		own[m] = true
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.name == &"Terrain" or mi.name == &"Sea" or str(mi.name).begins_with("Horizon") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null or own.has(m) or m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var d := m.duplicate() as BaseMaterial3D
			d.next_pass = snow_pass
			mi.set_surface_override_material(i, d)


## Distance from p to the nearest path centre line (INF with no paths).
func path_distance(p: Vector2) -> float:
	var best := INF
	for pts: PackedVector2Array in paths:
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			best = minf(best, p.distance_to(q))
	return best


## The temple: the detailed Greco-Roman model (EnvProps), its long axis
## north-south and its steps to the village. Colliders: the stepped
## platform, the two colonnades, the back wall; the altar is ours.
func _temple(kit: MeshKit, at: Vector2) -> void:
	var base := ground(at)
	var h := 11.3   # makes it 9 m wide and 14 m deep
	var t := EnvProps.place(self, "temple", base, h, 0.0, 0.25, [
		[Vector3(0, 0.055, -0.115), Vector3(1.0, 0.11, 0.77)],   # behind the steps' ramp
		[Vector3(-0.42, 0.5, -0.1), Vector3(0.1, 0.8, 0.7)],
		[Vector3(0.42, 0.5, -0.1), Vector3(0.1, 0.8, 0.7)],
		[Vector3(0, 0.5, -0.43), Vector3(0.84, 0.8, 0.06)],
	])
	var size: Vector3 = t.get_meta("size")
	prop_spots.append([at, maxf(size.x, size.z) * 0.5])
	var floor_y := base.y - 0.25 + size.y * 0.11
	# the front steps as a walkable ramp up to the floor
	var rise := floor_y - base.y
	var run := 3.2
	var front := base.z + size.z * 0.5
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x * 0.8, 0.2, sqrt(run * run + rise * rise))
	cs.shape = bs
	cs.position = Vector3(base.x, base.y + rise * 0.5 - 0.1, front - run * 0.5)
	cs.rotation.x = atan2(rise, run)
	body.add_child(cs)
	kit.block(&"marble", Vector3(base.x, floor_y, base.z - 1.0), Vector3(1.6, 1.0, 1.0))
	_box_collider(Vector3(base.x, floor_y + 0.5, base.z - 1.0), Vector3(1.6, 1.0, 1.0))


func _forge(kit: MeshKit, at: Vector2) -> void:
	var b := ground(at)
	kit.block(&"stone", b + Vector3(1.6, 0, 0), Vector3(1.6, 1.6, 2.2))
	kit.block(&"ember", b + Vector3(1.6, 1.6, 0), Vector3(1.0, 0.12, 1.4))
	kit.block(&"metal", b + Vector3(-0.4, 0, 0), Vector3(0.5, 0.7, 0.5))
	kit.block(&"metal", b + Vector3(-0.4, 0.7, 0), Vector3(1.1, 0.25, 0.45))
	# awning on four posts
	for c: Vector2 in [Vector2(-1.6, -1.6), Vector2(-1.6, 1.6), Vector2(2.6, -1.6), Vector2(2.6, 1.6)]:
		kit.cylinder(&"wood", b + Vector3(c.x, 0, c.y), 0.1, 0.1, 2.8, 6, false)
	kit.block(&"roof", b + Vector3(0.5, 2.8, 0), Vector3(4.8, 0.15, 3.8))
	_box_collider(b + Vector3(1.6, 0.8, 0), Vector3(1.6, 1.6, 2.2))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 1.6
	light.omni_range = 6.0
	root.add_child(light)
	light.position = b + Vector3(1.6, 2.0, 0)


func _agora(kit: MeshKit, at: Vector2) -> void:
	var b := ground(at)
	kit.cylinder(&"marble", b - Vector3(0, 0.3, 0), 2.2, 2.2, 0.85, 20)
	kit.cylinder(&"water", b + Vector3(0, 0.5, 0), 1.9, 1.9, 0.02, 20)
	kit.cylinder(&"marble", b, 0.35, 0.25, 1.8, 10)
	_cyl_collider(b + Vector3(0, 0.1, 0), 2.2, 0.85)
	# paving around the fountain
	kit.cylinder(&"floor", b - Vector3(0, 0.25, 0), 7.0, 7.0, 0.3, 28)


## A ruin at `area`: the detailed pieces (EnvProps) where the land has
## them, else a ring of broken columns; fallen blocks either way.
func _ruins(kit: MeshKit, area: String, columns: int, ring: float) -> void:
	var c := area_center(area)
	var kind := str(data.get("kit", "greece"))
	if kind == "wild":
		var towers := ["tower_a", "tower_b", "tower_c"]
		var at := c + Vector3(-ring * 0.55, 0, -ring * 0.45)
		at.y = height_at(at.x, at.z)
		EnvProps.place(self, towers[int(data.seed) % 3], at, 8.5, _rng.randf() * TAU, 0.5,
				[[Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8)]])
	elif kind == "greece":
		var cols := c + Vector3(0, 0, -ring * 0.6)
		cols.y = height_at(cols.x, cols.z)
		EnvProps.place(self, "doric", cols, 6.5, 0.15, 0.3, [[Vector3(0, 0.5, 0), Vector3(0.95, 1.0, 0.5)]])
		var sh := c + Vector3(ring * 0.65, 0, ring * 0.35)
		sh.y = height_at(sh.x, sh.z)
		EnvProps.place(self, "ruin_shrine", sh, 5.0, -0.6, 0.3, [[Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5)]])
	else:
		for i in columns:
			var a := TAU * i / float(columns)
			var p := c + Vector3(cos(a), 0, sin(a)) * ring
			p.y = height_at(p.x, p.z)
			var h := _rng.randf_range(0.8, 4.2)
			kit.cylinder(&"marble", p - Vector3(0, 0.3, 0), 0.42, 0.38, h + 0.3, 10)
			_cyl_collider(p + Vector3(0, h * 0.5, 0), 0.42, h)
	for i in 4:
		var p := c + Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
		p.y = height_at(p.x, p.z) - 0.2
		var s := Vector3(_rng.randf_range(1.2, 2.4), _rng.randf_range(0.5, 0.9), _rng.randf_range(0.8, 1.4))
		kit.block(&"stone", p, s)
		_box_collider(p + Vector3(0, s.y * 0.5, 0), s)


func _watchtower(kit: MeshKit) -> void:
	var c := area_center("watchtower") + Vector3(0, 0, 3.0)
	c.y = height_at(c.x, c.z)
	kit.block(&"stone", c - Vector3(0, 0.5, 0), Vector3(3.6, 9.5, 3.6))
	kit.block(&"stone", c + Vector3(0, 9.0, 0), Vector3(4.4, 0.5, 4.4))
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.9, 1.9]:
			kit.block(&"stone", c + Vector3(x, 9.5, z), Vector3(0.5, 0.9, 0.5))
	kit.block(&"door", c + Vector3(0, 0, -1.82), Vector3(1.0, 2.0, 0.08))
	_box_collider(c + Vector3(0, 4.25, 0), Vector3(3.6, 9.5, 3.6))
	var beacon := OmniLight3D.new()
	beacon.name = "Beacon"
	beacon.light_color = Color(1.0, 0.6, 0.3)
	beacon.light_energy = 0.0
	beacon.omni_range = 14.0
	root.add_child(beacon)
	beacon.position = c + Vector3(0, 10.5, 0)


func _sea_gate(kit: MeshKit) -> void:
	var c := area_center("sea_gate")
	gate_pos = c
	var yaw_dir := Vector3(1, 0, 0)
	var side := Vector3(0, 0, 1)
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = c + side * s * 2.0
		kit.cylinder(&"marble", p, 0.45, 0.4, 5.5, 12)
		_cyl_collider(p + Vector3(0, 2.75, 0), 0.45, 5.5)
	kit.block(&"marble", c + Vector3(0, 5.5, 0), Vector3(1.2, 0.7, 5.4))
	kit.block(&"gate", c + Vector3(0.0, 5.45, 0), Vector3(0.3, 0.1, 4.0))
	kit.block(&"marble", c - Vector3(0, 0.3, 0) - yaw_dir * 0.0, Vector3(3.0, 0.4, 5.0))


## Counts of placed vegetation, for tests and the perf probe.
var foliage_counts := {}
## Placed vegetation transforms per kind (kept for tests: the headless
## renderer does not keep MultiMesh instance data).
var foliage_xforms := {}


## Trees, bushes, ferns, rocks, flowers and grass from the CC0 nature kit,
## kept off the village, the named areas (fights and landmarks need open
## ground), the beaches and the sea. The olive grove gets its own small,
## grey-green trees. Uses its own random stream so the rest of the layout
## does not move when vegetation changes.
func _vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.seed) * 31 + 101
	# what grows follows the kit, or a wild tile's own flora (WildLands)
	var flora := str(data.get("flora", data.get("kit", "greece")))
	var echo := flora in ["echo", "ash", "fen"]   # dead trees, no olives
	var ash := flora == "ash"
	# Frostmarch: snow-laden pines, a few dead trees, rocks and bare scrub;
	# no flowers, and only wisps of dry grass poking through.
	var frost := flora in ["frost", "pine"]
	var q: float = Settings.quality_value(0.5, 1.0, 1.5, 1.9)
	var ir: float = data.island_radius
	var blocked: Array = []
	var st: Dictionary = data.settlement
	blocked.append([st.center, float(st.radius) + 4.0])
	for lv: Array in data.get("lava", []):
		blocked.append([lv[0], float(lv[1]) + 2.5])
	for id: String in data.areas:
		if id != "olive_grove":
			blocked.append([data.areas[id].center, area_radius(id) + 2.5])
	for ps: Array in prop_spots:
		blocked.append([ps[0], float(ps[1]) + 1.5])
	var free := func(p: Vector2, margin: float) -> bool:
		if p.length() > ir - 7.0 or height_at(p.x, p.y) < SEA_LEVEL + 1.1 or pond_at(p) >= 0:
			return false
		if path_distance(p) < 1.8 + margin:
			return false
		for b: Array in blocked:
			if p.distance_to(b[0]) < float(b[1]) + margin:
				return false
		return true
	var sample := func(n: int, margin: float, spacing: float, taken: Array) -> Array[Vector2]:
		var out: Array[Vector2] = []
		var tries := n * 12
		while out.size() < n and tries > 0:
			tries -= 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * (ir - 7.0)
			var p := Vector2(cos(a) * r, sin(a) * r)
			if not free.call(p, margin):
				continue
			var ok := true
			for t: Vector2 in taken:
				if t.distance_to(p) < spacing:
					ok = false
					break
			if ok:
				out.append(p)
				taken.append(p)
		return out
	var xf := func(p: Vector2, scale: float, sink := 0.08) -> Transform3D:
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
		return Transform3D(basis, Vector3(p.x, height_at(p.x, p.y) - sink, p.y))
	var groups := {}   # kind -> Array[Transform3D]
	var tints := {}    # kind -> Array[Color], per instance
	var add := func(kind: String, t: Transform3D, c := Color.WHITE) -> void:
		if not groups.has(kind):
			groups[kind] = [] as Array[Transform3D]
			tints[kind] = [] as Array[Color]
		(groups[kind] as Array[Transform3D]).append(t)
		(tints[kind] as Array[Color]).append(c)
	var taken: Array = []
	# Trees (with trunk colliders).
	var tree_kinds := ["DeadTree_2"] if echo else ["CommonTree_1", "CommonTree_2", "CommonTree_4"]
	if frost:
		tree_kinds = ["Pine_1", "Pine_3", "Pine_5", "Pine_1", "Pine_3", "DeadTree_2"]
	# Ash: the fire took the north and west; round the village the trees
	# still live, in autumn colour. burned() says where the fire went.
	var burned := func(p: Vector2) -> bool: return is_burned(p)
	var autumn := [Color(1.0, 0.6, 0.34), Color(1.0, 0.8, 0.44), Color(0.92, 0.46, 0.3), Color(0.86, 0.92, 0.56), Color(1.0, 0.7, 0.4)]
	var tree_count := int(data.get("trees", 95 if frost else 70))
	var spacing := 6.0 if frost else 7.0
	if flora == "wood":   # wild forest: close-set, mixed broadleaf
		tree_kinds = ["CommonTree_1", "CommonTree_2", "CommonTree_4", "CommonTree_1", "CommonTree_2", "TwistedTree_1", "CommonTree_4", "CommonTree_3"]
		spacing = 4.6
	for p: Vector2 in sample.call(int(tree_count * q), 2.0, spacing, taken):
		var k: String = tree_kinds[rng.randi() % tree_kinds.size()]
		var s := rng.randf_range(0.75, 1.15)
		var c := Color(1, 1, 1).lerp(Color(0.86, 0.95, 0.8), rng.randf())
		if frost:
			s = rng.randf_range(0.8, 1.35)
			c = Color(0.78, 0.86, 0.84).lerp(Color(0.95, 1.0, 0.95), rng.randf())   # dark, cold needles
		if ash and not burned.call(p):
			k = ["CommonTree_1", "CommonTree_3", "CommonTree_5", "TwistedTree_1", "CommonTree_2"][rng.randi() % 5]
			c = autumn[rng.randi() % autumn.size()]
			s = rng.randf_range(0.8, 1.25)
		elif ash:
			c = Color(0.42, 0.36, 0.32)
		add.call(k, xf.call(p, s), c)
		_cyl_collider(Vector3(p.x, height_at(p.x, p.y) + 1.5, p.y), 0.35 * s, 3.0)
	# The olive grove: small grey-green trees in loose rows.
	if data.areas.has("olive_grove"):
		var c: Vector2 = data.areas.olive_grove.center
		var r := area_radius("olive_grove") + 4.0
		var grove: Array = []
		for i in int(data.get("olives", 20)) * 3:
			if grove.size() >= int(data.get("olives", 20)):
				break
			var a := rng.randf() * TAU
			var p := c + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * r
			var ok := true
			for g: Vector2 in grove:
				ok = ok and g.distance_to(p) > 3.2
			if not ok or height_at(p.x, p.y) < SEA_LEVEL + 1.0 or path_distance(p) < 2.2:
				continue
			grove.append(p)
			var s := rng.randf_range(0.42, 0.55)
			add.call("CommonTree_2", xf.call(p, s), Color(0.8, 0.88, 0.74))
			_cyl_collider(Vector3(p.x, height_at(p.x, p.y) + 1.0, p.y), 0.22, 2.0)
	# Woods: on green lands a few clumps where trees of several kinds stand
	# close, with ferns and bushes beneath, tall grass at the edges and
	# deadwood (Sculta models) on the floor.
	if not echo and not frost:
		_woods(rng, free, taken, add, q)
	# Bushes, ferns, rocks.
	for p: Vector2 in sample.call(int(55 * q), 0.5, 2.5, taken):
		if ash and burned.call(p):   # nothing grows where the fire went: broken stone
			var s := rng.randf_range(0.35, 0.7)
			add.call("Rock_Medium_3", xf.call(p, s, 0.3 * s), Color(0.5, 0.44, 0.4))
			continue
		if frost:
			if rng.randf() < 0.55:
				var rs := rng.randf_range(0.3, 0.6)
				add.call("Rock_Medium_2", xf.call(p, rs, 0.3 * rs), Color(0.8, 0.84, 0.9))
			else:
				add.call("Bush_Common", xf.call(p, rng.randf_range(0.6, 1.0)), Color(0.7, 0.72, 0.62))
			continue
		if ash:
			add.call("Bush_Common_Flowers" if rng.randf() < 0.4 else "Bush_Common", xf.call(p, rng.randf_range(0.8, 1.3)),
					Color(1, 1, 1).lerp(Color(1.0, 0.78, 0.5), rng.randf() * 0.6))
			continue
		add.call("Fern_1" if echo or rng.randf() < 0.35 else "Bush_Common", xf.call(p, rng.randf_range(0.8, 1.3)))
	for p: Vector2 in sample.call(int(28 * q), 0.0, 4.0, taken):
		var k: String = ["Rock_Medium_1", "Rock_Medium_2"][rng.randi() % 2]
		var s := rng.randf_range(0.5, 1.2)
		add.call(k, xf.call(p, s, 0.35 * s))
		if s > 0.8:
			_cyl_collider(Vector3(p.x, height_at(p.x, p.y) + 0.6, p.y), 1.1 * s, 1.2)
	if (not echo or ash) and not frost:
		for p: Vector2 in sample.call(int(22 * q), 0.0, 1.5, taken):
			add.call("Flower_3_Group", xf.call(p, rng.randf_range(0.6, 0.9)))
	# Grass tufts everywhere there is open land (also between houses), on
	# a looser free test: only the plaza, the beaches and the sea are bare.
	var gn := int((380 if frost else 1400) * q)
	var grass_kind := "Grass_Wispy_Short" if frost else "Grass_Common_Short"
	var plaza: Vector2 = data.get("agora", data.get("lighthouse", st.center))
	for i in gn * 2:
		if (groups.get(grass_kind, []) as Array).size() >= gn:
			break
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * (ir - 6.0)
		if height_at(p.x, p.y) < SEA_LEVEL + 1.0 or p.distance_to(plaza) < 9.0 or path_distance(p) < WEAR_INNER + 0.6 or pond_at(p) >= 0:
			continue
		if frost:
			add.call(grass_kind, xf.call(p, rng.randf_range(0.5, 0.8), 0.02), Color(0.86, 0.8, 0.6).lerp(Color(0.7, 0.66, 0.5), rng.randf()))
			continue
		add.call(grass_kind, xf.call(p, rng.randf_range(0.35, 0.6), 0.02), Color(1, 1, 1).lerp(Color(0.85, 0.9, 0.62), rng.randf()))
	var veg := Node3D.new()
	veg.name = "Vegetation"
	root.add_child(veg)
	var tint_green := Color(0.95, 1.0, 0.92) if not echo else (Color(1.0, 0.96, 0.9) if ash else Color(0.72, 0.74, 1.0))
	if frost:
		tint_green = Color(0.92, 0.97, 1.0)
	# the planting is laid out; the kinds are scattered one per step
	foliage_node = veg
	_veg = {"node": veg, "groups": groups, "tints": tints, "green": tint_green, "echo": echo, "ash": ash,
		"snow": frost and snow_detail(), "kinds": groups.keys()}


## Woodland clumps, recorded in `woods` as [centre, radius] for tests and
## for anything that wants to know where the woods are.
var woods: Array = []
const WOOD_TREES := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "TwistedTree_1_Green"]


func _woods(rng: RandomNumberGenerator, free: Callable, taken: Array, add: Callable, q: float) -> void:
	var ir: float = data.island_radius
	var count := int(data.get("woods", 6))
	for ci in count:
		var c := Vector2.ZERO
		var found := false
		for attempt in 40:
			var a := rng.randf() * TAU
			c = Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * (ir - 14.0)
			var apart := true
			for w: Array in woods:
				apart = apart and c.distance_to(w[0]) > float(w[1]) + 14.0
			if apart and free.call(c, 7.0):
				found = true
				break
		if not found:
			continue
		var r := rng.randf_range(7.0, 11.0)
		woods.append([c, r])
		var trunks: Array[Vector2] = []
		var near := func(p: Vector2, list: Array, d: float) -> bool:
			for t: Vector2 in list:
				if t.distance_to(p) < d:
					return true
			return false
		# trees, thicker in the middle
		var want := int(rng.randf_range(9.0, 13.0) * q)
		for i in want * 3:
			if trunks.size() >= want:
				break
			var p := c + Vector2.from_angle(rng.randf() * TAU) * r * pow(rng.randf(), 0.7)
			if not free.call(p, 1.0) or near.call(p, taken, 3.4):
				continue
			trunks.append(p)
			taken.append(p)
			var s := rng.randf_range(0.8, 1.3)
			var k: String = WOOD_TREES[rng.randi() % WOOD_TREES.size()]
			var tint := Color(1, 1, 1).lerp(Color(0.8, 0.92, 0.74), rng.randf())
			add.call(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s),
				Vector3(p.x, height_at(p.x, p.y) - 0.08, p.y)), tint)
			_cyl_collider(Vector3(p.x, height_at(p.x, p.y) + 1.5, p.y), 0.35 * s, 3.0)
		# undergrowth under the crowns: ferns, bushes, a few flowering ones
		var under: Array = []
		for i in int(26 * q):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * r * 1.1 * sqrt(rng.randf())
			if not free.call(p, 0.3) or near.call(p, trunks, 1.1) or near.call(p, under, 1.0):
				continue
			under.append(p)
			var k := "Fern_1" if rng.randf() < 0.55 else ("Bush_Common" if rng.randf() < 0.75 else "Bush_Common_Flowers")
			add.call(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.25)),
				Vector3(p.x, height_at(p.x, p.y) - 0.05, p.y)))
		# tall grass in a ring at the wood's edge
		for i in int(40 * q):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.85, 1.35)
			if not free.call(p, 0.0) or near.call(p, trunks, 0.8):
				continue
			add.call("Grass_Common_Tall", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.45, 0.75)),
				Vector3(p.x, height_at(p.x, p.y) - 0.02, p.y)), Color(1, 1, 1).lerp(Color(0.9, 0.92, 0.66), rng.randf()))
		# deadwood: a fallen trunk or two, lying along the slope, and a stump
		for i in 1 + int(rng.randf() < 0.6):
			for attempt in 8:
				var p := c + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
				var yaw := rng.randf() * TAU
				var s := rng.randf_range(0.8, 1.1)
				var dir := Vector2(cos(yaw), -sin(yaw))   # the model's +X after the yaw
				var e1 := p - dir * 2.0 * s
				var e2 := p + dir * 2.0 * s
				if not free.call(e1, 0.3) or not free.call(e2, 0.3) or near.call(p, trunks, 2.4) \
						or near.call(e1, trunks, 0.9) or near.call(e2, trunks, 0.9):
					continue
				var h1 := height_at(e1.x, e1.y)
				var h2 := height_at(e2.x, e2.y)
				var pitch := atan2(h2 - h1, 4.0 * s)
				var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
				var y := (h1 + h2) * 0.5 - 0.1 * s
				add.call("FallenLog_1", Transform3D(basis.scaled(Vector3.ONE * s), Vector3(p.x, y, p.y)))
				_box_collider(Vector3(p.x, y + 0.24 * s, p.y), Vector3(4.0 * s, 0.5 * s, 0.55 * s), yaw)
				deadwood.append(p)
				break
		for attempt in 8:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
			if not free.call(p, 0.3) or near.call(p, trunks, 1.4) or near.call(p, deadwood, 2.5):
				continue
			var s := rng.randf_range(0.8, 1.2)
			add.call("Stump_1", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s),
				Vector3(p.x, height_at(p.x, p.y) - 0.06, p.y)))
			_cyl_collider(Vector3(p.x, height_at(p.x, p.y) + 0.4 * s, p.y), 0.32 * s, 0.8 * s)
			deadwood.append(p)
			break


var deadwood: Array = []   # where fallen trunks and stumps lie (XZ)


## Scatters the next kind of plant laid out by _vegetation (one per step).
func _veg_scatter_next() -> void:
	if _veg.is_empty() or (_veg.kinds as Array).is_empty():
		return
	var kind: String = (_veg.kinds as Array).pop_front()
	var echo: bool = _veg.echo
	var ash: bool = _veg.ash
	if _veg.snow:
		# rocks and pebbles do not sway, so they keep the kit's material:
		# the snow lands on them through the same pass as the buildings
		Foliage.snow_pass = ShaderMaterial.new()
		(Foliage.snow_pass as ShaderMaterial).shader = preload("res://shaders/snow_cover.gdshader")
	var tint: Color = _veg.green
	if kind.begins_with("Rock"):
		tint = Color(1, 1, 1) if not echo else (Color(0.86, 0.8, 0.74) if ash else Color(0.8, 0.8, 0.95))
	var grass := kind.begins_with("Grass")
	var tree := kind.contains("Tree")
	var xs: Array[Transform3D] = _veg.groups[kind]
	var cs: Array[Color] = _veg.tints[kind]
	# Few, large cells: on mobile the draw count matters more than the
	# vertices the culling would save. Grass fades out at 40 m.
	Foliage.scatter(_veg.node, kind, xs, tint, 40.0 if grass else 400.0, 40.0 if grass else (0.0 if tree else 70.0), tree, cs)
	foliage_counts[kind] = xs.size()
	foliage_xforms[kind] = xs
	Foliage.snow_pass = null


var _veg := {}
const VEG_KINDS_MAX := 20
## The terrain's material (Elements feeds it the scorch / melt / ice map).
var terrain_material: ShaderMaterial


## Lava pools (data "lava": [[centre, radius]]): molten rock a little
## below the ground in a rim of black stones. Its look follows Elements
## (shaders/lava.gdshader reads where water has crusted it).
var lava_material: ShaderMaterial
var lava_glows: Array[OmniLight3D] = []   # one per pool, dimmed by Elements as it crusts


func _lava_pools(kit: MeshKit) -> void:
	var pools: Array = data.get("lava", [])
	if pools.is_empty():
		return
	lava_material = ShaderMaterial.new()
	lava_material.shader = preload("res://shaders/lava.gdshader")
	for k in pools.size():
		var c: Vector2 = pools[k][0]
		var r := float(pools[k][1])
		var g := ground(c)
		var disc := CylinderMesh.new()
		disc.top_radius = r
		disc.bottom_radius = r
		disc.height = 0.1
		disc.radial_segments = 28
		var mi := MeshInstance3D.new()
		mi.name = "LavaPool_%d" % k
		mi.mesh = disc
		mi.material_override = lava_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		# a touch above the lowest ground under it, so no slope pokes through
		var low := g.y
		for i in 12:
			var a := TAU * i / 12.0
			low = minf(low, height_at(c.x + cos(a) * r, c.y + sin(a) * r))
		mi.position = Vector3(c.x, maxf(low, g.y - 0.25) + 0.06, c.y)
		for i in 14:
			var a := TAU * i / 14.0
			var p := Vector3(c.x + cos(a) * (r + 0.35), 0, c.y + sin(a) * (r + 0.35))
			p.y = height_at(p.x, p.z) - 0.15
			kit.cylinder(&"metal", p, 0.42, 0.28, 0.42, 7)
		var glow := OmniLight3D.new()
		glow.name = "LavaGlow_%d" % k
		lava_glows.append(glow)
		glow.light_color = Color(1.0, 0.42, 0.12)
		glow.light_energy = 1.4
		glow.omni_range = r * 3.5
		root.add_child(glow)
		glow.position = mi.position + Vector3.UP * 1.2


## The node holding the foliage's MultiMeshInstances, once planted.
func veg_node() -> Node3D:
	return foliage_node


var foliage_node: Node3D


# --------------------------------------------------------------------------
# Echo Realm pieces

## The Lighthouse of Voices: a tapering stone tower with a lantern room.
## Its light is the "Beacon" the region scene drives.
func _lighthouse(kit: MeshKit, at: Vector2) -> void:
	var b := ground(at)
	var h := 18.0
	EnvProps.place(self, "lighthouse", b, h, PI, 0.4, [[Vector3(0, 0.5, 0), Vector3(0.42, 1.0, 0.42)]])
	prop_spots.append([at, 6.0])
	var beacon := OmniLight3D.new()
	beacon.name = "Beacon"
	beacon.light_color = _pal("glow", Color(0.55, 0.7, 1.0))
	beacon.light_energy = 0.0
	beacon.omni_range = 30.0
	root.add_child(beacon)
	beacon.position = b + Vector3(0, h * 0.86, 0)


## Standing stones around the settlement, each with a faint glowing band.
func _echo_stones(kit: MeshKit) -> void:
	var st: Dictionary = data.settlement
	var r := float(st.radius) + 3.0
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var p := ground(st.center + Vector2(cos(a), sin(a)) * r)
		var h := _rng.randf_range(2.6, 4.2)
		kit.block(&"stone", p - Vector3(0, 0.4, 0), Vector3(1.0, h + 0.4, 0.7))
		kit.block(&"crystal", p + Vector3(0, h * 0.6, 0), Vector3(1.04, 0.12, 0.74))
		_box_collider(p + Vector3(0, h * 0.5, 0), Vector3(1.0, h, 0.7))


## Low terraces climbing out of the surf at the tide steps.
func _tide_steps(kit: MeshKit) -> void:
	var c := area_center("tide_steps")
	for i in 4:
		var s := Vector3(12.0 - i * 2.6, 0.5, 12.0 - i * 2.6)
		var p := Vector3(c.x, c.y - 0.3 + i * 0.45, c.z)
		kit.block(&"stone", p, s)
		_box_collider(p + Vector3(0, s.y * 0.5, 0), s)


## Crystal clusters in the shard field (the realm's trees). Breakable
## shard crystals are separate (Breakable.crystal).
func _crystals(kit: MeshKit) -> void:
	var c := area_center("shard_field")
	var r := area_radius("shard_field") + 6.0
	for i in int(data.get("crystals", 18)):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * r
		var p := c + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = height_at(p.x, p.z)
		var h := _rng.randf_range(1.2, 3.2)
		# a cluster: one tall shard and a few smaller ones leaning out of
		# the ground round it, faceted, each catching the light. Its own
		# random stream, so the rest of the realm keeps its layout.
		var cr := RandomNumberGenerator.new()
		cr.seed = 9100 + i
		kit.xform = Transform3D(Basis.from_euler(Vector3(cr.randf_range(-0.12, 0.12), cr.randf() * TAU, cr.randf_range(-0.12, 0.12))), p - Vector3(0, 0.25, 0))
		kit.shard(&"shard", Vector3.ZERO, 0.32, h)
		for k in cr.randi_range(2, 4):
			var ang := cr.randf() * TAU
			var lean := Basis(Vector3(cos(ang), 0, sin(ang)).cross(Vector3.UP).normalized(), -cr.randf_range(0.35, 0.8))
			kit.xform = Transform3D(lean * Basis(Vector3.UP, cr.randf() * TAU), p + Vector3(cos(ang) * 0.35, -0.2, sin(ang) * 0.35))
			kit.shard(&"shard", Vector3.ZERO, cr.randf_range(0.12, 0.22), h * cr.randf_range(0.3, 0.6), 5)
		kit.xform = Transform3D.IDENTITY
		_cyl_collider(p + Vector3(0, h * 0.4, 0), 0.35, h * 0.8)


## A waystone: the way to another region. The scene stands the same stone
## ring as the starter portal here (world/portal.gd); the builder only
## records where, and sets a footing under the steps.
var waystones := {}   # portal area -> Vector3 (the ring's base)


func _waystone(kit: MeshKit, pd: Dictionary) -> void:
	var c := area_center(str(pd.area))
	waystones[str(pd.area)] = c
	kit.block(&"stone", c - Vector3(0, 0.6, 0), Vector3(7.2, 0.62, 4.0))


## Lamps in the settlement: lit at night by the region scene.
var lamps: Array[OmniLight3D] = []

var _lamp_mat: StandardMaterial3D


## Darkens and glosses the built materials for rain (milestone F).
func set_wetness(w: float) -> void:
	for k in mats:
		var m := mats[k] as BaseMaterial3D
		if m == null or m.emission_enabled:
			continue
		if not _dry.has(k):
			_dry[k] = [m.albedo_color, m.roughness]
		Weather.wet_material(m, _dry[k], w)


func set_lamps_lit(on: bool) -> void:
	_lamp_mat.emission_energy_multiplier = 4.0 if on else 0.0


func _lamps() -> void:
	var lamp_c := _pal("lamp", Color(1.0, 0.72, 0.4))
	_lamp_mat = DimensionBuilder._glow(lamp_c, 0.0)
	var st: Dictionary = data.settlement
	var posts: Array = data.get("dressing", {}).get("lamps", [])
	if str(data.get("kit", "")) == "wild":
		# no lamp posts in the wilds: the waycamp's fire is the light
		var fire := OmniLight3D.new()
		fire.name = "CampfireLight"
		fire.light_color = Color(1.0, 0.62, 0.3)
		fire.omni_range = 11.0
		fire.light_energy = 0.0
		root.add_child(fire)
		fire.position = ground(data.agora) + Vector3(0, 0.9, 0)
		lamps.append(fire)
		return
	if str(data.get("house_style", "")) == "timber" and not posts.is_empty():
		# lantern posts drawn by VillageDressing; here the glass and the light
		var glass := BoxMesh.new()
		glass.size = Vector3(0.26, 0.36, 0.26)
		for at: Vector2 in posts:
			var xf := Transform3D(Basis(Vector3.UP, VillageDressing._face_center(self, at)), ground(at))
			var gp: Vector3 = xf * VillageDressing.lantern_glass_offset()
			var g := MeshInstance3D.new()
			g.mesh = glass
			g.material_override = _lamp_mat
			root.add_child(g)
			g.position = gp
			var ol := OmniLight3D.new()
			ol.light_color = lamp_c
			ol.omni_range = 9.0
			ol.light_energy = 0.0
			root.add_child(ol)
			ol.position = gp - Vector3(0, 0.1, 0)
			lamps.append(ol)
		return
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var p := ground(st.center + Vector2(cos(a), sin(a)) * 9.0)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 2.6
		mi.mesh = cm
		mi.material_override = mats[&"metal"]
		root.add_child(mi)
		mi.position = p + Vector3(0, 1.3, 0)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		bulb.mesh = sm
		bulb.material_override = _lamp_mat
		root.add_child(bulb)
		bulb.position = p + Vector3(0, 2.72, 0)
		var l := OmniLight3D.new()
		l.light_color = lamp_c
		l.omni_range = 9.0
		l.light_energy = 0.0
		root.add_child(l)
		l.position = p + Vector3(0, 2.8, 0)
		lamps.append(l)
