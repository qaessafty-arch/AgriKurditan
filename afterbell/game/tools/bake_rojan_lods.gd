extends SceneTree
## Bakes game-ready meshes from the Rojan map's Poly Haven scans (run:
## godot --headless --path game -s res://tools/bake_rojan_lods.gd).
##
## The scans are 12k to 100k triangles, too many to scatter over a 4 km map
## on a phone. Each model's meshes are merged under their node transforms
## into one ArrayMesh whose base level is the simplified level closest to
## TARGET triangles (Godot's own simplifier, ImporterMesh.generate_lods);
## the coarser levels follow as the mesh's automatic LODs. Saved beside the
## scan as <asset>_game.res, with the triangle counts in BAKE.txt.
##
## Plant scans hold several plants in a row; they are split at the gaps
## between them into <asset>_game_<n>.res, one plant each, so a scatter
## does not plant them in lines.

## Weapons are held in the hand and seen close, so they keep more detail.
## Pass `-- --only=weapons` (any kind) to bake one kind and leave the
## others' files untouched, and `--asset=a,b` to bake only those assets.
const KINDS := ["rocks", "plants", "structures", "weapons", "props"]
const TARGET := {"rocks": 4000, "plants": 6000, "structures": 6000, "weapons": 9000, "props": 3000}


func _init() -> void:
	var only := ""
	var assets := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--asset="):
			assets = a.substr(8).split(",", false)
	for kind: String in KINDS:
		if only != "" and kind != only:
			continue
		var base := "res://assets/rojan/" + kind
		for asset in DirAccess.get_directories_at(base):
			if not assets.is_empty() and not asset in assets:
				continue
			for f in DirAccess.get_files_at(base + "/" + asset):
				if f.ends_with(".gltf"):
					_bake(kind, base + "/" + asset, f)
	quit()


## Kits: a model that is a set of separate pieces laid out side by side
## is baked a piece at a time, each centred on its own spot (x, z), as
## <asset>_piece_<name>.res. "each": every top-level node is a piece;
## "preset": nodes named preset_NN_* make one piece each (an assembled
## pole), centred on their preset_NN_pole.
const KITS := {"modular_fort_01": "each", "modular_electricity_poles": "preset"}


## A scan laid out as a display set, of which the game uses only these.
## (The rifle's scan has a loose cartridge lying under it.)
const PARTS := {"service_pistol": ["pistol_a", "slide_a", "hammer_a", "trigger_a"],
	"bolt_action_rifle_7_62": ["scope", "wrap", "bolt_action_rifle_7_62", "bolt_a", "bolt_b", "trigger"]}


