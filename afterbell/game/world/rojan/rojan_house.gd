class_name RojanHouse
extends RefCounted
## Builds Rojan's buildings in code from Poly Haven's scanned surfaces
## (docs/ROJAN.md, Stage 5): no CC0 model of a Kurdish village house
## exists, so the houses are made the way the region's mountain villages
## are built.
##
##  stone    dry-stacked stone walls, a flat earth roof on timber beams
##           whose ends stand out under the roof line, a low parapet, a
##           plank door and small shuttered windows;
##  plaster  the same house with its walls rendered in clay;
##  block    a concrete-block building (the bases and checkpoints);
##  ruin     a stone house fallen in: broken walls, no roof.
##
## Each building is one MeshInstance3D (one surface per material) plus a
## StaticBody3D of boxes, so a village of twenty costs twenty draws. The
## surfaces are mapped in world space (triplanar), so stone courses run on
## from one wall to the next. The walls go down 2 m below the door sill, a
## plinth that meets sloping ground.

const TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
## material -> texture, metres per tile
const SURFACES := {
	"stone": ["stacked_stone_wall", 2.2],
	"plaster": ["clay_plaster", 2.5],
	"roof": ["brown_mud_dry", 3.0],
	"wood": ["weathered_planks", 1.6],
	"block": ["concrete_block_wall", 2.4],
}
const WALL := 0.5           ## wall thickness
const PLINTH := 2.0         ## walls run this far below the sill
const BEAM_EVERY := 0.65

static var _mats := {}


