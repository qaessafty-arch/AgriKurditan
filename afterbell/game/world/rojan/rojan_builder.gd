class_name RojanBuilder
extends RefCounted
## Collects boxes per material into one mesh, for Rojan's houses, walls,
## stalls and camps (RojanHouse.build and others). Vertex colours carry the
## house's tint and, on walls, the splashed earth at their foot; a vertex's
## alpha tells house_wall.gdshader what the spot is.

const WALLS := ["stone", "plaster", "block"]
const SHAPED := ["stone", "plaster", "roof"]     ## bent a little out of true
const TIMBER := "wood"
const ACROSS := 0.9        ## alpha: timber whose grain runs across
const ROUND := 0.2         ## a house's corners, m
const CUT := 1.6           ## a shaped face is cut at least this often, m
const LOD_ERROR := 0.05    ## what the light copy may be wrong by, m; a phone takes it sooner

var cut: float = Settings.phone_value(2.6, CUT)
var tools := {}
var tint := Color.WHITE
var tints := {}      ## wall material -> a community's own stone or clay (RojanSurfaces.surface)
var half := Vector2.ZERO   ## a house's half width and depth: its corners are cut to be rounded
var eaves := 0.0     ## where its roof starts; rain runs down the wall from there
var indoors := false:      ## what is added now is inside a house: nobody sees it from afar
	set(v):
		indoors = v
		for t: MeshGather in tools.values():
			t.hidden = v
var frame := Transform3D.IDENTITY    ## everything is added in this frame (a window on a side wall)


## A plain box in place of a house's walls, for the copy seen from afar.
func shell(key: String, at: Vector3, size: Vector3) -> void:
	if not tools.has(key):
		tools[key] = _gather()
	var g: MeshGather = tools[key]
	g.shell = true
	_put(key, at, size, 0.0)
	g.shell = false


## A dark opening on that box: a doorway or a window, as it looks from afar.
func shell_opening(at: Vector3, size: Vector3) -> void:
	if not tools.has(TIMBER):
		tools[TIMBER] = _gather()
	var g: MeshGather = tools[TIMBER]
	g.shell = true
	pane(at, size, 0.0)
	g.shell = false


func _gather() -> MeshGather:
	var g := MeshGather.new()
	g.hidden = indoors
	return g


func box(key: String, at: Vector3, size: Vector3, turn := 0.0) -> void:
	if size.x <= 0.01 or size.y <= 0.01 or size.z <= 0.01:
		return
	if half != Vector2.ZERO and turn == 0.0 and key in SHAPED and frame == Transform3D.IDENTITY:
		# the ends that make a corner of the house get finer cuts of their own
		for axis: int in [0, 2]:
			var reach := size[axis] * 0.5
			var edge := half.x if axis == 0 else half.y
			if size[axis] > 1.4 and absf(at[axis]) < 0.02 and reach > edge - 0.02 and reach < edge + 0.35:
				var end := reach - edge + ROUND
				for s: float in [-1.0, 0.0, 1.0]:
					var a := at
					var z := size
					a[axis] = at[axis] + s * (reach - end * 0.5)
					z[axis] = end if s != 0.0 else size[axis] - end * 2.0
					_put(key, a, z, 0.0, 2 if s != 0.0 else 0, axis)
				return
		# a corner piece of a wall made in cells
		if size.x < ROUND + 0.02 and absf(at.x) + size.x * 0.5 > half.x - 0.02 and absf(at.z) + size.z * 0.5 > half.y - 0.02:
			_put(key, at, size, turn, 2, 0)
			return
	_put(key, at, size, turn)


func _put(key: String, at: Vector3, size: Vector3, turn: float, fine := 0, axis := 0) -> void:
	if not tools.has(key):
		tools[key] = _gather()
	# a tall wall is cut across, so its foot can be darker than its top
	var tall := key in WALLS and size.y > 1.2 and at.y - size.y * 0.5 < 0.5
	var shaped := key in SHAPED
	var cuts := Vector3i(0, ceili(size.y / 0.55) - 1 if tall else 0, 0)
	if shaped:
		cuts.x = maxi(ceili(size.x / cut) - 1, 0)
		cuts.z = maxi(ceili(size.z / cut) - 1, 0)
		if fine > 0:
			cuts[axis] = fine
			cuts[2 - axis] = maxi(cuts[2 - axis], ceili(size[2 - axis] / 0.13) - 1) if size[2 - axis] < 0.7 else cuts[2 - axis]
	var xf := frame * Transform3D(Basis(Vector3.UP, turn), at)
	var pts := MeshGather.box_points(size, cuts)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	var plain := tint if key in WALLS else Color.WHITE
	plain.a = 0.0 if shaped else 1.0
	cols.fill(plain)
	if tall:
		for i in pts.size():
			var y := pts[i].y + at.y
			var foot := 1.0 - smoothstep(-0.1, 1.1, y + 0.25 * sin((pts[i].x + at.x) * 3.1 + (pts[i].z + at.z) * 2.3))
			cols[i] = tint * Color.WHITE.lerp(Color(0.5, 0.42, 0.34), foot * 0.8)
			cols[i].a = 0.5 * clampf(1.0 - (eaves - y) / 1.5, 0.0, 1.0) if shaped and eaves > 0.0 else plain.a
	elif key == TIMBER:
		_grain(size, cols)
	(tools[key] as MeshGather).box(xf, size, cuts, cols)


