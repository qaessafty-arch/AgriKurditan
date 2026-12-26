extends SceneTree
## Bakes Rojan's painted nature from the Stylized Nature MegaKit (Quaternius,
## CC0, assets/nature), the look the owner chose on 2026-12-26:
##   godot --headless --path game -s res://tools/bake_kit_nature.gd
##
## assets/rojan/painted/trees.res   per tree kind and variant three detail
##     levels of [bark arrays, leaf arrays] (RojanTreeShape reads them): the
##     kit's trees are 2,500 to 10,000 triangles each, and the woods draw a
##     thousand of them.
## assets/rojan/painted/<rock>/     rocks for RojanScatter, with the light
##     copy RojanLite merges far off; the small stone; bush, clover, grass tufts.
##
## Bark is simplified; of the leaves (loose cards) an evenly spread share is
## kept and enlarged, so a crown keeps its outline and its cover.

const OUT := "res://assets/rojan/painted/"
const KIT := "res://assets/nature/%s.gltf"
## kind -> the kit's trees (one a variant) and the size each is drawn at
const TREES := {
	"oak": [["CommonTree_1", "CommonTree_2", "CommonTree_5"], Vector3(1.14, 0.96, 1.14)],
	"walnut": [["TwistedTree_3", "TwistedTree_1", "CommonTree_1"], Vector3(0.62, 0.6, 0.62)],
	"maple": [["CommonTree_4", "CommonTree_3", "CommonTree_2"], Vector3(1.0, 0.86, 1.0)],
	"pear": [["CommonTree_5", "CommonTree_4", "CommonTree_3"], Vector3(0.72, 0.62, 0.72)],
	"olive": [["CommonTree_2", "CommonTree_5", "CommonTree_1"], Vector3(0.74, 0.55, 0.74)],
	"poplar": [["CommonTree_3", "CommonTree_4", "CommonTree_3"], Vector3(0.62, 1.38, 0.62)],
	"sapling": [["CommonTree_4", "CommonTree_5", "CommonTree_3"], Vector3(0.42, 0.38, 0.42)],
	"bush": [["Bush_Common", "Bush_Common", "Bush_Common"], Vector3(0.95, 1.0, 0.95)],
}
## kinds whose variant is one of the kit's taller or smaller trees
const FIX := {"walnut_2": Vector3(1.4, 1.3, 1.4)}
## level -> [bark triangles, leaf cards]; near is what RojanNearTrees draws
const LEVELS := {"near": [900, 560], "light": [170, 108], "lean": [80, 70]}
## triangles of a light tree at most: the woods draw a thousand
const LIGHT_MOST := 396
const SOURCE := """Baked by game/tools/bake_kit_nature.gd from %s of the
Stylized Nature MegaKit (standard, free version) by Quaternius.
https://quaternius.com
Licence: CC0 1.0 (assets/nature/LICENSE_Quaternius_NatureMegaKit.txt)
Changes made: scaled to size, simplified, merged for this game's shaders.
"""


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var trees := Resource.new()
	for kind: String in TREES:
		for v in 3:
			var key := "%s_%d" % [kind, v]
			var size: Vector3 = FIX.get(key, TREES[kind][1])
			if v == 1:   # no two alike, also where a kind has fewer kit trees
				size *= Vector3(1.06, 0.93, 0.96)
			elif v == 2:
				size *= Vector3(0.95, 1.07, 1.05)
			var m := _mesh(KIT % TREES[kind][0][v])
			var bark := []
			var leaf: Array = m.surface_get_arrays(m.get_surface_count() - 1)
			if m.get_surface_count() > 1:
				bark = m.surface_get_arrays(0)
			var made := {}
			for level: String in LEVELS:
				var cards: int = LEVELS[level][1]
				if kind == "sapling":
					cards = int(cards * 0.6)
				var wood := _bark(bark, LEVELS[level][0], size, level)
				if level == "light":
					cards = mini(cards, (LIGHT_MOST - _tris([wood])) / 2)
				made[level] = [wood, _leaves(leaf, cards, size, hash(key))]
			trees.set_meta(key, made)
			print("TREE %-10s near %d light %d lean %d" % [key, _tris(made.near), _tris(made.light), _tris(made.lean)])
	FileAccess.open(OUT + "SOURCE.txt", FileAccess.WRITE).store_string(SOURCE % "the trees and bush (trees.res)")
	print(ResourceSaver.save(trees, OUT + "trees.res", ResourceSaver.FLAG_COMPRESS))
	for i in [1, 2, 3]:
		_rock("Rock_Medium_%d" % i, "boulder_%d" % i, 2.4)
		_rock("Rock_Medium_%d" % i, "stone_%d" % i, 0.16)
	_rock("Rock_Medium_2", "pebble", 1.0, 100)
	_plain("Clover_1", "clover_1", 0.24)
	_tuft("Grass_Wispy_Short", "tussock_1", Vector3(0.9, 0.62, 0.9), 230)
	_tuft("Grass_Common_Short", "tussock_2", Vector3(0.62, 0.58, 0.72), 155)
	_tuft("Grass_Wispy_Tall", "straw_1", Vector3(0.62, 0.95, 0.62), 230)
	_plain("Bush_Common", "bush_1", 1.5, 190)
	_plain("Bush_Common", "bush_2", 1.1, 150)
	quit()


