extends TestCase
## The settled land (F115): two towns, four large villages and eleven hamlets
## more, their people, and those on the roads between them.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func test_every_new_place_is_dry_and_stands_alone() -> void:
	var t := RojanTerrain.new()
	var ids := RojanSettlements.HAMLET_IDS.slice(RojanSettlements.OLD_HAMLETS) + RojanTowns.IDS
	assert_eq(ids.size(), 17)
	for id: String in ids:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var c: Vector2 = pl.at
		assert_true(RojanLake.off(c) > float(pl.radius), "%s is not in the lake" % id)
		for i in 12:
			var p := c + Vector2.from_angle(TAU * i / 12.0) * float(pl.radius) * 0.9
			assert_true(t.river_distance(p) > 20.0, "%s: the river stays outside" % id)
			assert_near(t.height(p.x, p.y), t.height(c.x, c.y), 1.6, "%s: level ground" % id)
		for other: String in RojanTerrain.PLACES:
			if other != id:
				var o: Dictionary = RojanTerrain.PLACES[other]
				assert_true(c.distance_to(o.at) > float(pl.radius) + float(o.radius) + (160.0 if o.side == "militia" else 60.0), "%s and %s" % [id, other])
		assert_true(t.road_distance(c) < 16.0, "%s is on a road" % id)
		assert_eq(RojanRegions.of(id).part, RojanRegions.of(RojanRegions.root(id)).part, "%s keeps to a tradition already here" % id)


