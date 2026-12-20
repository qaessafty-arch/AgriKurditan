class_name RojanCitadel
extends RefCounted
## The hill citadel above the Old Village (S4, docs/ROJAN_SLICE.md): a ring
## of dry-stone curtain walls between round towers, crenellated, on the
## levelled top of a hill; a gate with a wooden door between two piers on
## the side that looks down at the village; a stair up to the wall-walk.
## The houses inside are RojanHouse buildings, placed by RojanSettlements.
##
## A generic mountain citadel, built the way the region's stone forts are
## built (rubble stone, round towers, a single gate). It is not a model of
## any real site and no history is claimed for it; it waits for the
## cultural reviewer the slice plan asks for (ROJAN_SLICE.md §4).
##
## One mesh (stone and wood surfaces) and one static body. The layout is a
## pure function (layout), tested on its own.

const RADIUS := 29.0        ## the curtain wall's ring, from the centre
const TOWERS := 7
const WALL_H := 7.0         ## the wall's top above the plateau
const WALL_T := 1.6         ## its thickness
const TOWER_R := 3.0
const TOWER_H := 9.5
const PLINTH := 4.0         ## walls and towers go this far below the plateau
const GATE_W := 3.6         ## the gateway's clear width
const GATE_H := 4.2         ## and height
const MERLON := 0.9         ## a merlon's width; the gaps are as wide
const STAIR_RISE := 0.22
const STAIR_RUN := 0.3
const STAIR_W := 1.2