static func _tris(level: Array) -> int:
	var n := 0
	for a: Array in level:
		if not a.is_empty():
			n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func _mesh(path: String) -> ArrayMesh:
	var s := (load(path) as PackedScene).instantiate()
	var m := (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
	s.free()
	return m


## Bark at about `want` triangles. The kit's loose twigs (islands of a few
## triangles) go first: far off they are specks.
func _bark(a: Array, want: int, size: Vector3, level: String) -> Array:
	if a.is_empty():
		return []
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var at := {}
	var up := PackedInt32Array()
	var weld := PackedInt32Array()
	for p in vs:
		var k := Vector3i((p * 5000.0).round())
		if not at.has(k):
			at[k] = up.size()
			up.append(up.size())
		weld.append(at[k])
	for t in range(0, idx.size(), 3):
		var r := _root(up, weld[idx[t]])
		up[_root(up, weld[idx[t + 1]])] = r
		up[_root(up, weld[idx[t + 2]])] = r
	var big := {}
	for t in range(0, idx.size(), 3):
		var r := _root(up, weld[idx[t]])
		big[r] = int(big.get(r, 0)) + 1
	var least := 1 if level == "near" else (60 if level == "light" else 150)
	var most := 0
	for r: int in big:
		most = maxi(most, big[r])
	least = mini(least, most)
	var kept := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if big[_root(up, weld[idx[t]])] >= least:
			kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
	# simplified as one skin, welded across the seams of its UVs (they hold
	# every edge in place otherwise), and unwrapped again after
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uvs: Array[PackedVector2Array] = []
	pos.resize(up.size())
	nor.resize(up.size())
	for i in up.size():
		uvs.append(PackedVector2Array())
	for i in vs.size():
		pos[weld[i]] = vs[i]
		nor[weld[i]] += a[Mesh.ARRAY_NORMAL][i]
		uvs[weld[i]].append(a[Mesh.ARRAY_TEX_UV][i])
	var skin := PackedInt32Array()
	for t in range(0, kept.size(), 3):
		var tri := Vector3i(weld[kept[t]], weld[kept[t + 1]], weld[kept[t + 2]])
		if tri.x != tri.y and tri.y != tri.z and tri.x != tri.z:
			skin.append_array([tri.x, tri.y, tri.z])
	if skin.size() / 3 > want:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos
		arr[Mesh.ARRAY_INDEX] = skin
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		var less := st.generate_lod(1.0e6, want * 3)
		if not less.is_empty():
			skin = less
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, skin.size(), 3):
		# of the UVs each corner had, the three that lie closest together
		var best := [uvs[skin[t]][0], uvs[skin[t + 1]][0], uvs[skin[t + 2]][0]]
		var least_far := INF
		for u0 in uvs[skin[t]]:
			for u1 in uvs[skin[t + 1]]:
				for u2 in uvs[skin[t + 2]]:
					var far := u0.distance_squared_to(u1) + u1.distance_squared_to(u2) + u2.distance_squared_to(u0)
					if far < least_far:
						least_far = far
						best = [u0, u1, u2]
		# a side the simplifying folded over would be a hole in the trunk
		var p0 := pos[skin[t]] * size
		var faces := (pos[skin[t + 2]] * size - p0).cross(pos[skin[t + 1]] * size - p0)
		var mean := Vector3.ZERO
		for k in 3:
			mean += (nor[skin[t + k]] / size).normalized()
		var turned := faces.dot(mean) < 0.0
		for k: int in ([0, 2, 1] if turned else [0, 1, 2]):
			out.set_normal((nor[skin[t + k]] / size).normalized())
			out.set_uv(best[k])
			out.add_vertex(pos[skin[t + k]] * size)
	out.index()
	out.generate_tangents()
	return out.commit_to_arrays()


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


## `want` of the leaf cards, spread evenly, each larger by what was left out.
## UV2: x how deep in the crown (dark), y the card's own number, by which
## the season drops it.
func _leaves(a: Array, want: int, size: Vector3, seed_value: int) -> Array:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var cards := []            # [centre, first index]
	var box := AABB(vs[0] * size, Vector3.ZERO)
	for t in range(0, idx.size(), 6):
		var c := Vector3.ZERO
		for k in 6:
			c += vs[idx[t + k]] / 6.0
			box = box.expand(vs[idx[t + k]] * size)
		cards.append([c, t])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := mini(want, cards.size())
	# farthest point first: any share of the cards covers the whole crown
	var gap := PackedFloat32Array()
	gap.resize(cards.size())
	gap.fill(INF)
	var pick: Array[int] = [rng.randi() % cards.size()]
	while pick.size() < n:
		var last: Vector3 = cards[pick[-1]][0]
		var best := 0
		for i in cards.size():
			gap[i] = minf(gap[i], last.distance_squared_to(cards[i][0]))
			if gap[i] > gap[best]:
				best = i
		pick.append(best)
	var grow := pow(float(cards.size()) / n, 0.5)
	grow = lerpf(1.0, grow, 0.82)
	var mid := box.get_center()
	var half := box.size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pick:
		var own := rng.randf()
		var c: Vector3 = cards[i][0]
		for k in 6:
			var j := idx[int(cards[i][1]) + k]
			var p := (c + (vs[j] - c) * grow) * size
			var out := (p - mid) / half
			st.set_normal((((ns[j] / size).normalized()) * 0.35 + (out + Vector3.UP * 0.25).normalized() * 0.65).normalized())
			st.set_uv(uv[j])
			st.set_uv2(Vector2(clampf(0.62 - out.y * 0.42 - out.length() * 0.22, 0.0, 1.0), own))
			st.add_vertex(p)
	st.index()
	return st.commit_to_arrays()