func test_houses_of_a_shape_share_it() -> void:
	var pool := RojanHousePool.new()
	var style := RojanRegions.style("wheat_village")
	var one := pool.shape("riverside_hamlet", false, 3, style)
	assert_eq(one, pool.shape("riverside_hamlet", false, 3 + RojanHousePool.KINDS, style), "the shapes go round")
	var a := pool.take(one, "hall", style)
	var b := pool.take(one, "hall", style)
	var c := pool.take(one, "two_room", style)
	var ma := a.get_node("Mesh") as MeshInstance3D
	assert_true(ma.mesh == (b.get_node("Mesh") as MeshInstance3D).mesh, "one mesh in memory")
	assert_true(ma.mesh != (c.get_node("Mesh") as MeshInstance3D).mesh, "another plan is another house")
	assert_eq(ma.get_instance_shader_parameter("house"), Vector4(one.w * 0.5, one.d * 0.5, one.h, RojanBuilder.ROUND), "with its own corners")
	assert_eq(a.get_meta("door"), b.get_meta("door"), "and its own door")
	assert_true(a.get_meta_list().size() > 4 and a.get_meta_list() == b.get_meta_list(), "seats and beds too")
	var sa := a.find_children("*", "CollisionShape3D", true, false)
	assert_true(sa.size() > 4 and (sa[0] as CollisionShape3D).shape == (b.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape)
	for n: Node3D in [a, b, c]:
		n.free()


func test_the_towns_their_people_and_the_roads() -> void:
	Campaign.new_campaign()
	Campaign.world.hour = 10.0
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var s := rj.settlements
	assert_true(s.buildings.size() > 700, "%d buildings" % s.buildings.size())
	assert_true(s.pool.shapes() < 130, "in %d shared shapes" % s.pool.shapes())
	for id: String in RojanTowns.IDS + [RojanTown.ID]:
		var c: Vector2 = RojanTerrain.PLACES[id].at
		var homes := s.buildings.filter(func(b: Node3D) -> bool: return Vector2(b.position.x, b.position.z).distance_to(c) < 92.0 and b.get_meta("kind") != "ruin")
		assert_true(homes.size() >= 70, "%s has %d houses" % [id, homes.size()])
		for b: Node3D in homes:
			var p := Vector2(b.position.x, b.position.z)
			assert_true(p.distance_to(c) > 22.5, "%s: the square is open" % id)
			assert_true(rj.terrain.road_distance(p) > 3.0, "%s: %s is off the road" % [id, b.name])
		_apart(homes, id)
		if id != RojanTown.ID:
			assert_true(s.get_node_or_null("Tower_" + id) != null, "%s has its tower" % id)
			assert_true((s.get_meta("stalls_" + id) as Array).size() >= 7, "%s has a market" % id)
			assert_true(s.find_child("TownTalk_" + id, true, false) != null, "with someone to ask the way")
	for k: Array in RojanTown.KEEP:
		var q := (RojanTerrain.PLACES.market_town.at as Vector2) + (k[0] as Vector2)
		assert_false(s.buildings.any(func(b: Node3D) -> bool: return Vector2(b.position.x, b.position.z).distance_to(q) < 9.0), "the story's ground in Market Town is open at %s" % q)
	# people
	var n := 0
	var roads := 0
	for f: RojanFolk in s.find_children("*", "RojanFolk", true, false):
		n += f._count
		if String(f.name).begins_with("Travellers"):
			roads += 1
			for p: Vector2 in f._walks[0]:
				assert_true(rj.terrain.road_distance(p) > RojanTerrain.ROAD_HALF, "%s keep off the wheels' way" % f.name)
				assert_eq(rj.terrain.place_at(p), "")
				assert_true(p.distance_to(RojanTerrain.PLACES.militia_stronghold.at) > 300.0)
	assert_true(n >= 500, "%d people live here" % n)
	assert_true(roads >= 25, "%d groups on the roads" % roads)
	# they come out when somebody is near, and a crowd behind the camera hardly costs
	var folk: RojanFolk = s.get_node("Folk_valley_town")
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = rj.terrain.place_point("valley_town") + Vector3(0, 1.7, 0)
	cam.make_current()
	for i in folk._count + 2:
		folk._process(0.5)
	assert_eq(folk.people.size(), folk._count, "all are out")
	for p in folk.people:
		var m := p.get_child(0) as CharacterModel
		m._lod_t = 0.0
		m._process(0.01)
		var to := p.global_position + Vector3.UP - cam.global_position
		if to.length() > 9.0 and to.normalized().dot(-cam.global_basis.z) < 0.1:
			assert_true(m.far and m._every == CharacterModel.UNSEEN_EVERY, "nobody sees %s" % p.name)
	cam.queue_free()


func _apart(homes: Array, id: String) -> void:
	for i in homes.size():
		for j in range(i + 1, homes.size()):
			if (homes[i] as Node3D).position.distance_to((homes[j] as Node3D).position) < 12.0:
				assert_true(Geometry2D.intersect_polygons(_box(homes[i]), _box(homes[j])).is_empty(), "%s: %s and %s stand apart" % [id, homes[i].name, homes[j].name])


func _box(hs: Node3D) -> PackedVector2Array:
	var size: Vector3 = hs.get_meta("size")
	var out := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := hs.transform * Vector3(k.x * size.x * 0.5, 0, k.y * size.y * 0.5)
		out.append(Vector2(w.x, w.z))
	return out


func test_woods_are_cleared_round_the_new_places_only() -> void:
	var newer: Array = RojanTerrain.PLACES.keys().filter(func(id: String) -> bool: return RojanRegions.root(id) != id)
	newer.sort()
	var cleared: Array = RojanForest.NEWER.duplicate()
	cleared.sort()
	assert_eq(cleared, newer, "every newer place has its clearing")
	var t := RojanTerrain.new()
	RojanForest.plan(t)
	for id: String in newer:
		assert_eq(RojanForest.weight(RojanTerrain.PLACES[id].at), 0.0, "%s stands in the open" % id)
	assert_true(t.turf_share(RojanTerrain.PLACES.valley_town.at + Vector2(50, 0)) < 0.05, "a town's streets are bare")


func test_who_is_far_off_walks_as_far_as_who_is_near() -> void:
	var t := RojanTerrain.new()
	var c: Vector2 = RojanTerrain.PLACES.valley_town.at
	var went := []
	for d: float in [5.0, 15.0, 60.0]:
		var f := RojanFolk.new().setup(t, c, 1, [PackedVector2Array([c, c + Vector2(40, 0)])], [], PackedVector2Array())
		add_child(f)
		f._add(0)
		f.visible = true
		f._t = 999.0
		var model := f._models[0]
		model.set_process(false)
		model.apply_distance(d)
		var from := f.at(f.people[0])
		for i in 120:
			f._process(1.0 / 60.0)
		went.append(from.distance_to(f.at(f.people[0])))
		assert_eq(model.skeleton.modifier_callback_mode_process == Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL, d > CharacterModel.CROWD_NEAR, "the feet are set when the body moves, at %d m" % d)
		f.free()
	assert_true(went[0] > 1.0, "it walks: %.2f m" % went[0])
	for w: float in went:
		assert_near(w, went[0], RojanFolk.SPEED * 0.12, "the same way in the same time")