static func material(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var s: Array = SURFACES[key]
	var asset: String = s[0]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % [asset, asset, "diff"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [asset, asset, "nor_gl"])
	var arm: Texture2D = load(TEX % [asset, asset, "arm"])
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / float(s[1])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


## A building: kind (stone, plaster, block, ruin), its footprint (w along
## x, d along z), wall height above the sill, and a seed for the details.
## The door is on the +z face. The node's origin is the door sill's
## ground level at the centre.
static func build(kind: String, w: float, d: float, h: float, seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := _Builder.new()
	var wall_key := "plaster" if kind == "plaster" else ("block" if kind == "block" else "stone")
	var ruin := kind == "ruin"
	var hw := w * 0.5
	var hd := d * 0.5
	var bottom := -PLINTH
	# four walls; a ruin's walls are broken to random heights
	var door_w := 1.0 if kind != "block" else 1.2
	var door_h := minf(2.0, h - 0.4)
	var door_x := rng.randf_range(-hw + 1.2, hw - 1.2 - door_w) if w > 3.6 else -door_w * 0.5
	# back and sides
	_wall_run(b, wall_key, Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), bottom, h, ruin, rng)
	_wall_run(b, wall_key, Vector3(-hw + WALL * 0.5, 0, -hd + WALL), Vector3(-hw + WALL * 0.5, 0, hd - WALL), bottom, h, ruin, rng, true)
	_wall_run(b, wall_key, Vector3(hw - WALL * 0.5, 0, -hd + WALL), Vector3(hw - WALL * 0.5, 0, hd - WALL), bottom, h, ruin, rng, true)
	# the front, round its door
	var fz := hd - WALL * 0.5
	b.box(wall_key, Vector3((-hw + door_x) * 0.5, (bottom + h) * 0.5, fz), Vector3(door_x + hw, h - bottom, WALL))
	var right := door_x + door_w
	b.box(wall_key, Vector3((right + hw) * 0.5, (bottom + h) * 0.5, fz), Vector3(hw - right, h - bottom, WALL))
	b.box(wall_key, Vector3(door_x + door_w * 0.5, (bottom + 0.0) * 0.5, fz), Vector3(door_w, -bottom, WALL))
	if not ruin:
		b.box(wall_key, Vector3(door_x + door_w * 0.5, (door_h + h) * 0.5, fz), Vector3(door_w, h - door_h, WALL))
		# the door: planks set back in the opening, a lintel beam over it
		b.box("wood", Vector3(door_x + door_w * 0.5, door_h * 0.5, fz - 0.12), Vector3(door_w, door_h, 0.08))
		b.box("wood", Vector3(door_x + door_w * 0.5, door_h + 0.1, hd + 0.02), Vector3(door_w + 0.5, 0.2, 0.22))
		# shuttered windows, small, high in the walls
		var wins := 1 + int(w > 5.0) + int(w > 7.5)
		for i in wins:
			var wx := lerpf(-hw + 0.9, hw - 0.9, (i + 0.5) / float(wins))
			if absf(wx - (door_x + door_w * 0.5)) < 1.1:
				continue
			b.box("wood", Vector3(wx, h * 0.62, hd + 0.01), Vector3(0.6, 0.7, 0.06))
		b.box("wood", Vector3(-hw - 0.01, h * 0.62, rng.randf_range(-hd + 1.0, hd - 1.0)), Vector3(0.06, 0.7, 0.6))
		_roof(b, kind, w, d, h, rng)
	else:
		# fallen stones round a ruin
		for i in rng.randi_range(5, 10):
			var p := Vector3(rng.randf_range(-hw - 1.5, hw + 1.5), 0.15, rng.randf_range(-hd - 1.5, hd + 1.5))
			var sz := rng.randf_range(0.35, 0.75)
			b.box("stone", p, Vector3(sz, sz * 0.6, sz * rng.randf_range(0.8, 1.3)), rng.randf() * TAU)
	var root := Node3D.new()
	root.name = "House"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = b.mesh()
	mi.visibility_range_end = 900.0
	root.add_child(mi)
	# collision: the walls' outline as one box per side, so the door is shut
	var body := StaticBody3D.new()
	body.name = "Body"
	var ch := h if not ruin else h * 0.55
	for spec: Array in [[Vector3(0, ch * 0.5, -hd + WALL * 0.5), Vector3(w, ch, WALL)],
			[Vector3(0, ch * 0.5, hd - WALL * 0.5), Vector3(w, ch, WALL)],
			[Vector3(-hw + WALL * 0.5, ch * 0.5, 0), Vector3(WALL, ch, d)],
			[Vector3(hw - WALL * 0.5, ch * 0.5, 0), Vector3(WALL, ch, d)]]:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		cs.shape = shape
		cs.position = spec[0]
		body.add_child(cs)
	if not ruin:
		var top := CollisionShape3D.new()   # the roof can be walked on
		var ts := BoxShape3D.new()
		ts.size = Vector3(w, 0.3, d)
		top.shape = ts
		top.position = Vector3(0, h + 0.15, 0)
		body.add_child(top)
	root.add_child(body)
	return root


static func _wall_run(b: _Builder, key: String, a: Vector3, c: Vector3, bottom: float, h: float,
		ruin: bool, rng: RandomNumberGenerator, along_z := false) -> void:
	var length := a.distance_to(c)
	var mid := (a + c) * 0.5
	if not ruin:
		var size := Vector3(length, h - bottom, WALL) if not along_z else Vector3(WALL, h - bottom, length)
		var off := Vector3(0, 0, WALL * 0.5) if not along_z else Vector3.ZERO
		b.box(key, mid + off + Vector3(0, (bottom + h) * 0.5, 0), size)
		return
	# a ruin: the wall in stretches of uneven height, some missing
	var n := maxi(2, int(length / 1.4))
	var step := length / n
	for i in n:
		var top := h * rng.randf_range(0.15, 0.95) if rng.randf() > 0.15 else 0.2
		var t := (i + 0.5) / float(n)
		var p := a.lerp(c, t)
		var size := Vector3(step, top - bottom, WALL) if not along_z else Vector3(WALL, top - bottom, step)
		var off := Vector3(0, 0, WALL * 0.5) if not along_z else Vector3.ZERO
		b.box(key, p + off + Vector3(0, (bottom + top) * 0.5, 0), size)


## A flat earth roof on beams: the earth slab, a low parapet, and the
## beam ends standing out under the roof line on the front and back.
static func _roof(b: _Builder, kind: String, w: float, d: float, h: float, rng: RandomNumberGenerator) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var slab := 0.35
	b.box("roof", Vector3(0, h + slab * 0.5, 0), Vector3(w + 0.2, slab, d + 0.2))
	var par_key := "plaster" if kind != "block" else "block"
	var ph := 0.3 if kind != "block" else 0.5
	for spec: Array in [[Vector3(0, 0, -hd), Vector3(w + 0.2, ph, 0.25)], [Vector3(0, 0, hd), Vector3(w + 0.2, ph, 0.25)],
			[Vector3(-hw, 0, 0), Vector3(0.25, ph, d)], [Vector3(hw, 0, 0), Vector3(0.25, ph, d)]]:
		b.box(par_key, spec[0] + Vector3(0, h + slab + ph * 0.5, 0), spec[1])
	if kind == "block":
		return
	var n := int((w - 0.4) / BEAM_EVERY)
	for i in n:
		var x := -hw + 0.4 + (i + 0.5) * (w - 0.8) / n
		var stick := rng.randf_range(0.25, 0.45)
		for zs: float in [-1.0, 1.0]:
			b.box("wood", Vector3(x, h - 0.08, zs * (hd + stick * 0.5 - 0.1)), Vector3(0.16, 0.16, stick + 0.2))


## Collects boxes per material into one mesh.
class _Builder:
	var tools := {}

	func box(key: String, at: Vector3, size: Vector3, turn := 0.0) -> void:
		if size.x <= 0.01 or size.y <= 0.01 or size.z <= 0.01:
			return
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		var bm := BoxMesh.new()
		bm.size = size
		var xf := Transform3D(Basis(Vector3.UP, turn), at)
		(tools[key] as SurfaceTool).append_from(bm, 0, xf)

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		for key: String in tools:
			var st: SurfaceTool = tools[key]
			st.generate_tangents()
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, RojanHouse.material(key))
		return out
