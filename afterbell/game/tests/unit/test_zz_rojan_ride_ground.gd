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


func test_the_parked_pickup_stands_by_the_road_and_is_saved() -> void:
	await _load()
	var id: String = RojanRides.PARKED.keys()[0]
	var spot := rj.rides.roadside(RojanRides.PARKED[id])
	var at := Vector2(spot.origin.x, spot.origin.z)
	var d := rj.terrain.road_distance(at)
	assert_true(d >= 2.0 and d <= 2.8, "on the road's edge (%.1f m)" % d)
	assert_near(rj.terrain.road_distance(at + Vector2(-spot.basis.z.x, -spot.basis.z.z) * 3.0), d, 1.2, "along it")
	var c: Offroader = rj.rides.cars[0]
	assert_true(Vector2(c.global_position.x, c.global_position.z).distance_to(at) < 1.5, "and it is there")
	c.health = Offroader.HULL * 0.5
	c.global_position += Vector3(6.0, 0.0, 0.0)
	var kept: Variant = RojanRides.parse(JSON.parse_string(JSON.stringify(rj.rides.to_dict())))
	assert_true(kept is Dictionary and kept.has(id), "the save reads back")
	c.health = Offroader.HULL
	c.global_position = Vector3.ZERO
	rj.rides.from_dict(kept)
	assert_near(c.health, Offroader.HULL * 0.5, 0.5, "its damage")
	assert_true(Vector2(c.global_position.x, c.global_position.z).distance_to(at + Vector2(6.0, 0.0)) < 1.5, "and its place")


## The commander stood in the middle of the road through the checkpoint.
func test_nobody_with_a_mission_stands_in_the_road() -> void:
	var t := RojanTerrain.new()
	for id: String in ["elder", "commander", "nurse", "carer"]:
		var w: Dictionary = RojanMission.PEOPLE[id]
		var p: Vector2 = (RojanTerrain.PLACES[w.place].at as Vector2) + (w.off as Vector2)
		if w.place == "valley_checkpoint":
			assert_true(t.road_distance(p) > RojanTerrain.ROAD_HALF + 1.0, "%s, %.1f m off" % [id, t.road_distance(p)])