func _bake(kind: String, dir: String, file: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(dir + "/" + file, state) != OK:
		push_error("cannot read " + file)
		return
	var asset := dir.get_file()
	for old in DirAccess.get_files_at(dir):
		if (old.begins_with(asset + "_game") or old.begins_with(asset + "_piece_")) and old.ends_with(".res"):
			DirAccess.remove_absolute(dir + "/" + old)
	var nodes := state.get_nodes()
	if KITS.has(asset):
		_bake_kit(kind, dir, asset, state, str(KITS[asset]))
		return
	var all: Array[int] = []
	for i in nodes.size():
		if not PARTS.has(asset) or String(nodes[i].resource_name).trim_prefix(asset + "_") in PARTS[asset]:
			all.append(i)
	var built := _build(state, all, Transform3D.IDENTITY, float(TARGET[kind]))
	var mesh: ArrayMesh = built[0]
	var src_tris: int = built[1]
	var out_tris: int = built[2]
	var pieces: Array[ArrayMesh] = []
	if kind == "plants":
		pieces = _split(mesh)
	if pieces.size() > 1:
		for k in pieces.size():
			ResourceSaver.save(pieces[k], "%s/%s_game_%d.res" % [dir, asset, k])
		var note2 := FileAccess.open(dir + "/BAKE.txt", FileAccess.WRITE)
		note2.store_string("%s: %d triangles (from %d in the scan) split into %d plants (%s_game_<n>.res)\n" % [asset, out_tris, src_tris, pieces.size(), asset])
		print("BAKED %s/%s %d -> %d tris, %d plants" % [kind, asset, src_tris, out_tris, pieces.size()])
		return
	ResourceSaver.save(mesh, dir + "/" + asset + "_game.res")
	var note := FileAccess.open(dir + "/BAKE.txt", FileAccess.WRITE)
	note.store_string("%s_game.res: %d triangles (from %d in the scan), %d surfaces, size %s m\n" % [asset, out_tris, src_tris, mesh.get_surface_count(), mesh.get_aabb().size])
	print("BAKED %s/%s %d -> %d tris, size %s" % [kind, asset, src_tris, out_tris, mesh.get_aabb().size])


func _bake_kit(kind: String, dir: String, asset: String, state: GLTFState, mode: String) -> void:
	var nodes := state.get_nodes()
	var roots: PackedInt32Array = state.root_nodes
	var groups := {}   # piece name -> [node indices]
	var centre := {}   # piece name -> Vector3
	for i in roots:
		var n: GLTFNode = nodes[i]
		var nm := String(n.resource_name)
		var piece := nm.trim_prefix(asset + "_")
		if mode == "preset":
			if not nm.begins_with("preset_"):
				continue
			piece = nm.substr(0, 9)   # preset_NN
		if not groups.has(piece):
			groups[piece] = []
		groups[piece].append(i)
		if mode == "each" or nm.ends_with("_pole"):
			var o := _global(nodes, i).origin
			centre[piece] = Vector3(o.x, 0.0, o.z)
	var note := FileAccess.open(dir + "/BAKE.txt", FileAccess.WRITE)
	for piece: String in groups:
		var idx: Array[int] = []
		idx.assign(groups[piece])
		var shift := Transform3D(Basis.IDENTITY, -centre.get(piece, Vector3.ZERO))
		var built := _build(state, idx, shift, float(TARGET[kind]))
		var mesh: ArrayMesh = built[0]
		ResourceSaver.save(mesh, "%s/%s_piece_%s.res" % [dir, asset, piece])
		note.store_string("%s_piece_%s.res: %d triangles (from %d), size %s m\n" % [asset, piece, built[2], built[1], mesh.get_aabb().size])
		print("BAKED %s/%s piece %s %d -> %d tris, size %s" % [kind, asset, piece, built[1], built[2], mesh.get_aabb().size])


## One mesh from the given nodes (and their children), moved by `shift`,
## simplified towards `target` triangles. Returns [mesh, source tris, tris].
func _build(state: GLTFState, which: Array[int], shift: Transform3D, target: float) -> Array:
	var nodes := state.get_nodes()
	var meshes := state.get_meshes()
	var take := {}
	var stack: Array[int] = which.duplicate()
	while not stack.is_empty():
		var i: int = stack.pop_back()
		take[i] = true
		for c in (nodes[i] as GLTFNode).children:
			stack.append(c)
	var parts: Array = []   # [arrays, lod index arrays, material]
	var src_tris := 0
	for i: int in take:
		var n: GLTFNode = nodes[i]
		if n.mesh < 0:
			continue
		var xf := shift * _global(nodes, i)
		var im: ImporterMesh = (meshes[n.mesh] as GLTFMesh).mesh
		if im.get_surface_count() > 0 and im.get_surface_lod_count(0) == 0:
			im.generate_lods(25.0, 60.0, [])
		for s in im.get_surface_count():
			var arr := im.get_surface_arrays(s)
			src_tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			var lods: Array = [arr[Mesh.ARRAY_INDEX]]
			for l in im.get_surface_lod_count(s):
				lods.append(im.get_surface_lod_indices(s, l))
			parts.append([_moved(arr, xf), lods, im.get_surface_material(s)])
	# Pick, per surface, the level whose share of the total lands near target.
	var want := target / maxf(src_tris, 1)
	var mesh := ArrayMesh.new()
	var out_tris := 0
	for p: Array in parts:
		var arr: Array = p[0]
		var lods: Array = p[1]
		var full := (lods[0] as PackedInt32Array).size()
		var pick := 0
		for l in lods.size():
			if (lods[l] as PackedInt32Array).size() >= full * want:
				pick = l
		arr[Mesh.ARRAY_INDEX] = lods[pick]
		out_tris += (lods[pick] as PackedInt32Array).size() / 3
		var extra := {}
		var dist := 12.0
		for l in range(pick + 1, lods.size()):
			extra[dist] = lods[l]
			dist *= 2.0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], extra)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _cut_out(p[2]))
	return [mesh, src_tris, out_tris]


## A see-through surface (leaves, wire) is cut out by its colour map's
## alpha. The glTF packages hold JPEG colour maps, which have none: where a
## PNG with alpha sits beside the JPEG (fetched from Poly Haven by
## tools/assets/fetch_rojan.py --alpha) it is used instead. Without one the
## surface is drawn solid and marked, and the scatter leaves it out.
func _cut_out(m: Material) -> Material:
	var bm := m as BaseMaterial3D
	if bm == null or bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED or bm.albedo_texture == null:
		return m
	bm = bm.duplicate()
	var png := bm.albedo_texture.resource_path.get_basename() + ".png"
	if ResourceLoader.exists(png):
		bm.albedo_texture = load(png)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bm.alpha_scissor_threshold = 0.5
		bm.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		print("  cut out by ", png.get_file())
	else:
		bm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		bm.set_meta("missing_alpha", true)   # the scatter leaves such leaves out
		print("  no alpha for ", bm.albedo_texture.resource_path.get_file(), ": drawn solid")
	return bm


