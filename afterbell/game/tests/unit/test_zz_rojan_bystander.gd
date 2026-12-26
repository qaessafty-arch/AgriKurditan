extends TestCase
## The man on the Old Village's square ("Kurdish Man" by AlaPasta): credited,
## within a villager's cost, on open ground, and he looks round and stoops.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func test_he_is_credited_with_his_licence() -> void:
	var txt := FileAccess.get_file_as_string(RojanBystander.DIR + "CREDITS.txt")
	for need in ["AlaPasta", "CC-BY 4.0", "sketchfab.com/3d-models/kurdish-man", "Changes made"]:
		assert_true(txt.contains(need), "CREDITS.txt has " + need)
	assert_true(str(TitleCredits.CREDITS).contains("\\\"Kurdish Man\\\" by AlaPasta") or str(TitleCredits.CREDITS).contains("\"Kurdish Man\" by AlaPasta"), "and the Credits screen")


func test_his_body_costs_no_more_than_a_villager() -> void:
	var man := RojanBystander.new()
	add_child(man)
	var ms := man.find_children("*", "MeshInstance3D", true, false)
	assert_eq(ms.size(), 1, "one draw")
	var mesh := (ms[0] as MeshInstance3D).mesh
	assert_true(mesh.get_faces().size() / 3 <= 18000, "%d triangles" % (mesh.get_faces().size() / 3))
	assert_near(mesh.get_aabb().size.y, 1.74, 0.03, "a man's height")
	assert_near(mesh.get_aabb().position.y, 0.0, 0.02, "feet on the ground")
	man.queue_free()


func test_he_looks_at_who_comes_near_and_stoops_at_a_shot() -> void:
	var man := RojanBystander.new()
	add_child(man)
	man.set_process(false)
	var who := Node3D.new()
	who.add_to_group(&"player")
	add_child(who)
	who.global_position = Vector3(3, 0, 3)
	var head := man.rig.find_bone("Head")
	var up := man.rig.get_bone_global_pose(head).origin.y
	for i in 120:
		man.pose(1.0 / 60.0)
	assert_near(man._look, PI / 4, 0.05, "looks at them")
	who.global_position = Vector3(0, 0, -5)
	for i in 240:
		man.pose(1.0 / 60.0)
	assert_true(absf(man._look) < 0.25, "not round behind him")
	man.heard_shot(who, Vector3(0, 0, 40), 250.0)
	for i in 60:
		man.pose(1.0 / 60.0)
	assert_true(man.rig.get_bone_global_pose(head).origin.y < up - 0.02, "gets down")
	assert_true(man.rig.get_bone_global_pose(head).origin.z > 0.1, "forwards")
	for i in 900:
		man.pose(1.0 / 60.0)
	assert_near(man.rig.get_bone_global_pose(head).origin.y, up, 0.01, "and up again when it is quiet")
	who.queue_free()
	man.queue_free()


func test_he_stands_on_open_ground_in_the_old_village() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var man := rj.settlements.get_node_or_null("Bystander") as RojanBystander
	assert_true(man != null, "he is there")
	var p := man.global_position
	assert_near(p.y, rj.terrain.height(p.x, p.z), 0.02, "on the ground")
	assert_true(p.distance_to(rj.terrain.ground(RojanTerrain.PLACES.old_village.at)) < 30.0, "on the square")
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.35
	q.shape = ball
	q.transform.origin = p + Vector3.UP * 0.9
	q.collision_mask = 1
	rj.player.teleport_to(p + Vector3(0, 0.3, 3))
	await physics_frames(10)
	var own := (man.get_child(1) as CollisionObject3D).get_rid()
	q.exclude = [own]
	assert_true(rj.get_world_3d().direct_space_state.intersect_shape(q).is_empty(), "nothing built into him")
