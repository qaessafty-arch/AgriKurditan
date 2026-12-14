class_name AcademyBuilder
extends RefCounted
## Builds the Wexmoor Academy courtyard: gothic red-brick ranges around a
## paved quad with lawns, hedges, trees, lamps and the old stone ring.
##
## The same builder makes the Veil (variant &"veil"): identical footprint so
## the two realities line up, but the architecture is broken, the upper
## parts of towers float, the south lawns have collapsed into a chasm and
## the materials glow from within. Collision follows the variant.
##
## Coordinates: metres, Y up, -Z is north. The quad spans x -22..22,
## z -24..24. The main hall faces south across it.

const QUAD := Rect2(-22, -24, 44, 48)
const CHASM := Rect2(-22, 5.5, 44, 11.0)   # Veil only: x, z, w, d

var variant: StringName
var root: Node3D
var body: StaticBody3D
var mats: Dictionary
var rng := RandomNumberGenerator.new()
var lights: Array[Vector3] = []          # lantern positions (for night lights)
var shard_spots: Array[Vector3] = []      # Veil: where shards are placed
var platforms: Array[Dictionary] = []    # Veil: floating platforms {pos,size}


func _init(p_variant: StringName = &"academy") -> void:
	variant = p_variant
	rng.seed = 1907


func veil() -> bool:
	return variant == &"veil"


func build(parent: Node3D) -> Node3D:
	root = Node3D.new()
	root.name = "Academy" if not veil() else "Veil"
	parent.add_child(root)
	mats = WorldMaterials.get_all(variant)
	body = StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_build_ground()
	_build_north_range()
	_build_side_range("WestRange", true)
	_build_side_range("EastRange", false)
	_build_spire_tower(Vector3(18.6, 0, -20.6))
	_build_south_wall()
	_build_lawns_and_hedges()
	_build_lamps_and_benches()
	if veil():
		_build_veil_features()
	return root


# --------------------------------------------------------------------------
# helpers

func _kit() -> MeshKit:
	var k := MeshKit.new()
	WorldMaterials.configure_kit(k)
	return k


