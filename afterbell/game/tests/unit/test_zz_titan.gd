extends TestCase
## End-to-end Stage 4 in the Greece region: rise, fight and fall back as
## the Stone Titan; break the vault wall (and only as a Titan); finish the
## bronze watchman. Named zz so it runs late.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 4
	Campaign.titans.assign(["stone"])


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	Input.action_release(InputActions.TITAN)
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _open() -> void:
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false


## Puts the player on open ground away from the village, at x/z.
func _move_to(x: float, z: float) -> void:
	rg.player.teleport_to(rg.builder.ground(Vector2(x, z)) + Vector3.UP * 0.3)
	await physics_frames(12)


func _full_energy() -> void:
	var s := rg.player.stats
	s.add_energy(s.max_energy)


## Holds the Titan button through the input action, as the HUD does.
func _hold(seconds: float) -> void:
	Input.action_press(InputActions.TITAN)
	var ev := InputEventAction.new()
	ev.action = InputActions.TITAN
	ev.pressed = true
	rg.player._unhandled_input(ev)
	await physics_frames(int(seconds * 60.0))
	var up := InputEventAction.new()
	up.action = InputActions.TITAN
	up.pressed = false
	rg.player._unhandled_input(up)
	Input.action_release(InputActions.TITAN)


func _rise() -> void:
	_full_energy()
	await _hold(0.5)
	await physics_frames(int(TitanDB.RISE_TIME * 60.0) + 10)


func test_a_tap_does_nothing_and_the_village_forbids_it() -> void:
	await _open()
	var t := rg.player.titan
	_full_energy()
	await _hold(0.1)
	await physics_frames(10)
	assert_eq(t.state, TitanController.State.HUMAN, "a tap shorter than the hold never rises")
	# spawn is inside the village
	await physics_frames(2)
	assert_eq(t.activation_error(), "Not in the village")
	await _hold(0.6)
	assert_eq(t.state, TitanController.State.HUMAN, "no Titans among the houses")


func test_rise_scale_camera_and_revert_on_time() -> void:
	await _open()
	await _move_to(-40, 20)
	var p := rg.player
	var t := p.titan
	assert_eq(t.activation_error(), "", "ready on open ground with full energy")
	_full_energy()
	await _hold(0.5)
	assert_eq(t.state, TitanController.State.RISING)
	assert_near(Enemy.time_scale, TitanDB.ENEMY_SLOW, 0.001, "the world slows while the Titan rises")
	assert_true(p.stats.energy < 2.0, "the rise spends the whole bar (%.2f left after regen)" % p.stats.energy)
	await physics_frames(int(TitanDB.RISE_TIME * 60.0) + 10)
	assert_eq(t.state, TitanController.State.TITAN)
	assert_near(Enemy.time_scale, 1.0, 0.001)
	assert_near(p.model.scale.x, 3.2, 0.01, "full size")
	assert_near((p._body_shape.shape as CapsuleShape3D).height, 1.72 * 3.2, 0.01, "collision grows with the body")
	await physics_frames(40)
	assert_true(rg.rig._distance > 8.0, "camera pulls back (%.1f m)" % rg.rig._distance)
	assert_true(p.is_on_floor(), "the giant stands on the terrain")
	assert_true(rg.hud.titan_bar.visible, "the Titan bar shows")
	assert_false(p.request_dodge(), "no dodging as a Titan")
	# run the clock out
	t.time_left = 0.05
	await physics_frames(10)
	assert_eq(t.state, TitanController.State.REVERTING)
	await physics_frames(int(TitanDB.REVERT_TIME * 60.0) + 10)
	assert_eq(t.state, TitanController.State.HUMAN)
	assert_near(p.model.scale.x, 1.0, 0.001)
	assert_near((p._body_shape.shape as CapsuleShape3D).height, 1.72, 0.001)
	assert_true(t.cooldown_left > 80.0, "a long recovery follows")
	_full_energy()
	assert_true(t.activation_error().begins_with("Recovering"), "and blocks a second rise")
	assert_true(p.sword.visible, "the blade is back")


