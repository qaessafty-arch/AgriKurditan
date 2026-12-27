class_name HomesteadYard
extends RefCounted
## The smaller things of the player's own land (F104): what is laid piece
## after piece (gate, fence, path) and what makes a yard lived in (lamp,
## hearth, table, bench, woodpile). Cut in code like the rest
## (HomesteadThings), with the same photo-scanned small things.
##
## Meta on what it returns: "use" as in HomesteadThings; "seat" {at, yaw,
## out} where one sits; "flame" where a lamp burns (all local).

const GATE := 1.7               ## m, the way through
const LEAF := "Leaf"            ## the gate's moving part


static func make(kind: String, size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	match kind:
		"gate": return _gate(size, g, rng)
		"fence": return _fence(size, g, rng)
		"path": return _path(size, g, rng)
		"lamp": return _lamp(g)
		"fire": return _fire(g, rng)
		"bench": return _bench(g)
		"table": return _table(g, rng)
	return _woodpile(size, g, rng)


## Two stone posts with a length of wall out to each end, a leaf of planks
## between them on a pivot.
static func _gate(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var b := RojanBuilder.new()
	b.tints = {"stone": RojanRegions.of(HomesteadThings.REGION).wall}
	var solids := []
	for s: float in [-1.0, 1.0]:
		var px := s * (GATE * 0.5 + 0.26)
		var y: float = g.call(px, 0.0)
		b.box("stone", Vector3(px, y + 0.42, 0), Vector3(0.52, 1.84, 0.56), rng.randf_range(-0.03, 0.03))
		b.box("stone", Vector3(px, y + 1.4, 0), Vector3(0.64, 0.12, 0.68), rng.randf_range(-0.06, 0.06))
		solids.append([Vector3(px, y + 0.5, 0), Vector3(0.52, 1.9, 0.56)])
		var from := GATE * 0.5 + 0.5
		var long := size.x * 0.5 - from
		var wx := s * (from + long * 0.5)
		var wy: float = g.call(wx, 0.0)
		b.box("stone", Vector3(wx, wy + 0.2, 0), Vector3(long + 0.06, 1.46, 0.5))
		b.box("stone", Vector3(wx, wy + 0.97, 0), Vector3(long, 0.12, 0.62), rng.randf_range(-0.05, 0.05))
		solids.append([Vector3(wx, wy + 0.25, 0), Vector3(long, 1.5, 0.54)])
	HomesteadThings._show(root, b.mesh(), 260.0)
	HomesteadThings._solid(root, solids)
	var leaf := AnimatableBody3D.new()
	leaf.name = LEAF
	leaf.sync_to_physics = false
	leaf.position = Vector3(-GATE * 0.5 + 0.02, maxf(g.call(-0.6, 0.0), g.call(0.6, 0.0)), 0.0)
	var w := RojanWares.new(rng.randi())
	var wide := GATE - 0.06
	for i in 6:
		w.wood.box("wood", Vector3((i + 0.5) * wide / 6.0, 0.62 + rng.randf_range(-0.03, 0.03), 0), Vector3(wide / 6.0 - 0.02, 1.04, 0.035))
	for y: float in [0.3, 0.95]:
		w.wood.box("wood", Vector3(wide * 0.5, y, -0.04), Vector3(wide, 0.1, 0.045))
	w._bar(Vector3(0.05, 0.32, -0.05), Vector3(wide - 0.05, 0.94, -0.05), 0.035, HomesteadThings.WITHY[1])
	w._bar(Vector3(wide - 0.14, 0.7, 0.05), Vector3(wide - 0.02, 0.7, 0.05), 0.014, RojanYards.IRON)
	leaf.add_child(w.node("Planks"))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, 1.3, 0.09)
	cs.shape = shape
	cs.position = Vector3(wide * 0.5, 0.65, 0)
	leaf.add_child(cs)
	root.add_child(leaf)
	root.set_meta("use", Vector3(0.0, g.call(0.0, 0.0), 0.0))
	return root


## Opens or shuts it (`at_once` when it is only drawn so).
static func swing(gate: Node3D, open: bool, at_once := false) -> void:
	var leaf := gate.get_node_or_null(LEAF) as Node3D
	if leaf == null:
		return
	var to := deg_to_rad(-104.0) if open else 0.0
	if at_once:
		leaf.rotation.y = to
		return
	leaf.create_tween().tween_property(leaf, "rotation:y", to, 0.9).set_trans(Tween.TRANS_SINE)


static func _fence(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var solids := []
	HomesteadThings._hurdle(w, Vector2(-size.x * 0.5, 0), Vector2(size.x * 0.5, 0), g, rng, solids)
	var n := w.node("Built")
	n.visibility_range_end = 220.0
	root.add_child(n)
	HomesteadThings._solid(root, solids)
	root.set_meta("use", Vector3(0.0, g.call(0.0, 0.8), 0.8))
	return root


## Flat stones let into the earth, no two alike, their tops a finger proud.
static func _path(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var b := RojanBuilder.new()
	b.tints = {"stone": RojanRegions.of(HomesteadThings.REGION).wall}
	var rows := 5
	var deep := size.y / rows
	for i in rows:
		var split := rng.randf_range(0.36, 0.64)
		var z := -size.y * 0.5 + (i + 0.5) * deep
		for k in 2:
			var wide := size.x * (split if k == 0 else 1.0 - split)
			var x := -size.x * 0.5 + (wide * 0.5 if k == 0 else size.x * split + wide * 0.5) + rng.randf_range(-0.03, 0.03)
			var p := Vector3(x, g.call(x, z), z + rng.randf_range(-0.03, 0.03))
			b.box("stone", p + Vector3.UP * (rng.randf_range(0.0, 0.02) - 0.03), Vector3(wide - 0.07, 0.14, deep - 0.07), rng.randf_range(-0.07, 0.07))
	var mi := HomesteadThings._show(root, b.mesh(), 130.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta("use", Vector3(0.0, g.call(0.0, 0.0), 0.0))
	return root


## A squared post with an arm, an oil lamp hung from it. Its light is one of
## the village lamps' (RojanLamps.mine).
static func _lamp(g: Callable) -> Node3D:
	var root := Node3D.new()
	var w := RojanWares.new(5)
	var y: float = g.call(0.0, 0.0)
	w.wood.box("stone", Vector3(0, y + 0.05, 0), Vector3(0.42, 0.24, 0.42), 0.3)
	w.wood.box("wood", Vector3(0, y + 1.1, 0), Vector3(0.12, 2.5, 0.12))
	w.wood.box("wood", Vector3(0, y + 2.2, 0.24), Vector3(0.07, 0.08, 0.62))
	w._bar(Vector3(0, y + 1.85, 0.05), Vector3(0, y + 2.17, 0.36), 0.025, HomesteadThings.WITHY[1])
	w._bar(Vector3(0, y + 2.18, 0.46), Vector3(0, y + 2.02, 0.46), 0.006, RojanYards.IRON)
	root.add_child(w.node("Post"))
	HomesteadThings._solid(root, [[Vector3(0, y + 1.1, 0), Vector3(0.16, 2.4, 0.16)]])
	var size := 0.5
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	lamp.mesh = RojanLamps.oil_mesh()
	lamp.scale = Vector3.ONE * size
	lamp.position = Vector3(0, y + 2.03 - 0.8 * size, 0.46)
	lamp.visibility_range_end = 90.0
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lamp)
	root.set_meta("flame", lamp.position)
	return root


static func _fire(g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var y: float = g.call(0.0, 0.0)
	var w := RojanWares.new(rng.randi())
	# two flat stones to stand a pot on, a log to sit on
	for s: float in [-1.0, 1.0]:
		w.wood.box("stone", Vector3(s * 0.52, y + 0.12, 0.1), Vector3(0.3, 0.3, 0.42), s * 0.12)
	w.kettle(Vector3(0.52, y + 0.27, 0.1), 1.0, RojanWares.SOOT.lightened(0.12))
	root.add_child(w.node("Stones"))
	RojanFire.light_at(root, Vector3(0, y, 0), 0.8)
	HomesteadThings.scan(root, "brass_pan_01", Vector3(-0.52, y + 0.28, 0.1), 0.9)
	HomesteadThings._solid(root, [[Vector3(0, y + 0.15, 0), Vector3(1.3, 0.4, 0.9)]])
	root.set_meta("use", Vector3(0.0, g.call(0.0, 1.0), 1.0))
	return root


## Split logs for legs and a thick plank; looks out the way it faces.
static func _bench(g: Callable) -> Node3D:
	var root := Node3D.new()
	var y := maxf(g.call(-0.7, 0.0), g.call(0.7, 0.0))
	var b := RojanBuilder.new()
	b.box("wood", Vector3(0, y + 0.42, 0), Vector3(1.8, 0.08, 0.38))
	for s: float in [-1.0, 1.0]:
		b.box("wood", Vector3(s * 0.66, y + 0.17, 0), Vector3(0.2, 0.46, 0.32), s * 0.05)
	HomesteadThings._show(root, b.mesh(), 90.0)
	HomesteadThings._solid(root, [[Vector3(0, y + 0.23, 0), Vector3(1.8, 0.46, 0.38)]])
	root.set_meta("use", Vector3(0.0, g.call(0.0, 0.6), 0.6))
	root.set_meta("seat", {"at": Vector3(0.0, y, 0.12), "yaw": 0.0, "out": Vector3(0.0, g.call(0.0, 0.8) + 0.1, 0.8)})
	return root


static func _table(g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var y := maxf(g.call(-0.5, 0.0), g.call(0.5, 0.0))
	_weather(HomesteadThings.scan(root, "wooden_table_02", Vector3(0, y, 0)))
	var solids := [[Vector3(0, y + 0.4, 0), Vector3(1.14, 0.8, 0.72)]]
	for p: Vector2 in [Vector2(-0.95, 0.05), Vector2(0.95, -0.05), Vector2(0.1, 0.68)]:
		HomesteadThings.scan(root, "wooden_stool_01", Vector3(p.x, g.call(p.x, p.y), p.y), rng.randf() * TAU)
		solids.append([Vector3(p.x, g.call(p.x, p.y) + 0.2, p.y), Vector3(0.38, 0.42, 0.38)])
	var w := RojanWares.new(rng.randi())
	w.kettle(Vector3(-0.2, y + 0.8, -0.08))
	for p: Vector2 in [Vector2(0.14, 0.16), Vector2(0.36, -0.1), Vector2(-0.42, 0.14)]:
		w.glass(Vector3(p.x, y + 0.8, p.y))
	w.bread(Vector3(0.12, y + 0.8, -0.18))
	root.add_child(w.node("Tea"))
	HomesteadThings._solid(root, solids)
	root.set_meta("use", Vector3(0.0, g.call(0.0, 1.0), 1.0))
	root.set_meta("seat", {"at": Vector3(0.1, g.call(0.1, 0.68), 0.68), "yaw": PI, "out": Vector3(0.1, g.call(0.1, 1.35) + 0.1, 1.35)})
	return root


static var _worn: StandardMaterial3D

## The scanned table is an indoor one, new and orange: out here it has
## stood in sun and rain.
static func _weather(mi: MeshInstance3D) -> void:
	if _worn == null and mi.mesh.surface_get_material(0) is StandardMaterial3D:
		_worn = mi.mesh.surface_get_material(0).duplicate()
		_worn.albedo_color = Color(0.50, 0.56, 0.66)
		_worn.roughness = 1.0
	mi.set_surface_override_material(0, _worn)


## Split wood in rows between two stakes, ends to the front, boards on top.
static func _woodpile(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var h := size * 0.5
	var y := minf(g.call(-h.x, 0.0), g.call(h.x, 0.0))
	var many := int(Settings.phone_value(9, 14))
	var r := (size.x - 0.3) / many * 0.5
	var rows := int(1.0 / (r * 1.75))
	for row in rows:
		for i in many - row % 2:
			var x := -h.x + 0.15 + r + i * r * 2.0 + (r if row % 2 else 0.0)
			var z := rng.randf_range(-0.05, 0.05)
			var tone := (HomesteadThings.WITHY[rng.randi() % 3] as Color) * rng.randf_range(0.85, 1.15)
			var at := Vector3(x, y + r + row * r * 1.75, z)
			w._bar(at + Vector3(0, 0, -0.32), at + Vector3(0, 0, 0.32), r * rng.randf_range(0.92, 1.12), tone)
			w.slab(at + Vector3(0, 0, 0.322), Vector3(r * 1.3, r * 1.3, 0.012), 0.0, Color("8a6c48") * rng.randf_range(0.85, 1.1))
	var top := y + r * 2.0 + rows * r * 1.75
	for s: float in [-1.0, 1.0]:
		w.wood.box("wood", Vector3(s * (h.x - 0.06), (y + top) * 0.5, 0), Vector3(0.09, top - y + 0.5, 0.09), 0.2 * s)
	for k in 3:
		w.wood.box("wood", Vector3(0, top + 0.03 - k * 0.012, -0.26 + k * 0.26), Vector3(size.x + 0.1, 0.03, 0.25), rng.randf_range(-0.015, 0.015))
	root.add_child(w.node("Pile"))
	HomesteadThings._solid(root, [[Vector3(0, (y + top) * 0.5, 0), Vector3(size.x, top - y + 0.2, 0.72)]])
	return root


## Everything laid and finished drawn as one mesh a material, so a yard full
## of walls costs what one does. The pieces keep their solid bodies; their
## own pictures are put out. Null when there are too few to matter.
static func together(nodes: Array[Node3D]) -> MeshInstance3D:
	var pieces: Array[MeshInstance3D] = []
	for n in nodes:
		if n and n.get_meta("thing", "") in ["wall", "fence", "path"]:
			var mi := n.get_node_or_null("Built") as MeshInstance3D
			if mi:
				mi.visible = true
				pieces.append(mi)
	if pieces.size() < 3:
		return null
	var by := {}
	for mi in pieces:
		mi.visible = false
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if not by.has(m):
				by[m] = SurfaceTool.new()
			(by[m] as SurfaceTool).append_from(mi.mesh, k, (mi.get_parent() as Node3D).transform * mi.transform)
	var out := ArrayMesh.new()
	for m: Material in by:
		(by[m] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, m)
	var one := MeshInstance3D.new()
	one.name = "Laid"
	one.mesh = out
	one.visibility_range_end = 300.0
	return one
