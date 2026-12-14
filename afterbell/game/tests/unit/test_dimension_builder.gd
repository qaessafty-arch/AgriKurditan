extends TestCase
## Every generated dimension builds a connected, walkable route.


func test_every_dimension_builds() -> void:
	for n in range(2, 13):
		var dim := ChapterData.dimension_of(n)
		var holder := Node3D.new()
		add_child(holder)
		var b := DimensionBuilder.new(dim, n)
		var root := b.build(holder)
		assert_true(root != null, "%s root" % dim)
		assert_eq(b.arenas.size(), 4, "%s arenas" % dim)
		assert_true(b.arenas[3].boss, "%s last arena is the boss" % dim)
		assert_eq(b.lore_spots.size(), 2, "%s lore" % dim)
		assert_eq(b.shard_spots.size(), 3, "%s shards" % dim)
		assert_true(b.body.get_child_count() > 20, "%s colliders" % dim)
		holder.queue_free()
		await frames(1)


func test_floor_under_every_arena_centre() -> void:
	# one ground world and one island world
	for dim: StringName in [&"mesopotamia", &"greece"]:
		var holder := Node3D.new()
		add_child(holder)
		var b := DimensionBuilder.new(dim, 2)
		b.build(holder)
		await physics_frames(2)
		var space := holder.get_world_3d().direct_space_state
		for a in b.arenas:
			var c: Vector3 = a.center
			var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 3, c + Vector3.DOWN * 3, 1)
			assert_true(not space.intersect_ray(q).is_empty(), "%s floor at %s" % [dim, c])
		holder.queue_free()
		await frames(1)
