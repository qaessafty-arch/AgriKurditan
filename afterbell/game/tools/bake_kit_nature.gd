extends SceneTree
## Bakes Rojan's painted nature from the Stylized Nature MegaKit (Quaternius,
## CC0, assets/nature), the look the owner chose on 2026-12-26:
##   godot --headless --path game -s res://tools/bake_kit_nature.gd
##
## assets/rojan/painted/<rock>/     rocks for RojanScatter, with the light
##     copy RojanLite merges far off; the small stone; clover, grass tufts and straw.

const OUT := "res://assets/rojan/painted/"
const KIT := "res://assets/nature/%s.gltf"
const SOURCE := """Baked by game/tools/bake_kit_nature.gd from %s of the
Stylized Nature MegaKit (standard, free version) by Quaternius.
https://quaternius.com
Licence: CC0 1.0 (assets/nature/LICENSE_Quaternius_NatureMegaKit.txt)
Changes made: scaled to size, simplified, merged for this game's shaders.
"""


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for i in [1, 2, 3]:
		_rock("Rock_Medium_%d" % i, "boulder_%d" % i, 2.4)
		_rock("Rock_Medium_%d" % i, "stone_%d" % i, 0.16)
	_rock("Rock_Medium_2", "pebble", 1.0, 100)
	_plain("Clover_1", "clover_1", 0.24)
	_tuft("Grass_Wispy_Short", "tussock_1", Vector3(0.9, 0.62, 0.9), 230)
	_tuft("Grass_Common_Short", "tussock_2", Vector3(0.62, 0.58, 0.72), 155)
	_tuft("Grass_Wispy_Tall", "straw_1", Vector3(0.62, 0.95, 0.62), 230)
	quit()


func _mesh(path: String) -> ArrayMesh:
	var s := (load(path) as PackedScene).instantiate()
	var m := (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
	s.free()
	return m


## A kit mesh at about `want` triangles, `size` times as large.
func _simpler(a: Array, want: int, size: Vector3) -> Array:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var at := {}
	var count := 0
	var weld := PackedInt32Array()
	for p in vs:
		var k := Vector3i((p * 5000.0).round())
		if not at.has(k):
			at[k] = count
			count += 1
		weld.append(at[k])
	# simplified as one skin, welded across the seams of its UVs (they hold
	# every edge in place otherwise), and unwrapped again after
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uvs: Array[PackedVector2Array] = []
	pos.resize(count)
	nor.resize(count)
	for i in count:
		uvs.append(PackedVector2Array())
	for i in vs.size():
		pos[weld[i]] = vs[i]
		nor[weld[i]] += a[Mesh.ARRAY_NORMAL][i]
		uvs[weld[i]].append(a[Mesh.ARRAY_TEX_UV][i])
	var skin := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var tri := Vector3i(weld[idx[t]], weld[idx[t + 1]], weld[idx[t + 2]])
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
		# a side the simplifying folded over would be a hole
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
		a = _simpler(a, want, Vector3.ONE)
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


## A small plant, `tall` metres high.
func _plain(kit: String, name: String, tall: float) -> void:
	var src := _mesh(KIT % kit)
	var box := src.get_aabb()
	var k := tall / box.size.y
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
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
	var level := _simpler(a, want, k)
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
