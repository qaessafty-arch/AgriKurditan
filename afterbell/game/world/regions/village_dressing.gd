class_name VillageDressing
extends RefCounted
## Props of a timber village (RegionBuilder, house_style "timber"), placed
## by intent rather than scattered: the covered well on the square, the
## bell tower, bunting strung across the street, a market stall, wagons,
## crates and fences at the doors. Wood and stone come from the Medieval
## Village MegaKit; cloth is vertex-coloured. Data, under "dressing":
##   well:    XZ           tower:  [XZ, cells, floors]
##   stalls:  [[XZ, yaw]]  wagons: [[XZ, yaw]]
##   bunting: [[from XZ, to XZ, height]]
##   lamps:   [XZ, ...]    (lantern posts; RegionBuilder lights them)

const CLOTH := [Color("b8372e"), Color("e0b040"), Color("2f5f8e"), Color("efe3c8"), Color("5a7a3a")]


static func build(b: RegionBuilder) -> void:
	var d: Dictionary = b.data.get("dressing", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.data.seed) * 17 + 5
	ModuleKit.parts("Prop_Crate")               # registers MI_WoodTrim for the posts
	ModuleKit.parts("Wall_Plaster_Door_Round")  # and MI_RockTrim for their feet
	var mk := ModuleKit.new()
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	if d.has("well"):
		_well(b, mk, d.well)
	if d.has("tower"):
		var t: Array = d.tower
		_tower(b, mk, t[0], int(t[1]), int(t[2]), rng)
	for s: Array in d.get("stalls", []):
		_stall(b, mk, cloth, s[0], float(s[1]), rng)
	for w: Array in d.get("wagons", []):
		var p := b.ground(w[0])
		var yaw := float(w[1])
		mk.add("Prop_Wagon", Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, -0.05, 0)))
		var c := p + Vector3(0, 0.75, -1.15).rotated(Vector3.UP, yaw)
		var sz := Vector3(2.0, 1.5, 4.0) if absf(sin(yaw)) < 0.7 else Vector3(4.0, 1.5, 2.0)
		b._box_collider(c, sz)
	for door: Array in b.doors:
		_doorstep(b, mk, door[0], door[1], rng)
	for p: Vector2 in d.get("lamps", []):
		lantern_post(mk, Transform3D(Basis(Vector3.UP, _face_center(b, p)), b.ground(p)))
	for line: Array in d.get("bunting", []):
		_bunting(b, cloth, line[0], line[1], float(line[2]), rng)
	if not mk.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "Dressing"
		mi.mesh = mk.commit()
		b.root.add_child(mi)
	var cm := cloth.commit()
	if cm.get_surface_count() > 0:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		var ci := MeshInstance3D.new()
		ci.name = "Cloth"
		ci.mesh = cm
		ci.material_override = m
		b.root.add_child(ci)


## Yaw that turns a lamp arm (+X) toward the settlement centre.
static func _face_center(b: RegionBuilder, p: Vector2) -> float:
	var to: Vector2 = b.data.settlement.center - p
	return atan2(-to.y, to.x)


