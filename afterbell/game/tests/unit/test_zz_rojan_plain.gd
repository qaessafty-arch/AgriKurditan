extends TestCase
## The south-east plain on the map itself (F77): Market Town and its covered
## market, the jetties, rowing, swimming and fishing on the Long Lake.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _ray(at: Vector3, down := 6.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * down, 1)
	var hit := rj.get_world_3d().direct_space_state.intersect_ray(q)
	return NAN if hit.is_empty() else (hit.position as Vector3).y


func test_the_town_the_lake_and_what_is_done_there() -> void:
	# one map for all of it: it takes a while to go up
	var s := rj.settlements
	var c: Vector2 = RojanTerrain.PLACES.market_town.at
	var homes := s.buildings.filter(func(b: Node3D) -> bool: return Vector2(b.position.x, b.position.z).distance_to(c) < 92.0)
	assert_true(homes.size() >= 30, "a town of houses (%d)" % homes.size())
	for b: Node3D in homes:
		assert_true(Vector2(b.position.x, b.position.z).distance_to(c) > RojanTown.SQUARE, "the square is open")
		assert_true(rj.terrain.road_distance(Vector2(b.position.x, b.position.z)) > 3.0, "%s is off the road" % b.name)
	assert_true(s.get_node_or_null("CoveredMarket") != null, "the covered market")
	assert_true(s.get_node_or_null("Town_market_folk") != null, "with people at the stalls")
	assert_true(s.get_node_or_null("Folk_market_town") != null, "and people of its own")
	# four metres along the aisle: a low table stands in the very middle
	var aisle := RojanTown._at(s, c, -(RojanTerrain.PLACES.lake_landing.at - c).angle(), 4.0, 0.0, 2.0)
	var floor_y := _ray(aisle)
	assert_near(floor_y, rj.terrain.height(c.x, c.y) + 0.06, 0.05, "its floor can be walked on")
	# the jetties carry you
	for j: Dictionary in RojanShore.jetties():
		var q: Vector2 = j.base + (j.dir as Vector2) * (float(j.long) * 0.5)
		assert_near(_ray(Vector3(q.x, rj.terrain.lake2_level + 3.0, q.y)), rj.terrain.lake2_level + RojanShore.DECK + 0.02, 0.06, "the %s jetty" % j.id)
	# swimming
	var p := rj.player
	p.teleport_to(Vector3(RojanLake.AT.x + 40.0, rj.terrain.lake2_level - 1.2, RojanLake.AT.y + 30.0))
	await physics_frames(40)
	assert_true(p.traversal.swimming, "the lake is swum in")
	assert_true(p.global_position.y > rj.terrain.lake2_level - 2.0, "at the surface")
	# into the boat from the water, and rowing
	var boat := rj.rides.boats[0]
	assert_near(boat.global_position.y, rj.terrain.lake2_level + RowBoat.FLOATS, 0.1, "it floats")
	p.teleport_to(boat.global_position + Vector3(1.4, -0.9, 0.0))
	await physics_frames(30)
	assert_true(p.saddle.get_on(boat), "climbed into")
	for i in 110:
		if p.saddle.riding():
			break
		await physics_frames(1)
	assert_true(p.saddle.riding(), "seated")
	var from := boat.global_position
	for i in 240:
		boat.ride_step(1.0 / 60.0, boat.forward(), false)
	assert_true(boat.global_position.distance_to(from) > 5.0, "it is rowed (%.1f m)" % boat.global_position.distance_to(from))
	assert_true(boat.strokes >= 1, "stroke by stroke")
	# it does not climb the shore
	boat.yaw = (rj.rides.boats[0].global_position - Vector3(RojanLake.AT.x, 0, RojanLake.AT.y)).signed_angle_to(Vector3.BACK, Vector3.DOWN)
	for i in 2400:
		boat.ride_step(1.0 / 60.0, boat.forward(), true)
		if boat.aground:
			break
	assert_true(RojanLake.off(Vector2(boat.global_position.x, boat.global_position.z)) < 1.0, "it takes the ground at the shore")
	p.saddle.throw_off()
	await physics_frames(10)
	# fishing
	var f := rj.fishing
	var spot: Dictionary = f._spots.landing
	p.teleport_to(spot.out)
	await physics_frames(40)
	assert_true(f.sit("landing"), "a seat at the jetty's end")
	await physics_frames(50)
	f.pull()
	assert_eq(f.caught, 0, "nothing bites at once")
	var had := int(rj.land.goods.fish)
	f._t = 0.0
	f._process(0.02)
	assert_eq(f.state, "bite")
	assert_eq(p.seat.prompt, "Pull!")
	f.pull()
	assert_eq(f.caught, 1, "in time")
	assert_eq(int(rj.land.goods.fish), had + 1, "and it is in the stores")
	p.seat.leave()
	assert_eq(f.at, "", "up again")
	# the save keeps the boats where they are
	var d := RojanSave.capture(rj)
	assert_true(d.rides.has("boat") and d.rides.has("boat_west"))
	assert_true(RojanRides.parse(d.rides) != null, "and reads back")
