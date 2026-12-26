class_name RojanTreeShape
extends RefCounted
## The shape of every Rojan tree: the painted trees of the Stylized Nature
## MegaKit (Quaternius, CC0), the look the owner chose on 2026-12-26, baked
## at three levels of detail (tools/bake_kit_nature.gd), since the kit's own
## trees are up to 10,000 triangles and the woods draw a thousand of them.
##
##  build(kind, v)        the light tree for the woods, under 400 triangles;
##                        a phone's is under 330;
##  fine_arrays(kind, v)  the tree in full (about 2,000), for the few within
##                        steps of the player (RojanNearTrees).
##
## Both come from one kit tree, so one can stand in for the other. Bark is
## surface 0, leaves surface 1 (a bush is all leaves).

const KINDS := ["oak", "walnut", "maple", "pear", "olive", "poplar", "sapling", "bush"]
const TREES := "res://assets/rojan/painted/trees.res"

static var _trees: Resource


static func _level(kind: String, v: int, level: String) -> Array:
	if _trees == null:
		_trees = load(TREES)
	return _trees.get_meta("%s_%d" % [kind, v])[level]


## The leaves of `kind` with its own tint (RojanForest.TINT) on them.
static func tinted(kind: String, leaves: Array) -> Array:
	var out := leaves.duplicate()
	var cols := PackedColorArray()
	cols.resize((leaves[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(RojanForest.TINT[kind])
	out[Mesh.ARRAY_COLOR] = cols
	return out


## The light mesh.
static func build(kind: String, v: int) -> ArrayMesh:
	var phone: bool = Settings.phone_value(true, not Settings.quality_at_least("medium"))
	return mesh_of(arrays(kind, v, "lean" if phone else "light"), RojanTrees.bark_material(true), RojanLeaves.near_material())


## The near mesh as arrays: bark, then leaves. No scene and no renderer, so
## it can run on a worker thread.
static func fine_arrays(kind: String, v: int) -> Array[Array]:
	return arrays(kind, v, "near")


static func arrays(kind: String, v: int, level: String) -> Array[Array]:
	var a := _level(kind, v, level)
	return [a[0], tinted(kind, a[1])]


static func mesh_of(a: Array[Array], bark: Material, leaves: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for part: Array in [[a[0], bark], [a[1], leaves]]:
		if not (part[0] as Array).is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part[0])
			mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	return mesh