## A wooden lantern post: post on a stone foot, an arm, a capped lantern.
## The lantern glass itself is drawn (and lit) by RegionBuilder at
## lantern_glass_offset().
static func lantern_post(mk: ModuleKit, xf: Transform3D) -> void:
	mk.add_mesh(_box(0.18, 3.2, 0.18), xf * Transform3D(Basis(), Vector3(0, 1.6, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.42, 0.35, 0.42), xf * Transform3D(Basis(), Vector3(0, 0.12, 0)), "MI_RockTrim")
	mk.add_mesh(_box(0.9, 0.12, 0.12), xf * Transform3D(Basis(), Vector3(0.38, 3.05, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.08, 0.5, 0.08), xf * Transform3D(Basis(Vector3.BACK, 0.8), Vector3(0.18, 2.78, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.36, 0.07, 0.36), xf * Transform3D(Basis(), lantern_glass_offset() + Vector3(0, 0.22, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.3, 0.05, 0.3), xf * Transform3D(Basis(), lantern_glass_offset() - Vector3(0, 0.2, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.03, 0.2, 0.03), xf * Transform3D(Basis(), lantern_glass_offset() + Vector3(0, 0.36, 0)), "MI_WoodTrim")


static func lantern_glass_offset() -> Vector3:
	return Vector3(0.72, 2.62, 0)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = Vector3(x, y, z)
	return bm


## The village well: stone ring (AshKit's fountain basin), two posts, a
## winch beam with a rope and bucket, under a little round-tile roof.
static func _well(b: RegionBuilder, mk: ModuleKit, at: Vector2) -> void:
	var c := b.ground(at)
	for sx: float in [-1.0, 1.0]:
		mk.add_mesh(_box(0.22, 2.6, 0.22), Transform3D(Basis(), c + Vector3(sx * 1.55, 1.85, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(3.4, 0.16, 0.16), Transform3D(Basis(), c + Vector3(0, 2.55, 0)), "MI_WoodTrim")
	var winch := CylinderMesh.new()
	winch.top_radius = 0.12
	winch.bottom_radius = 0.12
	winch.height = 2.9
	winch.radial_segments = 8
	mk.add_mesh(winch, Transform3D(Basis(Vector3.BACK, PI * 0.5), c + Vector3(0, 2.15, 0)), "MI_WoodTrim")
	mk.add_mesh(_box(0.03, 1.1, 0.03), Transform3D(Basis(), c + Vector3(0.3, 1.55, 0)), "MI_WoodTrim")
	var bucket := CylinderMesh.new()
	bucket.top_radius = 0.2
	bucket.bottom_radius = 0.16
	bucket.height = 0.3
	bucket.radial_segments = 10
	mk.add_mesh(bucket, Transform3D(Basis(), c + Vector3(0.3, 0.92, 0)), "MI_WoodTrim")
	mk.add("Roof_RoundTiles_4x4", Transform3D(Basis().scaled(Vector3(0.62, 0.5, 0.62)), c + Vector3(0, 3.0, 0)))


## The bell tower that gives the region its bell: a brick shaft with a
## door, slit windows up top and the kit's round tower roof.
static func _tower(b: RegionBuilder, mk: ModuleKit, at: Vector2, cells: int, floors: int, rng: RandomNumberGenerator) -> void:
	var to: Vector2 = b.data.settlement.center - at
	var yaw := snappedf(atan2(to.x, to.y), PI * 0.5)
	var base := b.ground(at)
	var xf := Transform3D(Basis(Vector3.UP, yaw), base)
	var info := VillageHouse.tower(mk, xf, cells, floors, rng)
	var sz: Vector3 = info.size
	b._box_collider(base + Vector3(0, sz.y * 0.5, 0), sz)
	b._footing(base, sz)


## A market stall: four posts, a crate counter, a striped sloping canopy.
static func _stall(b: RegionBuilder, mk: ModuleKit, cloth: SurfaceTool, at: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := b.ground(at)
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	for p: Vector3 in [Vector3(-1.3, 0, -0.9), Vector3(1.3, 0, -0.9), Vector3(-1.3, 0, 0.9), Vector3(1.3, 0, 0.9)]:
		var hgt := 2.6 if p.z < 0 else 2.2
		mk.add_mesh(_box(0.14, hgt, 0.14), xf * Transform3D(Basis(), p + Vector3(0, hgt * 0.5, 0)), "MI_WoodTrim")
	for i in 2:
		mk.add("Prop_Crate", xf * Transform3D(Basis().scaled(Vector3(0.85, 0.85, 0.85)), Vector3(-0.6 + i * 1.2, 0, 0.55)))
	mk.add("Prop_Crate", xf * Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(0.55, 0.55, 0.55)), Vector3(1.9, 0, -0.3)))
	b._box_collider(c + Vector3(0, 0.5, 0), Vector3(2.8, 1.0, 2.0) if absf(sin(yaw)) < 0.7 else Vector3(2.0, 1.0, 2.8))
	# canopy: 6 stripes from the back (high) to the front (low)
	var col_a: Color = CLOTH[rng.randi_range(0, 2)]
	var col_b: Color = CLOTH[3]
	var n := 6
	for i in n:
		var x0 := -1.55 + 3.1 * i / n
		var x1 := -1.55 + 3.1 * (i + 1) / n
		var col := col_a if i % 2 == 0 else col_b
		_quad(cloth, xf, Vector3(x0, 2.62, -1.1), Vector3(x1, 2.62, -1.1), Vector3(x1, 2.18, 1.2), Vector3(x0, 2.18, 1.2), col)
		# scalloped valance at the front
		_tri(cloth, xf, Vector3(x0, 2.18, 1.2), Vector3(x1, 2.18, 1.2), Vector3((x0 + x1) * 0.5, 1.95, 1.22), col)


## Crates, a barrel-high crate stack or a short fence beside each door.
static func _doorstep(b: RegionBuilder, mk: ModuleKit, house_at: Vector2, outside: Vector3, rng: RandomNumberGenerator) -> void:
	var hc := b.ground(house_at)
	var out := (outside - hc) * Vector3(1, 0, 1)
	out = out.normalized()
	var side := Vector3(out.z, 0, -out.x)
	var sgn := -1.0 if rng.randf() < 0.5 else 1.0
	var p := outside + side * sgn * 1.7 - out * 0.55
	p.y = b.height_at(p.x, p.z)
	var yaw := rng.randf_range(-0.3, 0.3) + atan2(out.x, out.z)
	mk.add("Prop_Crate", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 0.8), p))
	b._box_collider(p + Vector3(0, 0.42, 0), Vector3(0.9, 0.85, 0.9))
	if rng.randf() < 0.5:
		mk.add("Prop_Crate", Transform3D(Basis(Vector3.UP, yaw + 0.5).scaled(Vector3.ONE * 0.5), p + Vector3(0, 0.85, 0)))
	if rng.randf() < 0.6:
		# a little garden fence on the other side of the door
		var f := outside - side * sgn * 2.4 + out * 0.2
		for i in 2:
			var fp := f - side * sgn * (i * 2.0)
			fp.y = b.height_at(fp.x, fp.z)
			mk.add("Prop_WoodenFence_Single", Transform3D(Basis(Vector3.UP, atan2(side.x, side.z) + PI * 0.5), fp))


## Pennant line: a sagging rope with triangular flags in alternating colours.
static func _bunting(b: RegionBuilder, cloth: SurfaceTool, from: Vector2, to: Vector2, height: float, rng: RandomNumberGenerator) -> void:
	var a := b.ground(from) + Vector3(0, height, 0)
	var e := b.ground(to) + Vector3(0, height, 0)
	var len := a.distance_to(e)
	var n := int(len / 0.55)
	var dir := (e - a).normalized()
	var side := Vector3(dir.z, 0, -dir.x) * 0.012
	var start := rng.randi_range(0, CLOTH.size() - 1)
	var pt := func(t: float) -> Vector3:
		return a.lerp(e, t) - Vector3(0, sin(t * PI) * len * 0.06, 0)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var p0: Vector3 = pt.call(t0)
		var p1: Vector3 = pt.call(t1)
		# rope
		_quad(cloth, Transform3D.IDENTITY, p0 + Vector3(0, 0.02, 0), p1 + Vector3(0, 0.02, 0), p1 - Vector3(0, 0.02, 0), p0 - Vector3(0, 0.02, 0), Color("4a3a2a"))
		# flag hanging from the first 80 % of the span
		var fe: Vector3 = pt.call(lerpf(t0, t1, 0.8))
		var tip := p0.lerp(fe, 0.5) - Vector3(0, 0.42, 0) + side
		_tri(cloth, Transform3D.IDENTITY, p0, fe, tip, CLOTH[(start + i) % CLOTH.size()])


static func _quad(st: SurfaceTool, xf: Transform3D, a: Vector3, b2: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(st, xf, a, b2, c, col)
	_tri(st, xf, a, c, d, col)


static func _tri(st: SurfaceTool, xf: Transform3D, a: Vector3, b2: Vector3, c: Vector3, col: Color) -> void:
	var n := (b2 - a).cross(c - a).normalized()
	n = xf.basis * n
	for v: Vector3 in [a, b2, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(xf * v)
