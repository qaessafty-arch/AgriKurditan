extends TestCase
## The player's own land on the real map (F71): taking it, marking out and
## building a house turn by turn, a farm from seed to harvest, animals in
## their fold, taking down, and all of it back from the save.

var rj: Rojan
var land: Homestead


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
	await physics_frames(20)
	land = rj.land
	await _stand(HomesteadRules.AT)


func _stand(p: Vector2) -> void:
	await rj.chunks.build_all_now(rj.terrain.ground(p))   # solid ground first
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.15)
	await physics_frames(12)


func _place(kind: String, at: Vector2, turn := 0.0) -> int:
	# there or as near as the slope lets it
	var no := ""
	for i in 120:
		no = land.place(kind, HomesteadRules.AT + at + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.8, turn)
		if no == "":
			break
	assert_eq(no, "", "%s fits" % kind)
	return land.things.size() - 1


func _finish(i: int) -> void:
	land.things[i].done = int(HomesteadRules.BUILDS[land.things[i].kind].work)
	land.show_thing(i)


func test_taking_the_land_and_building_a_house_by_hand() -> void:
	await _load()
	assert_true(land != null and not land.claimed, "the land waits, nobody's yet")
	assert_eq(land.chores.plan.prompt, "Take this land")
	land.claim()
	assert_true(land.claimed)
	# marked out ahead of the player through the planner
	land.planner.start("house")
	for i in 16:      # turning round until the slope suits
		rj.rig.yaw = i * TAU / 16.0
		await physics_frames(2)
		if land.planner.why == "":
			break
	assert_eq(land.planner.why, "", "it fits here")
	assert_eq(rj.player.interaction.current.prompt if rj.player.interaction.current else "", "Place here", "the action button sets it down")
	land.planner.put()
	assert_eq(land.things.size(), 1, "marked out")
	assert_false(land.planner.active())
	assert_eq(land.nodes[0].find_children("*", "StaticBody3D", true, false).size(), 1, "only its work table is solid yet")
	# the door looks at the player
	var t := land.things[0]
	var out := Vector2(sin(t.turn), cos(t.turn))
	var me := Vector2(rj.player.global_position.x, rj.player.global_position.z)
	assert_true(out.dot((me - (t.at as Vector2)).normalized()) > 0.9, "its front faces who built it")
	# three turns of work with real materials
	land.goods.wood = 24
	land.goods.stone = 36
	for turn in 3:
		await land.chores.use(0)
		assert_eq(int(land.things[0].done), turn + 1, "turn %d" % turn)
	assert_eq([int(land.goods.wood), int(land.goods.stone)], [0, 0], "all of its cost went in")
	assert_true(land.whole(land.things[0]))
	assert_true(rj.player.input_enabled and rj.player.hold_mode == "", "the hands are free again")
	assert_eq(land.chores.spots[0].prompt, "Rest or cook")
	# solid walls, a doorway one can walk through
	await physics_frames(2)
	var space := rj.get_world_3d().direct_space_state
	var n := land.nodes[0]
	var y := 1.0
	var size: Vector2 = HomesteadRules.BUILDS.house.size
	var wall := PhysicsRayQueryParameters3D.create(n.transform * Vector3(size.x * 0.5 + 2.0, y, 0.6), n.transform * Vector3(0, y, 0.6), 1)
	assert_false(space.intersect_ray(wall).is_empty(), "the side wall stops a ray")
	# no tree, rock or grass inside it
	assert_eq(rj.trees.trees_near(t.at, 3.0).size(), 0, "no tree in the house")
	assert_eq(rj.scatter.rocks_near(t.at, 2.5).size(), 0, "no rock in the house")


func test_materials_are_needed_and_come_from_trees_and_rocks() -> void:
	await _load()
	land.claim()
	land.goods = {"wood": 0, "stone": 0, "wheat": 0, "greens": 0, "wool": 0, "milk": 0}
	var i := _place("well", Vector2(0, -8))
	await land.chores.use(i)
	assert_eq(int(land.things[i].done), 0, "nothing is built from nothing")
	# stand by a real rock and a real tree
	for want: Array in [["stone", "Break stone"], ["wood", "Cut wood"]]:
		var at := _source(want[0])
		assert_true(at != Vector3.INF, "there is %s within reach of the land" % want[0])
		if at == Vector3.INF:
			continue
		await _stand(Vector2(at.x, at.z) + Vector2(0, 1.7))
		rj.player.facing = Vector3(0, 0, -1)
		land.chores._t = 0.0
		await frames(3)
		await physics_frames(3)
		assert_true(land.chores.source.enabled, "a button at the %s" % want[0])
		assert_eq(land.chores.source.prompt, want[1])
		var before := int(land.goods[want[0]])
		await land.chores._gather()
		assert_true(int(land.goods[want[0]]) > before, "%s gained" % want[0])
		assert_false(land.chores._fresh(at), "once a day each")


