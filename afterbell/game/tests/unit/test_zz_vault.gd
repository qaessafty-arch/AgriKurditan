extends TestCase
## M2.5: the crown vault under the Kingdom of Ash, its lever puzzle, fire
## vents, secret hoard, guard and the three-phase Ash King.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Region.arrive_from = ""
	Campaign.new_campaign()
	await frames(2)


func _open() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false


func _pump(seconds: float, done: Callable) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		var box: DialogueBox = rg.hud.dialogue
		if box.is_open():
			box._next()
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _crown_done() -> void:
	Campaign.quests.states["q_ash_crown"] = {"step": 99, "count": 0, "done": true}


func _enter() -> void:
	_crown_done()
	rg.vault.enter()
	assert_true(await _pump(4.0, func() -> bool: return rg.vault.inside), "the door takes the player inside")


func test_vault_builds_one_mesh_per_room() -> void:
	await _open()
	var v := rg.vault
	assert_true(v != null, "Ash has a vault")
	for r in VaultLayout.ROOMS:
		assert_true(v.get_node_or_null("Vault_" + r) is MeshInstance3D, "room mesh " + r)
	assert_true(v.layout.body.get_child_count() > 20, "walls, floors and pillars collide")
	assert_false(v.inside)


func test_door_is_sealed_before_the_crown() -> void:
	await _open()
	rg.vault.enter()
	await frames(30)
	assert_false(rg.vault.inside, "no seal, no way in")
	assert_false(Campaign.quests.is_started("q_ash_vault"))


func test_entering_starts_the_quest_and_lights_the_interior() -> void:
	await _open()
	await _enter()
	assert_true(Campaign.quests.is_active("q_ash_vault"))
	assert_eq(int(Campaign.quests.states.q_ash_vault.step), 1, "reaching the vault is the first step")
	assert_near(rg._sun.light_energy, 0.0, 0.001, "no sun underground")
	assert_false(rg.hud.minimap.visible, "no minimap inside")
	assert_eq(rg.wayfinder.blocked_reason(), "Leave the vault first")
	rg.vault.leave()
	assert_true(await _pump(4.0, func() -> bool: return not rg.vault.inside), "and back out")
	assert_true(rg.hud.minimap.visible)


func test_levers_in_the_inscribed_order_open_the_gate() -> void:
	await _open()
	await _enter()
	var v := rg.vault
	v.pull_lever("setting")    # wrong first
	assert_true(v.pulled.is_empty(), "a wrong lever resets the puzzle")
	assert_false(v.flag("gate"))
	v.pull_lever("rising")
	v.pull_lever("high")
	assert_false(v.flag("gate"))
	v.pull_lever("setting")
	assert_true(v.flag("gate"), "rising, high, setting")
	await frames(3)
	assert_true(v.is_gate_open(v.gate_1))
	assert_eq(int(Campaign.quests.states.q_ash_vault.step), 2, "on to the king")


func test_fire_vents_burn_who_stands_on_them() -> void:
	await _open()
	await _enter()
	var v := rg.vault
	var p := rg.player
	p.global_position = v.layout.at(Vector3(0, 0.1, VaultLayout.VENTS[0]))
	p.velocity = Vector3.ZERO
	var hp := p.stats.health
	assert_true(await _pump(5.0, func() -> bool:
		p.global_position = v.layout.at(Vector3(0, 0.1, VaultLayout.VENTS[0]))
		return p.stats.health < hp), "the vent burst hurts")
	assert_true(v.room() == "corridor")


func test_secret_wall_and_hoard() -> void:
	await _open()
	await _enter()
	var v := rg.vault
	var salve := Campaign.satchel.count("salve")
	var essence := Campaign.inventory.essence
	v.push_secret()
	assert_true(v.flag("secret"))
	v.take_hoard()
	assert_true(v.flag("hoard"))
	assert_eq(Campaign.satchel.count("salve"), salve + 2)
	assert_eq(Campaign.inventory.essence, essence + 30)
	v.take_hoard()
	assert_eq(Campaign.inventory.essence, essence + 30, "the hoard pays once")


func test_the_ash_king_in_three_phases() -> void:
	await _open()
	await _enter()
	var v := rg.vault
	for id: String in VaultLayout.LEVER_ORDER:
		v.pull_lever(id)
	Campaign.world.flags["vault:knights"] = true
	rg.player.global_position = v.layout.at(Vector3(0, 0.2, -50))
	await physics_frames(2)
	v.start_fight(false)
	await physics_frames(2)
	var k := v.king
	assert_true(k != null and k.phase == 1)
	assert_false(v.is_gate_open(v.gate_2), "the gate shuts behind the player")
	# phase 2 at two thirds: shielded, four braziers
	k.take_hit(Hit.make(k.max_health * 0.4, Hit.Kind.HEAVY, rg.player))
	assert_eq(k.phase, 2)
	assert_true(k.shielded)
	assert_eq(v.braziers.size(), 4)
	var h := k.health
	k.take_hit(Hit.make(500.0, Hit.Kind.HEAVY, rg.player))
	assert_near(k.health, h, 0.001, "immune while the fire burns")
	for b in v.braziers.duplicate():
		b.take_hit(Hit.make(1000.0, Hit.Kind.HEAVY, rg.player))
	assert_false(k.shielded, "breaking the braziers drops the shield")
	assert_false(Campaign.is_destroyed("ash_vault_brazier_0"), "braziers are not remembered")
	# phase 3 below a third: the ring of fire
	k.take_hit(Hit.make(k.health - k.max_health * 0.3, Hit.Kind.HEAVY, rg.player))
	assert_eq(k.phase, 3)
	assert_true(v.ring.visible)
	k.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, rg.player))
	assert_true(await _pump(4.0, func() -> bool: return v.flag("king")), "the king falls")
	assert_false(v.ring.visible)
	assert_true(await _pump(3.0, func() -> bool: return v.is_gate_open(v.gate_2)))
	assert_eq(int(Campaign.quests.states.q_ash_vault.step), 3, "now tell Aldric")
	var ess := Campaign.inventory.essence
	v.take_crown()
	assert_eq(Campaign.inventory.essence, ess + 60)


func test_leaving_mid_fight_resets_it() -> void:
	await _open()
	await _enter()
	var v := rg.vault
	Campaign.world.flags["vault:knights"] = true
	v.start_fight(false)
	await physics_frames(2)
	v.leave()
	assert_true(await _pump(4.0, func() -> bool: return not v.inside))
	assert_false(v.fighting)
	assert_true(v.king == null)
	assert_false(v.flag("king"))


func test_solved_state_survives_a_reload() -> void:
	await _open()
	_crown_done()
	Campaign.world.flags["vault:gate"] = true
	Campaign.world.flags["vault:secret"] = true
	rg.queue_free()
	await frames(2)
	await _open()
	assert_true(rg.vault.is_gate_open(rg.vault.gate_1), "gate stays open")
	assert_false(rg.vault.push_it.enabled, "the stone stays pushed")
	assert_false(rg.vault.is_gate_open(rg.vault.gate_2), "the guard still holds the second gate")
