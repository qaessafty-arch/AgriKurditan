class_name RojanPaths
extends RefCounted
## The ground work of a village (S3, docs/ROJAN_SLICE.md): footpaths of
## flat stones from each door to the square, and a stone landing with steps
## down in front of a door that stands above the ground.
##
## A settlement's paths and landings are one mesh and one static body, so a
## village costs one draw for all of them. The stones lie on the ground
## (tilted to it) and have no collision; the landings and steps are solid.
## The layout of a path is a pure function (stones), tested on its own.

const STEP := 0.72          ## metres between stones along a path
const GAP := 0.08           ## the share of stones left out (worn gaps)
const RISE := RojanHouse.STAIR_RISE
const RUN := 0.34
const LANDING := 1.3        ## how far a landing reaches out from the wall
const MIN_DROP := 0.2       ## a door this far above the ground gets a landing

var terrain: RojanTerrain
var _st := SurfaceTool.new()
var _solids: Array = []     ## [Transform3D, size]
var _count := 0


func _init(t: RojanTerrain) -> void:
	terrain = t
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


## The stones of a path from a to b: [Vector2 centre, Vector2 size, float yaw]
## each. The path wanders a little from the straight line (never at its
## ends), each stone is turned a little, and a few are missing.
static func stones(a: Vector2, b: Vector2, seed_value: int) -> Array:
	var out: Array = []
	var length := a.distance_to(b)
	if length < STEP:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dir := (b - a) / length
	var side := Vector2(-dir.y, dir.x)
	var phase := rng.randf() * TAU
	var n := int(length / STEP)
	for i in n + 1:
		var t := float(i) / float(n)
		if i > 0 and i < n and rng.randf() < GAP:
			continue
		var wander := sin(t * length / 6.0 + phase) * 0.4 * sin(PI * t)
		var p := a + dir * (t * length) + side * (wander + rng.randf_range(-0.08, 0.08))
		var size := Vector2(rng.randf_range(0.45, 0.7), rng.randf_range(0.4, 0.6))
		out.append([p, size, atan2(dir.x, dir.y) + rng.randf_range(-0.4, 0.4)])
	return out


## Lays a path of stones from a to b on the ground. `skip` holds
## [Vector2 centre, radius] circles the path must not cross (other houses):
## stones inside them are left out.
func path(a: Vector2, b: Vector2, seed_value: int, skip: Array = []) -> void:
	for s: Array in stones(a, b, seed_value):
		var p: Vector2 = s[0]
		var blocked := false
		for c: Array in skip:
			if p.distance_to(c[0]) < float(c[1]):
				blocked = true
				break
		if blocked:
			continue
		var size: Vector2 = s[1]
		var up := terrain.normal(p.x, p.y, 1.0)
		var basis := Basis(Vector3.UP, float(s[2]))
		var tilt := Quaternion(Vector3.UP, up)
		var xf := Transform3D(Basis(tilt) * basis, Vector3(p.x, terrain.height(p.x, p.y) + 0.01, p.y))
		_box(xf, Vector3(size.x, 0.08, size.y), false)


## A landing in front of a door whose sill stands at `sill` (world height),
## at `door` (x, z) facing `face`, `width` wide, with steps down the way it
## faces until they meet the ground. Returns the foot of the steps (x, z),
## where a path should start, or `door` when no landing was needed.
func landing(door: Vector2, face: float, sill: float, width: float) -> Vector2:
	var fwd := Vector2(sin(face), cos(face))
	var out := door + fwd * LANDING
	var drop := sill - terrain.height(out.x, out.y)
	if drop < MIN_DROP:
		return door
	var basis := Basis(Vector3.UP, face)
	var ground := minf(terrain.height(door.x, door.y), terrain.height(out.x, out.y)) - 0.3
	var mid := door + fwd * (LANDING * 0.5)
	_box(Transform3D(basis, Vector3(mid.x, (sill + ground) * 0.5, mid.y)), Vector3(width, sill - ground, LANDING), true)
	var n := int(ceil(drop / RISE))
	var at := out
	for i in range(1, n):
		var top := sill - i * RISE
		var p := door + fwd * (LANDING + (i - 0.5) * RUN)
		var g := terrain.height(p.x, p.y) - 0.3
		if top <= g + 0.3:
			break
		_box(Transform3D(basis, Vector3(p.x, (top + g) * 0.5, p.y)), Vector3(width - 0.2, top - g, RUN), true)
		at = door + fwd * (LANDING + i * RUN)
	return at


