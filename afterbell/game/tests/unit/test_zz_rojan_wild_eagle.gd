extends TestCase
## The giant eagle on the running map: wild at first, and won with game and
## patience (F117).

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanSave.resume = false
	RojanFilm.on = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	await physics_frames(10)
	for s: RojanSoldier in rj.forces.soldiers:
		s.set_physics_process(false)


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	Settings.set_value("ui/reduced_motion", false, false)
	await frames(3)


func _stand(p: Vector2) -> void:
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.1)
	rj.player.velocity = Vector3.ZERO
	await physics_frames(45)


func test_the_eagle_is_won_with_patience() -> void:
	var w := rj.rides.wild
	var e := rj.rides.eagle
	var lodge: Vector2 = RojanTerrain.PLACES.hunting_lodge.at
	assert_true(e.wild and w.perches.size() >= 3, "%d places of its own" % w.perches.size())
	for p: Vector3 in w.perches:
		assert_between(Vector2(p.x, p.z).distance_to(lodge), 140.0, 430.0, "in the hunting country")
		assert_eq(e.unfit(p), "")
		assert_eq(rj.trees.trees_near(Vector2(p.x, p.z), 20.0).size(), 0, "in a glade")
	assert_false(e.can_mount(rj.player), "it carries nobody")
	assert_false(e.call_to(rj.player), "and hears no whistle")
	assert_false(rj.atlas.marks.all.has("ride_eagle") and rj.atlas.marks.all.ride_eagle.name == "Eagle", "nor is it on the map as ours")
	# come too near upright, and it is gone
	var by := func(d: float) -> Vector2: return Vector2(e.global_position.x, e.global_position.z) + Vector2.from_angle(1.1) * d
	await _stand(by.call(9.0))
	assert_eq(w.state, "away", "it flew off")
	for i in 3600:
		if w.state == "rest":
			break
		await physics_frames(1)
	assert_eq(w.state, "rest", "to another of its places")
	assert_true(e.global_position.distance_to(w.perches[w.at_perch]) < 60.0)
	# meals, laid down from further off
	await _stand(by.call(24.0))
	assert_false(w.offer.enabled, "nothing to give")
	var had: float = w.trust.trust
	for meal in 3:
		rj.wildlife.carried["stag"] = 1
		w.trust.full_until = 0.0
		await _stand(by.call(24.0))
		assert_true(w.offer.enabled and w.offer.prompt.contains("stag"), "meal %d: %s, %s" % [meal, w.state, e.phase])
		w.offer.interacted.emit(rj.player)
		assert_eq(int(rj.wildlife.carried.get("stag", 0)), 0, "the game is given away")
		assert_eq(w.state, "walk")
		var bill := INF
		for i in 3600:
			if w.state == "rest":
				break
			if w.state == "eat" and w.meat != null:
				var tip := e.skeleton.global_transform * e.pose.carried("head", Vector3(0, 2.66, 2.18))
				bill = minf(bill, tip.distance_to(w.meat.global_position))
			await physics_frames(1)
		assert_true(bill < 0.7, "the bill comes down to the meat: %.2f m" % bill)
		assert_true(w.trust.trust > had, "it ate, and trusts more")
		had = w.trust.trust
		assert_false(w.trust.hungry(w.now_h()), "full now")
	assert_true(w.trust.ready() and e.wild, "it still wants a hand")
	assert_true(not e.look.tack.visible and e.look.back.visible, "no saddle on a wild bird")
	await _stand(by.call(2.2))
	assert_eq(w.state, "rest", "and does not fly from it")
	assert_true(e.door.enabled and not e.can_mount(rj.player))
	e.door.interacted.emit(rj.player)
	assert_true(w.trust.tame and not e.wild, "won")
	await frames(20)
	assert_true(e.look.tack.visible and not e.look.back.visible, "saddled now")
	assert_true(e.can_mount(rj.player), "it can be ridden")


func test_the_save_keeps_what_it_thinks_of_us() -> void:
	var w := rj.rides.wild
	w.trust.eat("doe", w.now_h())
	var d := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_near(float(d.eagle.trust), 30.0, 0.01)
	var old := RojanSave.capture(rj)
	old.erase("eagle")
	var o := RojanSave.parse(JSON.parse_string(JSON.stringify(old)))
	assert_eq(o.eagle, {}, "a save from before opens, and the eagle is wild in it")
	w.befriend()
	RojanSave.apply(rj, o)
	assert_true(rj.rides.eagle.wild)
	w.befriend()
	var ours := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	w.trust.from_dict({})
	w.settle()
	RojanSave.apply(rj, ours)
	assert_false(rj.rides.eagle.wild, "ours stays ours")
	old["eagle"] = {"trust": 900.0, "meals": 1, "full": 0.0, "tame": true}
	assert_true(RojanSave.parse(old).is_empty(), "a broken one is refused")
