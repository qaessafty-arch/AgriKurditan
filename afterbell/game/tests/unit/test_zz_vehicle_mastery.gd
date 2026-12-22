extends TestCase
## Phase 6: a wheeled car the real Player gets into, drives and leaves,
## and power mastery (powers rank up with use).

var p: Player
var car: Car


func before_each() -> void:
	Campaign.new_campaign()
	TestWorld.floor(self)
	car = Car.make()
	add_child(car)
	car.global_position = Vector3(0, 0.6, 0)
	p = TestWorld.player(self, Vector3(-2.2, 0.05, 0))
	await physics_frames(30)   # the car settles on its springs


func after_each() -> void:
	Campaign.new_campaign()


func test_the_car_rests_on_its_wheels() -> void:
	assert_eq(car.wheels.size(), 4, "four wheels")
	var contact := car.wheels.filter(func(w: VehicleWheel3D) -> bool: return w.is_in_contact())
	assert_eq(contact.size(), 4, "all on the ground")
	assert_true(car.global_position.y > 0.2 and car.global_position.y < 1.2, "held up by the suspension (%.2f)" % car.global_position.y)
	await physics_frames(60)   # let the springs finish settling
	var p0 := car.global_position
	await physics_frames(120)
	assert_true(car.global_position.distance_to(p0) < 0.05, "parked, it stays put (%.3f m, %.2f m/s)" % [car.global_position.distance_to(p0), car.linear_velocity.length()])


func test_get_in_drive_and_get_out() -> void:
	assert_true(p.enter_vehicle(car), "gets in")
	assert_eq(p.vehicle, car)
	assert_eq(car.driver, p)
	assert_eq(p.animator.mode, "ride", "seated clips")
	var start := car.global_position
	p.move_override = Vector2(0, -1)   # full throttle
	await physics_frames(120)
	var fwd := car.forward_speed()
	assert_true(fwd > 4.0, "drives forward (%.1f m/s)" % fwd)
	assert_true(car.global_position.distance_to(start) > 4.0, "and covers ground")
	# the seat is read before the car's step: one frame of travel behind
	var lag := p.global_position.distance_to(car.seat_transform().origin)
	assert_true(lag < car.linear_velocity.length() / 60.0 * 1.5 + 0.05, "the driver rides in the seat (%.2f m behind)" % lag)
	p.move_override = Vector2(-1, -1).normalized()   # steer left
	var yaw0 := car.global_rotation.y
	await physics_frames(60)
	assert_true(absf(angle_difference(car.global_rotation.y, yaw0)) > 0.2, "steers")
	p.move_override = Vector2(0, 1)   # brake, then reverse
	await physics_frames(150)
	assert_true(car.forward_speed() < 1.0, "the brake stops it (%.1f)" % car.forward_speed())
	p.move_override = Vector2.ZERO
	await physics_frames(60)
	assert_true(p.exit_vehicle(), "gets out")
	assert_true(p.vehicle == null, "no car")
	assert_true(car.driver == null, "no driver")
	assert_false(p._body_shape.disabled, "solid again")
	await physics_frames(20)
	assert_true(p.is_on_floor(), "standing beside the car")
	assert_true(p.global_position.distance_to(car.global_position) < 3.5, "next to it")


func test_the_door_and_its_limits() -> void:
	var prompts: Array = []
	Events.interaction_prompt_changed.connect(func(t: String) -> void: prompts.append(t))
	p.facing = Vector3(1, 0, 0)
	await physics_frames(5)
	assert_eq(p.interaction.current, car.door, "the door is offered")
	p.interaction.interact()
	assert_eq(p.vehicle, car, "using it gets in")
	await physics_frames(3)
	assert_true(prompts.has("Get out"), "the button now gets out")
	p.exit_vehicle()
	p.set_crouch(true)
	p.hold_mode = "carry"
	assert_false(p.enter_vehicle(car), "not with hands full")
	p.hold_mode = ""
	var other := TestWorld.player(self, Vector3(3, 0.05, 0))
	assert_true(p.enter_vehicle(car))
	assert_false(other.enter_vehicle(car), "one driver")


