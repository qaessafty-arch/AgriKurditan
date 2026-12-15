class_name AshKit
extends RefCounted
## Structures of the Kingdom of Ash (RegionBuilder kit "ash"): the broken
## keep with its climbable front wall, the walled cistern, braziers round
## the cold fountain, barrow mounds and the sealed crown vault door.
## Geometry goes into the builder's MeshKit; collision into its body.


static func build(b: RegionBuilder, kit: MeshKit) -> void:
	_fountain(b, kit, b.data.agora)
	_keep(b, kit)
	for c: Array in b.data.get("cisterns", []):
		_cistern(b, kit, c[0], c[1], float(c[2]))
	_barrows(b, kit)
	_vault_door(b, kit)


## Stone block with a matching collider. `at` is the bottom centre.
static func _solid(b: RegionBuilder, kit: MeshKit, mat: StringName, at: Vector3, size: Vector3) -> void:
	kit.block(mat, at, size)
	b._box_collider(at + Vector3(0, size.y * 0.5, 0), size)


static func _fountain(b: RegionBuilder, kit: MeshKit, at: Vector2) -> void:
	var c := b.ground(at)
	kit.cylinder(&"stone", c - Vector3(0, 0.3, 0), 2.2, 2.2, 0.85, 20)
	kit.cylinder(&"metal", c + Vector3(0, 0.5, 0), 1.9, 1.9, 0.02, 20)   # dry, black basin
	if not b.data.get("dressing", {}).has("well"):
		kit.cylinder(&"stone", c, 0.35, 0.25, 1.8, 10)
	b._cyl_collider(c + Vector3(0, 0.3, 0), 2.2, 0.8)
	kit.cylinder(&"floor", c - Vector3(0, 0.25, 0), 7.0, 7.0, 0.3, 28)
	# four braziers round the square, still lit
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 5.6
		p.y = b.height_at(p.x, p.z)
		# squat stone pedestal, iron bowl, live coals
		kit.cylinder(&"stone", p - Vector3(0, 0.1, 0), 0.42, 0.3, 0.35, 10)
		kit.cylinder(&"stone", p + Vector3(0, 0.25, 0), 0.26, 0.24, 0.6, 10)
		kit.cylinder(&"stone", p + Vector3(0, 0.85, 0), 0.3, 0.36, 0.12, 10)
		kit.cylinder(&"metal", p + Vector3(0, 0.97, 0), 0.3, 0.5, 0.3, 12)
		kit.cylinder(&"ember", p + Vector3(0, 1.1, 0), 0.42, 0.3, 0.14, 12)   # coals sit inside the rim
		b._cyl_collider(p + Vector3(0, 0.7, 0), 0.4, 1.4)


## The dead king's keep: a square curtain wall (front wall 6 m, climbable,
## with a gate in the middle), two broken corner towers, a fallen hall.
static func _keep(b: RegionBuilder, kit: MeshKit) -> void:
	var c := b.area_center("broken_keep")
	var y := c.y
	var half := 8.6
	var t := 1.2
	# front (south) wall, z = c.z + 8.6, in two halves round a 4 m gate
	for sx: float in [-1.0, 1.0]:
		_solid(b, kit, &"stone", Vector3(c.x + sx * 5.3, y - 0.4, c.z + half), Vector3(6.6, 6.4, t))
	kit.block(&"stone", Vector3(c.x, y + 4.4, c.z + half), Vector3(4.0, 1.6, t))   # lintel over the gate
	b._box_collider(Vector3(c.x, y + 5.2, c.z + half), Vector3(4.0, 1.6, t))
	# side walls, broken short at the back
	for sx: float in [-1.0, 1.0]:
		_solid(b, kit, &"stone", Vector3(c.x + sx * half, y - 0.4, c.z + 1.0), Vector3(t, 4.4, 15.2))
	_solid(b, kit, &"stone", Vector3(c.x - 3.0, y - 0.4, c.z - half), Vector3(11.0, 3.0, t))
	# corner towers, front pair, the tops gone
	for sx: float in [-1.0, 1.0]:
		var tp := Vector3(c.x + sx * half, y - 0.4, c.z + half)
		kit.cylinder(&"stone", tp, 1.7, 1.5, 8.4, 12)
		b._cyl_collider(tp + Vector3(0, 4.2, 0), 1.7, 8.4)
	# the fallen hall inside: a dais and a cracked throne
	_solid(b, kit, &"marble", Vector3(c.x, y - 0.2, c.z - 5.0), Vector3(6.0, 0.6, 3.0))
	_solid(b, kit, &"stone", Vector3(c.x, y + 0.4, c.z - 5.8), Vector3(1.4, 2.4, 0.5))
	_solid(b, kit, &"stone", Vector3(c.x, y + 0.4, c.z - 5.2), Vector3(1.4, 0.6, 1.0))
	for i in 5:
		var p := c + Vector3(b._rng.randf_range(-6, 6), 0, b._rng.randf_range(-4, 5))
		if absf(p.x - c.x) < 2.5 and p.z > c.z + 4.0:
			continue   # keep the gate clear
		p.y = y - 0.2
		var s := Vector3(b._rng.randf_range(1.0, 2.2), b._rng.randf_range(0.4, 0.8), b._rng.randf_range(0.8, 1.4))
		_solid(b, kit, &"stone", p, s)


## A walled basin: water `depth` deep inside, walls a little higher.
static func _cistern(b: RegionBuilder, kit: MeshKit, at: Vector2, size: Vector2, depth: float) -> void:
	var c := b.ground(at)
	var h := depth + 0.4
	var t := 0.8
	var hx := size.x * 0.5 + t * 0.5
	var hz := size.y * 0.5 + t * 0.5
	for sz: float in [-1.0, 1.0]:
		_solid(b, kit, &"stone", Vector3(c.x, c.y - 0.4, c.z + sz * hz), Vector3(size.x + t * 2.0, h + 0.4, t))
	for sx: float in [-1.0, 1.0]:
		_solid(b, kit, &"stone", Vector3(c.x + sx * hx, c.y - 0.4, c.z), Vector3(t, h + 0.4, size.y))
	kit.block(&"floor", c - Vector3(0, 0.3, 0), Vector3(size.x, 0.32, size.y))


static func _barrows(b: RegionBuilder, kit: MeshKit) -> void:
	var c := b.area_center("barrow_hill")
	for o: Vector2 in [Vector2(-4, -3), Vector2(3, -4), Vector2(-3, 4)]:
		var p := b.ground(Vector2(c.x, c.z) + o)
		kit.cylinder(&"stone", p - Vector3(0, 0.4, 0), 2.2, 0.6, 1.6, 12)
		b._cyl_collider(p + Vector3(0, 0.3, 0), 1.6, 1.4)
		kit.block(&"stone", p + Vector3(0, 1.2, 0), Vector3(0.3, 1.2, 0.12))


## The sealed crown vault: a door set into a low stone mound (M2.5 opens it).
static func _vault_door(b: RegionBuilder, kit: MeshKit) -> void:
	var c := b.area_center("crown_vault")
	_solid(b, kit, &"stone", c + Vector3(0, -0.4, -2.2), Vector3(7.0, 4.2, 3.0))
	kit.block(&"door", c + Vector3(0, 0, -0.68), Vector3(2.2, 3.0, 0.1))
	kit.block(&"ember", c + Vector3(0, 3.05, -0.68), Vector3(2.4, 0.12, 0.12))