func _source(good: String) -> Vector3:
	var best := Vector3.INF
	var list := rj.scatter.rocks_near(HomesteadRules.AT, 150.0) if good == "stone" else rj.trees.trees_near(HomesteadRules.AT, 400.0)
	for s in list:
		if best == Vector3.INF or Vector2(s.x, s.z).distance_to(HomesteadRules.AT) < Vector2(best.x, best.z).distance_to(HomesteadRules.AT):
			best = s
	return best


func test_a_field_from_seed_to_harvest_and_animals_in_the_fold() -> void:
	await _load()
	land.claim()
	var f := _place("field", Vector2(-12, 0))
	var w := _place("well", Vector2(0, -10))
	var p := _place("fold", Vector2(14, 0))
	for i: int in [f, w, p]:
		_finish(i)
	assert_eq(land.chores.spots[f].prompt, "Sow")
	Campaign.world.day = 2
	Campaign.world.hour = 8.0
	land.clock = Homestead.now()
	var t := land.things[f]
	t.crop = "greens"
	land.chores.freshen()
	assert_eq(land.chores.spots[f].prompt, "Water the field")
	assert_true(rj.player.is_on_floor() and not land.busy(), "ready to work (%s, %s)" % [rj.player.hold_mode, rj.player.global_position])
	await land.chores.use(f)
	assert_true(float(t.wet) > 0.0, "watered from the well")
	Campaign.world.day = 3
	land.pass_time()
	land.show_crop(f)
	land.chores.freshen()
	assert_true(HomesteadRules.ripe(t), "greens are ripe a day later")
	assert_eq(land.chores.spots[f].prompt, "Harvest")
	var greens := int(land.goods.greens)
	await land.chores.use(f)
	assert_eq(int(land.goods.greens), greens + int(HomesteadRules.CROPS.greens.gives))
	assert_eq(t.crop, "")
	# animals
	land.stock = {"sheep": 3, "goat": 2}
	land.herd.refresh()
	assert_eq(land.herd.beasts.size(), 5)
	await physics_frames(120)
	var half := (HomesteadRules.BUILDS.fold.size as Vector2) * 0.5
	for b in land.herd.beasts:
		var q := (Vector2(b.body.position.x, b.body.position.z) - (land.things[p].at as Vector2)).rotated(float(land.things[p].turn))
		assert_true(absf(q.x) < half.x and absf(q.y) < half.y, "%s stays in the fold" % b.body.kind)
	await _tend(p)
	assert_eq([int(land.goods.wool), int(land.goods.milk)], [3, 2], "wool and milk")
	await _tend(p)
	assert_eq(int(land.goods.wool), 3, "once a day")
	assert_true(land.take_down(p) != "", "not while the animals need it")
	assert_eq(land.take_down(w), "")
	assert_eq(land.things.size(), 2)
	assert_eq(land.chores.spots.size(), 2)


## At the fold one is asked first: milk and shear, take them out, or neither.
func _tend(fold: int) -> void:
	var done := [false]
	var go := func() -> void:
		await land.chores.use(fold)
		done[0] = true
	go.call()
	for i in 900:
		if done[0]:
			return
		if rj.hud.dialogue.is_open():
			if rj.hud.dialogue.has_choices():
				rj.hud.dialogue.pick(0)
			else:
				rj.hud.dialogue.advance()
		await physics_frames(1)
	assert_true(done[0], "the work at the fold comes to an end")


func test_the_land_comes_back_from_the_save_and_page_opens() -> void:
	await _load()
	land.claim()
	for b: Array in [["clay_house", Vector2(-10, -10)], ["stable", Vector2(8, -14)], ["arbour", Vector2(0, 4)], ["wall", Vector2(12, 6)], ["yard_house", Vector2(-20, 12)], ["family_house", Vector2(20, -4)]]:
		_finish(_place(b[0], b[1]))
	var saved := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_false(saved.is_empty(), "the save is good")
	var page := HomesteadPanel.open(land)
	await frames(3)
	assert_true(get_tree().paused, "the world waits for the page")
	assert_true(page._lists[0].get_child_count() > HomesteadRules.ORDER.size(), "everything is offered")
	page.close()
	assert_false(get_tree().paused)
	rj.queue_free()
	await frames(2)
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(5)
	RojanSave.apply(rj, saved)
	assert_true(rj.land.claimed)
	assert_eq(rj.land.things.size(), 6)
	assert_eq(rj.land.things.map(func(t: Dictionary) -> String: return t.kind), ["clay_house", "stable", "arbour", "wall", "yard_house", "family_house"])
	assert_eq(rj.land.count("stable"), 1, "whole, as it was left")
	await physics_frames(3)
