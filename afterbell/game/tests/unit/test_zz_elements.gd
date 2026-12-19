extends TestCase
## Fire and the elements (Elements): fire spreads through dry grass and
## wood and burns out to scorched ground and charred trees; the wind
## carries it; rain and water put it out with steam; it stops at water and
## bare ground; heat melts snow; cold freezes wet hollows to ice, which
## heat thaws; flames hurt; a burning blade, lightning and fire beasts
## light it.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()
	Weather.set_wetness(0.0)


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Weather.set_wetness(0.0)
	Weather.set_snow(0.0)
	Foliage.set_wind(1.0)
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _load(id: String) -> Elements:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(4)
	rg.clock_running = false
	rg.weather_override = "clear"
	rg.set_time(12.0)
	Weather.set_wetness(0.0)
	var el := rg.elements
	el.set_physics_process(false)   # the test steps it
	return el


## A dry, fuelled grass cell well away from roads and water, near `near`.
func _grass(el: Elements, near: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in el.kind.size():
		if el.kind[i] != Elements.LAND or el.fuel[i] < 0.8 or el.damp[i] > 0.0 or el.hollow[i] == 1:
			continue
		var c := el.center(i)
		# open ground all round, so the fire has room to go every way
		var open := true
		for d: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			var j := el.index(c + d)
			open = open and j >= 0 and el.kind[j] == Elements.LAND
		if open and c.distance_to(near) < best.distance_to(near):
			best = c
	return best


func _run(el: Elements, seconds: float) -> void:
	for i in int(seconds / Elements.TICK):
		el.step(Elements.TICK)


func test_fire_spreads_through_grass_and_wood_then_burns_out() -> void:
	var el := await _load("greywood")
	var at := _grass(el, Vector2(30, 30))
	assert_true(at != Vector2.INF, "found dry grass")
	assert_true(el.ignite(at, 1.0), "a flame catches in dry grass")
	_run(el, 6.0)
	var spread := el.burning_count()
	assert_true(spread > 3, "it spreads (%d cells alight)" % spread)
	_run(el, 60.0)
	assert_true(el.cells_burnt > 10, "and burns out behind (%d cells)" % el.cells_burnt)
	var i := el.index(at)
	assert_near(el.fuel[i], 0.0, 0.001, "nothing left to burn where it started")
	assert_false(el.ignite(at, 3.0), "burnt ground does not burn twice")
	var g := rg.builder.ground(at)
	assert_eq(rg.ground_surface(g), &"ash", "the ground is ash underfoot")
	assert_true(el._img.get_pixelv(Vector2i(i % el.n, i / el.n)).r > 0.9, "and black on the terrain map")


func test_burnt_trees_are_charred_and_grass_is_gone() -> void:
	var el := await _load("greywood")
	# find a cell with a tree and set it burning to the end
	var cell := -1
	for i: int in el._plants:
		for pl: Array in el._plants[i]:
			if pl[2] and el.kind[i] == Elements.LAND:
				cell = i
		if cell >= 0:
			break
	assert_true(cell >= 0, "trees are known by their cell")
	var tree: Array = (el._plants[cell] as Array).filter(func(p: Array) -> bool: return p[2])[0]
	assert_true(el.fuel[cell] > Elements.TREE_FUEL, "a tree is fuel")
	el._light_cell(cell, 1.0)
	_run(el, 40.0)
	assert_near(el.fuel[cell], 0.0, 0.001, "the tree burnt")
	var tint: Color = (tree[0] as MultiMesh).get_instance_custom_data(tree[1])
	assert_true(tint.r < 0.2 and tint.g < 0.2, "and stands black (%s)" % str(tint))


func test_wind_carries_the_fire_downwind() -> void:
	var el := await _load("oakhills")
	Foliage.set_wind(2.2)
	var at := _grass(el, Vector2(-25, 20))
	el.ignite(at, 2.0)
	_run(el, 20.0)
	var centre := Vector2.ZERO
	var count := 0.0
	for i in el.fire.size():
		if (el.fire[i] > 0.0 or el.scorch[i] > 0.9) and not el.hearths.has(i):
			centre += el.center(i)
			count += 1.0
	assert_true(count > 4.0, "it spread (%d cells)" % count)
	var drift := (centre / count - at).dot(Region.WIND_DIR.normalized())
	assert_true(drift > 1.5, "the fire ran downwind (%.1f m)" % drift)


func test_rain_and_water_put_it_out_with_steam() -> void:
	var el := await _load("greywood")
	var at := _grass(el, Vector2(-30, 20))
	el.ignite(at, 2.0)
	_run(el, 5.0)
	assert_true(el.burning_count() > 0, "burning")
	# water poured on it
	var some := el.burning.keys().filter(func(i: int) -> bool: return not el.hearths.has(i))[0] as int
	var steam0 := el.steam_puffs
	el._steam_cd = 0.0
	assert_true(el.douse(el.center(some), 2.0), "water meets fire")
	assert_eq(el.fire[some], 0.0, "and puts it out")
	assert_true(el.steam_puffs > steam0, "in a puff of steam")
	# then the rain comes
	Weather.set_wetness(1.0)
	_run(el, 4.0)
	assert_eq(el.burning_count(), 0, "rain puts the whole fire out")
	# and soaked ground will not light
	assert_false(el.ignite(_grass(el, Vector2(30, -30)), 1.0), "wet grass does not catch from a spark")


func test_fire_stops_at_water_and_bare_ground() -> void:
	var el := await _load("greywood")
	var road: Vector2 = rg.builder.paths[0][int(rg.builder.paths[0].size() / 2)]
	assert_true(rg.builder.path_distance(road) < 1.0, "on the road")
	assert_false(el.ignite(road, 3.0), "a road does not burn")
	assert_false(el.ignite(Vector2(78, 78), 3.0), "nor the sea")
	assert_true(el.hearths.size() == 1, "the waycamp has its fire")
	var h := el.hearths[0]
	_run(el, 30.0)
	assert_eq(el.burning_count(), 0, "the camp fire stays inside its ring of stones")
	assert_true(el.fire[h] > 0.0, "and burns on")


func test_heat_melts_snow_and_cold_freezes_the_wet_hollows() -> void:
	var el := await _load("whitepine")
	assert_true(el.air_temperature() < 0.0, "below freezing in the Whitepine Reach")
	# the waycamp's fire thaws the snow round its ring
	_run(el, 1.0)
	var h := el.hearths[0]
	var near := h + 3
	assert_near(el.melt[near], 1.0, 0.001, "the snow round the camp fire has melted")
	var g := rg.builder.ground(el.center(near))
	if el.kind[near] == Elements.LAND:
		assert_eq(rg.ground_surface(g), &"mud", "to mud underfoot")
	# after rain, the hollows freeze
	var hol := -1
	for i in el.hollow.size():
		if el.hollow[i] == 1 and el.kind[i] == Elements.LAND and el.center(i).distance_to(el.center(h)) > 20.0:
			hol = i
			break
	assert_true(hol >= 0, "there are hollows where water lies")
	Weather.set_wetness(0.6)
	_run(el, 8.0)
	assert_near(el.ice[hol], 1.0, 0.001, "the water in it froze")
	assert_eq(rg.ground_surface(rg.builder.ground(el.center(hol))), &"ice", "slippery underfoot")
	# fire beside it thaws it
	el._warm_round(hol, 1)
	assert_eq(el.ice[hol], 0.0, "heat thaws the ice")
	# where it is warm, nothing freezes
	rg.queue_free()
	await frames(2)
	var warm_el := await _load("greywood")
	Weather.set_wetness(0.6)
	_run(warm_el, 8.0)
	var any_ice := false
	for v: float in warm_el.ice:
		any_ice = any_ice or v > 0.0
	assert_false(any_ice, "no ice where it is warm (%.0f degrees)" % warm_el.air_temperature())


func test_flames_burn_and_water_puts_you_out() -> void:
	var el := await _load("greywood")
	var at := _grass(el, Vector2(25, -25))
	el._light_cell(el.index(at), 1.0)
	var p := rg.player
	p.global_position = rg.builder.ground(at) + Vector3.UP * 0.05
	var hp := p.stats.health
	_run(el, 1.0)
	assert_true(p.stats.health < hp, "standing in fire burns (%.1f -> %.1f)" % [hp, p.stats.health])
	assert_true(el.player_burn > 0.0, "and you are alight")
	p.traversal.swimming = true
	el.step(Elements.TICK)
	assert_eq(el.player_burn, 0.0, "water puts you out")
	p.traversal.swimming = false


func test_a_burning_blade_lightning_and_fire_beasts_light_it() -> void:
	var el := await _load("oakhills")
	var p := rg.player
	var at := _grass(el, Vector2(-30, -10))
	p.global_position = rg.builder.ground(at - Vector2(0, 1.6)) + Vector3.UP * 0.05
	p.facing = Vector3(0, 0, 1)
	p.sword.set_burning(true)
	p.combat.attacked.emit(0)
	var front := el.index(Vector2(p.global_position.x, p.global_position.z) + Vector2(0, 1.6))
	assert_true(el.fire[front] > 0.0 or el.heat[front] > 0.0, "a burning blade's swing lights the grass")
	p.sword.set_burning(false)
	var bolt := _grass(el, Vector2(30, 10))
	assert_true(Elements.ignite_at(rg.builder.ground(bolt), 3.0), "lightning sets dry grass alight")
	assert_true(str(Creature.SPECIES.ember_drake.aura.motes) == "embers", "the ember drake is a fire beast")


func test_walking_in_the_elements_are_read_a_slice_a_frame() -> void:
	var el := await _load("greywood")
	el.set_physics_process(true)
	var spread := Elements.new().setup(rg, true)
	rg.add_child(spread)
	assert_false(spread.ready_done, "not all at once")
	var frames_taken := 0
	while not spread.ready_done and frames_taken < 60:
		await physics_frames(1)
		frames_taken += 1
	assert_true(spread.ready_done, "ready after %d frames" % frames_taken)
	assert_true(frames_taken > 5, "spread over several frames")
	assert_eq(spread.kind, el.kind, "the same land as reading it at once")
	assert_eq(spread.fuel, el.fuel, "the same fuel")
	assert_true(Elements.current == spread, "the newest land's elements answer")
	spread.queue_free()


func test_lava_burns_lights_and_water_crusts_it_in_steam() -> void:
	var el := await _load("ash")
	assert_true(el.lava.size() > 3, "Ash has its lava fissure (%d cells)" % el.lava.size())
	assert_true(rg.builder.root.find_child("LavaPool_0", true, false) != null, "drawn where it lies")
	var c: Vector2 = (RegionData.region("ash").lava[0][0] as Vector2)
	assert_true(el.molten_at(c), "molten at the centre")
	# it lights what lies beside it
	var x := el.index(c)
	var edge := -1
	for j in range(x, x + 6):
		if el.kind[j] == Elements.LAND:
			edge = j
			break
	assert_true(edge >= 0, "there is ground at its edge")
	el.fuel[edge] = 1.0
	el.scorch[edge] = 0.0
	_run(el, 3.0)
	assert_true(el.fire[edge] > 0.0 or el.scorch[edge] > 0.9, "lava sets the dry ground beside it alight")
	# wading in burns hard
	var p := rg.player
	p.global_position = rg.builder.ground(c) + Vector3.UP * 0.1
	var hp := p.stats.health
	_run(el, 0.5)
	assert_true(hp - p.stats.health > 10.0, "molten rock burns (%.1f lost)" % (hp - p.stats.health))
	# water on it: steam, and a crust you can stand on
	p.stats.health = p.stats.max_health
	var steam0 := el.steam_puffs
	assert_true(el.douse(c, 4.0), "water meets lava")
	assert_true(el.steam_puffs > steam0, "in a burst of steam")
	assert_false(el.molten_at(c), "and crusts it over")
	el.player_burn = 0.0
	hp = p.stats.health
	_run(el, 1.0)
	assert_near(p.stats.health, hp, 0.01, "the crust is safe to stand on")
	el._upload()
	var r := float(RegionData.region("ash").lava[0][1])
	var rim := el.index(c + Vector2(r - 0.3, 0))
	assert_true(el._img.get_pixel(rim % el.n, rim / el.n).a > 0.9, "the crust reaches the drawn pool's rim")
	var glow: OmniLight3D = rg.builder.lava_glows[0]
	assert_true(glow.light_energy < 0.3, "a crusted pool barely glows (%.2f)" % glow.light_energy)
	# dry, it melts again
	_run(el, Elements.LAVA_REMELT)
	assert_true(el.molten_at(c), "the crust remelts in the dry")
	el._upload()
	assert_true(glow.light_energy > 1.0, "and glows again (%.2f)" % glow.light_energy)
	# rain crusts it too, hissing
	steam0 = el.steam_puffs
	Weather.set_wetness(1.0)
	for i in 40:
		el._steam_cd = 0.0
		el.step(Elements.TICK)
	assert_false(el.molten_at(c), "rain crusts it")
	assert_true(el.steam_puffs > steam0, "hissing as it does")
	assert_true(el._img.get_pixelv(Vector2i(x % el.n, x / el.n)).a > 0.9, "the crust shows on the lava")


## Co-op: what the host sends rebuilds its fire on a fresh copy of the land.
func test_coop_the_hosts_fire_arrives_whole_on_a_fresh_land() -> void:
	var el := await _load("greywood")
	el.net_delta()    # the first one carries the hearth
	assert_true(el.net_delta().is_empty(), "nothing changed: nothing sent")
	var at := _grass(el, Vector2(30, 30))
	assert_true(el.ignite(at, 1.0), "the host lights a fire")
	_run(el, 25.0)
	assert_true(el.cells_burnt > 0 and el.burning.size() > 1, "some has burnt out, some still burns")
	var d := el.net_delta()
	assert_false(d.is_empty(), "a delta goes out")
	assert_true(el.net_delta().is_empty(), "and only once")
	var full := el.net_full()
	assert_true(int(full[1]) < el.n * (el.n * 4 + 2), "only the changed rows travel (%d bytes raw, %d zstd)" % [int(full[1]), (full[0] as PackedByteArray).size()])
	var scorch := el.scorch.duplicate()
	var fires := {}
	for i: int in el.burning:
		fires[i] = el.fire[i]
	var burnt := el.cells_burnt
	# the client: the same land, freshly built
	rg.queue_free()
	await frames(2)
	var cl := await _load("greywood")
	assert_eq(cl.cells_burnt, 0, "a fresh land has burnt nothing")
	cl.net_apply("hushwood", full[0], full[1], full[2])
	assert_eq(cl.burning.size(), 1, "a packet for another land is ignored (only the hearth burns)")
	cl.net_apply("greywood", full[0], full[1], full[2])
	var same := 0
	for i in scorch.size():
		if absf(cl.scorch[i] - scorch[i]) <= 1.0 / 255.0 + 0.0001:
			same += 1
	assert_eq(same, scorch.size(), "the scorched ground matches the host's")
	assert_eq(cl.burning.size(), fires.size(), "the same cells burn")
	var close := 0
	for i: int in fires:
		if cl.burning.has(i) and absf(cl.fire[i] - fires[i]) < 0.01:
			close += 1
	assert_eq(close, fires.size(), "at the same strength")
	assert_eq(cl.cells_burnt, burnt, "the burnt-out cells char their plants here too")
	# a malformed packet changes nothing
	cl.net_apply("greywood", PackedByteArray([1, 2, 3]), 999999, PackedByteArray([1]))
	assert_eq(cl.burning.size(), fires.size(), "a malformed packet is dropped")
	# put out on the host: steam here, and the cell no longer burns
	var steam0 := cl.steam_puffs
	var empty := cl._net_pack(PackedByteArray(), PackedByteArray())
	cl._steam_cd = 0.0
	cl.net_apply("greywood", empty[0], empty[1], empty[2])
	assert_eq(cl.burning.size(), 0, "nothing listed: nothing burns")
	assert_true(cl.steam_puffs > steam0, "the fires the host put out hiss here")
