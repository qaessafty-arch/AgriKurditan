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
