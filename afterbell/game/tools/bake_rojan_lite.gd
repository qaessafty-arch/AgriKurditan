extends SceneTree
## Bakes the light copies of Rojan's rocks and props that stand in for the
## scans at a distance (run after bake_rojan_lods.gd:
## godot --headless --path game -s res://tools/bake_rojan_lite.gd).
##
## Each <asset>_game.res (or kit piece) becomes <same name>_lite.res: one
## surface of about TARGET triangles, welded by position, its colour taken
## from the scan's own texture into the vertices. All share one material
## (RojanLite.material), so any number of them can be merged into one draw.
## Models with see-through surfaces are left out: they need their texture.

const TARGET := 280
## Boulders are looked at more than pots, and lie in several pieces.
const ROCKS := 520
const FOLDERS := ["rocks", "props", "structures"]


## `-- --asset=a,b` bakes only those and leaves the others' files untouched.
func _init() -> void:
	var assets := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset="):
			assets = a.substr(8).split(",", false)
	for kind: String in FOLDERS:
		var base := "res://assets/rojan/" + kind
		for asset in DirAccess.get_directories_at(base):
			if not assets.is_empty() and not asset in assets:
				continue
			for f in DirAccess.get_files_at(base + "/" + asset):
				if f.ends_with(".res") and not f.ends_with("_lite.res") and (f.contains("_game") or f.contains("_piece_")):
					_bake(base + "/" + asset + "/" + f)
	for f: String in [] if not assets.is_empty() else ["dead_tree_trunk", "tree_stump_01"]:
		var p := "res://assets/rojan/plants/%s/%s_game.res" % [f, f]
		if ResourceLoader.exists(p):
			_bake(p)
	quit()


func _bake(path: String) -> void:
	var mesh := load(path) as Mesh
	if mesh == null:
		return
	var at := {}                      # welded position -> index
	var pos := PackedVector3Array()
	var sum: Array[Color] = []
	var n := PackedInt32Array()
	var idx := PackedInt32Array()
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			print("LITE skipped (see-through): ", path.get_file())
			return
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] else PackedVector2Array()
		var img := _image(mat)
		var tint := mat.albedo_color if mat else Color.GRAY
		var to := PackedInt32Array()
		to.resize(v.size())
		for i in v.size():
			var c := tint
			if img and uv.size() > i:
				c = img.get_pixel(int(fposmod(uv[i].x, 1.0) * (img.get_width() - 1)), int(fposmod(uv[i].y, 1.0) * (img.get_height() - 1))) * tint
			var k := Vector3i((v[i] * 1000.0).round())
			if not at.has(k):
				at[k] = pos.size()
				pos.append(v[i])
				sum.append(Color(0, 0, 0, 0))
				n.append(0)
			var j: int = at[k]
			sum[j] += Color(c.r, c.g, c.b, 1.0)
			n[j] += 1
			to[i] = j
		var src: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		for t in range(0, src.size(), 3):
			var p := Vector3i(to[src[t]], to[src[t + 1]], to[src[t + 2]])
			if p.x != p.y and p.y != p.z and p.x != p.z:
				idx.append_array([p.x, p.y, p.z])
	var col := PackedColorArray()
	for i in pos.size():
		col.append(Color(sum[i].r / n[i], sum[i].g / n[i], sum[i].b / n[i]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	var full := idx.size() / 3
	var want := ROCKS if path.contains("/rocks/") else TARGET
	if full > want:
		st.create_from_arrays(arr)
		idx = st.generate_lod(1.0e6, want * 3)
	# flat pieces again, so edges stay crisp, then smooth across soft ones
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_color(col[i])
		st.set_smooth_group(0)
		st.add_vertex(pos[i])
	st.generate_normals()
	st.index()
	var out := st.commit()
	out.resource_name = path.get_file().trim_suffix(".res") + "_lite"
	ResourceSaver.save(out, path.trim_suffix(".res") + "_lite.res", ResourceSaver.FLAG_COMPRESS)
	print("LITE %-44s %6d -> %4d" % [path.get_file(), full, idx.size() / 3])


## The albedo texture, small and so already averaged.
static func _image(mat: BaseMaterial3D) -> Image:
	if mat == null or mat.albedo_texture == null:
		return null
	var img := mat.albedo_texture.get_image()
	if img == null:
		push_error("no pixels in " + mat.albedo_texture.resource_path)
		return null
	img = img.duplicate()
	if img.is_compressed() and img.decompress() != OK:
		push_error("cannot read " + mat.albedo_texture.resource_path)
		return null
	img.clear_mipmaps()
	img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	return img
