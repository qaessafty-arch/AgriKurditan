class_name RojanEdges
extends Node3D
## What gathers along a wall: loose stones and dry growth at the foot of
## every lived-in house, so a house stands in its ground instead of on a
## clean sheet (Look 2). The painted kit's clumps (F63), seeded by the house's
## place, clear of the door and the yard. One MultiMesh per mesh and
## neighbourhood; drawn close by only, left out on the low preset.

const TUFTS := ["res://assets/rojan/painted/tussock_1/tussock_1_game.res",
	"res://assets/rojan/painted/tussock_2/tussock_2_game.res",
	"res://assets/rojan/painted/straw_1/straw_1_game.res"]
const CELL := 48.0
const REACH := 55.0


static func build(terrain: RojanTerrain, houses: Array[Node3D]) -> RojanEdges:
	var out := RojanEdges.new()
	out.name = "Edges"
	if not Settings.quality_at_least("medium"):
		return out
	var each := int(Settings.quality_value(0, 10, 18, 26))
	var stone := _stone()
	var cells := {}
	for hs in houses:
		if not hs.has_meta("size"):
			continue
		var size: Vector3 = hs.get_meta("size")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2(hs.position.x, hs.position.z)) + 5
		var door: Vector3 = hs.get_meta("door")
		var cell := Vector2i(floori(hs.position.x / CELL), floori(hs.position.z / CELL))
		for i in each:
			var on_x := rng.randf() < size.x / (size.x + size.y)
			var out_by := rng.randf_range(0.06, 0.5) * rng.randf_range(0.4, 1.0)
			var s := -1.0 if rng.randf() < 0.5 else 1.0
			var p := Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0, s * (size.y * 0.5 + out_by)) if on_x \
				else Vector3(s * (size.x * 0.5 + out_by), 0, rng.randf_range(-0.5, 0.5) * size.y)
			var kind := rng.randi_range(0, 5)    # half stones, half growth
			var scale := rng.randf_range(0.5, 1.5) if kind > 2 else rng.randf_range(0.35, 0.75)
			var turn := rng.randf() * TAU
			if p.z > size.y * 0.5 and (hs.has_meta("gate") or absf(p.x - door.x) < 1.6):
				continue
			var w := hs.transform * p
			w.y = terrain.height(w.x, w.z) - 0.015
			var mesh: Mesh = stone if kind > 2 else load(TUFTS[kind])
			var key := [cell, mesh]
			if not cells.has(key):
				cells[key] = []
			var b := Basis(Vector3.UP, turn).scaled(Vector3.ONE * scale)
			(cells[key] as Array).append(Transform3D(b, w))
	for key: Array in cells:
		var list: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[1]
		mm.instance_count = list.size()
		var mid := Vector3.ZERO
		for t: Transform3D in list:
			mid += t.origin / list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		if key[1] != stone:
			mi.material_override = RojanTussock.material("straw" if (key[1] as Mesh).resource_path.contains("straw") else "tussock")
		mi.position = mid
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = REACH + CELL * 0.5
		out.add_child(mi)
	return out


## A fallen wall stone: a rough lump, 48 triangles, with the walls' own
## stone on it. (The rock scans are 6,000 triangles each.)
static func _stone() -> Mesh:
	var sp := SphereMesh.new()
	sp.radius = 0.11
	sp.height = 0.15
	sp.radial_segments = 7
	sp.rings = 3
	var a := sp.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] *= 1.0 + 0.22 * sin(v[i].x * 61.0 + 1.0) * cos(v[i].z * 47.0 + v[i].y * 39.0)
	a[Mesh.ARRAY_VERTEX] = v
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(Color(1.15, 1.08, 1.0))
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, RojanSurfaces.material("stone"))
	return m
