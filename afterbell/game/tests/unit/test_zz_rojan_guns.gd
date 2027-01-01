extends TestCase
## Rojan's seven guns (owner, 2026-12-22): real models for all of them, what
## each is good at, swapping without losing or gaining rounds, pellets, the
## save, soldiers, and that a friend's machine cannot be sent nonsense.


func test_every_gun_has_a_real_model_hands_and_numbers() -> void:
	for id in GunModels.ORDER:
		assert_true(Firearm.KINDS.has(id), id + " has rules")
		var m := GunModels.mesh(id)
		assert_true(m != null, id + " has a mesh")
		var tris := 0
		for s in m.get_surface_count():
			tris += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		assert_true(tris > 3000 and tris <= 15000, "%s is a modelled gun within budget (%d)" % [id, tris])
		var size := m.get_aabb().size
		assert_true(size.x > size.y and size.x > size.z * 3.0, id + " lies along its barrel")
		assert_true(size.x < 0.35 if GunModels.is_short(id) else size.x > 0.8, id + " is life size")
	# a gun only a history chapter hands out is in no shop and no pack, and says so
	for id: String in Firearm.KINDS:
		assert_true(GunModels.ORDER.has(id) != Firearm.KINDS[id].get("story", false), id + " is left out")
		assert_true(GunModels.mesh(id) != null, id + " can be seen")


func test_each_gun_is_best_at_something() -> void:
	var dps := func(id: String, d: float) -> float:
		var f := Firearm.new(id)
		return f.damage_at(d) / float(f.def().interval)
	assert_true(dps.call("automatic", 40.0) > dps.call("carbine", 40.0), "the automatic close in")
	assert_true(Firearm.new("carbine").damage_at(200.0) > Firearm.new("automatic").damage_at(200.0), "the carbine further out")
	assert_true(Firearm.new("rifle").damage_at(300.0) > 40.0 and Firearm.new("carbine").damage_at(345.0) == 0.0, "the rifle furthest")
	for id in GunModels.ORDER:
		if id != "shotgun":
			assert_true(Firearm.new("shotgun").damage_at(8.0) > Firearm.new(id).damage_at(8.0), "the shotgun across a room")
	assert_true(float(Firearm.KINDS.compact.reload) < float(Firearm.KINDS.sidearm.reload))
	for id: String in Firearm.KINDS:
		assert_true(float(Firearm.KINDS[id].interval) >= Firearm.MIN_INTERVAL and float(Firearm.KINDS[id].range) <= Firearm.MAX_RANGE, id + " inside the host's limits")


func test_the_host_keeps_a_magazine_for_each_gun() -> void:
	var g := ShotGuard.new()
	var fired := 0
	for i in 40:   # a cheat swapping between two guns to never reload
		fired += 1 if g.allow(2, "shotgun", i * 0.05) else 0
		g.allow(2, "revolver", i * 0.05)
	assert_eq(fired, 2, "swapping does not fill the shotgun")


func _shooter() -> Player:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(200, 1, 200)
	cs.shape = b
	floor_body.add_child(cs)
	floor_body.position.y = -0.5
	add_child(floor_body)
	var p := Player.new()
	add_child(p)
	p.firearm.gun_first = true
	p.firearm.granted = true
	p.firearm.equip("rifle")
	return p


func _clear() -> void:
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame


func test_swapping_keeps_the_rounds_and_changes_the_model() -> void:
	var p := _shooter()
	for i in 5:
		await get_tree().physics_frame
	var fw := p.firearm
	fw.gun.ammo = 2
	fw.swap_next()
	assert_eq(fw.gun.id, "automatic")
	assert_true(fw.gun.cooldown > 0.0, "it takes a moment to bring up")
	fw.gun.ammo = 11
	await get_tree().physics_frame
	var hold := RojanKit.hold_of(p.model)
	assert_true(hold != null and hold.gun == "automatic" and hold._rifle.mesh == GunModels.mesh("automatic"), "the automatic is in hand")
	fw.swap_next(-1)
	assert_eq([fw.gun.id, fw.gun.ammo], ["rifle", 2], "the rifle as it was left")
	assert_eq(fw.rounds().automatic, 11)
	for i in GunModels.ORDER.size():
		fw.swap_next()
	assert_eq(fw.gun.id, "rifle", "all the way round")
	assert_eq(fw.gun.ammo, 2, "and still no free rounds")
	assert_true(fw.has_scope())
	fw.swap_to("compact")
	assert_false(fw.has_scope(), "only the rifle has a scope")
	assert_true(hold.short, "a pistol is held as one")
	await _clear()


func test_a_shotgun_strikes_once_with_all_its_pellets() -> void:
	var p := _shooter()
	var foe := _Foe.new()
	add_child(foe)
	foe.global_position = Vector3(0, 0, -4)
	for i in 5:
		await get_tree().physics_frame
	p.facing = Vector3.FORWARD
	p.firearm.gun_first = false   # no camera here: along the facing
	p.firearm.swap_to("shotgun")
	p.firearm.gun.cooldown = 0.0
	var r := p.firearm.shoot()
	assert_false(r.is_empty(), "hit")
	assert_eq(foe.blows.size(), 1, "one blow, not nine")
	assert_true(foe.blows[0] > 50.0 and foe.blows[0] <= 108.5, "most of the pellets (%.0f)" % foe.blows[0])
	assert_eq(p.firearm.gun.ammo, 1)
	await _clear()


class _Foe:
	extends Node3D
	var blows: Array[float] = []
	var team := &"enemy"
	func _ready() -> void:
		add_to_group(PlayerCombat.COMBATANT_GROUP)
		add_to_group(&"enemy")
	func is_alive() -> bool:
		return true
	func combat_candidate() -> Dictionary:
		return {"pos": global_position, "radius": 0.35}
	func take_hit(h: Hit) -> bool:
		blows.append(h.amount)
		return true


func test_soldiers_carry_different_guns_the_same_everywhere() -> void:
	var seen := {}
	for i in 30:
		var at := Vector3(i * 13.0, 0, i * 7.0)
		seen[RojanSoldier.gun_for("rifleman", at)] = true
		assert_eq(RojanSoldier.gun_for("rifleman", at), RojanSoldier.gun_for("rifleman", at))
	assert_true(seen.has("automatic") and seen.has("carbine"))
	assert_eq(RojanSoldier.gun_for("sniper", Vector3.ZERO), "rifle")


func test_a_friend_is_shown_only_guns_that_exist() -> void:
	var r := RemotePlayer.new().setup(4, "Friend", 0, "peshmerga")
	add_child(r)
	await get_tree().process_frame
	r.play(&"Gun_shotgun", 1.0)
	assert_eq(r.hold.gun, "shotgun")
	for bad: StringName in [&"Gun_", &"Gun_../../etc", &"Gun_nuke"]:
		r.play(bad, 1.0)
		assert_eq(r.hold.gun, "shotgun", "ignored: " + bad)
	await _clear()