func test_getting_out_is_refused_when_boxed_in() -> void:
	p.enter_vehicle(car)
	await physics_frames(2)
	for side: float in [-1.0, 1.0]:
		TestWorld.box(self, car.global_transform * Vector3(side * 1.75, 1.0, -0.2), Vector3(0.8, 2.0, 4.0))
	await physics_frames(2)
	assert_false(p.exit_vehicle(), "no room on either side")
	assert_eq(p.vehicle, car, "still inside")
	assert_true(p.exit_vehicle(true), "but a downed driver is put out anyway")


func test_mastery_ranks_with_use() -> void:
	var f := {}
	assert_eq(Mastery.rank(f, "pulse"), 1, "rank I from the start")
	assert_near(Mastery.factor(f, "pulse"), 1.0, 0.0001)
	var ups: Array = []
	for i in 80:
		var r := Mastery.record(f, "pulse")
		if r > 0:
			ups.append([i + 1, r])
	assert_eq(ups, [[25, 2], [75, 3]], "rank II at 25 uses, III at 75")
	assert_near(Mastery.factor(f, "pulse"), 0.8, 0.0001, "20% cheaper and quicker at III")
	assert_eq(Mastery.rank(f, "crescent"), 1, "each power on its own")


func test_a_mastered_power_costs_less_and_recovers_faster() -> void:
	var pulse: Ability = p.pulse
	await physics_frames(2)
	var base_cost := pulse.cost()
	Campaign.world.flags[Mastery.key("pulse")] = 74
	var toasts: Array = []
	Events.toast_requested.connect(func(t: String) -> void: toasts.append(t))
	p.stats.energy = p.stats.max_energy
	var e0 := p.stats.energy
	assert_true(pulse.try_activate(), "fires")
	assert_near(e0 - p.stats.energy, base_cost * 0.9, 0.01, "rank II price for this use")
	assert_true(toasts.any(func(t: String) -> bool: return t.ends_with("mastery III")), "the rank-up is announced")
	assert_near(pulse.cost(), base_cost * 0.8, 0.01, "rank III from now on")


func test_mastery_survives_a_save() -> void:
	Campaign.world.flags[Mastery.key("pulse")] = 30
	var v := Campaign.parse_save(JSON.parse_string(JSON.stringify(Campaign.to_dict())))
	assert_eq(Mastery.rank(v.world.flags, "pulse"), 2)


func test_the_driver_sits_inside_under_the_roof() -> void:
	assert_true(p.enter_vehicle(car), "gets in")
	await physics_frames(20)
	var sk := p.model.skeleton
	var local := func(bone: String) -> Vector3:
		return car.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin)
	var head: Vector3 = local.call("Head")
	var hips: Vector3 = local.call("Hips")
	assert_true(head.y + 0.2 < Car.ROOF, "the head clears the roof (%.2f < %.2f)" % [head.y + 0.2, Car.ROOF])
	assert_true(hips.y < Car.BELT, "the hips are below the doors' top (%.2f)" % hips.y)
	assert_true(head.z > Car.ROOF_FRONT and head.z < Car.ROOF_BACK, "under the roof, not in front of or behind it (%.2f)" % head.z)
	var fold := sk.get_node_or_null("WingFold") as WingFold
	assert_true(fold != null and fold.active and fold.has_wings(), "the wings are tucked in")
	p.exit_vehicle()
	assert_false(fold.active, "and spread again outside")


## 33 draws for a parked car across the valley (found while measuring a
## phone's medium): small parts are left out from afar, the body is not.
func test_a_far_car_is_not_drawn_part_by_part() -> void:
	var car := Car.make()
	add_child(car)
	var far := 0
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if m.visibility_range_end <= 0.0:
			far += 1
	assert_true(far >= 1 and far <= 14, "%d parts are seen from afar" % far)
	car.queue_free()
