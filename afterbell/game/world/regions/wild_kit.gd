class_name WildKit
extends RefCounted
## The built things of a wild tile (WildLands): the waycamp at the centre
## (a fire ring, logs to sit on, a lean-to), the ruin, a ring of standing
## stones, the wolves' den in a pile of boulders and the bandits' camps
## (stakes and a tent round a cold fire). All batched into the land's one
## MeshKit, with colliders where you can bump into them.


static func build(b: RegionBuilder, kit: MeshKit) -> void:
	_waycamp(b, kit)
	var areas: Dictionary = b.data.areas
	if areas.has("ruin"):
		b._ruins(kit, "ruin", 7, 7.0)
	if areas.has("stones"):
		_stones(b, kit, b.area_center("stones"))
	if areas.has("den"):
		_den(b, kit, b.area_center("den"))
	for id: String in areas:
		if id.begins_with("camp"):
			_camp(b, kit, b.area_center(id))


static func _solid(b: RegionBuilder, kit: MeshKit, mat: StringName, at: Vector3, size: Vector3) -> void:
	kit.block(mat, at, size)
	b._box_collider(at + Vector3(0, size.y * 0.5, 0), size)


## A ring of stones round banked embers, logs on three sides and a lean-to
## of poles and boards against the weather. The fire is where you rest.
static func _waycamp(b: RegionBuilder, kit: MeshKit) -> void:
	var c := b.ground(b.data.agora)
	for i in 9:
		var a := TAU * i / 9.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 0.95
		kit.cylinder(&"stone", p - Vector3(0, 0.08, 0), 0.24, 0.18, 0.26, 7)
	kit.cylinder(&"ember", c - Vector3(0, 0.02, 0), 0.62, 0.5, 0.12, 12)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var p := c + Vector3(cos(a), 0, sin(a)) * 3.0
		p.y = b.height_at(p.x, p.z)
		var along := Vector3(-sin(a), 0, cos(a))
		var size := Vector3(absf(along.x) * 2.2 + 0.5, 0.45, absf(along.z) * 2.2 + 0.5)
		_solid(b, kit, &"wood", p - Vector3(0, 0.05, 0), size)
	# the lean-to, north of the fire, open to it
	var l := c + Vector3(0, 0, -4.6)
	l.y = b.height_at(l.x, l.z)
	for sx: float in [-1.4, 1.4]:
		kit.cylinder(&"wood", l + Vector3(sx, 0, 0.6), 0.08, 0.08, 1.9, 6)
	_solid(b, kit, &"wood", l + Vector3(0, 0, -0.7), Vector3(3.2, 1.1, 0.25))
	kit.block(&"wood", l + Vector3(0, 1.75, -0.05), Vector3(3.3, 0.1, 1.6))


static func _stones(b: RegionBuilder, kit: MeshKit, c: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.data.seed) + 3
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.1, 0.1)
		var p := c + Vector3(cos(a), 0, sin(a)) * 4.6
		p.y = b.height_at(p.x, p.z) - 0.3
		var h := rng.randf_range(1.6, 3.2)
		_solid(b, kit, &"stone", p, Vector3(0.7, h, 0.45))
	var top := c
	top.y = b.height_at(c.x, c.z) - 0.2
	_solid(b, kit, &"stone", top, Vector3(1.6, 0.7, 1.0))   # the altar stone


## Boulders heaped round a hollow the wolves sleep in.
static func _den(b: RegionBuilder, kit: MeshKit, c: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.data.seed) + 5
	for i in 6:
		var a := PI * 0.9 + PI * 1.2 * i / 5.0
		var p := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.2, 4.2)
		p.y = b.height_at(p.x, p.z) - 0.4
		var s := Vector3(rng.randf_range(1.4, 2.4), rng.randf_range(1.0, 2.0), rng.randf_range(1.2, 2.0))
		_solid(b, kit, &"stone", p, s)


## Sharpened stakes round a cold fire and a canvas tent.
static func _camp(b: RegionBuilder, kit: MeshKit, c: Vector3) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		if i % 7 == 0:
			continue   # two ways in
		var p := c + Vector3(cos(a), 0, sin(a)) * 6.5
		p.y = b.height_at(p.x, p.z) - 0.2
		kit.cylinder(&"wood", p, 0.14, 0.04, 1.9, 5)
		b._cyl_collider(p + Vector3(0, 0.95, 0), 0.16, 1.9)
	var f := c
	f.y = b.height_at(c.x, c.z)
	for i in 6:
		var a := TAU * i / 6.0
		kit.cylinder(&"stone", f + Vector3(cos(a), -0.08, sin(a)) * 0.7, 0.2, 0.15, 0.22, 6)
	kit.cylinder(&"metal", f - Vector3(0, 0.02, 0), 0.5, 0.45, 0.06, 10)   # charcoal, cold
	var t := c + Vector3(2.6, 0, -2.4)
	t.y = b.height_at(t.x, t.z)
	# a ridge tent: two slopes on a pole
	var half := 1.3
	var depth := 2.4
	var top := t + Vector3(0, 1.6, 0)
	kit.quad(&"plaster", t + Vector3(-half, 0, -depth * 0.5), top + Vector3(0, 0, -depth * 0.5), top + Vector3(0, 0, depth * 0.5), t + Vector3(-half, 0, depth * 0.5))
	kit.quad(&"plaster", t + Vector3(half, 0, depth * 0.5), top + Vector3(0, 0, depth * 0.5), top + Vector3(0, 0, -depth * 0.5), t + Vector3(half, 0, -depth * 0.5))
	b._box_collider(t + Vector3(0, 0.6, 0), Vector3(half * 1.6, 1.2, depth))
