extends TestCase
## What a vehicle suffers, and mending it (F103).

var world: Node3D
var c: Offroader


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var floor_ := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(400, 2, 400)
	cs.shape = b
	cs.position.y = -1.0
	floor_.add_child(cs)
	world.add_child(floor_)
	c = Car.make("pickup") as Offroader
	c.bench_ground = &"road"
	world.add_child(c)
	c.global_position = Vector3(0, c.ride + 0.1, 0)
	await physics_frames(60)


func after_each() -> void:
	if c.driver:
		c.driver.free()
		c.driver = null
	world.queue_free()
	await frames(2)


func _drive() -> void:
	c.driver = Player.new()
	c.drive.running = true
	c._starting = 0.0


func test_rounds_wear_it_and_the_bonnet_is_the_worst_place() -> void:
	c.hurt.shot(c.global_transform * Vector3(0.9, 0.3, 1.2))
	assert_near(c.health, Offroader.HULL - CarHurt.ROUND, 0.01, "the side")
	c.hurt.shot(c.global_transform * Vector3(0.1, 0.4, -1.9))
	assert_near(c.health, Offroader.HULL - CarHurt.ROUND - CarHurt.ROUND_ENGINE, 0.01, "the engine")
	assert_false(c.hurt.flat.has(true))


func test_a_round_in_a_wheel_flattens_it_and_it_sits_lower() -> void:
	var was := c.global_position.y
	for i in 4:
		c.hurt.shot(c.wheels[i].global_position + c.global_basis.x * 0.1)
	assert_eq(c.hurt.flat, [true, true, true, true] as Array[bool])
	assert_near(c.health, Offroader.HULL, 0.01, "the body is whole")
	c.sleeping = false
	await physics_frames(90)
	assert_true(c.global_position.y < was - 0.04, "down on its rims (%.3f)" % (was - c.global_position.y))
	assert_eq(c.hurt.word(), "Flat tyre")
	for i in 4:
		assert_true(c.hurt.needs_mending())
		c.hurt.mend()
	assert_false(c.hurt.flat.has(true), "one tyre a turn")
	assert_false(c.hurt.needs_mending(), "and then nothing is left")


func test_flat_tyres_slow_it() -> void:
	_drive()
	c.drive_input(1.0, 0.0, false)
	await physics_frames(300)
	var whole := c.forward_speed()
	c.linear_velocity = Vector3.ZERO
	c._gas = 0.0                 # both runs from the same start: no foot down yet, first gear
	c.drive.gear = 1
	c.hurt.spare(1.0)
	c.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, c.ride + 0.1, 0))
	for i in 4:
		c.hurt.burst(i)
	await physics_frames(300)
	assert_true(whole > 12.0, "it drives (%.1f)" % whole)
	assert_true(c.forward_speed() < whole * 0.9, "slower on rims (%.1f of %.1f)" % [c.forward_speed(), whole])
	assert_true(c.forward_speed() > 5.0, "but it gets home")


func test_a_blow_dents_it_where_it_landed_and_ahead_breaks_the_lamps() -> void:
	c.hurt.struck(5.0, c.global_basis * Vector3(1, 0, 0))       # pushed right: struck on the left
	assert_eq(c.hurt.dents.size(), 1)
	assert_true(c.hurt.dents[0].x > 0.7, "the model's left is +X")
	assert_false(c.hurt.dark)
	c.set_lamps(true)
	c.hurt.struck(12.0, c.global_basis * Vector3(0, 0, 1))      # from ahead
	assert_true(c.hurt.dark, "the lamps are out")
	assert_false(c._beam.visible)
	assert_true(c.hurt.dents[1].z > 1.8, "the nose")
	for i in 30:
		c.hurt.dent(Vector3(1, 0, 0), 0.1)
	assert_eq(c.hurt.dents.size(), CarHurt.DENTS, "never more than the shader holds")
	c.health = Offroader.HULL * 0.2
	for i in 3:
		c.hurt.mend()
	assert_near(c.health, Offroader.HULL, 0.01)
	assert_false(c.hurt.dark)
	assert_eq(c.hurt.dents.size(), 0, "straight again")


func test_a_worn_engine_smokes_and_loses_its_pull() -> void:
	assert_near(c.hurt.pull(), 1.0, 0.001)
	assert_eq(c.hurt.word(), "")
	_drive()
	c.health = Offroader.HULL * 0.5
	c.hurt._smoke_now()
	assert_true(c.hurt.smoke.emitting, "steam")
	assert_eq(c.hurt.word(), "Engine hot")
	c.health = Offroader.HULL * 0.1
	assert_true(c.hurt.pull() < 0.9)
	assert_eq(c.hurt.word(), "Engine failing")
	c.health = Offroader.HULL
	c.hurt._smoke_now()
	assert_false(c.hurt.smoke.emitting)


