extends TestCase
## The Ultra preset: richer than high where it costs the GPU (sun cascades,
## shadow reach, multisampling), the same as high elsewhere; and the terrain
## shader with its patch variation still compiles and builds a land.

var _q: Variant
var rg: Region


func before_each() -> void:
	_q = Settings.get_value("graphics/quality")


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Settings.set_value("graphics/quality", _q, false)
	Settings.apply()
	await frames(2)


func test_quality_order() -> void:
	Settings.set_value("graphics/quality", "ultra", false)
	assert_eq(Settings.get_value("graphics/quality"), "ultra", "ultra is accepted")
	assert_eq(Settings.quality_value(1, 2, 3, 4), 4, "ultra value")
	assert_eq(Settings.quality_value(1, 2, 3), 3, "ultra falls back to high")
	assert_true(Settings.quality_at_least("high"), "ultra counts as high")
	Settings.set_value("graphics/quality", "high", false)
	assert_false(Settings.quality_at_least("ultra"), "high is not ultra")
	assert_true(Settings.quality_at_least("medium"), "high is at least medium")
	Settings.set_value("graphics/quality", "low", false)
	assert_false(Settings.quality_at_least("medium"), "low is the floor")


func test_ultra_sun_and_msaa() -> void:
	var sun := DirectionalLight3D.new()
	add_child(sun)
	for dim in [&"greece", &"ash"]:
		Settings.set_value("graphics/quality", "ultra", false)
		Atmosphere.configure_sun(sun, dim)
		assert_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "ultra: 4 cascades")
		assert_near(sun.directional_shadow_max_distance, 95.0, 0.01, "ultra: far shadows")
		DimensionStyles.configure_sun(sun, dim)
		assert_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "ultra styles: 4 cascades")
		Settings.set_value("graphics/quality", "high", false)
		Atmosphere.configure_sun(sun, dim)
		assert_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "high: 2 cascades")
		assert_near(sun.directional_shadow_max_distance, 60.0, 0.01, "high: 60 m")
	sun.queue_free()
	Settings.set_value("graphics/quality", "ultra", false)
	Settings.apply()
	assert_eq(get_viewport().msaa_3d, Viewport.MSAA_4X, "ultra: 4x msaa")
	Settings.set_value("graphics/quality", "high", false)
	Settings.apply()
	assert_true(get_viewport().msaa_3d != Viewport.MSAA_4X, "high keeps the project msaa")


func test_terrain_builds_on_ultra() -> void:
	Settings.set_value("graphics/quality", "ultra", false)
	Region.region_override = "greywood"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	var found := false
	for mi in rg.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader \
				and (m as ShaderMaterial).shader.resource_path.ends_with("terrain.gdshader"):
			found = true
			assert_true((m as ShaderMaterial).shader.code.contains("stony"), "terrain shader has the patch variation")
			break
	assert_true(found, "the land is drawn with the terrain shader")
