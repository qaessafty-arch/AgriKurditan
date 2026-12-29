extends TestCase
## Nobody falls through Rojan in a vehicle or on a mount (docs/BUGS.md B30):
## the owner's picture showed a driven car under the map.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanSave.resume = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)


func _under(n: Node3D) -> float:
	return rj.terrain.height(n.global_position.x, n.global_position.z) - n.global_position.y


func test_a_driven_car_never_falls_through_ground_that_is_not_ready() -> void:
	await _load()
	assert_true(rj.player.enter_vehicle(rj.car), "in the car")
	for to: Vector2 in [Vector2(-1600.0, 900.0), Vector2(900.0, 400.0)]:
		rj.car.global_position = rj.terrain.ground(to) + Vector3.UP * 0.6
		var deep := -INF
		for i in 200:
			await physics_frames(1)
			deep = maxf(deep, _under(rj.car))
		assert_true(deep < 1.0, "held up at %s (%.1f m under)" % [to, deep])
		assert_true(rj.chunks.is_solid(rj.car.global_position.x, rj.car.global_position.z), "the ground came")
	# and one that is under it already comes back up
	rj.car.global_position.y -= 40.0
	await physics_frames(60)
	assert_true(_under(rj.car) < 0.5, "brought back up")
	assert_true(rj.car.global_basis.y.y > 0.7, "on its wheels")


func test_the_solid_ground_moving_off_leaves_the_driver_standing() -> void:
	await _load()
	rj.player.enter_vehicle(rj.car)
	rj.chunks.build_all_now(rj.terrain.place_point("pasture_hamlet"))
	var deep := -INF
	for i in 200:
		await physics_frames(1)
		deep = maxf(deep, _under(rj.car))
	assert_true(deep < 1.0, "the car stays up (%.1f m under)" % deep)


func test_a_jump_across_the_map_takes_the_driver_out() -> void:
	await _load()
	rj.player.enter_vehicle(rj.car)
	var to := rj.terrain.place_point("old_village")
	rj.player.teleport_to(to + Vector3.UP * 0.2)
	assert_true(rj.player.vehicle == null and rj.car.driver == null, "out of the car")
	assert_true(rj.player.global_position.distance_to(to) < 2.0, "and there")


func test_the_performance_test_measures_its_places_on_foot() -> void:
	await _load()
	for ride in ["car", "horse"]:
		if ride == "car":
			assert_true(rj.player.enter_vehicle(rj.car), "driving")
		else:
			rj.player.teleport_to(rj.rides.horse.beside(1))
			await physics_frames(4)
			assert_true(rj.player.saddle.get_on(rj.rides.horse), "riding")
			await physics_frames(90)
		var t := RojanPerfTest.new().setup(rj)
		t.seconds = 0.6
		t.settle = 0.1
		rj.add_child(t)
		var been := {}
		var deep := -INF
		for i in 900:
			if t.report != "":
				break
			var p := rj.player.global_position
			been[RojanRegions.at(Vector2(p.x, p.z))] = true
			deep = maxf(deep, maxf(_under(rj.player), _under(rj.car)))
			assert_true(rj.player.vehicle == null and not rj.player.saddle.on, "on foot")
			await frames(1)
		assert_true(been.has("old_village") and been.has("pasture_hamlet"), "it was there itself: %s" % ride)
		assert_true(deep < 1.0, "nothing fell (%.1f m under)" % deep)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(t.path))
		t.queue_free()
		await frames(2)


## It stood facing a tent: the first press of the pedal cost it a quarter of
## its body.
func test_the_car_at_the_base_can_be_driven_straight_off() -> void:
	await _load()
	var from := rj.car.global_position
	rj.player.enter_vehicle(rj.car)
	rj.player.move_override = Vector2(0.0, -1.0)
	var most := 0.0
	for i in 420:
		await physics_frames(1)
		most = maxf(most, rj.car.global_position.distance_to(from))
		if most > 40.0:
			break
	rj.player.move_override = Vector2.ZERO
	assert_true(most > 40.0, "it got away (%.0f m)" % most)
	assert_near(rj.car.health, Offroader.HULL, 0.1, "without a scratch")


## The lake reaches its shore: no trees stand in it, and it is one water.
func test_nothing_grows_in_the_lake() -> void:
	var t := RojanTerrain.new()
	var mid := t.lake_at
	assert_eq(t.river_distance(mid), 0.0, "the middle is water")
	var wet := 0
	for a in 36:
		for r in range(50, 90, 5):
			var p := mid + Vector2.from_angle(TAU * a / 36.0) * float(r)
			if t.height(p.x, p.y) < t.lake_level:
				wet += 1
				assert_eq(t.river_distance(p), 0.0, "under the lake at %s" % p)
				assert_true(t.water_level(p, 8.0) >= t.lake_level - 0.01, "and has water over it")
	assert_true(wet > 60, "the lake goes past its old rim")
	assert_true(is_nan(t.water_level(mid + Vector2(0.0, -140.0), 8.0)) or t.river_distance(mid + Vector2(0.0, -140.0)) < 8.0, "none beyond the shore")