## A stone ramp along `dir` from `start` (x, z), `width` wide, falling
## `grade` metres a metre: it begins where the ground first falls more
## steeply than that, runs on an embankment over the bank, and ends where
## the ground comes up to meet it; low side walls where it stands more than
## a metre up. Returns its foot (x, z), or `start` when the ground is gentle
## enough to walk all the way. Solid: it is walked on.
func ramp(start: Vector2, dir: Vector2, width: float, grade: float) -> Vector2:
	const SEG := 1.5
	const LOOK := 120.0
	# where the ground first falls faster than the ramp would
	var xs := -1.0
	var x := 0.0
	while x < LOOK:
		var p := start + dir * x
		var q := start + dir * (x + 1.0)
		if terrain.height(p.x, p.y) - terrain.height(q.x, q.y) > grade:
			xs = x
			break
		x += 0.5
	if xs < 0.0:
		return start
	var a := start + dir * xs
	var top := terrain.height(a.x, a.y)
	var yaw := Basis(Vector3.UP, -dir.angle())
	var pitch := atan(grade)
	var tilt := yaw * Basis(Vector3(0, 0, 1), -pitch)
	var side := Vector2(-dir.y, dir.x)
	for i in int(LOOK / SEG):
		var x0 := i * SEG
		var y0 := top - grade * x0
		var y1 := top - grade * (x0 + SEG)
		var m := a + dir * (x0 + SEG * 0.5)
		var ym := (y0 + y1) * 0.5
		var end := a + dir * (x0 + SEG)
		var g := terrain.height(m.x, m.y)
		_box(Transform3D(tilt, Vector3(m.x, ym - 0.15, m.y)), Vector3(SEG / cos(pitch) + 0.05, 0.3, width), true)
		if y1 - 0.3 > g - 0.5:
			_box(Transform3D(yaw, Vector3(m.x, (y1 - 0.3 + g - 0.5) * 0.5, m.y)), Vector3(SEG, y1 - 0.3 - g + 0.5, width), true)
		if ym - g > 1.0:
			for sv: float in [-1.0, 1.0]:
				var w := m + side * sv * (width * 0.5 - 0.18)
				_box(Transform3D(tilt, Vector3(w.x, ym + 0.4, w.y)), Vector3(SEG / cos(pitch) + 0.05, 0.8, 0.36), true)
		if i > 0 and y1 <= terrain.height(end.x, end.y) + 0.05:
			return end
	return a + dir * LOOK


## The paths and landings as one node: a mesh and a static body. Null when
## nothing was laid.
func finish() -> Node3D:
	if _count == 0:
		return null
	var root := Node3D.new()
	root.name = "Paths"
	var mi := MeshInstance3D.new()
	mi.name = "Stones"
	_st.generate_tangents()
	mi.mesh = _st.commit()
	mi.material_override = RojanHouse.material("stone")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 400.0
	root.add_child(mi)
	if not _solids.is_empty():
		var body := StaticBody3D.new()
		body.name = "Body"
		for spec: Array in _solids:
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = spec[1]
			cs.shape = shape
			cs.transform = spec[0]
			body.add_child(cs)
		root.add_child(body)
	root.set_meta("stones", _count)
	root.set_meta("solids", _solids.size())
	return root


func _box(xf: Transform3D, size: Vector3, solid: bool) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_st.append_from(bm, 0, xf)
	_count += 1
	if solid:
		_solids.append([xf, size])
