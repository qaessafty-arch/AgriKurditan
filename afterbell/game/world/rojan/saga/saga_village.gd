class_name SagaVillage
extends RefCounted
## Gundê Bêdeng, the silent village: a square, a dozen houses without roofs
## and a school wall, on open ground west of the North Hamlet. Built only
## while the story is played (SagaSave.on); a made-up place.

const HOUSES := 13


static func build(s: RojanSettlements) -> void:
	var c := SagaRules.BEDENG
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bedeng")
	s.clear.append([c, 13.0])
	s._well(c + Vector2(-5, 4))
	var n := 0
	for i in 160:
		if n >= HOUSES:
			break
		var p := c + Vector2.from_angle(i * 2.39996) * (17.0 + sqrt(float(i)) * 2.5 + rng.randf() * 3.0)
		if s.terrain.normal(p.x, p.y, 3.0).y < 0.86 or not s.is_free(p, 4.6):
			continue
		s.house("ruin", p, RojanSettlements._face(p, c) + rng.randf_range(-0.25, 0.25), rng.randf_range(5.0, 7.5), rng.randf_range(4.2, 6.0), rng.randf_range(2.7, 3.2))
		n += 1
	for j in 7:
		s.prop(["planter_pot_clay", "ceramic_pot", "wooden_bucket_02", "old_tyre", "wooden_ladder", "jug_01", "wooden_stool_01"][j],
			c + Vector2.from_angle(j * 0.93 + 0.4) * rng.randf_range(8.0, 12.0), rng.randf() * TAU)
