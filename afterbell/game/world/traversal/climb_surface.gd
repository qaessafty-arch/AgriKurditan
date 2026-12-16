class_name ClimbSurface
extends Area3D
## A climbable face (ivy, a rope net, a ledge wall). The area sits in front
## of the wall; `normal` points out of the wall. Pushing into the wall
## while inside starts a climb (Player.traversal).

var normal := Vector3.BACK
var top := 0.0          # world height of the climbable top edge


## A climbable patch `width` × `height` whose base centre is `base`, facing
## `p_normal` (horizontal). Adds a visible ivy sheet unless `visual` is false.
static func make(base: Vector3, width: float, height: float, p_normal: Vector3, visual := true, color := Color("3f5a2a")) -> ClimbSurface:
	var c := ClimbSurface.new()
	c.normal = Vector3(p_normal.x, 0, p_normal.z).normalized()
	c.position = base + c.normal * 0.45 + Vector3.UP * height * 0.5
	c.set_meta("height", height)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(width, height + 0.6, 0.9)
	cs.shape = b
	c.add_child(cs)
	if visual:
		c.add_child(_trellis(width, height, color))
	return c


## A rope net / vine trellis: thin uprights and rungs a hand's width off
## the wall (local +Z is the normal once _ready turns the area), so it
## reads as climbable without hiding the wall behind it.
static func _trellis(width: float, height: float, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := -0.38
	var cols := maxi(2, int(width / 0.55) + 1)
	for i in cols:
		var x := -width * 0.5 + width * i / float(cols - 1)
		_bar(st, Vector3(x, 0, z), Vector3(0.07, height, 0.07))
	var rows := maxi(2, int(height / 0.6) + 1)
	for j in rows:
		var y := -height * 0.5 + height * j / float(rows - 1)
		_bar(st, Vector3(0, y, z + 0.03), Vector3(width, 0.06, 0.06))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mi.material_override = m
	return mi


static func _bar(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var p := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(-h.x, h.y, -h.z),
		c + Vector3(-h.x, -h.y, h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z)]
	for f: Array in [[4, 5, 6, 7], [1, 0, 3, 2], [0, 4, 7, 3], [5, 1, 2, 6], [7, 6, 2, 3], [0, 1, 5, 4]]:
		st.add_vertex(p[f[0]])
		st.add_vertex(p[f[1]])
		st.add_vertex(p[f[2]])
		st.add_vertex(p[f[0]])
		st.add_vertex(p[f[2]])
		st.add_vertex(p[f[3]])

func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false


func _ready() -> void:
	# face the normal: the local -Z/+Z plane of the box spans the wall
	look_at(global_position - normal, Vector3.UP)
	top = global_position.y + float(get_meta("height", 2.0)) * 0.5
	body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			(b as Player).traversal.enter_climb(self))
	body_exited.connect(func(b: Node3D) -> void:
		if b is Player:
			(b as Player).traversal.leave_climb(self))