func test_stability_breaks_to_a_quarter_health() -> void:
	await _open()
	await _move_to(-40, 20)
	var p := rg.player
	await _rise()
	var hp_before := p.stats.health
	var hit := Hit.make(100.0, Hit.Kind.HEAVY, null, Vector3.ZERO, 1.0)
	assert_true(p.take_hit(hit), "the Titan takes the hit")
	assert_near(p.stats.health, hp_before, 0.001, "health is untouched while giant")
	assert_near(p.titan.stability, p.titan.max_stability - 65.0, 0.01, "Stability absorbs it (armoured)")
	p.titan.stability = 1.0
	p.take_hit(Hit.make(50.0, Hit.Kind.HEAVY, null, Vector3.ZERO, 1.0))
	await physics_frames(5)
	assert_eq(p.titan.state, TitanController.State.REVERTING, "broken Stability ends the form")
	assert_true(p.stats.health <= p.stats.max_health * TitanDB.BROKEN_HEALTH + 0.01, "and leaves a quarter of health")


func test_vault_wall_breaks_only_for_a_titan_and_stays_broken() -> void:
	await _open()
	var w := rg.vault_wall
	assert_true(w.intact)
	var door := Vector3(w.global_position.x, 0, w.global_position.z)
	# a human sword can't open it: it is not a combatant at all
	assert_false(PlayerCombat.candidates_for(get_tree(), &"player").any(
		func(c: Dictionary) -> bool: return c.id == w), "the wall is not a sword target")
	await _move_to(door.x + 5.0, door.z)
	rg.player.facing = Vector3(-1, 0, 0)
	await _rise()
	rg.player.facing = Vector3(-1, 0, 0)
	var t := rg.player.titan
	assert_eq(t.state, TitanController.State.TITAN)
	t.attack()
	await physics_frames(40)
	assert_false(w.intact, "a Titan punch smashes it")
	assert_true(Campaign.is_destroyed("greece_vault"), "recorded in the world state")
	assert_true(rg.vault_cache != null, "the cache inside is reachable")
	rg._open_cache(rg.player, "greece_vault")
	assert_true(Campaign.world.flags.get("greece_vault_opened", false))
	var bag := Campaign.inventory.items.size()
	# reload the region: the door stays open, the cache stays empty
	Campaign.save_to_disk()
	rg.queue_free()
	await frames(2)
	Campaign.load_from_disk()
	await _open()
	assert_false(rg.vault_wall.intact, "still broken after a reload")
	assert_true(rg.vault_cache == null, "the cache pays out once")
	assert_eq(Campaign.inventory.items.size(), bag)


func test_watchman_hide_needs_a_titan_and_the_fight_ends() -> void:
	await _open()
	await _move_to(30, 28)
	var b := rg.spawn_colossus()
	await physics_frames(5)
	b.health = b.max_health * 0.36
	var p := rg.player
	var h := Hit.make(b.max_health * 0.05, Hit.Kind.HEAVY, p, Vector3.ZERO, 0.0)
	b.take_hit(h)
	await physics_frames(2)
	assert_true(b.hide_closed_flag, "the hide closes below 35%")
	var orb := rg.land.get_node_or_null("TitanOrb") as Pickup
	assert_true(orb != null, "a lasting energy orb drops")
	assert_true(orb.lasting and orb.amount >= p.stats.max_energy, "big enough to fill the bar")
	var before := b.health
	b.take_hit(Hit.make(100.0, Hit.Kind.HEAVY, p, Vector3.ZERO, 0.0))
	assert_near(before - b.health, 10.0, 1.0, "a human blow barely scratches the bronze")
	# rise and finish it
	await _rise()
	assert_true(p.titan.is_titan())
	before = b.health
	b.take_hit(Hit.make(100.0, Hit.Kind.HEAVY, p, Vector3.ZERO, 0.0))
	assert_near(before - b.health, 100.0, 1.0, "a Titan's blow lands in full")
	b.take_hit(Hit.make(b.health + 10.0, Hit.Kind.HEAVY, p, Vector3.ZERO, 0.0))
	await physics_frames(5)
	assert_true(Campaign.world.flags.get("colossus_defeated", false), "the watchman falls and stays fallen")
	assert_true(rg.colossus == null, "boss reference cleared")
