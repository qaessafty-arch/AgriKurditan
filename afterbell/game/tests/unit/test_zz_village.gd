extends TestCase
## Test the reconstructed timber village of Ash: houses are assembled from
## real kit pieces (not boxes) and merged to a few draw calls each, the
## dressing (well, tower, stalls, wagons, bunting, lantern posts) is
## built, lanterns get lights, and every door has a reachable outside spot.

var rg: Region


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	await frames(2)


func test_house_is_assembled_from_kit_pieces() -> void:
	var mk := ModuleKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var info := VillageHouse.build(mk, Transform3D.IDENTITY, 3, 4, 2, rng)
	assert_true(mk.pieces > 60, "walls, windows, shutters, corners, roof: dozens of pieces")
	var mesh := mk.commit()
	assert_true(mesh.get_surface_count() <= 12, "merged to one surface per material")
	assert_true(mesh.get_surface_count() > 4, "plaster, brick, wood, tiles, glass at least")
	assert_eq(info.size, Vector3(6, 6, 8))
	var aabb := mesh.get_aabb()
	assert_true(aabb.size.y > 9.0, "two storeys and a pitched roof")


func test_every_footprint_has_a_roof() -> void:
	for s: Array in VillageHouse.SIZES:
		assert_true(ModuleKit.has_piece("Roof_RoundTiles_%dx%d" % [int(s[0]) * 2, int(s[1]) * 2]), str(s))
		assert_true(ModuleKit.has_piece("Roof_Front_Brick%d" % [int(s[0]) * 2]), str(s))


func test_ash_village_is_dressed() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	var houses := rg.find_children("Houses", "MeshInstance3D", true, false)
	assert_eq(houses.size(), 1, "the houses are one merged mesh")
	var hm: Mesh = (houses[0] as MeshInstance3D).mesh
	assert_true(hm.get_surface_count() <= 12, "one surface per kit material")
	assert_true(hm.get_aabb().size.x > 20.0 and hm.get_aabb().size.z > 30.0, "spans the village")
	assert_eq(rg.find_children("Dressing", "MeshInstance3D", true, false).size(), 1)
	assert_eq(rg.find_children("Cloth", "MeshInstance3D", true, false).size(), 1)
	var d: Dictionary = RegionData.region("ash").dressing
	assert_eq(rg.builder.lamps.size(), d.lamps.size(), "a light per lantern post")
	assert_eq(rg.builder.doors.size(), RegionData.region("ash").houses.size())
	for door: Array in rg.builder.doors:
		var out: Vector3 = door[1]
		assert_true(absf(out.y - rg.builder.height_at(out.x, out.z)) < 0.05, "door step on the ground")
