extends TestCase
## Taking the herd out (F112): out of the gate, after whoever leads, feeding
## on fresh grass, in again; what it gives and when a young one is born; what
## an old save and a wrong one say.

const R := preload("res://world/rojan/homestead/homestead_rules.gd")

var rj: Rojan
var land: Homestead


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
		await frames(2)
	RojanSave.on = true


func test_the_rules_of_a_grazing_day() -> void:
	assert_eq(R.tended({"sheep": 3, "goat": 2}, true), {"wool": 6, "milk": 4}, "twice as much")
	assert_eq(R.young({"sheep": 0, "goat": 2}, 3, 6), "goat")
	assert_eq(R.young({"sheep": 3, "goat": 0}, 3, 6), "sheep")
	assert_eq(R.young({"sheep": 3, "goat": 2}, 3, 6), "goat", "of whichever there are fewer")
	assert_eq(R.young({"sheep": 1, "goat": 1}, 3, 6), "", "it takes two")
	assert_eq(R.young({"sheep": 0, "goat": 6}, 3, 6), "", "no room")
	assert_eq(R.young({"sheep": 0, "goat": 4}, 2, 6), "", "not yet")


func test_a_save_from_before_and_a_wrong_one() -> void:
	var old := R.empty()
	old.erase("grazed")
	old.erase("days")
	var d: Dictionary = R.parse(old)
	assert_eq([d.grazed, d.days], [0, 0])
	for bad: Array in [["grazed", -1], ["grazed", "x"], ["days", 9], ["days", NAN]]:
		var v := R.empty()
		v[bad[0]] = bad[1]
		assert_eq(R.parse(v), null, str(bad))
	assert_true(HomesteadActs.clean("graze", []) is Array)
	assert_eq(HomesteadActs.clean("graze", [3]), null)


func test_out_to_the_grass_and_home() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	land = rj.land
	land.claim()
	await _stand(R.AT)
	var no := ""
	for i in 160:
		no = land.place("fold", R.AT + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.9, 0.0)
		if no == "":
			break
	assert_eq(no, "")
	land.things[0].done = int(R.BUILDS.fold.work)
	land.show_thing(0)
	var g := land.herd.grazing
	assert_true(g.lead_out(land.things[0]) != "", "nothing to lead")
	land.stock = {"sheep": 1, "goat": 3}
	land.herd.refresh()
	assert_eq(g.lead_out(land.things[0]), "")
	assert_eq(land.chores.prompt(land.things[0]), "Bring them in")
	# away from the fold, on good grass
	var gate := HomesteadGrazing.gate(land.things[0], 2.0)
	var to := Vector2.INF
	for i in 400:
		var p := gate + Vector2.from_angle(i * 2.4) * (30.0 + i * 0.12)
		if g.grass(p) > 0.8 and land.things.all(func(t: Dictionary) -> bool: return p.distance_to(t.at) > 24.0):
			to = p
			break
	assert_true(to != Vector2.INF, "there is grass near the land")
	var step := 0
	var here := gate
	while here.distance_to(to) > 0.5 and step < 400:
		step += 1
		here = here.move_toward(to, 0.6)
		rj.player.global_position = rj.terrain.ground(here) + Vector3.UP * 0.1
		rj.player.facing = Vector3(to.x - here.x, 0, to.y - here.y).normalized()
		await physics_frames(12)
	await physics_frames(420)
	for a in land.herd.beasts:
		assert_true((a.w as Vector2).distance_to(here) < 14.0, "it came along (%.1f m off)" % (a.w as Vector2).distance_to(here))
		for o in land.herd.beasts:
			assert_true(is_same(a, o) or (a.w as Vector2).distance_to(o.w) > 0.4, "not one in another")
	g.turn_out()
	await physics_frames(600)
	assert_true(g.fed > 0.02, "they feed (%.2f)" % g.fed)
	assert_true(land.herd.beasts.any(func(a: Dictionary) -> bool: return (a.body as HerdBody).mood == HerdBody.Mood.GRAZE))
	assert_true(land.herd.beasts.any(func(a: Dictionary) -> bool: return (a.body as Node).find_child("Bell", true, false) != null) or land.herd.beasts.all(func(a: Dictionary) -> bool: return not a.bell), "bells")
	# home, full
	g.fed = 1.0
	land.days = 2
	g.gather()
	for a in land.herd.beasts:       # the way back is the way out
		a.w = HomesteadGrazing.gate(land.things[0], 3.0) + (a.slot as Vector2) * 0.3
	rj.player.global_position = rj.terrain.ground(gate) + Vector3.UP * 0.1
	await physics_frames(5)
	assert_true(g.by_gate(gate))
	g.go_in()
	for i in 100:
		await physics_frames(20)
		if not g.out:
			break
	assert_false(g.out, "in the fold")
	assert_eq(land.grazed, int(Campaign.world.day))
	assert_eq(land.stock, {"sheep": 1, "goat": 4}, "and a kid was born")
	assert_eq(land.days, 0)
	assert_eq(land.acts.refusal("graze", []), "They have grazed today")
	land.goods.greens = 0
	var milk: int = land.goods.milk
	assert_true(land.act("tend"), "no fodder is needed")
	assert_eq(land.goods.milk, milk + 8, "twice as much milk")
	# left far behind they go home
	g.lead_out(land.things[0])
	rj.player.global_position += Vector3(400, 0, 0)
	await physics_frames(3)
	assert_false(g.out)


func _stand(p: Vector2) -> void:
	await rj.chunks.build_all_now(rj.terrain.ground(p))
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.15)
	await physics_frames(12)