func _commit(kit: MeshKit, node_name: String, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = kit.commit(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


func _collider(center: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = center
	cs.rotation.y = rot_y
	body.add_child(cs)


## Collider from a local-space box in a kit transform (y-rotations only).
func _collider_local(xf: Transform3D, origin: Vector3, size: Vector3) -> void:
	var c := xf * (origin + size * 0.5)
	var r := xf.basis.get_euler().y
	_collider(c, size, r)


# --------------------------------------------------------------------------
# ground

func _build_ground() -> void:
	var kit := _kit()
	var ext := 70.0
	if veil():
		# Ground around the chasm; the chasm itself has no floor.
		var z0 := CHASM.position.y
		var z1 := CHASM.end.y
		kit.box(&"cobble", Vector3(-ext, -1.0, -ext), Vector3(ext * 2, 1.0, z0 + ext))
		kit.box(&"cobble", Vector3(-ext, -1.0, z1), Vector3(ext * 2, 1.0, ext - z1))
		kit.box(&"cobble", Vector3(-ext, -1.0, z0), Vector3(ext - 22.0, 1.0, z1 - z0))
		kit.box(&"cobble", Vector3(22.0, -1.0, z0), Vector3(ext - 22.0, 1.0, z1 - z0))
		_collider(Vector3(0, -0.5, (z0 - ext) * 0.5), Vector3(ext * 2, 1, z0 + ext))
		_collider(Vector3(0, -0.5, (z1 + ext) * 0.5), Vector3(ext * 2, 1, ext - z1))
		_collider(Vector3(-(ext + 22.0) * 0.5, -0.5, (z0 + z1) * 0.5), Vector3(ext - 22.0, 1, z1 - z0))
		_collider(Vector3((ext + 22.0) * 0.5, -0.5, (z0 + z1) * 0.5), Vector3(ext - 22.0, 1, z1 - z0))
		# broken chasm walls with jagged rock teeth
		for i in 24:
			var x := -22.0 + i * (44.0 / 23.0)
			for edge in [z0, z1]:
				var h := rng.randf_range(1.5, 5.0)
				var s := rng.randf_range(0.8, 1.8)
				var dir := 1.0 if edge == z0 else -1.0
				kit.block(&"rock", Vector3(x + rng.randf_range(-0.6, 0.6), -h - 0.4, edge + dir * s * 0.4), Vector3(s, h, s))
		_build_abyss(z0, z1)
	else:
		kit.box(&"cobble", Vector3(-ext, -1.0, -ext), Vector3(ext * 2, 1.0, ext * 2), ["bottom"])
		_collider(Vector3(0, -0.5, 0), Vector3(ext * 2, 1, ext * 2))
	# distant rolling hills beyond the south wall so the horizon is not empty
	for i in 9:
		var x := -60.0 + i * 15.0 + rng.randf_range(-4, 4)
		var z := 62.0 + rng.randf_range(0, 18)
		kit.cylinder(&"grass", Vector3(x, -1.0, z), rng.randf_range(14, 22), rng.randf_range(6, 11), rng.randf_range(4, 9), 12)
	_commit(kit, "Ground", false)


## Veil: a glowing rift far below the chasm, so the drop reads as deep and
## lights the rock teeth from beneath. Unshaded; one quad.
func _build_abyss(z0: float, z1: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Abyss"
	var q := PlaneMesh.new()
	q.size = Vector2(60.0, z1 - z0 + 2.0)
	mi.mesh = q
	mi.position = Vector3(0, -7.5, (z0 + z1) * 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/abyss.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.7, 0.35, 1.0)
	glow.omni_range = 16.0
	glow.light_energy = 2.2
	glow.position = Vector3(0, -4.0, (z0 + z1) * 0.5)
	root.add_child(glow)


# --------------------------------------------------------------------------
# facade elements (local frame: facade along +X, front face z = 0 facing +Z)

func _window(kit: MeshKit, cx: float, sill_y: float, w := 1.3, spring := 1.6, lit_chance := 0.18) -> void:
	var r := w * 0.78
	var saved := kit.xform
	kit.xform = saved * Transform3D(Basis(), Vector3(cx, sill_y, 0))
	var inner := MeshKit.gothic_outline(w, spring, r)
	var outer := MeshKit.grow_outline(w, spring, r, 0.16)
	kit.ring(&"limestone", inner, outer, 0.0, 0.14)
	var glass := &"glass_lit" if rng.randf() < lit_chance else &"glass"
	kit.fan(glass, inner, 0.02)
	# mullion and transom
	kit.box(&"limestone", Vector3(-0.045, 0, 0), Vector3(0.09, spring + r * 0.55, 0.08))
	kit.box(&"limestone", Vector3(-w * 0.5, spring * 0.62, 0), Vector3(w, 0.07, 0.08))
	# projecting sill
	kit.box(&"limestone", Vector3(-w * 0.5 - 0.22, -0.16, 0), Vector3(w + 0.44, 0.14, 0.22))
	kit.xform = saved


## Limestone band along a pointed arch (archivolt) on the front plane.
func _arch_band(kit: MeshKit, w: float, spring: float, r: float, t: float, z0: float, depth: float) -> void:
	var a := MeshKit.gothic_outline(w, spring, r, 10)
	var b := MeshKit.grow_outline(w, spring, r, t, 10)
	# points 2.. (n-1) of the outline are the arch (skip the bottom edge)
	var n := a.size()
	for i in range(2, n - 1):
		var j := i + 1
		var p0 := a[i]
		var p1 := a[j]
		var q0 := b[i]
		var q1 := b[j]
		kit.quad(&"limestone", Vector3(p0.x, p0.y, z0 + depth), Vector3(q0.x, q0.y, z0 + depth), Vector3(q1.x, q1.y, z0 + depth), Vector3(p1.x, p1.y, z0 + depth))
		kit.quad(&"limestone", Vector3(p0.x, p0.y, z0), Vector3(p0.x, p0.y, z0 + depth), Vector3(p1.x, p1.y, z0 + depth), Vector3(p1.x, p1.y, z0))


## A building range. length along X, depth into -Z, `floors` storeys.
## opts: arcade (bool), dormers (bool), roof_h, plinth, broken (Veil).
func _range(kit: MeshKit, length: float, depth: float, floors: int, floor_h: float, opts := {}) -> void:
	var plinth := 0.7
	var wall_h := plinth + floors * floor_h
	var arcade: bool = opts.get("arcade", false)
	var arcade_d := 3.6
	var bay := 4.0
	var bays := int(floor(length / bay))
	bay = length / bays
	var broken: bool = veil() and opts.get("breakable", true)
	var top_h := wall_h
	# plinth + walls
	if arcade:
		kit.box(&"limestone", Vector3(0, 0, -depth), Vector3(length, plinth, depth - arcade_d), ["bottom"])
		kit.box(&"brick", Vector3(0, plinth, -depth), Vector3(length, floor_h, depth - arcade_d), ["bottom"])
		kit.box(&"brick", Vector3(0, plinth + floor_h, -depth), Vector3(length, wall_h - plinth - floor_h, depth), ["bottom"])
		# arcade floor and ceiling
		kit.box(&"limestone", Vector3(0, -0.02, -arcade_d), Vector3(length, 0.14, arcade_d), ["bottom"])
		kit.box(&"plaster", Vector3(0, plinth + floor_h - 0.25, -arcade_d), Vector3(length, 0.25, arcade_d), ["top"])
		_collider_local(kit.xform, Vector3(0, 0, -depth), Vector3(length, wall_h, depth - arcade_d))
		_collider_local(kit.xform, Vector3(0, plinth + floor_h, -depth), Vector3(length, wall_h - plinth - floor_h, depth))
	else:
		kit.box(&"limestone", Vector3(0, 0, -depth), Vector3(length, plinth, depth + 0.12), ["bottom"])
		kit.box(&"brick", Vector3(0, plinth, -depth), Vector3(length, wall_h - plinth, depth), ["bottom"])
		_collider_local(kit.xform, Vector3(0, 0, -depth), Vector3(length, wall_h, depth + 0.12))
	# string courses and cornice
	for f in range(1 if not arcade else 2, floors + 1):
		kit.box(&"limestone", Vector3(-0.05, plinth + f * floor_h - 0.12, 0), Vector3(length + 0.1, 0.22, 0.1))
	kit.box(&"limestone", Vector3(-0.2, wall_h, -depth - 0.2), Vector3(length + 0.4, 0.45, depth + 0.45))
	# bays: buttresses, windows, arcade arches
	for b in bays + 1:
		var x := b * bay
		if arcade:
			kit.box(&"limestone", Vector3(x - 0.4, 0, -0.55), Vector3(0.8, plinth + floor_h, 0.7))
			_collider_local(kit.xform, Vector3(x - 0.4, 0, -0.55), Vector3(0.8, plinth + floor_h, 0.7))
		kit.box(&"limestone", Vector3(x - 0.28, plinth if not arcade else plinth + floor_h, 0), Vector3(0.56, wall_h - (plinth if not arcade else plinth + floor_h), 0.26))
	for b in bays:
		var cx := (b + 0.5) * bay
		if arcade:
			var w := bay - 0.8
			var spring := plinth + floor_h - w * 0.72 - 0.55
			var r := w * 0.62
			var saved := kit.xform
			kit.xform = saved * Transform3D(Basis(), Vector3(cx, 0, -0.55))
			var arc := MeshKit.gothic_outline(w, spring, r, 10)
			var top := plinth + floor_h
			var poly := _arc_points(arc)
			poly.append(Vector2(w * 0.5, top))
			poly.append(Vector2(-w * 0.5, top))
			kit.extrude(&"brick", poly, 0.0, 0.7)
			_arch_band(kit, w, spring, r, 0.22, 0.0, 0.76)
			kit.xform = saved
			# lantern hanging in each arch
			var lp := kit.xform * Vector3(cx, plinth + floor_h - 1.1, -1.8)
			_lantern(lp)
		for f in range(1 if arcade else 0, floors):
			if broken and f == floors - 1 and rng.randf() < 0.45:
				continue
			var sill := plinth + f * floor_h + 0.85
			var tall := 1.75 if f == 0 else 1.5
			_window(kit, cx, sill, 1.3, tall)
	# roof with dormers
	var roof_h: float = opts.get("roof_h", depth * 0.5)
	if not broken:
		kit.gable_roof(&"slate", Vector3(0, wall_h + 0.45, -depth), length, depth, roof_h, 0.45, &"brick")
		if opts.get("dormers", true):
			for b in range(0, bays, 2):
				_dormer(kit, (b + 0.5) * bay, wall_h + 0.45, roof_h, depth)
		for c in range(1, bays, 3):
			kit.box(&"brick", Vector3(c * bay - 0.5, wall_h + roof_h * 0.6, -depth * 0.5 - 0.6), Vector3(1.0, roof_h * 0.7, 1.2))
	else:
		_broken_top(kit, length, depth, wall_h)


func _arc_points(arc: PackedVector2Array) -> PackedVector2Array:
	# arc outline: [BL, BR, R-spring, ...arch..., L-spring]; we want the arch
	# from the left springing over the apex to the right springing.
	var pts := PackedVector2Array()
	for i in range(arc.size() - 1, 1, -1):
		pts.append(arc[i])
	return pts


func _dormer(kit: MeshKit, cx: float, base_y: float, roof_h: float, depth: float) -> void:
	var w := 1.7
	var h := 1.9
	var d := depth * 0.32
	var z_front := 0.0 - d * 0.15
	var y0 := base_y + roof_h * 0.12
	kit.box(&"limestone", Vector3(cx - w * 0.5, y0, z_front - d), Vector3(w, h, d), ["bottom"])
	var saved := kit.xform
	kit.xform = saved * Transform3D(Basis(), Vector3(cx, y0 + 0.25, z_front))
	var inner := MeshKit.gothic_outline(0.8, 0.8, 0.6)
	kit.fan(&"glass_lit" if rng.randf() < 0.25 else &"glass", inner, 0.02)
	kit.ring(&"limestone", inner, MeshKit.grow_outline(0.8, 0.8, 0.6, 0.1), 0.0, 0.08)
	kit.xform = saved
	# small gable roof, ridge running into the main roof (along -Z)
	var gx := kit.xform
	kit.xform = gx * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(cx + w * 0.5 + 0.1, y0 + h, z_front - d - 0.1))
	kit.gable_roof(&"slate", Vector3(0, 0, 0), d + 0.3, w + 0.2, 1.0, 0.05, &"limestone")
	kit.xform = gx


## Veil: roofs gone, wall tops ragged, chunks floating above.
func _broken_top(kit: MeshKit, length: float, depth: float, wall_h: float) -> void:
	var x := 0.0
	while x < length:
		var w := rng.randf_range(1.2, 3.0)
		w = minf(w, length - x)
		var h := rng.randf_range(0.2, 2.4)
		kit.box(&"brick", Vector3(x, wall_h + 0.45, -depth), Vector3(w, h, 0.9))
		kit.box(&"brick", Vector3(x, wall_h + 0.45, -0.9), Vector3(w, h * rng.randf_range(0.3, 1.2), 0.9))
		x += w
	# floating debris (rendered by the Veil's float animator)
	for i in int(length / 5.0):
		var p := kit.xform * Vector3(rng.randf_range(1, length - 1), wall_h + rng.randf_range(4, 10), -rng.randf_range(1, depth - 1))
		_floating_chunk(p, Vector3(rng.randf_range(0.8, 2.2), rng.randf_range(0.6, 1.6), rng.randf_range(0.8, 2.2)), &"brick")


# --------------------------------------------------------------------------
# ranges

func _build_north_range() -> void:
	var kit := _kit()
	# two wings either side of the gatehouse
	kit.xform = Transform3D(Basis(), Vector3(-22, 0, -24))
	_range(kit, 14.5, 12.0, 3, 4.1, {"roof_h": 6.2})
	kit.xform = Transform3D(Basis(), Vector3(7.5, 0, -24))
	_range(kit, 14.5, 12.0, 3, 4.1, {"roof_h": 6.2})
	# twin towers
	kit.xform = Transform3D.IDENTITY
	_tower(kit, Vector3(-4.6, 0, -25.0), 6.2, 27.0)
	_tower(kit, Vector3(4.6, 0, -25.0), 6.2, 27.0)
	# central entrance bay between the towers
	_entrance_bay(kit)
	_commit(kit, "NorthRange")


func _tower(kit: MeshKit, c: Vector3, s: float, h: float) -> void:
	var half := s * 0.5
	var broken := veil()
	var body_h := h if not broken else h * 0.55
	kit.box(&"limestone", c + Vector3(-half - 0.1, 0, -half - 0.1), Vector3(s + 0.2, 0.9, s + 0.2), ["bottom"])
	kit.box(&"brick", c + Vector3(-half, 0.9, -half), Vector3(s, body_h - 0.9, s), ["bottom"])
	_collider(c + Vector3(0, body_h * 0.5, 0), Vector3(s + 0.2, body_h, s + 0.2))
	# quoins on the corners
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var q := c + Vector3(sx * half - 0.3, 0.9, sz * half - 0.3)
			kit.box(&"limestone", q, Vector3(0.6, body_h - 0.9, 0.6))
	# bands
	for y in [8.6, 17.2]:
		if y < body_h:
			kit.box(&"limestone", c + Vector3(-half - 0.08, y, -half - 0.08), Vector3(s + 0.16, 0.3, s + 0.16))
	# tall lancets on the courtyard face (+Z), one per stage
	var saved := kit.xform
	kit.xform = Transform3D(Basis(), c + Vector3(0, 0, half))
	for y in [2.4, 10.4, 18.6]:
		if y + 4.0 < body_h:
			_window(kit, 0.0, y, 1.1, 3.6, 0.1)
	kit.xform = saved
	if broken:
		for i in 4:
			_floating_chunk(c + Vector3(rng.randf_range(-1.5, 1.5), body_h + 3.0 + i * 3.2, rng.randf_range(-1.5, 1.5)), Vector3(s * rng.randf_range(0.4, 0.9), 2.0, s * rng.randf_range(0.4, 0.9)), &"brick")
		return
	# belfry louvres on all four sides
	for side in 4:
		var bx := kit.xform
		kit.xform = Transform3D(Basis(Vector3.UP, side * PI * 0.5), c) * Transform3D(Basis(), Vector3(0, 0, half))
		var opening := MeshKit.gothic_outline(1.6, 2.4, 1.2)
		kit.fan(&"dark", opening, 0.01)
		kit.ring(&"limestone", opening, MeshKit.grow_outline(1.6, 2.4, 1.2, 0.18), 0.0, 0.16)
		kit.xform = Transform3D(Basis(Vector3.UP, side * PI * 0.5), c) * Transform3D(Basis(), Vector3(0, h - 5.6, half))
		kit.fan(&"dark", opening, 0.01)
		kit.ring(&"limestone", opening, MeshKit.grow_outline(1.6, 2.4, 1.2, 0.18), 0.0, 0.16)
		kit.xform = bx
	# parapet with crenellations and corner pinnacles
	kit.box(&"limestone", c + Vector3(-half - 0.25, h, -half - 0.25), Vector3(s + 0.5, 0.5, s + 0.5))
	var step := s / 5.0
	for i in 6:
		for side in 4:
			var t := -half + i * step
			var p: Vector3
			match side:
				0: p = Vector3(t, 0, half)
				1: p = Vector3(t, 0, -half)
				2: p = Vector3(half, 0, t)
				_: p = Vector3(-half, 0, t)
			if i % 2 == 0:
				kit.block(&"limestone", c + p + Vector3(0, h + 0.5, 0), Vector3(0.55, 0.8, 0.55))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var pc := c + Vector3(sx * half, h + 0.5, sz * half)
			kit.block(&"limestone", pc, Vector3(0.7, 2.6, 0.7))
			kit.pyramid(&"limestone", pc + Vector3(0, 2.6, 0), 0.42, 3.4)
	kit.pyramid(&"slate", c + Vector3(0, h + 0.5, 0), half * 0.9, 7.5)


func _entrance_bay(kit: MeshKit) -> void:
	var x0 := -1.5
	var w := 3.0
	var z := -22.6
	var h := 15.5
	var broken := veil()
	kit.box(&"brick", Vector3(x0, 0, z - 3.0), Vector3(w, h if not broken else h * 0.6, 3.0))
	_collider(Vector3(0, h * 0.5, z - 1.5), Vector3(w, h, 3.0))
	if not broken:
		kit.xform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0, h, z))
		kit.gable_roof(&"slate", Vector3.ZERO, 3.0, w, 3.2, 0.2, &"limestone")
		kit.xform = Transform3D.IDENTITY
	# great door
	kit.xform = Transform3D(Basis(), Vector3(0, 0, z))
	var door := MeshKit.gothic_outline(2.2, 3.4, 1.6)
	kit.fan(&"door", door, 0.04)
	kit.ring(&"limestone", door, MeshKit.grow_outline(2.2, 3.4, 1.6, 0.3), 0.0, 0.32)
	# rose window
	kit.xform = Transform3D(Basis(), Vector3(0, 9.4, z))
	var inner := MeshKit.circle(1.05, 28)
	kit.fan(&"glass_lit", inner, 0.03)
	kit.ring(&"limestone", inner, MeshKit.circle(1.35, 28), 0.0, 0.24)
	for i in 8:
		var a := TAU * i / 8.0
		var spoke := Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO)
		var sx := kit.xform
		kit.xform = sx * spoke
		kit.box(&"limestone", Vector3(-0.04, 0, 0), Vector3(0.08, 1.05, 0.1))
		kit.xform = sx
	kit.xform = Transform3D.IDENTITY


