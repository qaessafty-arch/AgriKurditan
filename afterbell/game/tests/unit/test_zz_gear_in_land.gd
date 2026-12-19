extends TestCase
## The sidearm and the car placed in an existing land (the Kingdom of Ash):
## the car waits beside the road out, on its wheels and clear of
## everything; the crate beside it gives the sidearm once; a driver is put
## out when the land goes.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _load(id := "ash") -> void:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	await _wait(func() -> bool: return rg.gear != null and (rg.gear.car != null or rg.region_id != "ash"), 10.0)
	await physics_frames(60)   # the springs settle


func _wait(cond: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if cond.call():
			return true
		await physics_frames(1)
		t += 1.0 / 60.0
	return cond.call()


func test_ash_has_a_parked_car_and_a_crate() -> void:
	await _load()
	var car := rg.gear.car
	assert_true(car != null, "a car in Ash")
	var st: Dictionary = rg.data.settlement
	var d := Vector2(car.global_position.x, car.global_position.z).distance_to(st.center)
	assert_true(d > float(st.radius) and d < float(st.radius) + RegionGear.SEARCH_TO + 3.0, "just outside the village (%.0f m)" % d)
	var contact := car.wheels.filter(func(w: VehicleWheel3D) -> bool: return w.is_in_contact())
	assert_eq(contact.size(), 4, "on its four wheels")
	var p0 := car.global_position
	await physics_frames(60)
	assert_true(car.global_position.distance_to(p0) < 0.1, "parked, it stays put")
	assert_true(rg.gear.crate != null, "the sidearm's crate beside it")
	assert_true(rg.gear.crate.global_position.distance_to(car.global_position) < 6.0)


func test_take_the_sidearm_once_and_drive() -> void:
	await _load()
	var p := rg.player
	var crate := rg.gear.crate
	crate.use(p)
	assert_true(Equipment.owns(Campaign.world.flags, "sidearm"), "taken")
	assert_true(rg.gear.crate == null, "the crate is gone")
	p.teleport_to(rg.gear.car.global_transform * Vector3(-2.0, 0.2, -0.2))
	await physics_frames(5)
	assert_true(p.enter_vehicle(rg.gear.car), "into the car")
	p.move_override = Vector2(0, -1)
	await physics_frames(90)
	assert_true(rg.gear.car.forward_speed() > 3.0, "it drives on the land's ground (%.1f m/s)" % rg.gear.car.forward_speed())
	p.move_override = Vector2.ZERO


func test_the_crate_is_not_back_once_owned() -> void:
	Equipment.grant(Campaign.world.flags, "sidearm")
	await _load()
	assert_true(rg.gear.car != null, "the car is still there")
	assert_true(rg.gear.crate == null, "no second sidearm")


func test_a_driver_is_put_out_when_the_land_goes() -> void:
	await _load()
	var p := rg.player
	p.teleport_to(rg.gear.car.global_transform * Vector3(-2.0, 0.2, -0.2))
	await physics_frames(5)
	assert_true(p.enter_vehicle(rg.gear.car))
	rg.gear.car.queue_free()
	await physics_frames(2)
	assert_true(p.vehicle == null, "no seat left to sit in")
	assert_false(p._body_shape.disabled, "solid again")


func test_lands_without_gear_have_none() -> void:
	await _load("greece")
	await physics_frames(10)
	assert_true(rg.gear == null or rg.gear.car == null, "no car in the Aegean")
