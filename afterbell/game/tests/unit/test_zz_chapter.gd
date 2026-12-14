extends TestCase
## End-to-end: a generated chapter. Walk into each arena, beat the waves and
## the guardian, and reach the exit gate. Named zz so it runs late.

var ch: Node3D


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(ch):
		ch.queue_free()
	Chapter.chapter_override = 0
	Campaign.new_campaign()
	await frames(2)


func _open(n: int) -> void:
	Chapter.chapter_override = n
	ch = (load("res://scenes/chapter/chapter.tscn") as PackedScene).instantiate()
	add_child(ch)
	await physics_frames(4)


## Runs the game for up to `seconds`, skipping dialogue and keeping the
## player alive, until `done` returns true.
func _pump(seconds: float, done: Callable) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		var box: DialogueBox = ch.hud.dialogue
		if box.is_open():
			box._next()
		ch.player.stats.heal(10000.0)
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func test_chapter_plays_from_spawn_to_exit_gate() -> void:
	Engine.time_scale = 3.0
	await _open(2)
	assert_eq(ch.chapter, 2)
	assert_true(ch.builder.arenas.size() >= 2, "chapter has arenas")
	assert_eq(ch.builder.shard_spots.size(), 3)
	assert_true(await _pump(10.0, func() -> bool: return ch.player.input_enabled), "intro finishes")

	for i in ch.builder.arenas.size():
		var a: Dictionary = ch.builder.arenas[i]
		ch.player.global_position = (a.center as Vector3) + Vector3.UP * 0.3
		ch.player.velocity = Vector3.ZERO
		assert_true(await _pump(2.0, func() -> bool: return ch.arena_state[i] != "idle"), "arena %d starts" % i)
		if a.boss:
			assert_true(await _pump(4.0, func() -> bool:
				return is_instance_valid(ch.boss) and ch.boss.process_mode == Node.PROCESS_MODE_INHERIT), "boss wakes")
			var bag := Campaign.inventory.items.size()
			ch.boss.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, ch.player))
			assert_true(await _pump(2.0, func() -> bool: return Campaign.inventory.items.size() >= bag + 2), "the Warden drops two pieces of gear")
			for it: Dictionary in Campaign.inventory.items.slice(bag):
				assert_true(ItemDB.rarity_index(str(it.rarity)) >= 2, "Warden gear is Rare or better")
			assert_true(await _pump(10.0, func() -> bool: return is_instance_valid(ch.exit_gate)), "exit gate opens")
		else:
			assert_true(not ch.alive.is_empty(), "arena %d spawned enemies" % i)
			var cleared := await _pump(12.0, func() -> bool:
				for e: Enemy in ch.alive.duplicate():
					if is_instance_valid(e) and e.is_alive():
						e.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, ch.player))
				return ch.arena_state[i] == "cleared")
			assert_true(cleared, "arena %d clears after its waves" % i)

	assert_true(2 in Campaign.completed, "chapter recorded as complete")
	assert_true(ch.run.kills > 0, "kills counted")
	ch._finish()
	assert_true(await _pump(4.0, func() -> bool:
		for c in ch.get_children():
			if c is ResultsPanel:
				return true
		return false), "results panel shows")
	assert_eq(Campaign.chapter, 3)


func test_final_chapter_builds() -> void:
	await _open(ChapterData.COUNT)
	assert_eq(ch.chapter, ChapterData.COUNT)
	assert_true(ch.builder.arenas.back().boss, "last arena holds the guardian")
	assert_true(is_instance_valid(ch.player))