func _build_side_range(node_name: String, west: bool) -> void:
	var kit := _kit()
	var length := 40.0
	if west:
		# facade faces +X at x = -22, runs from z = 16 (left) to z = -24
		kit.xform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-22, 0, 16))
		_range(kit, length, 10.0, 4, 3.7, {"arcade": true, "roof_h": 5.4})
	else:
		kit.xform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(22, 0, -24))
		_range(kit, length, 10.0, 3, 4.1, {"roof_h": 5.4})
	_commit(kit, node_name)


func _build_spire_tower(c: Vector3) -> void:
	var kit := _kit()
	var r := 2.3
	var h := 22.0 if not veil() else 13.0
	kit.cylinder(&"limestone", c, r + 0.2, r + 0.2, 1.0, 20)
	kit.cylinder(&"plaster", c + Vector3(0, 1.0, 0), r, r * 0.94, h - 1.0, 20)
	for y in [7.0, 14.0, h]:
		if y <= h:
			kit.cylinder(&"limestone", c + Vector3(0, y - 0.2, 0), r + 0.12, r + 0.12, 0.35, 20)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r + 0.2
	shape.height = h
	cs.shape = shape
	cs.position = c + Vector3(0, h * 0.5, 0)
	body.add_child(cs)
	# slit windows spiralling up
	for i in 9:
		var a := -PI * 0.25 + i * 0.95
		var y := 3.0 + i * 2.0
		if y + 1.6 > h:
			break
		kit.xform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5), c + Vector3(cos(a), 0, sin(a)) * (r - 0.02))
		var slit := MeshKit.gothic_outline(0.45, 1.1, 0.3)
		kit.xform = kit.xform * Transform3D(Basis(), Vector3(0, y, 0))
		kit.fan(&"glass", slit, 0.03)
		kit.ring(&"limestone", slit, MeshKit.grow_outline(0.45, 1.1, 0.3, 0.1), 0.0, 0.1)
	kit.xform = Transform3D.IDENTITY
	if not veil():
		kit.cylinder(&"limestone", c + Vector3(0, h + 0.15, 0), r + 0.3, r + 0.3, 0.4, 20)
		kit.cylinder(&"slate", c + Vector3(0, h + 0.55, 0), r + 0.15, 0.0, 9.5, 20, false)
		kit.cylinder(&"iron", c + Vector3(0, h + 9.8, 0), 0.06, 0.02, 1.6, 6)
	else:
		_floating_chunk(c + Vector3(0, h + 6, 0), Vector3(3.2, 3.0, 3.2), &"plaster")
		_floating_chunk(c + Vector3(1.5, h + 11, -1), Vector3(2.0, 2.6, 2.0), &"slate")
	_commit(kit, "SpireTower")


