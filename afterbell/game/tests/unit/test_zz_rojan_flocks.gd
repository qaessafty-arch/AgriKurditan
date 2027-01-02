extends TestCase
## The herd animals' bodies (HerdBody) and the hamlets' flocks (RojanFlocks):
## heads reach the grass, hooves stay on the ground, a dead deer lies on it;
## flocks are in open pasture, step aside, run from a shot and come to rest.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func _body(kind: String) -> HerdBody:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var b := HerdBody.new().setup(kind, 3)
	add_child(b)
	b.set_meta("cam", cam)
	return b


func _run(b: HerdBody, seconds: float, speed := 0.0) -> void:
	for i in int(seconds * 30.0):
		b.step(1.0 / 30.0, speed, 0.0, func(_x: float, _z: float) -> float: return 0.0)


func _drop(b: HerdBody) -> void:
	(b.get_meta("cam") as Node).free()
	b.free()


func test_a_grazing_head_comes_down_to_the_grass() -> void:
	for k: String in HerdBody.KINDS:
		var b := _body(k)
		_run(b, 1.0)
		var up := b.head().y
		b.mood = HerdBody.Mood.GRAZE
		_run(b, 4.0)
		var h: float = HerdBody.KINDS[k].height
		# wolf, fox, boar and bear carry the head at the back's height and reach the ground with a long muzzle
		var low_headed := k in ["wolf", "fox", "boar", "bear"]
		var wild: bool = HerdBody.KINDS[k].get("wild", false)
		assert_true(b.head().y < h * (0.56 if low_headed else 0.45 if wild else 0.42) and b.head().y > 0.02, "%s: head from %.2f to %.2f m" % [k, up, b.head().y])
		assert_true(up > h * (0.6 if low_headed else 0.92 if wild else 0.95), "%s holds it high otherwise (%.2f)" % [k, up])
		_drop(b)


func test_hooves_stay_on_the_ground_at_a_walk() -> void:
	for k: String in HerdBody.KINDS:
		var b := _body(k)
		var pace := minf(0.9, float(HerdBody.KINDS[k].height) * 1.2)      # what is a walk for a goat is a trot for a fox
		_run(b, 2.0, pace)
		for i in 30:
			_run(b, 0.034, pace)
			var down := 0
			for j in 4:
				down += int(b.pose.planted[j])
				if b.pose.planted[j]:
					assert_true(absf(b.pose.hoofs[j].y) < 0.03, "%s: a planted hoof at %.3f" % [k, b.pose.hoofs[j].y])
			assert_true(down >= 2, "%s walks on two hooves or more" % k)
		_drop(b)


func test_the_dead_lie_on_the_ground() -> void:
	var b := _body("stag")
	b.mood = HerdBody.Mood.DEAD
	_run(b, 2.0)
	assert_true(absf(b.rotation.z) > 1.2, "on its side")
	assert_true(b.head().y < 0.6, "head down (%.2f)" % b.head().y)
	_drop(b)


