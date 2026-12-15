class_name MeshKit
extends RefCounted
## Batched procedural mesh builder.
##
## Geometry is accumulated per material key and committed as ONE ArrayMesh
## with one surface per material, so a whole building range costs a handful
## of draw calls on mobile. UVs are planar in world units (metres divided by
## the material's texture size), so textures tile at a consistent scale on
## every face without stretching.

var _tools: Dictionary = {}        # key -> SurfaceTool
var _scales: Dictionary = {}       # key -> metres per texture repeat
var xform := Transform3D.IDENTITY  # applied to everything added


func set_scale(key: StringName, metres_per_repeat: float) -> void:
	_scales[key] = metres_per_repeat


func _st(key: StringName) -> SurfaceTool:
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	return _tools[key]


func _uv(key: StringName, p: Vector3, n: Vector3) -> Vector2:
	var s: float = _scales.get(key, 2.0)
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z) / s
	if a.x >= a.z:
		return Vector2(p.z * signf(n.x), -p.y) / s
	return Vector2(-p.x * signf(n.z), -p.y) / s


## Adds a triangle in local space (counter-clockwise when seen from outside).
func tri(key: StringName, a: Vector3, b: Vector3, c: Vector3, uv_from_world := true) -> void:
	var wa := xform * a
	var wb := xform * b
	var wc := xform * c
	var n := (wb - wa).cross(wc - wa).normalized()
	var st := _st(key)
	# Inputs are counter-clockwise seen from outside; Godot's front faces
	# are clockwise, so emit in reverse order.
	for p in [wa, wc, wb]:
		st.set_normal(n)
		st.set_uv(_uv(key, p, n) if uv_from_world else Vector2.ZERO)
		st.add_vertex(p)


func quad(key: StringName, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(key, a, b, c)
	tri(key, a, c, d)


## Axis-aligned box (in the current transform) from min corner and size.
## Faces listed in `skip` ("top", "bottom", "n", "s", "e", "w") are omitted.
func box(key: StringName, origin: Vector3, size: Vector3, skip: Array = []) -> void:
	var o := origin
	var x := Vector3(size.x, 0, 0)
	var y := Vector3(0, size.y, 0)
	var z := Vector3(0, 0, size.z)
	if not "s" in skip:      # +z face
		quad(key, o + z, o + z + x, o + z + x + y, o + z + y)
	if not "n" in skip:      # -z face
		quad(key, o + x, o, o + y, o + x + y)
	if not "e" in skip:      # +x face
		quad(key, o + x + z, o + x, o + x + y, o + x + y + z)
	if not "w" in skip:      # -x face
		quad(key, o, o + z, o + z + y, o + y)
	if not "top" in skip:
		quad(key, o + y + z, o + y + z + x, o + y + x, o + y)
	if not "bottom" in skip:
		quad(key, o, o + x, o + x + z, o + z)


## Box centred on X/Z, standing on y.
func block(key: StringName, center: Vector3, size: Vector3, skip: Array = []) -> void:
	box(key, center - Vector3(size.x * 0.5, 0, size.z * 0.5), size, skip)


## Extrudes a convex or concave polygon (2D points in the XY plane of the
## current transform, CCW) towards +Z by depth, with side walls.
func extrude(key: StringName, pts: PackedVector2Array, z0: float, depth: float, cap_back := false) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		var a := pts[idx[i]]
		var b := pts[idx[i + 1]]
		var c := pts[idx[i + 2]]
		tri(key, Vector3(a.x, a.y, z0 + depth), Vector3(b.x, b.y, z0 + depth), Vector3(c.x, c.y, z0 + depth))
		if cap_back:
			tri(key, Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0), Vector3(b.x, b.y, z0))
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		quad(key, Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z0 + depth), Vector3(p.x, p.y, z0 + depth))


## A frame (ring) between an inner outline and an outer outline with the
## same number of points, extruded from z0 by depth. Gives windows and
## arches a stone surround with visible reveal depth.
func ring(key: StringName, inner: PackedVector2Array, outer: PackedVector2Array, z0: float, depth: float) -> void:
	var n := inner.size()
	var zf := z0 + depth
	for i in n:
		var j := (i + 1) % n
		var a := inner[i]
		var b := inner[j]
		var c := outer[j]
		var d := outer[i]
		# front face
		quad(key, Vector3(a.x, a.y, zf), Vector3(d.x, d.y, zf), Vector3(c.x, c.y, zf), Vector3(b.x, b.y, zf))
		# inner reveal and outer edge
		quad(key, Vector3(a.x, a.y, z0), Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(b.x, b.y, z0))
		quad(key, Vector3(d.x, d.y, zf), Vector3(d.x, d.y, z0), Vector3(c.x, c.y, z0), Vector3(c.x, c.y, zf))


