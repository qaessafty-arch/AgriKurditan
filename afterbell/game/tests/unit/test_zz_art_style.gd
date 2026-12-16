extends TestCase
## Every chapter is its own dimension: a distinct art style, a tint and play
## rules that apply in the chapter and clear outside it.


func after_each() -> void:
	ArtStyle.clear()
	await frames(1)


func test_every_chapter_has_a_distinct_style() -> void:
	var seen := {}
	for n in range(1, ChapterData.COUNT + 1):
		var s := ArtStyle.of(n)
		assert_false(s.is_empty(), "chapter %d has a style" % n)
		assert_true(ArtStyle.MODES.has(String(s.id)), "known shader mode for %s" % s.id)
		assert_false(seen.has(s.id), "style %s used once" % s.id)
		seen[s.id] = true
	assert_eq(seen.size(), 12)


func test_rules_apply_and_clear() -> void:
	ArtStyle.apply_chapter(7)
	assert_near(float(ArtStyle.rule("gravity")), 0.55, 0.001, "glass is floaty")
	assert_near(float(ArtStyle.rule("speed")), 1.0, 0.001, "unset rules are neutral")
	ArtStyle.apply_chapter(12)
	assert_true(float(ArtStyle.rule("bullet_time", 0.0)) > 0.0, "matrix bends time")
	ArtStyle.clear()
	assert_near(float(ArtStyle.rule("gravity")), 1.0, 0.001, "cleared outside chapters")
	assert_eq(ArtStyle.current, -1)


func test_overlay_uses_the_chapter_mode() -> void:
	for n in [1, 5, 12]:
		var layer := ArtStyle.make_overlay(n)
		var rect := layer.get_node("Pass") as ColorRect
		var m := rect.material as ShaderMaterial
		assert_eq(int(m.get_shader_parameter("mode")), ArtStyle.GRADE_MODE, "light grade by default")
		Settings.set_value("graphics/chapter_styles", true, false)
		assert_eq(int(m.get_shader_parameter("mode")), int(ArtStyle.MODES[ArtStyle.of(n).id]), "bold style on")
		Settings.set_value("graphics/chapter_styles", false, false)
		assert_true(m.shader.code.contains("glyph_rain"), "style shader loaded")
		add_child(layer)
		layer.free()


func test_style_damage_rules() -> void:
	var stats := PlayerStats.new()
	add_child(stats)
	ArtStyle.apply_chapter(3)   # minimalism: hits taken x1.5
	stats.damage(10.0, true)
	assert_near(stats.health, stats.max_health - 15.0, 0.01)
	ArtStyle.clear()
	stats.damage(10.0, true)
	assert_near(stats.health, stats.max_health - 25.0, 0.01)
	stats.queue_free()