func test_a_blast_beside_it_throws_it_and_one_far_off_does_not() -> void:
	c.hurt.blast(c.global_position + Vector3(30, 0, 0))
	assert_near(c.health, Offroader.HULL, 0.01)
	c.hurt.blast(c.wheels[0].global_position + Vector3(0.8, 0, 0))
	await physics_frames(3)
	assert_true(c.health < Offroader.HULL * 0.7, "%.0f" % c.health)
	assert_true(c.hurt.flat[0], "the tyre beside it")
	assert_true(c.linear_velocity.length() > 1.0, "thrown")


func test_running_into_a_foe_hurts_by_the_speed_and_never_a_friend() -> void:
	assert_near(CarHurt.blow_of(3.0), 0.0, 0.001)
	assert_true(CarHurt.blow_of(15.0) > 140.0)
	_drive()
	c.driver.team = &"player"
	var foe := Target.new()
	foe.team = &"militia"
	var friend := Target.new()
	friend.team = &"player"
	for t: Target in [foe, friend]:
		t.add_to_group(PlayerCombat.COMBATANT_GROUP)
		world.add_child(t)
		t.global_position = c.global_position + Vector3(0.4, -c.ride, -2.4)
	c.hurt._run_into(2.0 * 6.0)
	c.hurt._run_into(2.0 * 6.0)
	assert_eq(foe.hits, 1, "once, not every step")
	assert_eq(friend.hits, 0)
	c.hurt._met.clear()
	c.hurt._run_into(-12.0)
	assert_eq(foe.hits, 1, "backing away from them does not")


class Target:
	extends Node3D
	var team := &""
	var hits := 0

	func take_hit(_h: Hit) -> bool:
		hits += 1
		return true


func test_a_friends_vehicle_is_theirs_to_keep() -> void:
	c.puppet = true
	c.hurt.shot(c.wheels[0].global_position)
	c.hurt.blast(c.global_position)
	assert_near(c.health, Offroader.HULL, 0.01)
	assert_false(c.hurt.flat.has(true))
	assert_false(c.hurt.needs_mending())


func test_the_view_falls_back_with_speed_and_comes_home() -> void:
	_drive()
	c.driver.vehicle = c
	var v := DriveView.new()
	c.linear_velocity = -c.global_basis.z * 25.0
	c.feel.share = 0.8
	for i in 120:
		v.step(c.driver, 1.0 / 60.0)
	assert_between(v.back, 0.1, 0.3, "further off")
	assert_between(v.wide, 5.0, DriveView.WIDE, "and wider")
	assert_true(v.into > 0.02, "into the turn")
	for i in 180:
		v.step(null, 1.0 / 60.0)
	assert_near(v.back, 0.0, 0.01)
	assert_near(v.wide, 0.0, 0.05)
	c.driver.vehicle = null
	Settings.set_value("ui/reduced_motion", true, false)
	c.driver.vehicle = c
	for i in 60:
		v.step(c.driver, 1.0 / 60.0)
	assert_near(v.wide, 0.0, 0.05, "none with reduced motion")
	Settings.set_value("ui/reduced_motion", false, false)
	c.driver.vehicle = null


func test_at_the_bonnet_a_vehicle_is_mended_by_hand() -> void:
	RojanSave.on = false
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	await physics_frames(20)
	var c: Offroader = rj.rides.cars[0]
	await rj.chunks.build_all_now(c.global_position)
	rj.player.teleport_to(c.global_transform * Vector3(0.0, 0.4, -(c.def().body as Vector3).z * 0.5 - 1.2))
	await physics_frames(20)
	assert_false(rj.rides.mend.enabled, "a sound one needs nothing")
	c.hurt.burst(1)
	c.health = Offroader.HULL * 0.5
	await physics_frames(40)
	assert_true(rj.rides.mend.enabled)
	assert_eq(rj.rides.mend.prompt, "Change the tyre")
	await rj.rides._mend()
	assert_false(c.hurt.flat.has(true), "a new tyre")
	assert_true(rj.rides.mend.prompt.begins_with("Mend ("), "then the rest")
	await rj.rides._mend()
	assert_true(c.health > Offroader.HULL * 0.5, "%.0f" % c.health)
	assert_true(rj.player.input_enabled and rj.player.hold_mode == "", "the hands are free")
	rj.queue_free()
	await frames(2)
	RojanSave.on = true