## The truck and the pickup stood by hamlets a kilometre off, and nobody
## found them: they wait in the yard a game starts in, and are on the map.
func test_the_vehicles_stand_in_the_yard_and_are_saved() -> void:
	await _load()
	var home := rj.terrain.place_point(rj.home())
	assert_eq(rj.rides.cars.size(), 4, "a pickup, a truck, the family 4x4 and the boat")
	for c in rj.rides.cars:
		if c is Speedboat:
			continue             # it lies at the jetty (test_zz_speedboat)
		var spot := rj.rides.yard(c.kind)
		assert_true(Vector2(c.global_position.x, c.global_position.z).distance_to(Vector2(spot.origin.x, spot.origin.z)) < 1.5, "%s is in its place" % c.kind)
		assert_true(c.global_position.distance_to(home) < 15.0, "%s is %.0f m from the middle" % [c.kind, c.global_position.distance_to(home)])
		assert_eq(c.get_contact_count(), 0, "%s touches nothing" % c.kind)
		assert_near(c.health, Offroader.HULL, 0.1)
		# the truck once stood across the horse's way: a rider pushed the stick and went nowhere
		for way: Vector3 in [rj.rides.horse.forward(), Vector3.FORWARD]:
			for step in range(2, 13):
				var on := c.to_local(rj.rides.horse.global_position + way * step)
				assert_false(absf(on.x) < 1.9 and absf(on.z) < 3.8, "%s stands in the horse's way" % c.kind)
	rj.atlas.refresh()
	for id: String in RojanRides.PARKED:
		assert_true(rj.atlas.marks.all.has("ride_" + id), "%s is on the map" % id)
	var c: Offroader = rj.rides.cars[0]
	var id := c.kind
	var at := Vector2(c.global_position.x, c.global_position.z)
	c.health = Offroader.HULL * 0.5
	c.global_position += Vector3(6.0, 0.0, 0.0)
	var kept: Variant = RojanRides.parse(JSON.parse_string(JSON.stringify(rj.rides.to_dict())))
	assert_true(kept is Dictionary and kept.has(id), "the save reads back")
	c.health = Offroader.HULL
	c.global_position = Vector3.ZERO
	rj.rides.from_dict(kept)
	assert_near(c.health, Offroader.HULL * 0.5, 0.5, "its damage")
	assert_true(Vector2(c.global_position.x, c.global_position.z).distance_to(at + Vector2(6.0, 0.0)) < 1.5, "and its place")
	# an older save has it by the hamlet, where nobody drove it from
	var once := rj.rides.roadside(RojanRides.ONCE[id]).origin
	rj.rides._park(c, rj.rides.yard(id).origin, 0.0)
	rj.rides.from_dict({id: [once.x, once.y, once.z, 0.0, 1.0]})
	assert_true(c.global_position.distance_to(home) < 15.0, "it is in the yard all the same")


## The commander stood in the middle of the road through the checkpoint.
func test_nobody_with_a_mission_stands_in_the_road() -> void:
	var t := RojanTerrain.new()
	for id: String in ["elder", "commander", "nurse", "carer"]:
		var w: Dictionary = RojanMission.PEOPLE[id]
		var p: Vector2 = (RojanTerrain.PLACES[w.place].at as Vector2) + (w.off as Vector2)
		if w.place == "valley_checkpoint":
			assert_true(t.road_distance(p) > RojanTerrain.ROAD_HALF + 1.0, "%s, %.1f m off" % [id, t.road_distance(p)])


## On a hillside the river had no bank on its low side: from below, its
## water was a sheet in the air.
func test_the_river_is_held_by_its_banks() -> void:
	var t := RojanTerrain.new()
	var line := RojanTerrain.river_line()
	var seen := 0
	for i in range(1, line.size() - 1):
		var c: Vector2 = line[i]
		var on: Vector2 = (line[i + 1] as Vector2 - line[i - 1]).normalized()
		var side := Vector2(-on.y, on.x) * RojanTerrain.RIM
		if not t.inside(c, 60.0) or c.distance_to(t.lake_at) < 130.0 or t.place_at(c) != "":
			continue
		var level := t.water_level(c, 8.0)
		for p: Vector2 in [c + side, c - side]:
			if t.road_distance(p) < 12.0 or RojanTerrain.PLACES.values().any(func(w: Dictionary) -> bool: return p.distance_to(w.at) < float(w.radius) * 1.8) or t.river_distance(p) < RojanTerrain.RIM - 1.0:
				continue
			seen += 1
			assert_true(t.height(p.x, p.y) > level - 0.1, "a bank at %s (%.1f m under the water)" % [p.round(), level - t.height(p.x, p.y)])
	assert_true(seen > 300, "both banks along the river (%d)" % seen)


