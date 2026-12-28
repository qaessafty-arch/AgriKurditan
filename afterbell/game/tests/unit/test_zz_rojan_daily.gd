extends TestCase
## Everyday life (RojanDaily, RojanRound, RojanWares): tea is carried to the
## table, water to a door, the harvest is seen to, and the market stands by
## the road. Nobody walks through a house or a table, and after a fright
## everyone goes back to what they were doing.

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
	await physics_frames(20)
	Campaign.world.hour = 10.0


## Everyone of `f` made, with the player standing by.
func _arrive(f: RojanFolk) -> void:
	var c := Vector2(f.position.x, f.position.z)
	rj.chunks.build_all_now(rj.terrain.ground(c))
	rj.player.teleport_to(rj.terrain.ground(c + Vector2(0, 7)) + Vector3.UP * 0.2)
	rj.rig.snap()
	await physics_frames(3)
	for i in 40:
		f._t = 0.0
		f._process(0.02)


func _round(f: RojanFolk, role: String) -> RojanRound:
	for r in f.jobs:
		if r.role == role:
			return r
	return null


func _doing(f: RojanFolk, r: RojanRound) -> Node3D:
	for p in f.people:
		if p.has_meta("round") and p.get_meta("round") == r:
			return p
	return null


func _box(hs: Node3D) -> PackedVector2Array:
	var size: Vector3 = hs.get_meta("size")
	var out := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := hs.transform * Vector3(k.x * (size.x * 0.5 + 0.2), 0, k.y * (size.y * 0.5 + 0.2))
		out.append(Vector2(w.x, w.z))
	return out


func test_every_village_has_tea_a_harvest_and_water() -> void:
	await _load()
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS:
		var f: RojanFolk = rj.settlements.get_node("Folk_" + id)
		for role: String in ["server", "guest", "harvest", "water"]:
			assert_true(_round(f, role) != null, "%s: %s" % [id, role])
		assert_true(rj.settlements.has_node("Daily_" + id), "%s has its table and cloth" % id)
		var mesh := (rj.settlements.get_node("Daily_" + id) as MeshInstance3D).mesh
		assert_true(mesh.get_surface_count() <= 2, "%s: two draw calls" % id)
		assert_true(mesh.get_faces().size() / 3 < 8000, "%s is light" % id)
		if id != "old_village":
			assert_true(RojanWares.GOODS.has(id), "%s has goods of its own" % id)


func test_nobody_works_through_a_wall_or_a_table() -> void:
	await _load()
	var space := rj.get_world_3d().direct_space_state
	for f: RojanFolk in rj.settlements.find_children("*olk*", "Node3D", false, false):
		for r in f.jobs:
			for i in r.stops.size():
				var a: Vector2 = r.stops[i].at
				var b: Vector2 = r.stops[(i + 1) % r.stops.size()].at
				for hs in rj.settlements.buildings:
					if not hs.has_meta("size") or Vector2(hs.position.x, hs.position.z).distance_to(a) > 40.0:
						continue
					assert_false(Geometry2D.is_point_in_polygon(a, _box(hs)), "%s %s stands in %s" % [f.name, r.role, hs.name])
					if a != b:
						assert_true(Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), _box(hs)).is_empty(), "%s %s walks through %s" % [f.name, r.role, hs.name])
				if a == b or r.role == "garden":
					continue
				# knee high, so a table or a bench in the way is found
				var n := int(a.distance_to(b) / 0.4) + 1
				for k in n + 1:
					var q := a.lerp(b, float(k) / n)
					var pq := PhysicsPointQueryParameters3D.new()
					pq.position = rj.terrain.ground(q) + Vector3.UP * 0.35
					pq.collision_mask = 1
					var names := space.intersect_point(pq, 4).filter(func(h: Dictionary) -> bool: return not h.collider.get_parent() is RojanPerson)
					assert_true(names.is_empty(), "%s %s meets something at %s" % [f.name, r.role, q])


func test_tea_is_carried_to_the_table_when_a_guest_is_welcomed() -> void:
	await _load()
	var f: RojanFolk = rj.settlements.get_node("Folk_mill_hamlet")
	await _arrive(f)
	var r := _round(f, "server")
	var p := _doing(f, r)
	assert_true(p != null, "someone has the kettle")
	assert_true(r._load != null and r._load.mesh != null, "and it is in their hand")
	r.left = 100.0
	f.serve()
	for i in 600:
		f._process(0.05)
		if r.i == 1 and not r.walking:
			break
	assert_eq(r.i, 1, "they come to the table")
	assert_true(f.at(p).distance_to(r.stops[1].at) < 0.1, "and stand by it")
	await frames(3)
	r.carry(p)
	var kettle := r._load.global_position.y - p.global_position.y
	assert_true(kettle > 0.2 and kettle < 1.4, "the kettle hangs from the hand (%.2f m up)" % kettle)
	var guest := _doing(f, _round(f, "guest"))
	var hips := guest.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var h := (hips.global_transform * hips.get_bone_global_pose(hips.find_bone("pelvis"))).origin.y - rj.terrain.ground(f.at(guest)).y
	assert_true(h > 0.4 and h < 0.75, "a guest sits on the bench (hips at %.2f m)" % h)


