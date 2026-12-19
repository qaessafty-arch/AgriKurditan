class_name EnvProps
extends RefCounted
## Detailed scanned and sculpted set pieces from Sketchfab (CC-BY 4.0,
## credited in assets/environment/CREDITS.txt and the Credits screen):
## the Greek temple, Doric columns, a ruined shrine, ruined towers, cliffs,
## a stone arch and the lighthouse. Each is scaled to a height in metres,
## set on the ground, given simple box colliders from its measured bounds
## and hidden past a draw distance, so a land pays for the few it shows.
##
## Textures are capped at 512 px (the temple 1024) and VRAM-compressed on
## import; Godot builds mesh LODs on import too.

const DIR := "res://assets/environment/%s/%s.glb"
## Past this a prop is not drawn (the land's own fog hides it sooner).
const DRAW_DISTANCE := 230.0

## Set pieces: which file and, for packs, which of its meshes.
const PIECES := {
	"temple": ["temple", ""],
	"doric": ["doric", ""],
	"ruin_shrine": ["ruin_temple", ""],
	"tower_a": ["towers", "0"],
	"tower_b": ["towers", "1"],
	"tower_c": ["towers", "2"],
	"cliff_a": ["cliff_a", ""],
	"cliff_b": ["cliff_b", ""],
	"cliff_c": ["cliff_c", ""],
	"stone_arch": ["stone_arch", ""],
	"lighthouse": ["lighthouse", ""],
}

static var _scenes := {}


## Places piece `id` with its base centred on `at` (x, z) and its foot
## `sink` metres into the ground, `height` metres tall, turned `yaw`.
## Adds one collider per `boxes` entry, given in the unit box of the
## piece's bounds ([centre, size], fractions of its size; the default is
## the whole bounds). Returns the node (named "Prop_<id>").
static func place(b: RegionBuilder, id: String, at: Vector3, height: float, yaw := 0.0,
		sink := 0.3, boxes: Array = [[Vector3(0, 0.5, 0), Vector3.ONE]]) -> Node3D:
	var spec: Array = PIECES[id]
	var file: String = spec[0]
	if not _scenes.has(file):
		_scenes[file] = load(DIR % [file, file])
	var n: Node3D = (_scenes[file] as PackedScene).instantiate()
	var keep: String = spec[1]
	var meshes: Array[MeshInstance3D] = []
	var all := n.find_children("*", "MeshInstance3D", true, false)
	for i in all.size():
		var m := all[i] as MeshInstance3D
		if keep != "" and str(i) != keep:
			m.get_parent().remove_child(m)
			m.free()
			continue
		meshes.append(m)
	var holder := Node3D.new()
	holder.name = "Prop_" + id
	holder.add_child(n)
	# bounds in the holder's space, before scaling
	var ab := AABB()
	for i in meshes.size():
		var m := meshes[i]
		var xf := _to(holder, m)
		var bb := xf * m.get_aabb()
		ab = bb if i == 0 else ab.merge(bb)
	var k := height / maxf(ab.size.y, 0.001)
	n.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3.ZERO) * n.transform
	var size := ab.size * k
	var bottom := (ab.position + Vector3(ab.size.x * 0.5, 0, ab.size.z * 0.5)) * k
	n.position -= bottom   # bottom centre of the bounds to the holder's origin
	for m in meshes:
		m.visibility_range_end = DRAW_DISTANCE
		m.visibility_range_end_margin = 10.0
		m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	b.root.add_child(holder)
	holder.position = at - Vector3(0, sink, 0)
	holder.rotation.y = yaw
	holder.set_meta("size", size)
	for bx: Array in boxes:
		var c: Vector3 = bx[0]
		var s: Vector3 = bx[1]
		var local := Vector3(c.x * size.x, c.y * size.y, c.z * size.z)
		b._box_collider(holder.position + local.rotated(Vector3.UP, yaw), s * size, yaw)
	return holder


## `m`'s transform relative to `top`, from the scene's own transforms
## (nothing is in the tree yet).
static func _to(top: Node3D, m: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = m
	while n != null and n != top:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## True when a circle of radius `r` at `p` keeps clear of the land's named
## areas, its settlement, its roads and the shore.
static func clear(b: RegionBuilder, p: Vector2, r: float) -> bool:
	var st: Dictionary = b.data.get("settlement", {})
	if not st.is_empty() and p.distance_to(st.center) < float(st.radius) + r + 6.0:
		return false
	for id: String in b.data.get("areas", {}):
		var a: Dictionary = b.data.areas[id]
		if p.distance_to(a.center) < float(a.radius) + r + 4.0:
			return false
	if b.path_distance(p) < r + 4.0 or b.pond_at(p) >= 0:
		return false
	for o: Array in b.prop_spots:
		if p.distance_to(o[0]) < float(o[1]) + r + 8.0:
			return false
	var ir := float(b.data.get("island_radius", 60.0))
	if p.length() > ir - r - 4.0:
		return false
	return b.height_at(p.x, p.y) > RegionBuilder.SEA_LEVEL + 0.6


## Cliffs and a stone arch on a land's outskirts, where nothing else
## stands: big rock to break the skyline between the roads. Deterministic
## per land (its seed).
static func outskirts(b: RegionBuilder, count: int, kinds: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.data.get("seed", 1)) * 31 + 7
	var ir := float(b.data.get("island_radius", 60.0))
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(ir * 0.45, ir - 10.0)
		var p := Vector2(cos(a), sin(a)) * d
		var kind: String = kinds[placed.size() % kinds.size()]
		var h := rng.randf_range(7.0, 12.0) if kind != "stone_arch" else rng.randf_range(6.0, 8.0)
		var r := h * 0.55
		if not clear(b, p, r):
			continue
		var g := b.ground(p)
		# sit on the lowest ground under the footprint so no edge floats
		for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			g.y = minf(g.y, b.height_at(p.x + o.x, p.y + o.y))
		place(b, kind, g, h, rng.randf() * TAU, 0.6, [[Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.7)]])
		placed.append(p)
		b.prop_spots.append([p, r])