func test_each_animal_is_one_draw_within_its_triangles() -> void:
	for k: String in HerdBody.KINDS:
		var b := _body(k)
		assert_eq(b.mesh.mesh.get_surface_count(), 1, k)
		var tris := (b.mesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		assert_true(tris <= 25000, "%s: %d triangles" % [k, tris])
		_drop(b)


func test_flocks_graze_beside_the_hamlets() -> void:
	Campaign.new_campaign()
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)
	var fl := rj.flocks
	assert_eq(fl.flocks.size(), RojanFlocks.KEEP.size(), "every hamlet that keeps animals has pasture")
	for f in fl.flocks:
		var p: Vector2 = f.home
		assert_true(rj.terrain.river_distance(p) > 20.0 and rj.terrain.road_distance(p) > 6.0, "%s: off the road, out of the river" % f.id)
		assert_eq(rj.terrain.place_at(p), "", "%s: outside the hamlet" % f.id)
		assert_true(p.distance_to(RojanTerrain.PLACES[f.id].at) < 150.0, "%s: beside it" % f.id)
		assert_false(f.awake, "asleep while nobody is near")
	# somebody comes, then fires
	var f: Dictionary = fl.flocks[0]
	var who := Node3D.new()
	add_child(who)
	who.global_position = rj.terrain.ground((f.at as Vector2) + Vector2(20, 0))
	rj.set_process(false)
	rj.set_physics_process(false)
	fl.focus = who
	await physics_frames(60)
	assert_true(f.awake and (f.beasts[0].body as Node3D).visible, "awake")
	var was: Vector2 = f.at
	get_tree().call_group(&"rojan_ears", &"heard_shot", who, who.global_position, 300.0)
	await physics_frames(180)
	assert_true((f.at as Vector2).distance_to(was) > 6.0, "the flock runs (%.1f m)" % (f.at as Vector2).distance_to(was))
	for a: Dictionary in f.beasts:
		var b: HerdBody = a.body
		assert_near(b.position.y, rj.terrain.height(b.position.x, b.position.z), 0.05, "on the ground")
	# one steps out of the way
	var near: HerdBody = f.beasts[0].body
	f.run = 0.0
	who.global_position = near.global_position + Vector3(0.8, 0, 0)
	await physics_frames(150)
	assert_true(near.global_position.distance_to(who.global_position) > 1.6, "it steps aside (%.2f m)" % near.global_position.distance_to(who.global_position))
	who.free()


## Resting, its body comes down to the ground and its legs fold: none goes
## through the ground.
func test_a_resting_animal_lies_on_folded_legs() -> void:
	for k: String in HerdBody.KINDS:
		var b := _body(k)
		_run(b, 1.0)
		var stood := _bone_y(b, "chest")
		b.mood = HerdBody.Mood.REST
		_run(b, 6.0)
		assert_true(_bone_y(b, "chest") < stood * 0.55, "%s: from %.2f to %.2f m" % [k, stood, _bone_y(b, "chest")])
		assert_true(_lowest(b) > -0.05, "%s: no leg in the ground (%.2f)" % [k, _lowest(b)])
		_drop(b)


func test_the_hare_sits_up_grazes_runs_and_dies() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var b := HareBody.new().setup("hare", 4)
	add_child(b)
	b.set_meta("cam", cam)
	_run(b, 1.0)
	var stood := b.head().y
	assert_between(stood, 0.2, 0.5, "as big as a hare (head at %.2f m)" % stood)
	b.mood = HerdBody.Mood.LOOK
	_run(b, 2.0)
	assert_true(b.head().y > stood + 0.04, "sits up (%.2f)" % b.head().y)
	assert_true(_lowest(b) > -0.03, "on the ground, not in it")
	b.mood = HerdBody.Mood.GRAZE
	_run(b, 2.0)
	assert_true(b.head().y < stood * 0.7, "head down (%.2f)" % b.head().y)
	b.mood = HerdBody.Mood.REST
	_run(b, 2.0)
	assert_true(_lowest(b) > -0.03, "lies on the ground")
	b.mood = HerdBody.Mood.STAND
	var low := INF
	var high := -INF
	for i in 60:
		_run(b, 0.034, 11.0)
		low = minf(low, _lowest(b))
		high = maxf(high, _lowest(b))
	assert_true(low > -0.04, "running, no foot in the ground (%.3f)" % low)
	assert_true(high > 0.03, "and it leaves the ground (%.3f)" % high)
	b.mood = HerdBody.Mood.DEAD
	_run(b, 2.0)
	assert_true(absf(b.rotation.z) > 1.2 and b.head().y < 0.2, "on its side")
	assert_eq(b.mesh.mesh.get_surface_count(), 1, "one draw")
	assert_true((b.mesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3 <= 6000)
	_drop(b)


func _bone_y(b: HerdBody, bone: String) -> float:
	return (b.skeleton.global_transform * b.skeleton.get_bone_global_pose(b.skeleton.find_bone(bone))).origin.y


func _lowest(b: HerdBody) -> float:
	var y := INF
	for i in b.skeleton.get_bone_count():
		y = minf(y, (b.skeleton.global_transform * b.skeleton.get_bone_global_pose(i)).origin.y if i > 0 else y)
	return y
