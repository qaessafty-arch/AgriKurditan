extends TestCase

var stats: PlayerStats


func before_each() -> void:
	stats = PlayerStats.new()
	add_child(stats)


func test_stamina_spend_and_regen() -> void:
	assert_true(stats.spend_stamina(30.0), "can spend")
	assert_near(stats.stamina, 70.0, 0.01)
	await physics_frames(10)   # still inside the regen delay
	assert_near(stats.stamina, 70.0, 0.01, "no regen during delay")
	await get_tree().create_timer(1.2, false, true).timeout
	assert_true(stats.stamina > 75.0, "regenerates after the delay")


func test_exhaustion_blocks_until_recovered() -> void:
	stats.drain_stamina(200.0)
	assert_true(stats.exhausted)
	assert_false(stats.spend_stamina(1.0), "exhausted cannot spend")
	stats.stamina = PlayerStats.STAMINA_RECOVER_AT + 1.0
	stats._stamina_wait = 0.0
	await physics_frames(2)
	assert_false(stats.exhausted, "recovers at threshold")


func test_energy_and_damage() -> void:
	assert_true(stats.can_spend_energy(20.0))
	stats.spend_energy(95.0)
	assert_false(stats.can_spend_energy(20.0), "cannot afford")
	stats.damage(500.0)
	assert_true(stats.health >= 1.0, "slice never kills the player outright")
	stats.heal_full()
	assert_near(stats.health, 100.0, 0.01)