## Out of a place a road climbed up to twice as steeply as it may (B36),
## and one ran through water deep enough to stop the engine.
func test_no_road_is_too_steep_or_too_deep_for_a_car() -> void:
	var t := RojanTerrain.new()
	for s: Array in t._road_segments:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var on := (b - a).normalized()
		var steep := 0.0
		var deep := 0.0
		for i in range(4, int(a.distance_to(b)), 2):
			var p := a + on * float(i)
			var q := p - on * 4.0
			steep = maxf(steep, absf(t.height(p.x, p.y) - t.height(q.x, q.y)) / 4.0)
			if t.river_distance(p) < 8.0 and t.river_distance(p) > 0.0:
				deep = maxf(deep, t.water_level(p, 8.0) - t.height(p.x, p.y))
		assert_true(steep < 0.62, "%s to %s: %.2f" % [a, b, steep])
		assert_true(deep < Offroader.WADE - 0.1, "%s to %s: %.2f m of water" % [a, b, deep])


func test_a_car_fits_through_the_checkpoint() -> void:
	await _load()
	var c: Vector2 = RojanTerrain.PLACES.valley_checkpoint.at
	rj.player.teleport_to(rj.terrain.ground(c + Vector2(5.0, 20.0)) + Vector3.UP)
	await physics_frames(20)
	var space := rj.get_world_3d().direct_space_state
	var g := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.0, 1.0)
	g.shape = box
	for far: Vector2 in [Vector2(-900.0, 640.0), Vector2(-180.0, 300.0)]:
		var on := (far - c).normalized()
		for i in 24:
			var at := c + on * float(i)
			g.transform = Transform3D(Basis.looking_at(Vector3(on.x, 0.0, on.y)), rj.terrain.ground(at) + Vector3.UP * 1.1)
			for hit in space.intersect_shape(g, 4):
				assert_false(hit.collider is StaticBody3D, "clear %d m toward %s" % [i, far])


## B25: the Lodge Hamlet road ended under the river; it goes on to meet the
## Hunting Lodge's other road, at that road's own height.
func test_the_lodge_hamlet_road_reaches_the_lodge() -> void:
	var t := RojanTerrain.new()
	var road: Array = RojanTerrain.ROADS.filter(func(r: Array) -> bool: return str(r[0]) == "lodge_hamlet" and r[1] is Vector2)[0]
	var end: Vector2 = road[-1]
	assert_true(t.river_distance(end) > RojanRiver.WIDTH, "it ends on dry ground")
	var other := INF
	for r: Array in RojanTerrain.ROADS:
		if is_same(r, road):
			continue
		for i in r.size() - 1:
			var a: Vector2 = RojanTerrain.PLACES[r[i]].at if r[i] is String else r[i]
			var b: Vector2 = RojanTerrain.PLACES[r[i + 1]].at if r[i + 1] is String else r[i + 1]
			other = minf(other, end.distance_to(Geometry2D.get_closest_point_to_segment(end, a, b)))
	assert_true(other < 1.0, "on another road (%.1f m off it)" % other)
	var step := 0.0
	for i in 24:
		var p := end + Vector2.from_angle(TAU * i / 24.0) * 1.5
		step = maxf(step, absf(t.height(p.x, p.y) - t.height(end.x, end.y)))
	assert_true(step < 1.0, "with no ledge where they meet (%.2f m)" % step)


func test_the_mark_on_the_map_is_saved() -> void:
	await _load()
	rj.minimap.own = Vector2(120.5, -340.0)
	var raw: Dictionary = JSON.parse_string(JSON.stringify(RojanSave.capture(rj)))
	var kept := RojanSave.parse(raw)
	assert_false(kept.is_empty(), "the save reads back")
	rj.minimap.own = Vector2.INF
	RojanSave.apply(rj, kept)
	assert_eq(rj.minimap.own, Vector2(120.5, -340.0))
	var old := raw.duplicate(true)
	old.erase("mark")
	RojanSave.apply(rj, RojanSave.parse(old))
	assert_eq(rj.minimap.own, Vector2.INF, "an older save has none")
	for bad: Variant in ["here", [1.0], [1.0, 2.0, 3.0], [1e9, 0.0], ["a", "b"], {"x": 1}]:
		var d := raw.duplicate(true)
		d.mark = bad
		assert_true(RojanSave.parse(d).is_empty(), "refuses %s" % [bad])
