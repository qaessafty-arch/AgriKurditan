extends TestCase
## Rojan, polish pass 2: eight civilian hamlets on the map, with their own
## houses, a well and a fire each. Every hamlet has houses in its ground,
## they stand off the roads and off the river, the hamlets sit apart from
## one another, and none of them holds soldiers.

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
	await physics_frames(30)


func test_every_hamlet_has_houses() -> void:
	await _load()
	var s := rj.settlements
	for id in RojanSettlements.HAMLET_IDS:
		var c: Vector2 = RojanTerrain.PLACES[id].at
		var r: float = RojanTerrain.PLACES[id].radius
		var n := 0
		for b: Node3D in s.buildings:
			if Vector2(b.position.x, b.position.z).distance_to(c) < r + 20.0:
				n += 1
		assert_true(n >= 8, "%s has at least 8 houses (got %d)" % [id, n])


func test_houses_stand_off_roads_and_river() -> void:
	await _load()
	var s := rj.settlements
	for id in RojanSettlements.HAMLET_IDS:
		var c: Vector2 = RojanTerrain.PLACES[id].at
		var r: float = RojanTerrain.PLACES[id].radius
		for b: Node3D in s.buildings:
			var p := Vector2(b.position.x, b.position.z)
			if p.distance_to(c) > r + 20.0:
				continue
			assert_true(rj.terrain.road_distance(p) > 2.0, "%s: a house is on a road at %s" % [id, p])
			assert_true(rj.terrain.river_distance(p) > 8.0, "%s: a house is in the river at %s" % [id, p])


func test_hamlets_sit_apart() -> void:
	for i in RojanSettlements.HAMLET_IDS.size():
		for j in range(i + 1, RojanSettlements.HAMLET_IDS.size()):
			var a: Vector2 = RojanTerrain.PLACES[RojanSettlements.HAMLET_IDS[i]].at
			var b: Vector2 = RojanTerrain.PLACES[RojanSettlements.HAMLET_IDS[j]].at
			assert_true(a.distance_to(b) > 300.0,
				"%s and %s are %.0f m apart" % [RojanSettlements.HAMLET_IDS[i], RojanSettlements.HAMLET_IDS[j], a.distance_to(b)])


func test_hamlets_hold_no_soldiers() -> void:
	await _load()
	for soldier in rj.forces.soldiers:
		assert_false(soldier.place in RojanSettlements.HAMLET_IDS, "a soldier stands in a hamlet (%s)" % soldier.place)
