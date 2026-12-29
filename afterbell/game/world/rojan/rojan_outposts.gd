class_name RojanOutposts
extends RefCounted
## What is built beyond the old mountains (F113) besides its two hamlets:
## the militia's five camps, the herders' rest, and ruins and
## shepherds' huts in the open land. Placement is seeded, and leaves the
## settlements' own chance as it found it, so nothing older has moved.

const CAMPS := {"southern_camp": 2, "gorge_camp": 1, "cliff_post": 1, "snow_camp": 2, "high_shelf": 1}
const RUINS := 9
const HUTS := 9


static func build(s: RojanSettlements) -> void:
	var was := s._rng.state
	for id: String in CAMPS:
		s._rng.seed = hash([id, "camp"])
		s._outpost(id, CAMPS[id], _road_in(id))
	_herders(s)
	_open_land(s)
	s._rng.state = was


## The last bend of the road that comes to this place.
static func _road_in(id: String) -> Vector2:
	for chain: Array in RojanTerrain.ROADS:
		if chain[-1] is String and chain[-1] == id:
			return RojanTerrain.PLACES[chain[-2]].at if chain[-2] is String else chain[-2]
	return Vector2(-1300.0, 900.0)


static func _herders(s: RojanSettlements) -> void:
	var c: Vector2 = RojanTerrain.PLACES.herders_rest.at
	s._rng.seed = hash("herders_rest")
	s.house("stone", c + Vector2(-9.0, -6.0), 0.3, 5.0, 4.0, 2.4)
	s.house("stone", c + Vector2(-10.0, 5.0), 1.2, 4.0, 3.4, 2.3)
	var fire := c + Vector2(-2.0, 0.0)
	s.prop("stone_fire_pit", fire, 0.0, false, 0.0, "structures")
	s.prop("brass_pot_01", fire + Vector2(0.1, 0.0), 0.0, false, 0.2)
	s.prop("tree_stump_02", fire + Vector2(-1.8, 0.8), 1.0)
	s.prop("tree_stump_02", fire + Vector2(0.6, 1.9), 2.2)
	s.prop("wooden_bucket_01", c + Vector2(4.0, 7.4), 0.4)
	s.clear.append([fire, 2.5])
	s.camps.append([c + Vector2(-9.0, -6.0), fire])


static func _open_land(s: RojanSettlements) -> void:
	s._rng.seed = hash("outland")
	var ruins := 0
	var huts := 0
	for attempt in 1500:
		if ruins >= RUINS and huts >= HUTS:
			break
		var p := Vector2(s._rng.randf_range(-2600.0, 2600.0), s._rng.randf_range(-2600.0, 2600.0))
		if maxf(absf(p.x), absf(p.y)) < 1700.0 or not _ok(s, p):
			continue
		if ruins < RUINS and (ruins <= huts):
			for i in s._rng.randi_range(2, 4):
				var q := p + Vector2.from_angle(s._rng.randf() * TAU) * s._rng.randf_range(0.0, 16.0)
				if s.is_free(q, 4.0) and s._slope(q) < 0.3:
					s.house("ruin", q, s._rng.randf() * TAU, s._rng.randf_range(4.0, 7.5), s._rng.randf_range(4.0, 6.0), 3.0)
			ruins += 1
		elif huts < HUTS:
			s.house("stone", p, s._rng.randf() * TAU, 3.6, 3.2, 2.3)
			var fire := p + Vector2.from_angle(s._rng.randf() * TAU) * 5.0
			s.prop("stone_fire_pit", fire, 0.0, false, 0.0, "structures")
			s.clear.append([fire, 2.5])
			s.camps.append([p, fire])
			huts += 1


static func _ok(s: RojanSettlements, p: Vector2) -> bool:
	if s._slope(p) > 0.22 or s.terrain.river_distance(p) < 30.0:
		return false
	for id: String in RojanTerrain.PLACES:
		if p.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + 120.0:
			return false
	return s.is_free(p, 20.0)
