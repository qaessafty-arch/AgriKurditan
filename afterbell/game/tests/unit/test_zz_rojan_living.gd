extends TestCase
## Rojan's houses can be walked into, sat and lain down in; money buys and
## sells; the owner's panel gives, takes and kills.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


## A body as wide as the player goes from before the door to the rug.
func _walk_in(h: Node3D) -> String:
	var door := h.to_global(h.get_meta("door"))
	var out := h.global_basis.z.normalized()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [rj.player.get_rid()]
	for step: float in [0.9, 0.5, 0.0, -0.4, -0.9]:
		q.transform = Transform3D(Basis.IDENTITY, door + out * step + Vector3.UP * (1.1 if step < 0.6 else 1.35))
		for hit in get_viewport().find_world_3d().direct_space_state.intersect_shape(q, 4):
			return "%s in the way at %.1f" % [str((hit.collider as Node).get_path()).right(60), step]
	return ""


func test_every_house_has_an_open_door_a_rug_and_a_bed() -> void:
	await _load()
	var n := 0
	var ruins := 0
	for h: Node3D in rj.settlements.buildings:
		if not h.has_meta("door"):
			continue
		if not h.has_meta("rug"):
			ruins += 1
			continue
		n += 1
		for m: String in ["rug", "bed", "bed_side", "bed_yaw"]:
			assert_true(h.has_meta(m), "%s: %s" % [h.name, m])
		var why := _walk_in(h)
		assert_true(why == "", "%s at %s: %s" % [h.name, h.global_position.round(), why])
	print("houses %d, ruins %d" % [n, ruins])
	assert_true(n > 60, "%d houses" % n)


func test_sitting_on_the_rug_lying_on_the_bed_and_sleeping() -> void:
	await _load()
	var h: Node3D = rj.settlements.buildings.filter(func(b: Node3D) -> bool: return b.has_meta("rug"))[0]
	rj.player.global_position = h.to_global(h.get_meta("rug")) + Vector3.UP * 0.1
	await physics_frames(40)
	assert_eq(rj.indoors.house, h)
	assert_true(rj.indoors.rug.enabled)
	for n: String in ["pelvis", "Head", "foot_l", "foot_r"]:      # what the pose leaves is only seen through these
		var a := BoneAttachment3D.new()
		a.name = "At" + n
		a.bone_name = n
		rj.player.model.skeleton.add_child(a)
	assert_true(rj.indoors.sit_down())
	await physics_frames(90)
	var hips := _bone("pelvis")
	assert_true(hips.y - h.to_global(h.get_meta("rug")).y < 0.35, "down on the rug: %.2f" % (hips.y - h.to_global(h.get_meta("rug")).y))
	rj.player.seat.leave()
	await physics_frames(70)
	assert_eq(RestPose.of(rj.player.model).how, "")
	assert_near(RestPose.of(rj.player.model).down, 0.0, 0.01)
	Campaign.world.hour = 22.0
	var day := int(Campaign.world.day)
	rj.player.stats.health = 9.0
	assert_true(rj.indoors.lie_down())
	await physics_frames(90)
	var head := _bone("Head")
	assert_true(absf(head.y - h.to_global(h.get_meta("bed")).y) < 0.5, "flat: %.2f" % (head.y - h.to_global(h.get_meta("bed")).y))
	for n: String in ["foot_l", "foot_r"]:
		var up := _bone(n).y - _bone("pelvis").y
		assert_true(absf(up) < 0.08, "the heels lie as low as the hips: %.2f" % up)
	rj.player.seat.used.emit()
	assert_between(float(Campaign.world.hour), 6.9, 7.2)
	assert_eq(int(Campaign.world.day), day + 1)
	assert_eq(rj.player.stats.health, rj.player.stats.max_health)
	assert_false(rj.player.seat.on)


func _bone(n: String) -> Vector3:
	return (rj.player.model.skeleton.get_node("At" + n) as Node3D).global_position