## A kit rock, `long` metres on its longest side, with its light copy, or
## itself light at about `want` triangles.
func _rock(kit: String, name: String, long: float, want := 0) -> void:
	var src := _mesh(KIT % kit)
	var box := src.get_aabb()
	var k := long / box.get_longest_axis_size()
	var mat := (src.surface_get_material(0) as BaseMaterial3D)
	var img := mat.albedo_texture.get_image().duplicate() as Image
	if img.is_compressed():
		img.decompress()
	var a := src.surface_get_arrays(0)
	if want > 0:
		a = _bark(a, want, Vector3.ONE, "near")
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var full := SurfaceTool.new()
	var lite := SurfaceTool.new()
	full.begin(Mesh.PRIMITIVE_TRIANGLES)
	lite.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][i]
		for st: SurfaceTool in [full, lite]:
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			if st == full:
				st.set_uv(uv)
			else:
				st.set_color(img.get_pixel(int(fposmod(uv.x, 1.0) * (img.get_width() - 1)), int(fposmod(uv.y, 1.0) * (img.get_height() - 1))))
			st.add_vertex(((a[Mesh.ARRAY_VERTEX][i] as Vector3) - box.get_center()) * k)
	full.index()
	lite.index()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://assets/nature/%s" % mat.albedo_texture.resource_path.get_file())
	skin.roughness = 0.95
	skin.metallic_specular = 0.2
	full.set_material(skin)
	_save(full.commit(), name, "_game", kit)
	if want == 0:
		_save(lite.commit(), name, "_game_lite", kit)


## A small plant, `tall` metres high; leaf cards thinned to `cards`.
func _plain(kit: String, name: String, tall: float, cards := 0) -> void:
	var src := _mesh(KIT % kit)
	var box := src.get_aabb()
	var k := tall / box.size.y
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		if cards > 0 and s == 0:
			a = _leaves(a, cards, Vector3.ONE * k, hash(name))
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_name(0, "crown")   # RojanScatter gives it the leaves' material
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_normal(((a[Mesh.ARRAY_NORMAL][i] as Vector3) * 0.4 + Vector3.UP * 0.6).normalized())
			st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
			st.add_vertex((a[Mesh.ARRAY_VERTEX][i] as Vector3) * k)
		st.index()
		var was := src.surface_get_material(s) as BaseMaterial3D
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = load("res://assets/nature/%s" % was.albedo_texture.resource_path.get_file())
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		skin.alpha_scissor_threshold = 0.4
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		skin.roughness = 0.95
		skin.metallic_specular = 0.1
		st.set_material(skin)
		st.commit(out)
	_save(out, name, "_game", kit)


## A clump of grass, `size` metres across and high, its blades simplified to
## about `want` triangles. The vertex colour's red is how far up the blade it
## is, green the blade's own number: RojanTussock colours it by them.
func _tuft(kit: String, name: String, size: Vector3, want: int) -> void:
	var src := _mesh(KIT % kit)
	var box := src.get_aabb()
	var k := size / box.size
	var a := src.surface_get_arrays(0)
	var level := _bark(a, want, k, "near")
	var vs: PackedVector3Array = level[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in level[Mesh.ARRAY_INDEX]:
		var up := clampf(vs[i].y / (box.end.y * k.y), 0.0, 1.0)
		# lit as the dome it is part of
		st.set_normal((Vector3(vs[i].x, 0.0, vs[i].z) / size.x * 1.4 + Vector3.UP * (0.45 + up * 0.5)).normalized())
		st.set_color(Color(up, fposmod(floorf(atan2(vs[i].z, vs[i].x) * 3.0) * 0.37, 1.0), 0.0))
		st.add_vertex(vs[i])
	st.index()
	_save(st.commit(), name, "_game", kit)


func _save(m: ArrayMesh, name: String, end: String, kit: String) -> void:
	DirAccess.make_dir_recursive_absolute(OUT + name)
	FileAccess.open(OUT + name + "/SOURCE.txt", FileAccess.WRITE).store_string(SOURCE % kit)
	m.resource_name = name + end
	var tris := 0
	for s in m.get_surface_count():
		tris += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("%-24s %4d triangles, %s, %s" % [name + end, tris, m.get_aabb().size.snappedf(0.01), ResourceSaver.save(m, "%s%s/%s%s.res" % [OUT, name, name, end], ResourceSaver.FLAG_COMPRESS)])