func _build_south_wall() -> void:
	var kit := _kit()
	for seg in [[-22.0, -4.2], [4.2, 22.0]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		kit.box(&"limestone", Vector3(x0, 0, 23.6), Vector3(x1 - x0, 0.9, 0.7))
		_collider(Vector3((x0 + x1) * 0.5, 0.9, 23.95), Vector3(x1 - x0, 1.8, 0.7))
		# iron railings
		var x := x0 + 0.15
		while x < x1:
			kit.box(&"iron", Vector3(x, 0.9, 23.9), Vector3(0.05, 1.1, 0.05))
			x += 0.24
		kit.box(&"iron", Vector3(x0, 1.85, 23.88), Vector3(x1 - x0, 0.07, 0.09))
		kit.box(&"iron", Vector3(x0, 1.2, 23.88), Vector3(x1 - x0, 0.05, 0.07))
	for gx in [-4.2, 4.2]:
		kit.block(&"limestone", Vector3(gx, 0, 23.95), Vector3(1.2, 3.4, 1.2))
		kit.pyramid(&"limestone", Vector3(gx, 3.4, 23.95), 0.75, 1.0)
		kit.cylinder(&"lantern", Vector3(gx, 4.4, 23.95), 0.22, 0.22, 0.45, 8)
		_collider(Vector3(gx, 1.7, 23.95), Vector3(1.2, 3.4, 1.2))
		lights.append(Vector3(gx, 4.6, 23.95))
	# short return walls closing the gap between the side ranges and the
	# south wall, plus invisible bounds around the grounds beyond the gate
	for wx in [-22.35, 22.35]:
		kit.box(&"limestone", Vector3(wx - 0.35, 0, 16.0), Vector3(0.7, 1.8, 8.3))
		_collider(Vector3(wx, 0.9, 20.15), Vector3(0.7, 1.8, 8.3))
	for b in [[Vector3(0, 4, 52), Vector3(110, 8, 1)], [Vector3(-46, 4, 38), Vector3(1, 8, 30)], [Vector3(46, 4, 38), Vector3(1, 8, 30)],
			[Vector3(-34, 4, 24.5), Vector3(24, 8, 1)], [Vector3(34, 4, 24.5), Vector3(24, 8, 1)]]:
		_collider(b[0], b[1])
	_commit(kit, "SouthWall")


# --------------------------------------------------------------------------
# courtyard

## Lawn rectangles (x, z, w, d) in the four quadrants.
const LAWNS := [Rect2(-18, -18, 13.5, 12.5), Rect2(4.5, -18, 13.5, 12.5), Rect2(-18, 4.5, 13.5, 13.5), Rect2(4.5, 4.5, 13.5, 13.5)]


func _build_lawns_and_hedges() -> void:
	var kit := _kit()
	for i in LAWNS.size():
		var r: Rect2 = LAWNS[i]
		if veil() and r.position.y > 0:
			continue   # the southern lawns fell into the chasm
		var ground := &"grass" if not veil() else &"rock"
		kit.box(&"limestone", Vector3(r.position.x - 0.25, 0, r.position.y - 0.25), Vector3(r.size.x + 0.5, 0.12, r.size.y + 0.5), ["bottom"])
		kit.box(ground, Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 0.14, r.size.y), ["bottom"])
		if veil():
			continue
		# box hedges on the outer three sides, gap towards the centre paths
		var hh := 0.75
		var t := 0.7
		var outer_z := r.position.y if r.position.y < 0 else r.end.y - t
		kit.box(&"hedge", Vector3(r.position.x + 1.0, 0.12, outer_z), Vector3(r.size.x - 2.0, hh, t))
		_collider(Vector3(r.get_center().x, 0.45, outer_z + t * 0.5), Vector3(r.size.x - 2.0, 0.9, t))
		var outer_x := r.position.x if r.position.x < 0 else r.end.x - t
		kit.box(&"hedge", Vector3(outer_x, 0.12, r.position.y + 1.0), Vector3(t, hh, r.size.y - 2.0))
		_collider(Vector3(outer_x + t * 0.5, 0.45, r.get_center().y), Vector3(t, 0.9, r.size.y - 2.0))
		# conical topiary at the inner corners
		for corner in [Vector2(r.position.x + 1.2, r.position.y + 1.2), Vector2(r.end.x - 1.2, r.position.y + 1.2), Vector2(r.position.x + 1.2, r.end.y - 1.2), Vector2(r.end.x - 1.2, r.end.y - 1.2)]:
			var p := Vector3(corner.x, 0.14, corner.y)
			kit.cylinder(&"wood", p, 0.12, 0.1, 0.6, 6)
			kit.cylinder(&"hedge", p + Vector3(0, 0.5, 0), 0.85, 0.0, 2.9, 12)
			_collider(p + Vector3(0, 1.2, 0), Vector3(0.9, 2.4, 0.9))
	# central circular plaza around the stone ring
	kit.cylinder(&"limestone", Vector3(0, -0.02, 0), 6.6, 6.6, 0.1, 40)
	kit.cylinder(&"cobble", Vector3(0, 0.0, 0), 6.2, 6.2, 0.11, 40)
	_commit(kit, "Lawns")
	if not veil():
		_scatter_vegetation()


