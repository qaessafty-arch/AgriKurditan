extends TestCase
## Night lamps (RojanLamps): every lamp is seen to burn, few throw light, and
## by day they are out.

var rj: Rojan
var lamps: RojanLamps


func _start() -> void:
	Campaign.world.hour = 23.0
	Campaign.world.day = 1
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	lamps = rj.get_node("Lamps") as RojanLamps


func _wait_for(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func test_lamps_burn_at_night_and_only_the_near_ones_throw_light() -> void:
	await _start()
	var oil := lamps.spots.filter(func(s: Dictionary) -> bool: return s.kind == "oil").size()
	var huts := lamps.spots.filter(func(s: Dictionary) -> bool: return s.kind == "hut").size()
	var posts := lamps.spots.filter(func(s: Dictionary) -> bool: return s.kind == "post")
	assert_true(posts.size() >= 12, "the military yards have lamps on posts (%d)" % posts.size())
	assert_true(oil > 40, "the villages have lamps by their doors (%d)" % oil)
	assert_true(huts >= 5, "so have the military huts (%d)" % huts)
	assert_true(lamps.floods.size() >= 2, "and the posts their searchlights")
	assert_true(lamps.pool.size() <= 7, "a handful of real lights for all of them")
	for s: Dictionary in lamps.spots:
		var up := float(s.at.y) - rj.terrain.height(s.at.x, s.at.z)
		if up < 0.9 or up > 6.0:
			assert_true(false, "a lamp %.1f m over the ground at %s" % [up, s.at])
	# stand in the Old Village's square: the nearest lamps light it
	var c: Vector2 = RojanTerrain.PLACES.old_village.at
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = rj.terrain.ground(c) + Vector3.UP * 1.7
	cam.make_current()
	await _wait_for(2.0)
	for m: BaseMaterial3D in RojanLamps._mats.oil + RojanLamps._mats.hut:
		assert_true(m.emission_energy_multiplier > 1.0, "its flame is seen")
	var lit := lamps.pool.filter(func(l: OmniLight3D) -> bool: return l.visible)
	assert_true(lit.size() >= mini(3, RojanLamps.most()), "%d of %d lights are lit" % [lit.size(), lamps.pool.size()])
	for l: OmniLight3D in lit:
		assert_true(l.global_position.distance_to(cam.global_position) < RojanLamps.REACH, "by the camera")
		assert_false(l.shadow_enabled)
	var held := {}
	for i in lamps.pool.size():
		if lamps._held[i] >= 0 and lamps.pool[i].visible:
			assert_false(held.has(lamps._held[i]), "one light a lamp")
			held[lamps._held[i]] = true
	# morning: all out
	Campaign.world.hour = 11.0
	await _wait_for(2.0)
	assert_true(lamps.pool.all(func(l: OmniLight3D) -> bool: return not l.visible), "by day no lamp throws light")
	assert_true(lamps.floods.all(func(l: SpotLight3D) -> bool: return not l.visible))
	assert_true(RojanLamps._mats.oil.all(func(m: BaseMaterial3D) -> bool: return m.emission_energy_multiplier < 0.01), "nor burns")
	cam.queue_free()
	rj.queue_free()
	await frames(2)


func test_the_glow_is_for_the_night_and_the_player_may_turn_it_off() -> void:
	var look := RojanLook.new(Environment.new(), DirectionalLight3D.new())
	Settings.set_value("graphics/glow", "soft", false)
	look.step(0.1, 23.0, "clear", Vector3.ZERO, 0.0, true)
	assert_true(look.env.glow_enabled)
	assert_eq(look.env.glow_bloom, 0.0, "only what is brighter than white glows")
	assert_true(look.env.glow_hdr_threshold >= 1.0)
	look.step(0.1, 12.0, "clear", Vector3.ZERO, 0.0, true)
	assert_false(look.env.glow_enabled, "none by day")
	Settings.set_value("graphics/glow", "off", false)
	look.step(0.1, 23.0, "clear", Vector3.ZERO, 0.0, true)
	assert_false(look.env.glow_enabled)
	Settings.set_value("graphics/glow", "auto", false)
	look.sun.free()
