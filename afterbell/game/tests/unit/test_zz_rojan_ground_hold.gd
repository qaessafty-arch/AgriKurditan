extends TestCase
## Nobody falls through Rojan's ground after a long jump (docs/BUGS.md B20).


func test_a_long_jump_never_drops_the_player_through_the_ground() -> void:
	Campaign.new_campaign()
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	# far off, where neither the drawn nor the solid ground is ready (B20)
	for to: Vector2 in [Vector2(-1600.0, 900.0), Vector2(900.0, 400.0)]:
		rj.player.teleport_to(rj.terrain.ground(to) + Vector3.UP * 0.3)
		var low := 0.0
		for i in 150:
			await physics_frames(1)
			var p := rj.player.global_position
			low = minf(low, p.y - rj.terrain.height(p.x, p.z))
		assert_true(low > -1.8, "caught at once at %s (sank %.1f m)" % [to, -low])
		var end := rj.player.global_position
		assert_true(Vector2(end.x, end.z).distance_to(to) < 12.0, "and left where the jump went")
	rj.queue_free()