func _scatter_vegetation() -> void:
	var trees := [["CommonTree_1", Vector3(-11.5, 0.14, -12.0), 0.9], ["CommonTree_3", Vector3(11.2, 0.14, -11.5), 0.85],
		["CommonTree_2", Vector3(-11.0, 0.14, 11.5), 1.0], ["CommonTree_4", Vector3(11.6, 0.14, 11.8), 0.95],
		["CommonTree_5", Vector3(-30, 0, 34), 1.4], ["CommonTree_1", Vector3(-14, 0, 38), 1.3], ["CommonTree_3", Vector3(10, 0, 36), 1.5],
		["CommonTree_2", Vector3(28, 0, 33), 1.3], ["CommonTree_4", Vector3(0, 0, 44), 1.6], ["TwistedTree_1", Vector3(-40, 0, 20), 1.5],
		["CommonTree_5", Vector3(40, 0, 22), 1.4]]
	for t in trees:
		var scene: PackedScene = load("res://assets/nature/%s.gltf" % t[0])
		var n := scene.instantiate() as Node3D
		n.position = t[1]
		n.scale = Vector3.ONE * float(t[2])
		n.rotation.y = rng.randf() * TAU
		root.add_child(n)
		if absf((t[1] as Vector3).z) < 24:
			_collider((t[1] as Vector3) + Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))
	# grass tufts and flowers on the lawns, as MultiMesh (one draw call each)
	var density: float = Settings.quality_value(0.0, 0.55, 1.2)
	if density <= 0.0:
		return
	for kind in [["Grass_Common_Short", 3.0, 0.42], ["Grass_Wispy_Short", 1.2, 0.38], ["Flower_3_Group", 0.05, 0.45], ["Flower_4_Group", 0.05, 0.45]]:
		var mesh := _first_mesh("res://assets/nature/%s.gltf" % kind[0])
		if mesh == null:
			continue
		var xforms: Array[Transform3D] = []
		for r: Rect2 in LAWNS:
			var count := int(r.get_area() * float(kind[1]) * density)
			for i in count:
				var p := Vector3(rng.randf_range(r.position.x + 0.9, r.end.x - 0.9), 0.14, rng.randf_range(r.position.y + 0.9, r.end.y - 0.9))
				var s := rng.randf_range(0.7, 1.1) * float(kind[2])
				xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Lawn_" + kind[0]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 38.0
		root.add_child(mmi)