func test_sitting_on_the_ground_anywhere() -> void:
	await _load()
	await physics_frames(20)
	assert_true(rj.indoors.sit_here())
	assert_true(rj.player.seat.on)
	assert_true(rj.indoors.sit_here(), "and up again")
	assert_false(rj.player.seat.on)


func test_buying_and_selling() -> void:
	await _load()
	var m := rj.market
	assert_true(m != null)
	m.purse.dinars = 0
	m.purse.guns.assign(Purse.first_guns())
	rj.player.firearm.carried = m.purse.guns
	assert_true(m.buy("meal").begins_with("You need"))
	rj.player.firearm.take_out("shotgun")
	assert_true(rj.player.firearm.gun.id != "shotgun", "not theirs yet")
	rj.wildlife.carried = {"stag": 2, "hare": 1}
	assert_true(m.sell("stag") != "")
	assert_eq(m.purse.dinars, 2 * int(Purse.GAME.stag))
	assert_eq(m.sell("stag"), "", "sold once")
	rj.wildlife.hand_in()
	assert_eq(m.purse.dinars, 2 * int(Purse.GAME.stag) + int(Purse.GAME.hare), "the lodge pays")
	assert_eq(m.price("goods", "wheat"), -1, "no land to keep it on")
	m.purse.dinars = 1000
	assert_true(m.buy("gun", "shotgun") != "")
	assert_eq(m.purse.dinars, 1000 - Purse.gun_price("shotgun"))
	assert_eq(m.buy("gun", "shotgun"), "", "bought once")
	assert_true(rj.player.firearm.has("shotgun"))
	for bad: String in ["", "tank", "../x"]:
		assert_eq(m.buy("gun", bad), "")
		assert_eq(m.sell(bad), "")
		assert_eq(m.buy(bad), "")
	rj.land.claimed = true
	rj.land.goods["wheat"] = 7
	assert_true(m.sell("wheat") != "")
	assert_eq(int(rj.land.goods.wheat), 2)
	assert_eq(m.price("stock", "goat"), -1, "no fold, no goat")
	var saved := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_eq(int(saved.purse.dinars), m.purse.dinars, "kept in the save")
	m.open()
	await frames(2)
	assert_true(rj.has_node("MarketPanel") or not rj.find_children("*", "MarketPanel", true, false).is_empty())
	get_tree().paused = false


func test_the_owner_gives_takes_and_kills() -> void:
	await _load()
	var o := RojanOwner.new(rj)
	for id: String in RojanOwnerGifts.offers(rj, "give"):
		assert_true(o.use("give", id) != "", "give " + id)
	assert_true(rj.market.purse.dinars >= 1000)
	assert_eq(rj.market.purse.guns.size(), GunModels.ORDER.size())
	assert_true(rj.land.claimed)
	assert_eq(int(rj.land.stock.goat), 1)
	for id: String in RojanOwnerGifts.offers(rj, "take"):
		assert_true(o.use("take", id) != "", "take " + id)
	assert_eq(rj.market.purse.dinars, 0)
	assert_eq(int(rj.land.stock.goat), 0)
	assert_eq(o.use("give", "moon"), "")
	assert_false(RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj)))).is_empty(), "the save is still good")
	assert_true(o.use("summon", "militia*6") != "")
	assert_eq(get_tree().get_nodes_in_group(&"owner_made").size(), 6)
	assert_true(o.use("kill", "militia") != "")
	await physics_frames(3)
	assert_eq(get_tree().get_nodes_in_group(&"owner_made").filter(func(s: RojanSoldier) -> bool: return s.is_alive()).size(), 0)
	for who: String in ["eagle", "pickup", "truck", "horse_grey"]:
		assert_true(o.use("call", who) != "", who)
	assert_true(o.use("reveal") != "")
	for id: String in rj.atlas.marks.all:
		assert_true(rj.atlas.seen.has_found(id), id)
	for i in QuestsRojan.ORDER.size():
		if rj.mission.current() != "":
			assert_true(o.use("give", "mission") != "")
	assert_true(rj.mission.done(), "every mission")
	assert_true(o.use("kill", "army") != "")
	await physics_frames(3)
	assert_eq(rj.forces.alive("militia"), 0)