func _global(nodes: Array, i: int) -> Transform3D:
	var n: GLTFNode = nodes[i]
	var xf := n.xform
	while n.parent >= 0:
		n = nodes[n.parent]
		xf = n.xform * xf
	return xf


func _moved(arr: Array, xf: Transform3D) -> Array:
	var v := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for i in v.size():
		v[i] = xf * v[i]
	arr[Mesh.ARRAY_VERTEX] = v
	if arr[Mesh.ARRAY_NORMAL] != null:
		var nb := xf.basis.inverse().transposed()
		var nn := arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
		for i in nn.size():
			nn[i] = (nb * nn[i]).normalized()
		arr[Mesh.ARRAY_NORMAL] = nn
	if arr[Mesh.ARRAY_TANGENT] != null:
		var t := arr[Mesh.ARRAY_TANGENT] as PackedFloat32Array
		for i in range(0, t.size(), 4):
			var d := (xf.basis * Vector3(t[i], t[i + 1], t[i + 2])).normalized()
			t[i] = d.x
			t[i + 1] = d.y
			t[i + 2] = d.z
		arr[Mesh.ARRAY_TANGENT] = t
	return arr


## Splits a mesh of plants laid out in a row into one mesh per plant: the
## triangles are grouped by where their centres fall along the longer
## horizontal axis, and a gap wider than GAP of the row starts a new plant.
## Each piece keeps only the vertices it uses, and its own LOD levels.
const GAP := 0.025

func _split(mesh: ArrayMesh) -> Array[ArrayMesh]:
	var a := mesh.get_aabb()
	var axis := 0 if a.size.x >= a.size.z else 2
	var centres: Array[float] = []
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var idx := arr[Mesh.ARRAY_INDEX] as PackedInt32Array
		for t in range(0, idx.size(), 3):
			centres.append((v[idx[t]][axis] + v[idx[t + 1]][axis] + v[idx[t + 2]][axis]) / 3.0)
	centres.sort()
	var width := a.size[axis]
	var cuts: Array[float] = []
	for i in range(1, centres.size()):
		if centres[i] - centres[i - 1] > width * GAP:
			cuts.append((centres[i] + centres[i - 1]) * 0.5)
	var out: Array[ArrayMesh] = []
	for k in cuts.size() + 1:
		var lo := -INF if k == 0 else cuts[k - 1]
		var hi := INF if k == cuts.size() else cuts[k]
		var piece := ImporterMesh.new()
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var v := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var keep := func(idx: PackedInt32Array) -> PackedInt32Array:
				var o := PackedInt32Array()
				for t in range(0, idx.size(), 3):
					var c := (v[idx[t]][axis] + v[idx[t + 1]][axis] + v[idx[t + 2]][axis]) / 3.0
					if c >= lo and c < hi:
						o.append_array([idx[t], idx[t + 1], idx[t + 2]])
				return o
			var base: PackedInt32Array = keep.call(arr[Mesh.ARRAY_INDEX])
			if base.is_empty():
				continue
			# Compact: only the vertices this plant uses, renumbered.
			var remap := {}
			for i in base:
				if not remap.has(i):
					remap[i] = remap.size()
			var order: Array = remap.keys()
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			for c in Mesh.ARRAY_MAX:
				if c == Mesh.ARRAY_INDEX or arr[c] == null:
					continue
				na[c] = _pick(arr[c], order, c == Mesh.ARRAY_TANGENT)
			var re := func(idx: PackedInt32Array) -> PackedInt32Array:
				var o := PackedInt32Array()
				for i in idx:
					if remap.has(i):
						o.append(remap[i])
				return o
			na[Mesh.ARRAY_INDEX] = re.call(base)
			piece.add_surface(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, mesh.surface_get_material(s))
		if piece.get_surface_count() == 0:
			continue
		piece.generate_lods(25.0, 60.0, [])   # each plant its own distance levels
		var am := piece.get_mesh()
		if am.get_aabb().size.length() > width * 0.02:
			out.append(am)
	return out


func _pick(src: Variant, order: Array, tangent: bool) -> Variant:
	if src is PackedVector3Array:
		var o := PackedVector3Array()
		for i in order: o.append(src[i])
		return o
	if src is PackedVector2Array:
		var o := PackedVector2Array()
		for i in order: o.append(src[i])
		return o
	if src is PackedColorArray:
		var o := PackedColorArray()
		for i in order: o.append(src[i])
		return o
	if src is PackedFloat32Array:
		var n := 4 if tangent else (src as PackedFloat32Array).size() / maxi(order.size(), 1)
		var o := PackedFloat32Array()
		for i in order:
			for j in n: o.append(src[i * n + j])
		return o
	return src
