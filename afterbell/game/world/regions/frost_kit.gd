class_name FrostKit
extends RefCounted
## Structures of the Frostmarch (RegionBuilder kit "frost"): the frozen
## lake (walkable, slippery ice with its own collider), the iced-over
## basin round the well with two fire baskets for warmth, the ring of rune
## stones on the northern rise and the cairns on the eastern ridge.
## Geometry goes into the builder's MeshKit; collision into its body.

const ICE_THICK := 0.14          # the ice slab stands this far above the ground


static func build(b: RegionBuilder, kit: MeshKit) -> void:
	b.mats[&"ice"] = ice_material()
	_basin(b, kit, b.data.agora)
	for p: Array in b.data.get("ponds", []):
		_pond(b, kit, p[0], float(p[1]))
	_rune_ring(b, kit)
	_cairns(b, kit)


## Lake ice: pale blue-green, glossy, with a web of white cracks and
## trapped bubbles. Opaque, so it costs what any floor costs.
static func ice_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ice.gdshader")
	var n := NoiseTexture2D.new()
	n.seamless = true
	n.width = 256
	n.height = 256
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	fn.frequency = 0.04
	n.noise = fn
	m.set_shader_parameter("cracks", n)
	return m


static func _solid(b: RegionBuilder, kit: MeshKit, mat: StringName, at: Vector3, size: Vector3) -> void:
	kit.block(mat, at, size)
	b._box_collider(at + Vector3(0, size.y * 0.5, 0), size)


## The well's basin, frozen over, and two fire baskets beside it.
static func _basin(b: RegionBuilder, kit: MeshKit, at: Vector2) -> void:
	var c := b.ground(at)
	kit.cylinder(&"stone", c - Vector3(0, 0.3, 0), 2.6, 2.6, 0.8, 20)
	kit.cylinder(&"ice", c + Vector3(0, 0.46, 0), 2.25, 2.25, 0.04, 20)
	b._cyl_collider(c + Vector3(0, 0.25, 0), 2.6, 0.7)
	kit.cylinder(&"floor", c - Vector3(0, 0.25, 0), 7.0, 7.0, 0.3, 28)
	for sx: float in [-1.0, 1.0]:
		var p := c + Vector3(sx * 5.2, 0, -1.2)
		p.y = b.height_at(p.x, p.z)
		kit.cylinder(&"wood", p, 0.08, 0.08, 1.0, 6, false)
		kit.cylinder(&"metal", p + Vector3(0, 1.0, 0), 0.22, 0.42, 0.34, 10)
		kit.cylinder(&"ember", p + Vector3(0, 1.15, 0), 0.36, 0.26, 0.12, 10)
		b._cyl_collider(p + Vector3(0, 0.6, 0), 0.4, 1.2)
		var l := OmniLight3D.new()
		l.name = "FireBasket"
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 1.6
		l.omni_range = 7.0
		b.root.add_child(l)
		l.position = p + Vector3(0, 1.5, 0)


## A frozen lake: one ice disc on the flattened ground, with a collider
## the same shape, so the player walks (and slides) on it.
static func _pond(b: RegionBuilder, kit: MeshKit, at: Vector2, radius: float) -> void:
	var c := b.ground(at)
	kit.cylinder(&"ice", c - Vector3(0, 0.05, 0), radius, radius, ICE_THICK + 0.05, 40)
	b._cyl_collider(c + Vector3(0, (ICE_THICK - 0.05) * 0.5, 0), radius, ICE_THICK + 0.05)
	# a few boulders frozen into the shore
	for i in 7:
		var a := TAU * i / 7.0 + b._rng.randf_range(-0.2, 0.2)
		var p := Vector2(at.x, at.y) + Vector2(cos(a), sin(a)) * (radius + b._rng.randf_range(0.4, 1.4))
		var g := b.ground(p)
		var s := b._rng.randf_range(0.5, 1.0)
		kit.cylinder(&"stone", g - Vector3(0, 0.3, 0), 0.9 * s, 0.5 * s, 0.9 * s, 8)
		b._cyl_collider(g + Vector3(0, 0.15, 0), 0.8 * s, 0.9 * s)


## Nine standing stones round the rise, each with a faint glowing rune band.
static func _rune_ring(b: RegionBuilder, kit: MeshKit) -> void:
	if not b.data.areas.has("rune_circle"):
		return
	var c := b.area_center("rune_circle")
	var r := b.area_radius("rune_circle") - 1.5
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var p := c + Vector3(cos(a), 0, sin(a)) * r
		p.y = b.height_at(p.x, p.z)
		var h := b._rng.randf_range(2.4, 3.8)
		kit.block(&"stone", p - Vector3(0, 0.4, 0), Vector3(0.9, h + 0.4, 0.6))
		kit.block(&"crystal", p + Vector3(0, h * 0.55, 0), Vector3(0.94, 0.1, 0.64))
		b._box_collider(p + Vector3(0, h * 0.5, 0), Vector3(0.9, h, 0.6))
	# the flat altar stone in the middle
	_solid(b, kit, &"stone", c - Vector3(0, 0.2, 0), Vector3(2.4, 0.7, 1.4))


## Cairns along the eastern ridge: stacked stones, each smaller than the last.
static func _cairns(b: RegionBuilder, kit: MeshKit) -> void:
	if not b.data.areas.has("cairn_ridge"):
		return
	var c := b.area_center("cairn_ridge")
	for o: Vector2 in [Vector2(-3, -2), Vector2(2, -3), Vector2(1, 3)]:
		var p := b.ground(Vector2(c.x, c.z) + o)
		var y := -0.2
		var rr := 0.9
		for k in 4:
			var hh := rr * 0.7
			kit.cylinder(&"stone", p + Vector3(b._rng.randf_range(-0.08, 0.08), y, b._rng.randf_range(-0.08, 0.08)), rr, rr * 0.85, hh, 9)
			y += hh
			rr *= 0.74
		b._cyl_collider(p + Vector3(0, y * 0.5, 0), 0.9, y)
