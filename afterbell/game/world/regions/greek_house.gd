class_name GreekHouse
extends RefCounted
## Aegean stone houses modelled in Sculta (tools/models/greek_houses.py)
## and merged into a region's MeshKit, so a whole village costs one draw
## per material. Each model's material names are roles ("stone", "wood",
## "roof", "door", "dark") that map onto the land's own materials, so the
## same houses take Greece's limestone or the Echo Realm's grey palette.
##
## Model space: metres, Y up, standing on y = 0, centred on the footprint,
## door on the +Z face.

const DIR := "res://assets/village/greek/"

## Footprint (x = length, z = depth), wall height to the eaves, ridge
## height above the eaves, how far the door is from the centre along x, and
## where free-standing posts stand (the pergola), which get colliders.
const TYPES := {
	"cottage": {"size": Vector2(6.5, 5.0), "eaves": 3.2, "ridge": 1.0, "door_x": 0.0},
	"tower": {"size": Vector2(5.6, 5.0), "eaves": 5.6, "ridge": 1.0, "door_x": 0.0},
	"long": {"size": Vector2(7.6, 4.6), "eaves": 3.0, "ridge": 0.9, "door_x": -1.2,
		"posts": [Vector2(-2.8, 4.5), Vector2(0.4, 4.5)]},
}

## Sculta material role -> region material key.
const ROLES := {"stone": &"stone", "wood": &"wood", "roof": &"roof", "door": &"door", "dark": &"trunk"}

static var _cache: Dictionary = {}   # type -> {key: PackedVector3Array of triangles}


## The model's triangles grouped by region material key, counter-clockwise
## seen from outside (MeshKit's convention), with each node's transform
## applied. Loaded once per type.
static func triangles(type: String) -> Dictionary:
	if _cache.has(type):
		return _cache[type]
	var out: Dictionary = {}
	var scene := load(DIR + "greek_house_%s.glb" % type) as PackedScene
	if scene == null:
		push_error("GreekHouse: missing model %s" % type)
		return out
	var inst := scene.instantiate()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var xf := _xform_in(mi, inst)
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var key := _key(mesh, s)
			var arr := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(v.size())
				for i in v.size():
					idx[i] = i
			var tris: PackedVector3Array = out.get(key, PackedVector3Array())
			for t in range(0, idx.size() - 2, 3):
				var a := xf * v[idx[t]]
				var b := xf * v[idx[t + 1]]
				var c := xf * v[idx[t + 2]]
				var n := (b - a).cross(c - a)
				if n.length_squared() < 1e-12:
					continue
				var vn := nrm[idx[t]] + nrm[idx[t + 1]] + nrm[idx[t + 2]] if nrm.size() == v.size() else n
				vn = xf.basis * vn
				if n.dot(vn) < 0.0:
					var tmp := b
					b = c
					c = tmp
				tris.append_array([a, b, c])
			out[key] = tris
	inst.free()
	_cache[type] = out
	return out


static func _xform_in(node: Node3D, top: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != top:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


static func _key(mesh: Mesh, s: int) -> StringName:
	var m := mesh.surface_get_material(s)
	var name := m.resource_name if m != null else ""
	if name == "" and mesh is ArrayMesh:
		name = (mesh as ArrayMesh).surface_get_name(s)
	for role: String in ROLES:
		if name.to_lower().begins_with(role):
			return ROLES[role]
	return &"stone"


## Adds one house to kit at xf (its origin on the ground, +Z toward the
## door). xf may mirror the house (a negative scale), which puts an
## off-centre door on the other side; the winding is kept outward.
## Returns the triangle count added.
static func add(kit: MeshKit, type: String, xf: Transform3D) -> int:
	var tris := triangles(type)
	var keep := kit.xform
	kit.xform = xf
	var flip := xf.basis.determinant() < 0.0
	var count := 0
	for key: StringName in tris:
		var t: PackedVector3Array = tris[key]
		for i in range(0, t.size(), 3):
			if flip:
				kit.tri(key, t[i], t[i + 2], t[i + 1])
			else:
				kit.tri(key, t[i], t[i + 1], t[i + 2])
		count += t.size() / 3
	kit.xform = keep
	return count


## The type for the i-th house of a land: the three types in turn, so
## neighbours differ and the same land always looks the same.
static func type_for(i: int, seed: int) -> String:
	var keys := TYPES.keys()
	return keys[(i + seed) % keys.size()]
