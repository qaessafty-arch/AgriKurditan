extends TestCase
## The snow territory (the Frostmarch, RegionFrost): its data hangs
## together and links both ways with Ash; the ground is snow off the paths,
## ice on the frozen lake and bare shingle at the tide line; it grows pines
## and no flowers; the region lies under snow (Weather.snow) with snowfall
## and its rain turned to snow, and leaving it clears the snow; snow slows
## the player and ice takes their grip away; the frost wolves den there,
## slow in the snow, slide on ice and throw up powder; the eagle's
## downdraft lifts snow; and no piranhas live in the cold sea.

var rg: Region
var _root: Node3D


class Ground:
	extends RefCounted
	var kind := &""
	func ground_surface(_pos: Vector3) -> StringName:
		return kind


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	if is_instance_valid(_root):
		_root.queue_free()
	Region.region_override = ""
	Reactions.reset()
	Weather.set_snow(0.0)
	Campaign.new_campaign()
	await frames(2)


func _load(id := "frost") -> void:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)


func _floor() -> void:
	_root = Node3D.new()
	add_child(_root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_root.add_child(body)


func _flat(_x: float, _z: float) -> float:
	return 0.0


func test_data_is_consistent() -> void:
	var d := RegionData.region("frost")
	assert_false(d.is_empty())
	assert_true(RegionData.is_unlocked("frost"), "open as soon as Ash is")
	assert_true(DimensionStyles.has(&"frost"), "has its own sky and light")
	assert_near(float(d.snow), 1.0, 0.001, "lies under snow")
	var back := false
	for pd: Dictionary in d.portals:
		back = back or str(pd.to) == "ash"
		assert_true(d.areas.has(str(pd.area)), "portal stands in an area")
	assert_true(back, "a waystone leads back to Ash")
	var there := false
	for pd: Dictionary in RegionData.region("ash").portals:
		there = there or str(pd.to) == "frost"
	assert_true(there, "and Ash has a waystone to the Frostmarch")
	for p: Array in d.ponds:
		var inside := false
		for id: String in d.areas:
			var a: Dictionary = d.areas[id]
			inside = inside or (p[0] as Vector2).distance_to(a.center) + float(p[1]) <= float(a.radius) + 0.01
		assert_true(inside, "the frozen lake lies on an area's flattened ground")
	for g: Array in d.gather:
		assert_eq(String(Satchel.item(str(g[1])).get("kind", "")), "material", "%s gathers a material" % g[0])
	for id: String in d.npcs:
		assert_false((d.npcs[id].schedule as Array).is_empty(), "%s keeps a day" % id)
	assert_true(Creature.SPECIES.has(str(d.wildlife.wolf)), "its wolf is a species")


func test_ground_is_snow_ice_or_bare() -> void:
	var b := RegionBuilder.new(RegionData.region("frost"))
	assert_true(b.snowy())
	# open, flat, high ground: the settlement's edge
	var open := Vector2(0, 30)
	var found := false
	for i in 40:
		var p := Vector2(cos(i * 0.7), sin(i * 0.7)) * (20.0 + i * 0.6)
		var g := b.height_at(p.x, p.y)
		if g > 1.5 and b.path_distance(p) > 3.0 and b.pond_at(p) < 0:
			var s := Vector3(b.height_at(p.x - 0.5, p.y) - b.height_at(p.x + 0.5, p.y), 1.0,
				b.height_at(p.x, p.y - 0.5) - b.height_at(p.x, p.y + 0.5)).normalized().y
			if s > 0.8:
				open = p
				found = true
				break
	assert_true(found, "found open ground")
	assert_eq(b.ground_kind(b.ground(open), 0.0), &"snow", "open ground is snow")
	assert_eq(b.ground_kind(b.ground(open), 1.0), &"snow", "and stays snow in a storm (no mud)")
	var lake: Vector2 = b.data.ponds[0][0]
	assert_eq(b.pond_at(lake), 0)
	assert_eq(b.ground_kind(b.ground(lake) + Vector3.UP * FrostKit.ICE_THICK, 0.0), &"ice", "the lake is ice")
	assert_eq(b.ground_kind(b.ground(open) + Vector3.UP * 2.0, 0.0), &"", "not on a roof or a ledge")
	# Ash is not snowy: its open ground is no longer snow
	var ash := RegionBuilder.new(RegionData.region("ash"))
	assert_false(ash.snowy())
	assert_true(ash.ground_kind(ash.ground(Vector2(-30, 40)), 0.0) != &"snow", "no snow in Ash")


func test_region_lies_under_snow_and_snows() -> void:
	await _load()
	assert_near(Weather.snow, 1.0, 0.001, "the world is under snow")
	assert_true(rg.snowfall != null and rg.snowfall.emitting, "flakes fall")
	assert_true(rg.builder.foliage_counts.get("Pine_1", 0) + rg.builder.foliage_counts.get("Pine_3", 0) > 10, "a pine forest")
	assert_false(rg.builder.foliage_counts.has("Flower_3_Group"), "no flowers")
	assert_true(rg.builder.snow_pass != null, "snow lies on what was built")
	var houses := rg.builder.root.get_node_or_null("Houses") as MeshInstance3D
	assert_true(houses != null, "a timber hamlet")
	var covered := 0
	for i in houses.mesh.get_surface_count():
		var m := houses.get_active_material(i) as BaseMaterial3D
		if m and m.next_pass == rg.builder.snow_pass:
			covered += 1
	assert_true(covered > 0, "the houses carry snow (%d surfaces)" % covered)
	assert_true((rg.builder.mats[&"stone"] as BaseMaterial3D).next_pass == rg.builder.snow_pass, "so does the stone")
	assert_true((rg.builder.mats[&"ember"] as BaseMaterial3D).next_pass == null, "fire does not")
	# a storm: the weather that rains elsewhere snows here, thick
	rg.weather_override = "rain"
	rg._apply_time(true)
	assert_eq(rg._weather, "snow", "rain falls as snow")
	assert_near(rg.snowfall.amount_ratio, 1.0, 0.001, "a full storm")
	assert_near(Weather.wetness, 0.0, 0.001, "snow does not soak the ground")
	rg.weather_override = "clear"
	rg._apply_time(true)
	assert_true(rg.snowfall.amount_ratio < 0.5, "only flurries in fair weather")
	assert_true(Foliage.wind() > 0.9, "the island is windy even so")
	# going to Ash clears the snow
	rg.queue_free()
	await frames(2)
	await _load("ash")
	assert_near(Weather.snow, 0.0, 0.001, "no snow in Ash")
	assert_true(rg.snowfall == null, "nor snowfall")


func test_snow_slows_and_ice_slides() -> void:
	_floor()
	var ground := Ground.new()
	Reactions.surface_source = ground
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	await physics_frames(10)
	p.move_override = Vector2(0, -1)
	await physics_frames(40)
	var hard := Vector2(p.velocity.x, p.velocity.z).length()
	ground.kind = &"snow"
	await physics_frames(40)
	var snow := Vector2(p.velocity.x, p.velocity.z).length()
	assert_eq(p.footing, &"snow", "it knows it is in snow")
	assert_near(snow, hard * Player.SNOW_SPEED, 0.15, "snow slows the stride (%.2f vs %.2f)" % [snow, hard])
	# on ice: let go of the stick and keep sliding
	ground.kind = &""
	await physics_frames(30)
	p.move_override = Vector2.ZERO
	await physics_frames(12)
	var stopped_hard := Vector2(p.velocity.x, p.velocity.z).length()
	p.move_override = Vector2(0, -1)
	ground.kind = &"ice"
	await physics_frames(60)
	p.move_override = Vector2.ZERO
	await physics_frames(12)
	var still_sliding := Vector2(p.velocity.x, p.velocity.z).length()
	assert_true(stopped_hard < 0.2, "on hard ground it stops at once (%.2f)" % stopped_hard)
	assert_true(still_sliding > 1.5, "on ice it slides on (%.2f)" % still_sliding)
	# and it leaves prints in snow but none on ice
	var fp := Reactions.footprints()
	var before := fp.count
	ground.kind = &"ice"
	p.move_override = Vector2(0, -1)
	await physics_frames(60)
	assert_eq(fp.count, before, "no prints on ice")
	ground.kind = &"snow"
	await physics_frames(60)
	assert_true(fp.count > before, "prints in the snow")
	p.queue_free()


func test_frost_wolf_in_snow_and_on_ice() -> void:
	_floor()
	var ground := Ground.new()
	ground.kind = &"snow"
	Reactions.surface_source = ground
	var w := Creature.make("frost_wolf")
	w.ground_at = _flat
	w.home = Vector3.ZERO
	_root.add_child(w)
	w.global_position = Vector3(0, 0.1, 0)
	assert_eq(w.display_name(), "Frost Wolf")
	assert_true(w.max_health > float(Creature.SPECIES.ash_wolf.health), "tougher than its Ash cousin")
	var pale := false
	for m: StandardMaterial3D in w._mats:
		if m.resource_name == "Main":
			pale = m.albedo_color.get_luminance() > 0.6 and m.albedo_color.b >= m.albedo_color.r
	assert_true(pale, "a pale, cold winter coat")
	await physics_frames(5)
	# run it flat out across the snow
	w.state = Creature.State.WANDER
	w._wander_to = Vector3(0, 0, 60)
	w._wander_t = 99.0
	var fast := 0.0
	w.def = w.def.duplicate()
	w.def.walk = 6.0   # gallop through WANDER, so the run is undisturbed
	for i in 150:
		await physics_frames(1)
		if i > 60:   # once it has felt the snow underfoot
			fast = maxf(fast, Vector2(w.velocity.x, w.velocity.z).length())
	assert_eq(w.footing, &"snow")
	assert_true(fast < 6.0 * Creature.SNOW_SLOW + 0.1, "snow holds it back (%.2f)" % fast)
	assert_true(w.prints_made > 4, "paw prints in the snow (%d)" % w.prints_made)
	assert_true(w.puffs_made > 0, "a gallop throws up powder (%d)" % w.puffs_made)
	# on ice it cannot stop
	ground.kind = &"ice"
	w._footing_t = 0.0
	await physics_frames(30)
	w._wander_to = w.global_position
	await physics_frames(10)
	assert_true(Vector2(w.velocity.x, w.velocity.z).length() > 2.0, "it slides on the ice")


func test_wildlife_of_the_frostmarch() -> void:
	await _load()
	for i in 6:
		await physics_frames(1)
	var wolves := 0
	var fish := 0
	var eagles := 0
	for c: Creature in rg.creatures:
		wolves += 1 if c.species == "frost_wolf" else 0
		fish += 1 if c.medium == "water" else 0
		eagles += 1 if c.medium == "air" else 0
	assert_eq(wolves, 3, "a pack of three at the den")
	assert_eq(eagles, 1, "an eagle overhead")
	assert_eq(fish, 0, "nothing hunts in the cold sea")
	var den: Vector2 = RegionData.region("frost").areas.wolf_den.center
	for c: Creature in rg.creatures:
		if c.species == "frost_wolf":
			assert_true(Vector2(c.home.x, c.home.z).distance_to(den) < 6.0, "they den where the data says")


func test_eagle_downdraft_lifts_snow() -> void:
	_floor()
	var ground := Ground.new()
	ground.kind = &"snow"
	Reactions.surface_source = ground
	var e := Creature.make("storm_eagle")
	e.ground_at = _flat
	e.home = Vector3(0, 0, 0)
	_root.add_child(e)
	e.global_position = Vector3(0, 1.8, 0)
	for i in 60:
		e.global_position.y = 1.8   # skim low over the snow
		await physics_frames(1)
	assert_true(e.puffs_made > 0, "the wings lift the snow (%d)" % e.puffs_made)