func test_after_a_fright_everyone_goes_back_to_work() -> void:
	await _load()
	var f: RojanFolk = rj.settlements.get_node("Folk_spring_hamlet")
	await _arrive(f)
	var r := _round(f, "guest")
	var p := _doing(f, r)
	var seat := f.at(p)
	f.heard_shot(rj.player, f.global_position, 600.0)
	assert_eq(f.sheltering(), f.people.size(), "everyone takes cover")
	for i in 60:
		f._process(0.05)
	f._calm()
	f._alarm = 0.0
	for i in 20:
		f._process(0.05)
	f.heard_shot(rj.player, f.global_position, 600.0)      # again, on the way back
	f._calm()
	f._alarm = 0.0
	for i in 900:
		f._process(0.05)
		if not p.has_meta("back"):
			break
	assert_true(f.at(p).distance_to(seat) < 0.25, "back on the bench")
	var an: PlayerAnimator = p.get_meta("animator")
	var loco := (an.tree.tree_root as AnimationNodeBlendTree).get_node(PlayerAnimator.LOCO[an._side]) as AnimationNodeBlendSpace1D
	assert_eq((loco.get_blend_point_node(0) as AnimationNodeAnimation).animation, r.stops[0].clip, "and sitting")


func test_the_market_is_by_the_road_and_closes_at_night() -> void:
	await _load()
	var f: RojanFolk = rj.settlements.get_node("Market_folk")
	var c := Vector2(f.position.x, f.position.z)
	assert_true(rj.terrain.road_distance(c) < 16.0, "by the road")
	var sold := {}
	for stall: Array in RojanDaily.STALLS + RojanTown.STALLS:
		for id: String in stall:
			sold[id] = true
	for town: String in RojanTowns.GOODS:
		for id: String in RojanTowns.GOODS[town]:
			sold[id] = true
	assert_eq(sold.size(), RojanSettlements.HAMLET_IDS.size(), "every hamlet's goods are there")
	await _arrive(f)
	assert_true(f.goods.visible and f.people.size() >= 3, "sellers and buyers by day")
	var talk := f.get_node("MarketTalk") as Interactable
	talk.interacted.emit(rj.player)
	assert_true(rj.mission.talking, "a seller has a word for you")
	var box := rj.hud.dialogue
	for i in 60:
		if not box.is_open():
			break
		box._cooldown = 0.0
		box.advance()
		await frames(1)
	Campaign.world.hour = 23.0
	f._t = 0.0
	f._process(0.02)
	assert_false(f.goods.visible or f.visible, "packed up at night")
	talk.interacted.emit(rj.player)
	assert_false(rj.mission.talking, "and nobody answers")


## The horizon costs a quarter of the draw calls and is the same ground.
func test_far_ground_is_joined_and_none_is_lost_or_drawn_twice() -> void:
	var t := RojanTerrain.new()
	var ch := RojanChunks.new().setup(t, ShaderMaterial.new())
	add_child(ch)
	for at: Vector3 in [Vector3(-850, 0, 850), Vector3(1700, 0, -1700), Vector3(-850, 0, 850)]:
		ch.build_all_now(at)
		var drawn := 0
		var tris := 0
		var own := 0
		for k: Vector2i in ch.chunks:
			var mi: MeshInstance3D = ch.chunks[k].mesh
			own += mi.mesh.get_faces().size()
			var joined: Array = (ch.blocks[k / 2] as Dictionary).values().filter(func(b: MeshInstance3D) -> bool: return b.visible)
			var widest: MeshInstance3D = ch.wide.get(k / 4)
			assert_eq(joined.size() + int(mi.visible) + int(widest != null and widest.visible), 1, "chunk %s is drawn once" % k)
		for mi: Node in ch.get_children():
			if mi is MeshInstance3D and (mi as MeshInstance3D).visible:
				drawn += 1
				tris += (mi as MeshInstance3D).mesh.get_faces().size()
		assert_eq(tris, own, "the same triangles")
		assert_true(drawn < 165, "%d draws for 576 chunks" % drawn)
	ch.queue_free()