## Flat polygon facing +Z at z (fan triangulation; for convex outlines).
func fan(key: StringName, pts: PackedVector2Array, z: float) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		tri(key, Vector3(c.x, c.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z))


## Vertical cylinder / cone frustum around the Y axis.
func cylinder(key: StringName, base: Vector3, r0: float, r1: float, h: float, seg := 16, caps := true) -> void:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := base + Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p1 := base + Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var q0 := base + Vector3(cos(a0) * r1, h, sin(a0) * r1)
		var q1 := base + Vector3(cos(a1) * r1, h, sin(a1) * r1)
		if r1 > 0.0001:
			quad(key, p1, p0, q0, q1)
		else:
			tri(key, p1, p0, q0)
		if caps:
			tri(key, base, p0, p1)
			if r1 > 0.0001:
				tri(key, base + Vector3(0, h, 0), q1, q0)


## A faceted crystal shard: a `seg`-sided prism that narrows a little and
## ends in a point, its facets flat-shaded. `tip` is the share of the
## height taken by the point.
func shard(key: StringName, base: Vector3, r: float, h: float, seg := 6, tip := 0.28) -> void:
	var body_h := h * (1.0 - tip)
	var twist := 0.35
	var apex := base + Vector3(0, h, 0)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := base + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := base + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var q0 := base + Vector3(cos(a0 + twist / seg) * r * 0.82, body_h, sin(a0 + twist / seg) * r * 0.82)
		var q1 := base + Vector3(cos(a1 + twist / seg) * r * 0.82, body_h, sin(a1 + twist / seg) * r * 0.82)
		quad(key, p1, p0, q0, q1)
		tri(key, q1, q0, apex)


## Square pyramid (pinnacles, tower caps).
func pyramid(key: StringName, base_center: Vector3, half: float, h: float) -> void:
	var b := base_center
	var apex := b + Vector3(0, h, 0)
	var c := [b + Vector3(-half, 0, -half), b + Vector3(half, 0, -half), b + Vector3(half, 0, half), b + Vector3(-half, 0, half)]
	for i in 4:
		tri(key, c[(i + 1) % 4], c[i], apex)


## Gabled roof over an X-aligned footprint: ridge along X.
func gable_roof(key: StringName, origin: Vector3, length: float, depth: float, height: float, overhang := 0.4, gable_key: StringName = &"") -> void:
	var o := origin + Vector3(-overhang, 0, -overhang)
	var l := length + overhang * 2.0
	var d := depth + overhang * 2.0
	var r0 := o + Vector3(0, height, d * 0.5)
	var r1 := r0 + Vector3(l, 0, 0)
	quad(key, o + Vector3(0, 0, d), o + Vector3(l, 0, d), r1, r0)          # south slope
	quad(key, o + Vector3(l, 0, 0), o, r0, r1)                              # north slope
	if gable_key != &"":
		var gk := gable_key
		var g0 := origin
		tri(gk, g0 + Vector3(0, 0, depth), g0 + Vector3(0, height, depth * 0.5), g0)
		var g1 := origin + Vector3(length, 0, 0)
		tri(gk, g1, g1 + Vector3(0, height, depth * 0.5), g1 + Vector3(0, 0, depth))


func commit(materials: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key: StringName in _tools:
		var st: SurfaceTool = _tools[key]
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials.get(key))
	return mesh


func has_geometry() -> bool:
	return not _tools.is_empty()


## Pointed (gothic) arch outline, CCW, from bottom-left. `spring` is the
## height where the arch starts, `r` the arc radius (>= w/2; w = equilateral).
static func gothic_outline(w: float, spring: float, r: float, seg := 8, bottom := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var hw := w * 0.5
	r = maxf(r, hw + 0.001)
	pts.append(Vector2(-hw, bottom))
	pts.append(Vector2(hw, bottom))
	pts.append(Vector2(hw, spring))
	var cos_t := (hw - r) / r * -1.0
	var theta := acos(clampf(cos_t, -1.0, 1.0))
	# right half: centre (hw - r, spring), from angle 0 to theta
	for i in range(1, seg + 1):
		var a := theta * i / seg
		pts.append(Vector2(hw - r + r * cos(a), spring + r * sin(a)))
	# left half: centre (-(hw - r), spring), from theta back to 0 (mirrored)
	for i in range(seg - 1, -1, -1):
		var a := theta * i / seg
		pts.append(Vector2(-(hw - r) - r * cos(a), spring + r * sin(a)))
	return pts


## Same outline grown by `f` on every side (same point count as the source).
static func grow_outline(w: float, spring: float, r: float, f: float, seg := 8, bottom := 0.0) -> PackedVector2Array:
	return gothic_outline(w + f * 2.0, spring, r + f, seg, bottom - f)


static func circle(radius: float, seg := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * i / seg
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
