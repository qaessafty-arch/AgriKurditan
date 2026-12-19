extends TestCase
## The first three creatures (Creature): each loads its licensed rigged
## model with every clip it asks for; the wolf wanders, chases, lunges and
## bites, leaves paw prints on soft ground, parts the grass, wades with a
## splash and a wake, and will not walk into deep water; the eagle holds
## its altitude, dives on its prey and strikes, and flattens the grass when
## it flies low; the piranha never leaves its water, chases and bites a
## swimmer, leaps clear and hits the water hard; and they all take blows,
## die (each its own way), stop being targets and clear away.

var _root: Node3D


class SandAll:
	extends RefCounted
	func ground_surface(_pos: Vector3) -> StringName:
		return &"sand"


class Prey:
	extends CharacterBody3D
	## A stand-in player: in the player group, alive, counting blows.
	var team: StringName = &"player"
	var hits := 0
	var traversal := {"swimming": false}
	func _ready() -> void:
		add_to_group(&"player")
	func is_alive() -> bool:
		return true
	func take_hit(_hit: Hit) -> bool:
		hits += 1
		return true


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()
	_root = Node3D.new()
	add_child(_root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(120, 1, 120)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_root.add_child(body)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _flat(_x: float, _z: float) -> float:
	return 0.0


func _make(sp: String, at: Vector3) -> Creature:
	var c := Creature.make(sp)
	c.ground_at = _flat
	c.home = at
	_root.add_child(c)
	c.global_position = at
	return c


func _prey(at: Vector3) -> Prey:
	var p := Prey.new()
	_root.add_child(p)
	p.global_position = at
	return p


func test_each_species_has_a_rigged_model_and_its_clips() -> void:
	for sp: String in Creature.SPECIES:
		var c := _make(sp, Vector3(0, 2, 0))
		assert_true(c.model != null, "%s has a model" % sp)
		assert_true(c.model.find_children("*", "Skeleton3D", true, false).size() == 1, "%s is rigged" % sp)
		assert_true(c.anim != null, "%s has its clips" % sp)
		var anims: Dictionary = c.def.anims
		for k: String in anims:
			assert_true(c.has_clip(k), "%s: clip '%s' (%s) is in the model" % [sp, k, anims[k]])
		assert_true(c.is_in_group(PlayerCombat.COMBATANT_GROUP), "%s can be fought" % sp)
		c.queue_free()
	await frames(2)


func test_wolf_chases_and_bites() -> void:
	var w := _make("ash_wolf", Vector3(0, 0.1, 0))
	await physics_frames(10)
	var p := _prey(Vector3(8, 0.1, 0))
	var near := false
	for i in 300:
		await physics_frames(1)
		if w.anim_key == "run":
			near = true
		if p.hits > 0:
			break
	assert_true(near, "it gallops at its prey")
	assert_true(p.hits > 0, "and bites (%d)" % p.hits)
	assert_true(w.global_position.distance_to(p.global_position) < 3.0, "up close")


func test_wolf_prints_grass_and_water() -> void:
	Reactions.surface_source = SandAll.new()
	var w := _make("ash_wolf", Vector3(-6, 0.1, 0))
	await physics_frames(5)
	assert_true(w.is_in_group(Reactions.GROUP), "it parts the grass")
	assert_near(w.bend_radius(), float(Creature.SPECIES.ash_wolf.bend), 0.001, "with its own radius")
	w._wander_to = Vector3(6, 0, 0)
	w._wander_t = 99.0
	w.state = Creature.State.WANDER
	await physics_frames(200)
	assert_true(w.prints_made >= 4, "walking on sand leaves paw prints (%d)" % w.prints_made)
	# a shallow pool: it wades in with a splash and a wake
	var pool := WaterVolume.make(Vector3(0, 0.2, 8), Vector3(8, 0.8, 6))
	_root.add_child(pool)
	await physics_frames(2)
	w.global_position = Vector3(0, 0.1, 3.5)
	w.velocity = Vector3(0, 0, 3.0)
	w._wander_to = Vector3(0, 0, 9)
	w._wander_t = 99.0
	await physics_frames(120)
	assert_true(w.splashes_made >= 1, "it splashes into the shallows (%d)" % w.splashes_made)
	assert_true(w.wakes_made >= 1, "and leaves a wake wading (%d)" % w.wakes_made)
	Reactions.surface_source = null


func test_wolf_will_not_walk_into_deep_water() -> void:
	var deep := WaterVolume.make(Vector3(0, -1.0, 10), Vector3(10, 4.0, 8))   # surface at y 1
	_root.add_child(deep)
	var w := _make("ash_wolf", Vector3(0, 0.1, 2))
	await physics_frames(5)
	w._wander_to = Vector3(0, 0, 12)
	w._wander_t = 99.0
	await physics_frames(180)
	assert_true(w.global_position.z < 6.5, "it stops at the edge (z %.2f)" % w.global_position.z)


func test_eagle_circles_dives_and_strikes() -> void:
	var e := _make("storm_eagle", Vector3(0, 13, 0))
	e.home = Vector3.ZERO
	await physics_frames(60)
	assert_true(e.global_position.y > 8.0, "it keeps to the sky (%.1f m)" % e.global_position.y)
	assert_false(e.is_in_group(Reactions.GROUP), "high up it leaves the grass alone")
	var p := _prey(Vector3(6, 0.1, 6))
	var low := false
	var blasts := false
	for i in 600:
		await physics_frames(1)
		if e.global_position.y < 3.0:
			low = true
			if Reactions._blasts.size() > 0:
				blasts = true
		if p.hits > 0:
			break
	assert_true(low, "it dives")
	assert_true(blasts, "its downdraft flattens the grass when low")
	assert_true(p.hits > 0, "and strikes its prey")
	await physics_frames(120)
	assert_true(e.global_position.y > 3.0, "then climbs away (%.1f m)" % e.global_position.y)


func test_piranha_stays_in_water_bites_and_leaps() -> void:
	for n in _root.get_children():
		if n is StaticBody3D:
			n.free()   # open water here: no ground slab through the pool
	var pool := WaterVolume.make(Vector3(0, -2.0, 0), Vector3(16, 4.0, 16))   # surface 0, bed -4
	_root.add_child(pool)
	var deep_floor := func(_x: float, _z: float) -> float: return -4.0
	var f := Creature.make("reef_piranha")
	f.ground_at = deep_floor
	f.water = pool
	f.home = Vector3(0, -2, 0)
	_root.add_child(f)
	f.global_position = Vector3(0, -2, 0)
	await physics_frames(5)
	var land := _prey(Vector3(20, 0.1, 0))   # on land: out of reach
	var top := -INF
	for i in 240:
		await physics_frames(1)
		top = maxf(top, f.global_position.y)
	assert_true(top < -0.1, "it never leaves the water on its own (top %.2f)" % top)
	assert_eq(land.hits, 0, "and leaves people on land alone")
	land.queue_free()
	var swimmer := _prey(Vector3(3, -0.9, 0))
	swimmer.traversal.swimming = true
	for i in 300:
		await physics_frames(1)
		if swimmer.hits > 0:
			break
	assert_true(swimmer.hits > 0, "it bites a swimmer (%d)" % swimmer.hits)
	var s0 := f.splashes_made
	f.global_position.y = -0.4
	f.leap()
	var out := false
	for i in 120:
		await physics_frames(1)
		if f.global_position.y > 0.3:
			out = true
		if not f.is_leaping():
			break
	assert_true(out, "it leaps clear of the water")
	assert_true(f.splashes_made > s0, "and hits the water hard coming back (%d)" % (f.splashes_made - s0))


func test_creatures_take_blows_and_die_their_own_way() -> void:
	var src := _prey(Vector3(30, 0.1, 30))
	for sp: String in ["ash_wolf", "storm_eagle"]:
		var c := _make(sp, Vector3(0, 0.1 if sp == "ash_wolf" else 6.0, 0))
		await physics_frames(5)
		var dead := [false]
		c.died.connect(func(_x: Creature) -> void: dead[0] = true)
		assert_true(c.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, src)), "%s takes a blow" % sp)
		assert_true(c.health < c.max_health and c.is_alive(), "and is hurt, not dead")
		c.take_hit(Hit.make(500.0, Hit.Kind.HEAVY, src))
		assert_true(dead[0], "%s dies" % sp)
		assert_false(c.is_in_group(PlayerCombat.COMBATANT_GROUP), "and is no longer a target")
		assert_false(c.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, src)), "the dead take no more blows")
		var y0 := c.global_position.y
		await physics_frames(60)
		if sp == "storm_eagle":
			assert_true(c.global_position.y < y0 - 1.0, "the eagle tumbles out of the sky (%.1f -> %.1f)" % [y0, c.global_position.y])
		else:
			assert_eq(c.anim_key, "death", "the wolf plays its death")
	await get_tree().create_timer(7.5).timeout
	assert_eq(get_tree().get_nodes_in_group(Creature.GROUP).size(), 0, "the bodies clear away")


func test_far_creatures_sleep() -> void:
	var cam := Camera3D.new()
	_root.add_child(cam)
	cam.current = true
	var w := _make("ash_wolf", Vector3(0, 0.1, 200))
	await physics_frames(45)
	assert_true(w.asleep, "far from the camera it sleeps")
	assert_false(w.anim.active, "its clips stop")
	assert_false(w.model.visible, "and it is not drawn")
	w.global_position = Vector3(0, 0.1, 10)
	await physics_frames(45)
	assert_false(w.asleep, "it wakes when the camera comes near")
	assert_true(w.anim.active and w.model.visible, "and moves again")
