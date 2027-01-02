extends TestCase
## On the running map: coming to a place brings the card and its button, the
## drone tour tells of it and gives the game back (F143).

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


## The card waits its turn behind what else is being said.
func _until_asked() -> void:
	for i in 900:
		if rj.guide.asked != "":
			return
		await physics_frames(1)


func _far() -> Vector2:
	for i in 4000:
		var p := Vector2.from_angle(i * 2.4) * (60.0 + i * 0.5)
		if PlaceGuide.at(p) == "" and rj.terrain.normal(p.x, p.y).y > 0.96 and rj.terrain.river_distance(p) > 30.0:
			return p
	return Vector2.INF


func test_a_place_offers_itself_and_the_drone_shows_it() -> void:
	var g := rj.guide
	await _stand(_far())
	assert_false(g.card.visible, "nothing to ask in the open land")
	await _stand((RojanTerrain.PLACES.hunting_lodge.at as Vector2) + Vector2(5, 5))
	await _until_asked()
	assert_true(g.card.visible, "the card is up")
	assert_true(rj.hud.middle_free(), "and nothing else is being said")
	assert_true(g.card.size.y < 126.0, "a small card, not a wall: %s" % g.card.size)
	assert_eq(g.asked, "hunting_lodge")
	assert_true(g.card._do.text.contains("lodge"), "with what can be done here")
	assert_true(Rect2(Vector2.ZERO, g.card.get_viewport_rect().size).encloses(g.card.get_global_rect()), "whole on the screen")
	var stood := rj.player.global_position
	g.card.yes.pressed.emit()
	await frames(3)
	assert_true(rj.film.playing and not rj.hud.visible, "the drone is up")
	assert_false(g.card.is_visible_in_tree())
	var high := 0.0
	for i in 4000:
		if not rj.film.playing:
			break
		await frames(1)
		var c := rj.film._cam.camera
		if c.current:
			high = maxf(high, c.global_position.y - rj.terrain.height(c.global_position.x, c.global_position.z))
	assert_false(rj.film.playing, "it ends by itself")
	assert_true(high > 15.0, "seen from %.0f m up" % high)
	assert_eq(rj.film.shown.slice(-3).size(), 3, "three things are told")
	assert_true(rj.hud.visible and rj.player.input_enabled and rj.player.global_position.distance_to(stood) < 1.5, "the game is given back")
	assert_true(rj.atlas.seen.is_told("hunting_lodge"))
	await _stand(_far())
	await _stand((RojanTerrain.PLACES.hunting_lodge.at as Vector2) + Vector2(5, 5))
	assert_false(g.card.visible, "not asked again of a place that was shown")
	assert_eq(g.refusal("hunting_lodge"), "", "but the map can show it again")
	assert_true(g.refusal("militia_stronghold") != "", "not a place never seen")


func test_the_card_goes_away() -> void:
	var g := rj.guide
	await _stand((RojanTerrain.PLACES.north_hamlet.at as Vector2) + Vector2(6, 6))
	await _until_asked()
	assert_eq(g.asked, "north_hamlet")
	g.card.no.pressed.emit()
	await physics_frames(45)
	assert_false(g.card.visible, "closed, it stays closed")
	assert_false(rj.atlas.seen.is_told("north_hamlet"))
	await _stand(_far())
	await _stand((RojanTerrain.PLACES.north_hamlet.at as Vector2) + Vector2(6, 6))
	await _until_asked()
	assert_true(g.card.visible, "on the next visit it asks again")
	rj.player.firearm.scoped = true
	await physics_frames(3)
	assert_false(g.card.visible, "never before the eye along the gun")
	await physics_frames(60)
	assert_eq(g.asked, "", "nor does it come back while one aims")
	rj.player.firearm.scoped = false
	await _until_asked()
	assert_eq(g.asked, "north_hamlet", "but it was not answered: it asks when the gun is down")
	await _stand(_far())
	assert_false(g.card.visible, "walking away puts it down")


func test_a_wound_ends_the_tour() -> void:
	await _stand((RojanTerrain.PLACES.north_hamlet.at as Vector2) + Vector2(6, 6))
	rj.guide.show_place("north_hamlet")
	await frames(30)
	assert_true(rj.film.playing)
	var h := Hit.new()
	rj.player.combat.hurt.emit(h)
	for i in 90:
		if not rj.film.playing:
			break
		await frames(1)
	assert_false(rj.film.playing, "nobody watches a film while being shot at")
	assert_true(rj.hud.visible and rj.player.input_enabled)


## A fighter who fell and was cleared away must not hide the ones still there.
func test_the_fallen_do_not_hide_the_living() -> void:
	await _stand(_far())
	var had: Array[RojanSoldier] = rj.forces.soldiers.duplicate()
	var foe := rj.forces._man({"side": "militia", "role": "rifleman", "level": "regular", "at": rj.player.global_position + Vector3(10, 0, 0), "look": Vector3.FORWARD, "seed": 1, "place": "", "squad": 1, "patrol": [] as Array[Vector3]})
	foe.set_physics_process(false)
	foe.state = RojanSoldier.State.FIGHT
	var gone := RojanSoldier.new()
	var both: Array[RojanSoldier] = [gone, foe]
	rj.forces.soldiers = both
	gone.free()
	var seen := rj.guide.hunted()
	var camp := RojanBase.new()
	camp.rojan = rj
	var near := camp._foes_near()
	camp.free()
	rj.forces.soldiers = had
	foe.queue_free()
	assert_true(seen, "the living one is seen")
	assert_true(near, "and there is no sleep at the camp")
