extends TestCase
## Rojan, Stage 3 (docs/ROJAN.md): the herds, hares and wolf packs graze
## away from the soldiers' places; a deer sees a standing hunter further
## than a crouching one; a gunshot sends a herd running; the rifle hits a
## hare through the scope and a near miss does not; a wounded animal
## bleeds a trail and drops; a carcass is taken and handed in at the lodge
## (the story save untouched); a wolf bites a hunter close by; far animals
## sleep.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)


## The player on open ground at `p` (the river crossing by default).
## Open meadow near the crossing with a clear view out to 112 m north. It
## was (120, 260) until the river's bed was carved: that point is on the
## river's line, now the bottom of its channel, where the bank hides a
## deer 70 m off.
func _open_ground(p := Vector2(50.0, 350.0)) -> Vector3:
	var g := rj.terrain.ground(p)
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	rj.player.last_safe_position = g + Vector3.UP * 0.2
	await physics_frames(10)
	return rj.player.global_position


func _animal(sp: String, at2: Vector2, herd := "") -> RojanAnimal:
	var a := RojanAnimal.new().setup(sp, rj.terrain.ground(at2), 777 + rj.wildlife.animals.size(), herd)
	rj.wildlife.add_child(a)
	a.taken.connect(rj.wildlife._on_taken)
	rj.wildlife.animals.append(a)
	return a


func test_the_wildlife_grazes_away_from_the_soldiers() -> void:
	await _load()
	var w := rj.wildlife
	assert_eq(w.alive("stag"), RojanWildlife.HERDS + RojanWildlife.BEYOND[0], "a stag leads each herd")
	assert_eq(w.alive("doe"), (RojanWildlife.HERDS + RojanWildlife.BEYOND[0]) * 3, "three does to a herd")
	assert_eq(w.alive("hare"), RojanWildlife.HARES + RojanWildlife.BEYOND[1], "hares on the open ground")
	assert_eq(w.alive("wolf"), (RojanWildlife.PACKS + RojanWildlife.BEYOND[2]) * 3, "packs of three")
	assert_eq(w.eagles.size(), RojanWildlife.EAGLES, "eagles overhead")
	for a in w.animals:
		var p := Vector2(a.global_position.x, a.global_position.z)
		assert_near(a.global_position.y, rj.terrain.height(p.x, p.y), 0.05, "%s stands on the ground" % a.name)
		for id: String in RojanForces.SQUADS:
			assert_true(RojanForces.BEATS.has(id) or p.distance_to(RojanForces.place_of(id).at) > 150.0, "%s grazes away from %s" % [a.name, id])
	var near := 0
	for a in w.animals:
		if Vector2(a.global_position.x, a.global_position.z).distance_to(RojanTerrain.PLACES.hunting_lodge.at) < RojanWildlife.NEAR_LODGE + 20.0:
			near += 1
	assert_true(near >= 12, "game close enough to the lodge to hunt (%d)" % near)


func test_a_deer_sees_a_standing_hunter_further_than_a_crouching_one() -> void:
	await _load()
	var p := await _open_ground()
	var d := _animal("doe", Vector2(p.x, p.z - 70.0))
	d.set_physics_process(false)
	await frames(2)
	rj.player.crouching = false
	WildAir.hour = 12.0
	WildAir.weather = "clear"     # by night or in mist it is nearer (test_hunting_rules)
	assert_true(d.sees(rj.player), "a hunter standing 70 m off is seen")
	rj.player.crouching = true
	assert_false(d.sees(rj.player), "crouching, the same hunter is not")
	d.global_position = rj.terrain.ground(Vector2(p.x, p.z - 35.0))
	assert_true(d.sees(rj.player), "but close up even a crouching hunter is")
	rj.player.crouching = false


func test_a_gunshot_sends_the_herd_running() -> void:
	await _load()
	var p := await _open_ground()
	var herd: Array[RojanAnimal] = []
	for i in 4:
		herd.append(_animal("stag" if i == 0 else "doe", Vector2(p.x + 100.0 + i * 4.0, p.z - 90.0), "test_herd"))
	await physics_frames(4)
	var start := herd[1].global_position
	rj.player.facing = Vector3.BACK
	rj.player.firearm.shoot()   # away from them
	await physics_frames(2)
	for a in herd:
		assert_eq(a.state, RojanAnimal.State.FLEE, "%s runs at the shot" % a.name)
	await physics_frames(90)
	var gone := herd[1].global_position.distance_to(start)
	assert_true(gone > 8.0, "and is well away in a second and a half (%.1f m)" % gone)
	var farther := Vector2(herd[1].global_position.x - p.x, herd[1].global_position.z - p.z).length() \
			> Vector2(start.x - p.x, start.z - p.z).length()
	assert_true(farther, "away from the shot")


