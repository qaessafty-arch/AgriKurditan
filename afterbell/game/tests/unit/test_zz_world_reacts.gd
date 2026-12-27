extends TestCase
## Plants give way and hits leave marks (F102).

var world: Node3D
var bend: GroundBend


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	bend = GroundBend.new().setup(world)
	world.add_child(bend)
	bend.set_physics_process(false)
	bend.centre(Vector2.ZERO)


func after_each() -> void:
	world.queue_free()
	await frames(2)


func test_feet_press_the_grass_and_it_rises_again() -> void:
	bend.press(Vector2(3, 4), 0.5, Vector2(1, 0), GroundBend.FOOT)
	assert_true(bend.stamps_here(Vector2(3, 4)) > 0.5, "pressed under the foot")
	assert_near(bend.stamps_here(Vector2(6, 4)), 0.0, 0.001, "not three metres off")
	for i in 320:
		bend.settle(GroundBend.EVERY)
	assert_near(bend.stamps_here(Vector2(3, 4)), 0.0, 0.01, "up again after some twenty seconds")


func test_a_wheel_presses_harder_and_longer() -> void:
	bend.press(Vector2(3, 4), 0.5, Vector2.ZERO, GroundBend.FOOT)
	GroundBend.roll(Vector3(-3, 0, 4), Vector3(0, 0, 1), 0.5)
	for i in 160:
		bend.settle(GroundBend.EVERY)
	assert_true(bend.stamps_here(Vector2(-3, 4)) > GroundBend.HEAVY - 0.05, "the track is still down")
	for i in 1400:
		bend.settle(GroundBend.EVERY)
	assert_near(bend.stamps_here(Vector2(-3, 4)), 0.0, 0.01, "and gone in the end")


func test_the_map_follows_and_new_ground_stands_upright() -> void:
	bend.press(Vector2(0, 0), 0.5, Vector2.ZERO, 1.0)
	bend.centre(Vector2(10, 0))
	assert_true(bend.stamps_here(Vector2(0, 0)) > 0.9, "what was pressed stays so")
	bend.centre(Vector2(GroundBend.REACH * 2.0, 0))
	assert_near(bend.stamps_here(Vector2(GroundBend.REACH * 2.0, 0)), 0.0, 0.001, "the far side of the map is not the near one")
	bend.centre(Vector2(900, -700))
	assert_near(bend.stamps_here(Vector2(900, -700)), 0.0, 0.001, "nor after a great leap")
	bend.press(Vector2(5000, 5000), 1.0, Vector2.ZERO, 1.0)
	assert_near(bend.stamps_here(Vector2(5000, 5000)), 0.0, 0.001, "far ground is let be")


func test_a_blast_lays_the_grass_and_burns_the_ground() -> void:
	GroundBend.blow(Vector3(2, 0, 2), 14.0)
	assert_true(bend.stamps_here(Vector2(2, 2)) > 0.9, "flat in the middle")
	assert_near(bend._jolt.w, 1.0, 0.001, "the leaves shake")
	GroundBend.blow(Vector3(9, 0, 9), 3.0, 0.3)
	assert_near(bend._jolt.x, 2.0, 0.001, "a round in a trunk does not end it")
	for i in HitMarks.SCORCHES + 3:
		HitMarks.scorch(world, Vector3(i, 0, 0))
	await frames(2)
	assert_eq(world.get_children().filter(func(n: Node) -> bool: return n is Decal).size(), HitMarks.SCORCHES, "never more than a few")


func test_marks_are_one_ring_and_ride_on_a_vehicle() -> void:
	var m := HitMarks.of(world)
	assert_eq(HitMarks.of(world), m, "one for a world")
	for i in HitMarks.MOST + 5:
		assert_true(m.pit(Vector3(i, 1, 0), Vector3.LEFT, "stone"))
	assert_eq(m.multimesh.visible_instance_count, HitMarks.MOST, "the oldest make room")
	assert_false(m.pit(Vector3.ZERO, Vector3.UP, "body"), "none on people")
	assert_false(m.pit(Vector3.ZERO, Vector3.UP, "water"), "none on water")
	var car := Car.make("pickup")
	world.add_child(car)
	car.freeze = true
	car.global_position = Vector3(20, 3, 5)
	GunImpact.leave(world, Vector3(19, 3, 5), {"kind": "metal", "normal": Vector3.LEFT, "on": car})
	var on := HitMarks.of(car, HitMarks.ON_CAR)
	assert_eq(on.laid, 1, "the hole is the car's")
	assert_near(on.last.x, -1.0, 0.05, "where it struck")


func test_every_hit_has_a_look_and_a_sound() -> void:
	for k: String in GunImpact.KINDS:
		assert_true(Sfx.stream(GunImpact.KINDS[k].sound) != null, k)
	for k: String in HitMarks.LOOK:
		assert_true(GunImpact.KINDS.has(k), k)


func test_clothes_dry_under_a_roof_and_are_wet_again_outside() -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.5, 0.5, 0.5)
	WetThings.add(cloth, 0.36, 0.72)
	Weather.set_wetness(1.0)
	var wet := cloth.albedo_color.r
	assert_true(wet < 0.4, "soaked")
	for i in 60:
		WetThings.shelter(true, 1.0)
	assert_near(cloth.albedo_color.r, 0.5, 0.001, "dry indoors")
	for i in 20:
		WetThings.shelter(false, 1.0)
	assert_near(cloth.albedo_color.r, wet, 0.001, "wet again in the rain")
	Weather.set_wetness(0.0)
	assert_near(cloth.albedo_color.r, 0.5, 0.001)


func test_bushes_are_known_where_they_stand() -> void:
	RojanSave.on = false
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	await physics_frames(10)
	var all := PackedVector3Array()
	for c: Vector2i in rj.scatter.cells:
		all.append_array((rj.scatter.cells[c] as Node3D).get_meta("bushes", PackedVector3Array()))
	assert_true(all.size() > 0, "%d bushes round the start" % all.size())
	var b := all[0]
	assert_near(b.y, rj.terrain.height(b.x, b.z), 0.6, "on the ground")
	assert_true(rj.scatter.rocks_near(Vector2(b.x, b.z), 0.5, "bushes").has(b))
	rj._on_stepped(b, &"")       # walking into one breaks nothing
	rj.queue_free()
	await frames(2)
	RojanSave.on = true


func test_a_ring_on_the_water_dies_away_and_is_gone() -> void:
	var at := Node3D.new()
	add_child(at)
	WaterFx.ring(at, Vector3.ZERO, 0.2, 0.3, 0.5)
	var ring := at.get_child(0) as MeshInstance3D
	await get_tree().create_timer(0.15).timeout
	assert_true(float((ring.material_override as ShaderMaterial).get_shader_parameter("gone")) > 0.05, "fading")
	await get_tree().create_timer(0.4).timeout
	assert_eq(at.get_child_count(), 0, "gone")
	at.queue_free()