func _first_mesh(path: String) -> Mesh:
	var n := (load(path) as PackedScene).instantiate()
	var mi := n.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (mi[0] as MeshInstance3D).mesh if not mi.is_empty() else null
	n.free()
	return m


func _build_lamps_and_benches() -> void:
	var kit := _kit()
	var lamp_spots := [Vector3(-3.2, 0, -14), Vector3(3.2, 0, -14), Vector3(-3.2, 0, 14), Vector3(3.2, 0, 14),
		Vector3(-14, 0, -3.2), Vector3(-14, 0, 3.2), Vector3(14, 0, -3.2), Vector3(14, 0, 3.2)]
	for p: Vector3 in lamp_spots:
		if veil() and CHASM.has_point(Vector2(p.x, p.z)):
			continue
		var lean := Vector3.ZERO if not veil() else Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		kit.xform = Transform3D(Basis.from_euler(lean), p)
		kit.cylinder(&"iron", Vector3.ZERO, 0.16, 0.12, 0.5, 8)
		kit.cylinder(&"iron", Vector3(0, 0.5, 0), 0.07, 0.06, 3.1, 8)
		kit.block(&"iron", Vector3(0, 3.55, 0), Vector3(0.5, 0.08, 0.5))
		kit.block(&"lantern", Vector3(0, 3.63, 0), Vector3(0.36, 0.55, 0.36))
		kit.pyramid(&"iron", Vector3(0, 4.18, 0), 0.3, 0.35)
		kit.xform = Transform3D.IDENTITY
		_collider(p + Vector3(0, 1.8, 0), Vector3(0.3, 3.6, 0.3))
		lights.append(p + Vector3(0, 3.9, 0))
	var bench_spots := [[Vector3(-8, 0, -3.3), 0.0], [Vector3(8, 0, -3.3), 0.0], [Vector3(-3.3, 0, -8), PI * 0.5], [Vector3(3.3, 0, -8), -PI * 0.5]]
	for b in bench_spots:
		kit.xform = Transform3D(Basis(Vector3.UP, b[1]), b[0])
		kit.box(&"wood", Vector3(-0.9, 0.42, -0.22), Vector3(1.8, 0.07, 0.45))
		kit.box(&"wood", Vector3(-0.9, 0.5, -0.26), Vector3(1.8, 0.45, 0.06))
		for sx in [-0.8, 0.8]:
			kit.box(&"iron", Vector3(sx - 0.03, 0, -0.22), Vector3(0.06, 0.45, 0.45))
		kit.xform = Transform3D.IDENTITY
		_collider((b[0] as Vector3) + Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 0.5), b[1])
	_commit(kit, "Furniture")


