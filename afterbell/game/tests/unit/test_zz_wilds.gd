extends TestCase
## The wilderness between the realms (WildLands): two wild tiles on every
## road out of Ash; each is a real land with its own ground, forest, ruins,
## beasts and camps, and roads from its waycamp to both passes; it is
## walked into like any land.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Reactions.reset()
	Weather.set_snow(0.0)
	Campaign.new_campaign()
	await frames(2)


func test_two_wild_tiles_lie_on_every_road_out_of_ash() -> void:
	for realm: String in ["frost", "echo", "greece"]:
		assert_eq(Continent.tiles_apart("ash", realm), 3, "%s is three tiles out" % realm)
	# walking the chain from Ash to the Frostmarch crosses two wild tiles
	var path := ["ash"]
	while path.back() != "frost":
		var next := ""
		for n: String in Continent.neighbours(path.back()):
			if not path.has(n) and Continent.tiles_apart(n, "frost") < Continent.tiles_apart(path.back(), "frost"):
				next = n
		assert_true(next != "", "the road goes on from %s" % path.back())
		if next == "":
			return
		path.append(next)
	assert_eq(path, ["ash", "greywood", "whitepine", "frost"], "the north road")
	for id: String in WildLands.DEFS:
		assert_true(Continent.is_wild(id), id + " is wild")
		assert_eq(Continent.neighbours(id).size(), 2, id + " has a pass on each side")


func test_wild_data_is_stable_and_complete() -> void:
	for id: String in WildLands.DEFS:
		var d := RegionData.region(id)
		assert_true(d == RegionData.region(id), "the same data every time")
		assert_eq(Continent.id_of(d), id, "found again by its data")
		assert_eq(int(d.chapter), 1, "open from the start")
		assert_true(d.npcs.is_empty(), "no villagers in the wilds")
		for need: String in ["ruin", "glade", "stones", id + "_shrine"]:
			assert_true(d.areas.has(need), "%s has its %s" % [id, need])
		assert_true(d.camps.size() >= 1, id + " has a bandit camp")
		assert_true(d.gather.size() >= 6, id + " has things to gather")
		# no named place sits on a road
		for ps: Dictionary in Continent.passes_of(id, float(d.island_radius)):
			for a: String in d.areas:
				var c: Vector2 = d.areas[a].center
				var near := Geometry2D.get_closest_point_to_segment(c, Vector2.ZERO, ps.from)
				assert_true(c.distance_to(near) >= WildLands.ROAD_CLEAR, "%s %s is off the road" % [id, a])


func test_a_wild_tile_builds_as_a_full_land() -> void:
	for id: String in ["greywood", "fading_fen"]:
		Region.region_override = id
		rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
		add_child(rg)
		await frames(4)
		assert_eq(rg.region_id, id, "loaded " + id)
		var b := rg.builder
		# forest: many trees, more than a realm's 70 on high quality
		var trees := 0
		for k: String in b.foliage_xforms:
			if k.contains("Tree") or k.contains("Pine"):
				trees += (b.foliage_xforms[k] as Array).size()
		assert_true(trees > 40, "%s is wooded (%d trees)" % [id, trees])
		# roads run from the waycamp out to both passes, on dry land
		for ps: Dictionary in b.passes:
			var from: Vector2 = ps.from
			assert_true(b.path_distance(from * 0.5) < 6.0, "%s: a road halfway to %s" % [id, ps.to])
			assert_true(b.height_at(from.x * 0.5, from.y * 0.5) > RegionBuilder.SEA_LEVEL + 0.5, "%s: on dry land" % id)
		# its beasts and its bandits are there
		await physics_frames(3)
		var beasts := 0
		for c: Node in rg.land.get_children():
			if c is Creature:
				beasts += 1
		assert_true(beasts >= 2, "%s has beasts (%d)" % [id, beasts])
		assert_true(rg.camps.size() >= 1, "%s has its camp" % id)
		assert_true(rg.nav != null, "the waycamp has a navmesh")
		rg.queue_free()
		rg = null
		await frames(2)
