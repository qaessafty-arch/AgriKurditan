class_name EraRuin
extends RefCounted
## What is left of a village that has been burnt: walls of uneven height,
## black poles across them, earth and stone within.


## `houses`: [east, south, wide, deep, high, degrees turned] round `middle`.
static func lay(parent: Node3D, land: EraLand, middle: Vector2, houses: Array, number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var m := EraMason.new(parent, "Ruins")
	m.seen = Settings.phone_value(260.0, 700.0)
	for h: Array in houses:
		var p := middle + Vector2(h[0], h[1])
		var c := Vector3(p.x, land.height(p.x, p.y), p.y)
		var yaw := deg_to_rad(h[5])
		var b := Basis(Vector3.UP, yaw)
		var size := Vector3(h[2], 2.8, h[3])
		var soot := Color(1, 1, 1).lerp(Color(0.34, 0.31, 0.29), rng.randf_range(0.2, 0.8))
		for side in 4:
			var along: float = size.x if side < 2 else size.z
			var n := int(along / 1.1)
			for k in n:
				var t := (k + 0.5) / n - 0.5
				if side == 0 and absf(t * along) < 0.6:
					continue                      # the door
				var corner := smoothstep(0.25, 0.5, absf(t))
				var high := lerpf(rng.randf_range(0.5, 1.7), 2.7, corner * rng.randf_range(0.5, 1.0))
				var q := Vector3(t * along, high * 0.5 - 0.3, (size.z * 0.5 if side == 0 else -size.z * 0.5)) if side < 2 else Vector3((size.x * 0.5 if side == 2 else -size.x * 0.5), high * 0.5 - 0.3, t * along)
				m.box("stone", c + b * q, Vector3(along / n + 0.05, high + 0.6, 0.55) if side < 2 else Vector3(0.55, high + 0.6, along / n + 0.05), yaw, true, soot.lerp(Color.WHITE, rng.randf() * 0.4))
		for k in 7:                                 # poles of the roof
			var q := Vector3(rng.randf_range(-0.4, 0.4) * size.x, rng.randf_range(0.3, 1.3), rng.randf_range(-0.2, 0.2) * size.z)
			m.box("wood", c + b * q, Vector3(0.15, 0.15, size.z * rng.randf_range(0.5, 0.95)), yaw + rng.randf_range(-0.7, 0.7), false, Color(0.14, 0.12, 0.11), Vector2(rng.randf_range(-0.45, 0.45), 0.0))
		m.thing("stone_heap_low", c + b * Vector3(rng.randf_range(-1.5, 1.5), 0.05, rng.randf_range(-1.0, 1.0)), rng.randf() * TAU, 1.8)
		m.thing("stone_heap_low", c + b * Vector3(rng.randf_range(-2.0, 2.0), 0.0, size.z * 0.5 + 0.9), rng.randf() * TAU, 1.2)
	m.done()