## The citadel's plan in local space (the plateau's centre at the origin,
## y = 0 the plateau): "towers" (Vector2 centres), "walls" ([a, b] per
## stretch, from one tower's edge to the next), "gate" (Vector2 centre of
## the gateway in its wall), "gate_face" (the yaw the gate looks out at)
## and "stair_wall" (the index of the wall with the stair). `toward` is the
## direction the gate faces (toward the village). Seeded: each tower sits
## a little in or out of the ring.
static func layout(toward: Vector2, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var gate_angle := toward.angle()
	# the gate lies halfway between two towers: start the ring half a step
	# round from it
	var step := TAU / TOWERS
	var towers: Array[Vector2] = []
	for i in TOWERS:
		var a := gate_angle + step * (i + 0.5)
		towers.append(Vector2.from_angle(a) * RADIUS * rng.randf_range(0.92, 1.06))
	var walls: Array = []
	for i in TOWERS:
		var a: Vector2 = towers[i]
		var b: Vector2 = towers[(i + 1) % TOWERS]
		var dir := (b - a).normalized()
		walls.append([a + dir * (TOWER_R * 0.6), b - dir * (TOWER_R * 0.6)])
	# the gate is in the wall between the last tower and the first
	var gw: Array = walls[TOWERS - 1]
	var gate := ((gw[0] as Vector2) + (gw[1] as Vector2)) * 0.5
	return {
		"towers": towers,
		"walls": walls,
		"gate_wall": TOWERS - 1,
		"gate": gate,
		"gate_face": atan2(gate.x, gate.y),
		"stair_wall": TOWERS / 2,
	}


## Builds the walls, towers, gate and stair. Returns the root, with metas
## "gate" (Vector3, local, the gateway's centre on the ground), "stair"
## (Vector3, local, the top tread) and "towers" (Array of local tops).
static func build(toward: Vector2, seed_value: int) -> Node3D:
	var plan := layout(toward, seed_value)
	var b := _Kit.new()
	var walls: Array = plan.walls
	for i in walls.size():
		var a: Vector2 = walls[i][0]
		var c: Vector2 = walls[i][1]
		if i == plan.gate_wall:
			var g: Vector2 = plan.gate
			var dir := (c - a).normalized()
			_wall(b, a, g - dir * GATE_W * 0.5)
			_wall(b, g + dir * GATE_W * 0.5, c)
			_gate(b, g, dir)
		else:
			_wall(b, a, c)
	var tops: Array = []
	for t: Vector2 in plan.towers:
		_tower(b, t)
		tops.append(Vector3(t.x, TOWER_H, t.y))
	var sw: Array = walls[plan.stair_wall]
	var stair := _stair(b, sw[0], sw[1])
	var root := b.finish("Citadel")
	var g2: Vector2 = plan.gate
	root.set_meta("gate", Vector3(g2.x, 0.0, g2.y))
	root.set_meta("gate_face", plan.gate_face)
	root.set_meta("stair", stair)
	root.set_meta("towers", tops)
	return root


## A stretch of curtain wall from a to b: the wall from below the plateau
## to its top, merlons along its outer edge, and a coping on the inner.
static func _wall(b: _Kit, a: Vector2, c: Vector2) -> void:
	var length := a.distance_to(c)
	if length < 0.2:
		return
	var mid := (a + c) * 0.5
	var dir := (c - a) / length
	var basis := Basis(Vector3.UP, -dir.angle())   # the box's x runs along the wall
	b.box("stone", Transform3D(basis, Vector3(mid.x, (WALL_H - PLINTH) * 0.5, mid.y)), Vector3(length, WALL_H + PLINTH, WALL_T), true)
	# merlons on the outer edge (away from the centre)
	var out := Vector2(dir.y, -dir.x)
	if out.dot(mid) < 0.0:
		out = -out
	var n := int(length / (MERLON * 2.0))
	for i in n:
		var t := (i + 0.5) / float(n)
		var p := a.lerp(c, t) + out * (WALL_T * 0.5 - 0.25)
		b.box("stone", Transform3D(basis, Vector3(p.x, WALL_H + 0.45, p.y)), Vector3(MERLON, 0.9, 0.5), true)


## A round tower at p: from below the plateau to its top, a ring of
## merlons, a timber floor at the top, and slit windows of dark wood.
static func _tower(b: _Kit, p: Vector2) -> void:
	b.cylinder("stone", Vector3(p.x, (TOWER_H - PLINTH) * 0.5, p.y), TOWER_R, TOWER_H + PLINTH, true)
	var n := 10
	for i in n:
		var a := TAU * i / n
		var q := p + Vector2.from_angle(a) * (TOWER_R - 0.25)
		b.box("stone", Transform3D(Basis(Vector3.UP, -a), Vector3(q.x, TOWER_H + 0.45, q.y)), Vector3(0.5, 0.9, MERLON), true)
	for k in 3:
		var a := TAU * (k / 3.0 + 0.1)
		var q := p + Vector2.from_angle(a) * (TOWER_R - 0.04)
		b.box("wood", Transform3D(Basis(Vector3.UP, -a), Vector3(q.x, TOWER_H * 0.6, q.y)), Vector3(0.1, 1.0, 0.18), false)


## The gateway at g in a wall running along dir: two piers, a lintel of
## stone over a timber beam, and the two leaves of the door swung open
## inside.
static func _gate(b: _Kit, g: Vector2, dir: Vector2) -> void:
	var basis := Basis(Vector3.UP, -dir.angle())
	var inward := Vector2(-dir.y, dir.x)
	if inward.dot(-g) < 0.0:
		inward = -inward
	for s: float in [-1.0, 1.0]:
		var p := g + dir * s * (GATE_W * 0.5 + 0.6)
		b.box("stone", Transform3D(basis, Vector3(p.x, (WALL_H + 1.0 - PLINTH) * 0.5, p.y)), Vector3(1.2, WALL_H + 1.0 + PLINTH, WALL_T + 0.8), true)
		# a door leaf swung open against the inside of the wall
		var leaf := g + dir * s * (GATE_W * 0.5 + 0.1) + inward * (WALL_T * 0.5 + 0.9)
		b.box("wood", Transform3D(Basis(Vector3.UP, -inward.angle()), Vector3(leaf.x, GATE_H * 0.5, leaf.y)), Vector3(GATE_W * 0.5, GATE_H, 0.12), true)
	b.box("wood", Transform3D(basis, Vector3(g.x, GATE_H + 0.15, g.y)), Vector3(GATE_W + 0.6, 0.3, WALL_T + 0.2), false)
	b.box("stone", Transform3D(basis, Vector3(g.x, (GATE_H + 0.3 + WALL_H) * 0.5, g.y)), Vector3(GATE_W, WALL_H - GATE_H - 0.3, WALL_T), true)
	b.box("stone", Transform3D(basis, Vector3(g.x, -0.05, g.y)), Vector3(GATE_W, 0.1, WALL_T + 0.6), true)


## A stone stair up the inside face of the wall from a to b, from the
## plateau to the wall-walk. Returns the top tread (local).
static func _stair(b: _Kit, a: Vector2, c: Vector2) -> Vector3:
	var dir := (c - a).normalized()
	var inward := Vector2(-dir.y, dir.x)
	if inward.dot(-(a + c) * 0.5) < 0.0:
		inward = -inward
	var basis := Basis(Vector3.UP, -dir.angle())
	var n := int(ceil(WALL_H / STAIR_RISE))
	var start := a + dir * 1.0 + inward * (WALL_T * 0.5 + STAIR_W * 0.5)
	var top := Vector3.ZERO
	for i in n:
		var h := minf((i + 1) * STAIR_RISE, WALL_H)
		var p := start + dir * (i * STAIR_RUN)
		b.box("stone", Transform3D(basis, Vector3(p.x, h * 0.5, p.y)), Vector3(STAIR_RUN, h, STAIR_W), true)
		top = Vector3(p.x, h, p.y)
	return top


## Boxes and cylinders gathered per material into one mesh, the solid ones
## also into one static body.
class _Kit:
	var tools := {}
	var solids: Array = []    ## [Transform3D, Shape3D]

	func _tool(key: String) -> SurfaceTool:
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		return tools[key]

	func box(key: String, xf: Transform3D, size: Vector3, solid: bool) -> void:
		if size.x <= 0.01 or size.y <= 0.01 or size.z <= 0.01:
			return
		var bm := BoxMesh.new()
		bm.size = size
		_tool(key).append_from(bm, 0, xf)
		if solid:
			var s := BoxShape3D.new()
			s.size = size
			solids.append([xf, s])

	func cylinder(key: String, at: Vector3, r: float, h: float, solid: bool) -> void:
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r * 1.06   # a little batter at the foot
		cm.height = h
		cm.radial_segments = 20
		cm.rings = 1
		_tool(key).append_from(cm, 0, Transform3D(Basis.IDENTITY, at))
		if solid:
			var s := CylinderShape3D.new()
			s.radius = r
			s.height = h
			solids.append([Transform3D(Basis.IDENTITY, at), s])

	func finish(node_name: String) -> Node3D:
		var root := Node3D.new()
		root.name = node_name
		var mesh := ArrayMesh.new()
		for key: String in tools:
			var st: SurfaceTool = tools[key]
			st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, RojanHouse.material(key))
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = mesh
		mi.visibility_range_end = 1600.0
		root.add_child(mi)
		var body := StaticBody3D.new()
		body.name = "Body"
		for spec: Array in solids:
			var cs := CollisionShape3D.new()
			cs.shape = spec[1]
			cs.transform = spec[0]
			body.add_child(cs)
		root.add_child(body)
		return root