## Planks run along a timber's longest side (the scan's run upwards).
static func _grain(size: Vector3, cols: PackedColorArray) -> void:
	var normals: PackedVector3Array = MeshGather.unit_box()[Mesh.ARRAY_NORMAL]
	var long := size.max_axis_index()
	for i in cols.size():
		var level := absf(normals[i].y) > 0.5
		cols[i].a = 1.0 if (long == Vector3.AXIS_Z if level else long == Vector3.AXIS_Y) else ACROSS


## A window's pane, `lit` as bright as its room is at night (0 .. 1).
func pane(at: Vector3, size: Vector3, lit: float) -> void:
	if not tools.has(TIMBER):
		tools[TIMBER] = _gather()
	var cols := PackedColorArray()
	cols.resize(MeshGather.box_points(size).size())
	cols.fill(Color(1, 1, 1, lit * 0.5))
	(tools[TIMBER] as MeshGather).box(frame * Transform3D(Basis.IDENTITY, at), size, Vector3i.ZERO, cols)


## A flat rectangle lying face up (a rug), mapped 0..1 across it.
func plane(key: String, at: Vector3, size: Vector2, turn := 0.0) -> void:
	if not tools.has(key):
		tools[key] = _gather()
	var pm := PlaneMesh.new()
	pm.size = size
	(tools[key] as MeshGather).add(pm.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, turn), at))


## A cushion or a folded quilt: a box with its edges drawn in.
func soft(at: Vector3, size: Vector3, colour: Color, turn := 0.0) -> void:
	const CUTS := Vector3i(3, 1, 3)
	var arr := MeshGather.unit_box(CUTS).duplicate()
	var pts := MeshGather.box_points(size, CUTS)
	var normals := PackedVector3Array()
	normals.resize(pts.size())
	var r := minf(size.y * 0.5, 0.09)
	var core := size * 0.5 - Vector3.ONE * r
	for i in pts.size():
		var c := pts[i].clamp(-core, core)
		normals[i] = (pts[i] - c).normalized() if pts[i].distance_to(c) > 0.001 else arr[Mesh.ARRAY_NORMAL][i]
		pts[i] = c + normals[i] * r
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = normals
	_coloured(arr, at, colour, turn)


## A clay pot, as wide and as high as given.
func pot(at: Vector3, wide: float, high: float, colour: Color) -> void:
	for part: Array in [[0.55, 1.0, 0.0, 0.45], [1.0, 0.5, 0.45, 0.85], [0.5, 0.62, 0.85, 1.0]]:
		var cm := CylinderMesh.new()
		cm.radial_segments = 12
		cm.rings = 0
		cm.bottom_radius = wide * 0.5 * float(part[0])
		cm.top_radius = wide * 0.5 * float(part[1])
		cm.height = high * (float(part[3]) - float(part[2]))
		cm.cap_top = false
		_coloured(cm.get_mesh_arrays(), at + Vector3(0, high * (float(part[2]) + float(part[3])) * 0.5, 0), colour, 0.0)


func _coloured(arr: Array, at: Vector3, colour: Color, turn: float) -> void:
	if not tools.has(RojanSurfaces.CLOTH):
		tools[RojanSurfaces.CLOTH] = _gather()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(colour)
	arr[Mesh.ARRAY_COLOR] = cols
	(tools[RojanSurfaces.CLOTH] as MeshGather).add(arr, frame * Transform3D(Basis(Vector3.UP, turn), at))


## The house, or with `woven` only its rugs and bedding.
func mesh(woven := false) -> ArrayMesh:
	var out := ArrayMesh.new()
	for key: String in tools:
		if (key.begins_with("rug_") or key == RojanSurfaces.CLOTH or RojanSurfaces.CARPETS.has(key)) != woven:
			continue
		(tools[key] as MeshGather).commit(out, Settings.phone_value(0.02, LOD_ERROR))
		out.surface_set_material(out.get_surface_count() - 1, RojanSurfaces.surface(key, tints.get(key, Color.WHITE)))
	return out
