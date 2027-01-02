extends TestCase
## The named graphics profiles, the phone's pace and the lens (master brief).


func after_each() -> void:
	Settings.set_value("graphics/profile", "medium", false)
	Settings.set_value("graphics/quality", "medium", false)


func test_every_profile_is_whole_and_valid() -> void:
	for id: String in DeviceProfile.PROFILES:
		for key: String in DeviceProfile.IN_PROFILE:
			assert_true(DeviceProfile.PROFILES[id].has(key), "%s says %s" % [id, key])
			assert_true(Settings.validate(key, DeviceProfile.PROFILES[id][key]) != null, "%s: %s is allowed" % [id, key])


func test_choosing_one_sets_its_values_and_a_change_makes_it_your_own() -> void:
	Settings.set_value("graphics/profile", "mobile", false)
	assert_eq(Settings.get_value("graphics/quality"), "high")
	assert_near(Settings.get_value("graphics/resolution_scale"), 0.85, 0.001)
	assert_true(Settings.get_value("graphics/keep_cool"))
	assert_false(RojanLens.allowed("graphics/motion_blur"), "no blur on the phone's")
	assert_eq(Settings.get_value("graphics/profile"), "mobile")
	Settings.set_value("graphics/quality", "low", false)
	assert_eq(Settings.get_value("graphics/profile"), "own")


func test_a_slow_phone_draws_smaller_and_comes_back() -> void:
	var p := FramePace.new()
	var now := 0.9
	for i in 200:
		now = p.step(now, 0.030, 1.0 / 60.0, 0.03, 0.9)
	assert_near(now, 0.85, 0.001, "six slow seconds: one step smaller")
	for i in 4000:
		now = p.step(now, 0.030, 1.0 / 60.0, 0.03, 0.9)
	assert_near(now, FramePace.LEAST, 0.001, "never under the least")
	for i in 20000:
		now = p.step(now, 0.0166, 1.0 / 60.0, 0.0166, 0.9)
	assert_near(now, 0.9, 0.001, "and back to what was chosen")
	p.free()


func test_the_sun_has_rays_only_when_low() -> void:
	assert_true(RojanLens.strength(0.12) > 0.8)
	assert_eq(RojanLens.strength(0.9), 0.0, "none at noon")
	assert_eq(RojanLens.strength(-0.2), 0.0, "none at night")


func test_leaves_and_powder_only_where_they_belong() -> void:
	assert_eq(RojanDrift.leaf_share("autumn", 0), 0.0, "no trees, no leaves")
	assert_eq(RojanDrift.leaf_share("winter", 9), 0.0)
	assert_near(RojanDrift.leaf_share("autumn", 9), 1.0, 0.001)
	assert_eq(RojanDrift.powder_share(0.0, 2.0, 0), 0.0, "no snow lying")
	assert_true(RojanDrift.powder_share(1.0, 2.0, 0) > RojanDrift.powder_share(1.0, 2.0, 9), "less among trees")
	assert_eq(RojanDrift.powder_share(1.0, 60.0, 0), 0.0, "none from the air")
