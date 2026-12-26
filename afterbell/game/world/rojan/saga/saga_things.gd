class_name SagaThings
extends RefCounted
## The things the story asks the player to look at: scans the map already
## has (docs/ASSETS.md), and a field radio, a sheet of paper, a school board
## and a surveyor's marker made in code. Each stands on the ground at its
## node's origin.

const PROP := "res://assets/rojan/props/%s/%s_game.res"
const PIT := "res://assets/rojan/structures/stone_fire_pit/stone_fire_pit_game.res"
const ROCK := "res://assets/rojan/rocks/%s/%s_game.res"
const SEEN := 90.0

static var _paint := {}


static func make(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"radio":
			_table(root)
			_radio(root, _top(root))
		"paper":
			_table(root)
			_box(root, Vector3(0.21, 0.004, 0.3), Vector3(0.0, _top(root) + 0.003, 0.0), Color("cfc6ae"), 0.3)
			_box(root, Vector3(0.21, 0.004, 0.3), Vector3(0.1, _top(root) + 0.008, 0.05), Color("d8d0bb"), -0.2)
		"pot":
			_table(root)
			_scan(root, "brass_pot_01", Vector3(-0.15, _top(root), 0.0))
			_cup(root, Vector3(0.2, _top(root), 0.1))
		"lamp":
			_scan(root, "tree_stump_02", Vector3.ZERO)
			_scan(root, "vintage_oil_lamp", Vector3(0.0, _top(root), 0.0))
		"bench": _scan(root, "painted_wooden_bench", Vector3.ZERO)
		"crate": _scan(root, "wooden_military_crate", Vector3.ZERO)
		"generator": _scan(root, "portable_generator", Vector3.ZERO)
		"stones": _scan(root, "rock_07", Vector3.ZERO, ROCK, 0.9)
		"ash", "fire": _put(root, load(PIT), Vector3.ZERO)
		"board": _board(root)
		"peg": _peg(root)
	return root


static func _put(root: Node3D, mesh: Mesh, at: Vector3, size := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var a := mesh.get_aabb()
	var by := 1.0 if size == 0.0 else size / maxf(a.size.x, a.size.z)
	mi.scale = Vector3.ONE * by
	mi.position = at - Vector3(a.get_center().x, a.position.y, a.get_center().z) * by
	mi.visibility_range_end = SEEN
	root.add_child(mi)


static func _scan(root: Node3D, asset: String, at: Vector3, path := PROP, size := 0.0) -> void:
	_put(root, load(path % [asset, asset]), at, size)


static func _table(root: Node3D) -> void:
	_scan(root, "wooden_table_02", Vector3.ZERO)


## How high the first thing put there is.
static func _top(root: Node3D) -> float:
	return ((root.get_child(0) as MeshInstance3D).mesh as Mesh).get_aabb().size.y


static func _box(root: Node3D, size: Vector3, at: Vector3, col: Color, turn := 0.0, rough := 0.85) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = _colour(col, rough)
	mi.mesh = m
	mi.position = at
	mi.rotation.y = turn
	mi.visibility_range_end = SEEN * 0.5
	root.add_child(mi)


static func _colour(col: Color, rough: float) -> StandardMaterial3D:
	if not _paint.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_paint[col] = m
	return _paint[col]


## An olive field set: a case with a dark face, a dial, two knobs, a strap
## lug at each end and a whip aerial.
static func _radio(root: Node3D, y: float) -> void:
	var case := Color("4a5038")
	_box(root, Vector3(0.36, 0.22, 0.13), Vector3(0.0, y + 0.11, 0.0), case)
	_box(root, Vector3(0.32, 0.17, 0.006), Vector3(0.0, y + 0.11, 0.067), Color("23251f"))
	_box(root, Vector3(0.18, 0.045, 0.004), Vector3(-0.05, y + 0.15, 0.071), Color("b9ae86"))
	_box(root, Vector3(0.003, 0.04, 0.003), Vector3(-0.02, y + 0.15, 0.074), Color("8c2f22"))
	for x: float in [0.09, 0.13]:
		_box(root, Vector3(0.03, 0.03, 0.02), Vector3(x, y + 0.08, 0.076), Color("111111"), 0.0, 0.5)
	for x: float in [-0.185, 0.185]:
		_box(root, Vector3(0.012, 0.03, 0.05), Vector3(x, y + 0.19, 0.0), Color("6d6a5c"), 0.0, 0.4)
	_box(root, Vector3(0.007, 0.62, 0.007), Vector3(0.15, y + 0.53, -0.03), Color("2a2a28"), 0.0, 0.4)


static func _cup(root: Node3D, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.04
	m.bottom_radius = 0.03
	m.height = 0.085
	m.radial_segments = 16
	m.material = _colour(Color("3d5f86"), 0.35)
	mi.mesh = m
	mi.position = at + Vector3.UP * 0.043
	mi.visibility_range_end = SEEN * 0.5
	root.add_child(mi)


## A school board on two posts, with a sum half done in chalk.
static func _board(root: Node3D) -> void:
	var wood := Color("5b4733")
	for x: float in [-0.95, 0.95]:
		_box(root, Vector3(0.08, 1.9, 0.08), Vector3(x, 0.95, 0.0), wood)
	_box(root, Vector3(1.86, 1.0, 0.04), Vector3(0.0, 1.3, 0.0), Color("2b332e"))
	for y: float in [0.78, 1.82]:
		_box(root, Vector3(1.98, 0.07, 0.07), Vector3(0.0, y, 0.0), wood)
	var l := Label3D.new()
	l.text = "14 + 27 =\n\n41 -"
	l.font = UITheme.STRONG
	l.font_size = 96
	l.pixel_size = 0.0022
	l.modulate = Color(0.86, 0.87, 0.82, 0.82)
	l.outline_size = 0
	l.shaded = true
	l.position = Vector3(-0.2, 1.32, 0.024)
	l.visibility_range_end = 30.0
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	root.add_child(l)


static func _peg(root: Node3D) -> void:
	_box(root, Vector3(0.34, 0.14, 0.34), Vector3(0.0, 0.05, 0.0), Color("8e8c86"))
	_box(root, Vector3(0.1, 0.012, 0.1), Vector3(0.0, 0.126, 0.0), Color("a98f4a"), 0.4, 0.35)
	_box(root, Vector3(0.05, 1.1, 0.05), Vector3(0.24, 0.5, 0.0), Color("b4492f"))
