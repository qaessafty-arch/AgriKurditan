extends TestCase
## The Ultra preset: richer than high where it costs the GPU
## (multisampling), the same as high elsewhere.

var _q: Variant


func before_each() -> void:
	_q = Settings.get_value("graphics/quality")


func after_each() -> void:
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


func test_ultra_msaa() -> void:
	Settings.set_value("graphics/quality", "ultra", false)
	Settings.apply()
	assert_eq(get_viewport().msaa_3d, Viewport.MSAA_4X, "ultra: 4x msaa")
	Settings.set_value("graphics/quality", "high", false)
	Settings.apply()
	assert_eq(get_viewport().msaa_3d, Viewport.MSAA_4X, "high on a computer: 4x too")
	Settings.as_phone = true
	Settings.apply()
	assert_eq(get_viewport().msaa_3d, Viewport.MSAA_2X, "high on a phone keeps the project's 2x")
	Settings.as_phone = false