func test_the_rifle_hits_a_hare_and_a_near_miss_does_not() -> void:
	await _load()
	var p := await _open_ground()
	var h := _animal("hare", Vector2(p.x + 10.0, p.z - 90.0))
	h.set_physics_process(false)
	var fw := rj.player.firearm
	fw.set_scoped(true)
	await frames(30)
	rj.rig.camera.look_at(h.aim_point() + Vector3.RIGHT * 0.45)
	fw.shoot()
	await physics_frames(30)
	assert_true(fw.landed.is_empty(), "a hand's width beside a hare is a miss")
	for i in 90:
		await physics_frames(1)   # the bolt is worked
	rj.rig.camera.look_at(h.aim_point())
	fw.shoot()
	await physics_frames(30)
	assert_eq(fw.landed.get("target"), h, "on the hare, it is hit")
	assert_false(h.is_alive(), "a rifle round drops a hare")
	assert_true(h.carcass != null and h.carcass.prompt.begins_with("Take"), "and it can be taken")
	fw.set_scoped(false)


func test_a_wounded_deer_bleeds_a_trail_and_drops() -> void:
	await _load()
	var p := await _open_ground()
	var d := _animal("doe", Vector2(p.x, p.z - 60.0))
	await physics_frames(2)
	var hit := Hit.make(20.0, Hit.Kind.LIGHT, rj.player, Vector3.ZERO, 0.0)
	hit.point = d.aim_point()
	d.take_hit(hit)
	assert_true(d.is_alive(), "a light wound does not drop it")
	assert_true(d.bleeding > 0.0, "it bleeds")
	assert_eq(d.state, RojanAnimal.State.FLEE, "and runs")
	var drops := 0
	for i in 60:
		await physics_frames(30)
		if not d.is_alive():
			break
	drops = get_tree().get_nodes_in_group(&"rojan_blood").size()
	assert_false(d.is_alive(), "it bleeds out within half a minute")
	assert_true(drops >= 5, "leaving a trail to follow (%d marks)" % drops)


func test_game_is_taken_and_handed_in_at_the_lodge() -> void:
	await _load()
	var lodge := rj.terrain.place_point(RojanWildlife.LODGE)
	await _open_ground(Vector2(lodge.x, lodge.z))
	var s := _animal("stag", Vector2(lodge.x + 3.0, lodge.z + 3.0))
	var hit := Hit.make(500.0, Hit.Kind.LIGHT, rj.player, Vector3.ZERO, 0.0)
	hit.point = s.aim_point()
	s.take_hit(hit)
	assert_false(s.is_alive(), "a heavy hit kills")
	s.carcass.use(rj.player)
	await frames(2)
	assert_eq(int(rj.wildlife.carried.get("stag", 0)), 1, "the stag is carried")
	assert_true(rj.hud.objective_label.text.contains("carrying 1 stag"), "the HUD says so")
	assert_true(rj.wildlife.lodge.prompt == "Hand in game", "the lodge takes game in")
	rj.wildlife.lodge.use(rj.player)
	await frames(2)
	assert_eq(rj.wildlife.carried_count(), 0, "nothing carried after handing in")
	assert_eq(int(rj.wildlife.delivered.get("stag", 0)), 1, "the stag is at the lodge")
	assert_true(rj.hud.objective_label.text.contains("1 handed in"), "and the HUD counts it")
	for n in ["wooden_picnic_table", "wooden_barrels_01", "wooden_crate_02", "wooden_lantern_01", "wooden_axe"]:
		assert_true(rj.wildlife.lodge_props.find_child(n, false, false) != null, "the lodge has its %s" % n)


func test_a_wolf_bites_a_hunter_close_by() -> void:
	await _load()
	var p := await _open_ground()
	var w := _animal("wolf", Vector2(p.x + 25.0, p.z))
	var hp := rj.player.stats.health
	for i in 12:
		await physics_frames(30)
		if rj.player.stats.health < hp:
			break
	assert_true(w.state == RojanAnimal.State.CHASE, "the wolf goes for the hunter")
	assert_true(rj.player.stats.health < hp, "and bites (%.1f -> %.1f)" % [hp, rj.player.stats.health])


func test_far_animals_sleep_and_near_ones_wake() -> void:
	await _load()
	await physics_frames(40)
	var f := rj.player.global_position
	var near := 0
	var far := 0
	for a in rj.wildlife.animals:
		var d := Vector2(a.global_position.x - f.x, a.global_position.z - f.z).length()
		if d > RojanWildlife.ACTIVE + 5.0:
			assert_eq(a.process_mode, Node.PROCESS_MODE_DISABLED, "%s far off sleeps" % a.name)
			far += 1
		elif d < RojanWildlife.ACTIVE - 5.0:
			near += 1
			assert_true(a.can_process(), "%s near by is awake" % a.name)
	assert_true(far > 0, "most of the wildlife sleeps while the hunter is at the base")


func test_a_gunshot_is_heard_by_soldiers_and_animals_alike() -> void:
	await _load()
	var p := await _open_ground()
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", rj.terrain.ground(Vector2(p.x, p.z - 120.0)), Vector3.FORWARD, 99)
	rj.add_child(s)
	var h := _animal("hare", Vector2(p.x - 20.0, p.z - 30.0))
	await physics_frames(2)
	assert_true(s.is_in_group(&"rojan_ears") and h.is_in_group(&"rojan_ears"), "both listen")
	rj.player.firearm.shoot()
	await physics_frames(2)
	assert_true(s.state in [RojanSoldier.State.ALERT, RojanSoldier.State.FIGHT], "the soldier comes to look")
	assert_eq(h.state, RojanAnimal.State.FLEE, "the hare runs")
