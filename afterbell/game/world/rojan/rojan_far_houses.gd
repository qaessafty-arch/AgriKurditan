class_name RojanFarHouses
extends RefCounted
## Houses a long way off: walls, roofs, parapets, doors and windows as plain
## coloured faces, merged into one mesh per patch of ground, so the houses of
## a town seen across the valley cost a few draw calls in place of three to
## five each (F115). The houses themselves take over as soon as the patch is
## near (RojanLite.swap).

const NEAR := [150.0, 200.0, 320.0, 420.0]   ## metres from a patch at which houses turn plain (low .. ultra)
const NEAR_PHONE := 130.0
const PATCH := 64.0
const SEEN := 1500.0
const SMALL := 0.14      ## m2: a face smaller than this is not seen from there
const META := &"far_copy"

## The mean colour (linear) of each surface's photo.
const MEAN := {
	"stone": Vector3(0.118, 0.061, 0.031), "plaster": Vector3(0.169, 0.102, 0.045),
	"roof": Vector3(0.182, 0.110, 0.052), "block": Vector3(0.061, 0.048, 0.033),
	"wood": Vector3(0.081, 0.058, 0.044), "floor": Vector3(0.072, 0.042, 0.022),
}
const WEAR := Vector3(0.87, 0.87, 0.84)      ## what wear and shade take from it (matched to a picture of both)
const PANE := Vector3(0.035, 0.040, 0.045)   ## as in house_wall.gdshader

static var _mat: StandardMaterial3D


## A wall's colour as house_wall.gdshader comes out on average, in `shade`.
static func colour(key: String, shade := Color.WHITE) -> Vector3:
	var c: Vector3 = MEAN[key]
	var spec: Dictionary = RojanSurfaces.WORN[key]
	c = c.lerp(c.dot(Vector3(0.33, 0.45, 0.22)) * Vector3(1.13, 1.0, 0.83), float(spec.get("grey", 0.0)))
	var s: Color = spec.shade
	return c * WEAR * Vector3(s.r * shade.r, s.g * shade.g, s.b * shade.b)


## The plain copy of what `b` has built, or null when nothing of it shows from afar.
static func copy(b: RojanBuilder) -> ArrayMesh:
	var at := PackedVector3Array()
	var way := PackedVector3Array()
	var cols := PackedColorArray()
	for key: String in b.tools:
		if not MEAN.has(key):
			continue
		var g: MeshGather = b.tools[key]
		var base := colour(key, b.tints.get(key, Color.WHITE))
		for t in range(0, g.far.size(), 3):
			var p := g.verts[g.far[t]]
			var across := (g.verts[g.far[t + 1]] - p).cross(g.verts[g.far[t + 2]] - p).length() * 0.5
			if across < SMALL or g.normals[g.far[t]].y < -0.7:
				continue          # treads and slivers, and undersides
			for i in g.far.slice(t, t + 3):
				var c := g.colors[i] if i < g.colors.size() else Color.WHITE
				var v := PANE if key == RojanBuilder.TIMBER and c.a < 0.75 else base * Vector3(c.r, c.g, c.b)
				at.append(g.verts[i])
				way.append(g.normals[i])
				cols.append(Color(v.x, v.y, v.z).linear_to_srgb())
	if at.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	arr[Mesh.ARRAY_NORMAL] = way
	arr[Mesh.ARRAY_COLOR] = cols
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.index()
	return st.commit()


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
		_mat.metallic_specular = 0.35
	return _mat


static func near_distance() -> float:
	return Settings.phone_value(NEAR_PHONE, Settings.quality_value(NEAR[0], NEAR[1], NEAR[2], NEAR[3]))


## One merged copy per patch for these houses, which must stand in `root`.
static func merge(root: Node3D, houses: Array) -> Array[MeshInstance3D]:
	var patches := {}
	for h: Node3D in houses:
		var mi := h.get_node_or_null("Mesh") as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.mesh.has_meta(META):
			continue
		var k := Vector2i((Vector2(h.position.x, h.position.z) / PATCH).floor())
		if not patches.has(k):
			patches[k] = []
		(patches[k] as Array).append(mi)
	var out: Array[MeshInstance3D] = []
	for k: Vector2i in patches:
		var items := []
		for mi: MeshInstance3D in patches[k]:
			items.append([mi.mesh.get_meta(META), root.global_transform.affine_inverse() * mi.global_transform])
		var far := RojanLite.merge(items)
		far.name = "FarHouses"
		far.mesh.surface_set_material(0, material())
		root.add_child(far)
		RojanLite.swap(patches[k], far, near_distance(), SEEN, PATCH * 0.75)
		out.append(far)
	return out