func _lantern(p: Vector3) -> void:
	lights.append(p)


# --------------------------------------------------------------------------
# Veil-only features

func _floating_chunk(p: Vector3, size: Vector3, key: StringName) -> void:
	var kit := _kit()
	kit.block(key, Vector3(0, -size.y * 0.5, 0), size)
	var mi := _commit(kit, "Float")
	mi.position = p
	mi.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	mi.set_meta("float", true)
	mi.add_to_group("veil_float")


func _build_veil_features() -> void:
	var kit := _kit()
	# floating stepping-stone platforms across the chasm (reachable by Blink)
	var defs := [[Vector3(-9.0, 0.0, 11.0), Vector3(3.2, 0.8, 3.2)], [Vector3(9.5, 0.4, 10.5), Vector3(3.0, 0.8, 3.0)], [Vector3(0.0, -0.2, 21.0), Vector3(5.0, 0.8, 4.0)]]
	for d in defs:
		var pos: Vector3 = d[0]
		var size: Vector3 = d[1]
		kit.block(&"cobble", pos - Vector3(0, size.y, 0), size)
		kit.cylinder(&"rock", pos - Vector3(0, size.y + 2.2, 0), size.x * 0.45, size.x * 0.5, 2.2, 7)
		_collider(pos - Vector3(0, size.y * 0.5, 0), size)
		platforms.append({"pos": pos, "size": size})
	shard_spots.append(Vector3(-9.0, 0.0, 11.0) + Vector3(0, 1.1, 0))
	shard_spots.append(Vector3(9.5, 0.4, 10.5) + Vector3(0, 1.1, 0))
	# third shard: inside the west arcade, under a lantern
	shard_spots.append(Vector3(-23.8, 1.1, -6.0))
	# crystal clusters
	for i in 26:
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-22, 4))
		if p.length() < 7.5:
			continue
		var h := rng.randf_range(0.8, 3.2)
		kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))), p)
		kit.cylinder(&"crystal", Vector3(0, -0.2, 0), h * 0.16, 0.0, h, 5, false)
		kit.xform = Transform3D.IDENTITY
	# a ring of floating rubble far above the quad
	for i in 18:
		var a := TAU * i / 18.0
		_floating_chunk(Vector3(cos(a) * rng.randf_range(16, 34), rng.randf_range(12, 26), sin(a) * rng.randf_range(16, 34)), Vector3.ONE * rng.randf_range(1.0, 3.2), &"rock")
	_commit(kit, "VeilFeatures")
