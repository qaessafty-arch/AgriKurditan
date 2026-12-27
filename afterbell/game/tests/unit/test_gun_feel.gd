extends TestCase
## Rounds land on the body they are aimed at, and each gun has its own
## voice, heard late and dull from far off.


class Man:
	extends Node3D
	var tall := 1.62
	var prone := false
	func head_point() -> Vector3:
		return global_position + Vector3.UP * tall


func _man(at := Vector3(0, 0, -20)) -> Man:
	var m := Man.new()
	add_child(m)
	m.global_position = at
	return m


func _hits(m: Man, x: float, y: float) -> bool:
	return not Firearm.pick(Vector3(x, y, 0), Vector3.FORWARD, 100.0, [m], 0.6, 1.1, BodyShape.WIDE).is_empty()


## A round went through the shins and the crown, and one that passed half a
## metre beside the chest counted.
func test_a_round_hits_the_figure_and_nothing_beside_it() -> void:
	var m := _man()
	for y: float in [0.2, 0.5, 1.1, 1.6]:
		assert_true(_hits(m, 0.0, y), "in the middle, %.1f m up" % y)
	assert_false(_hits(m, 0.45, 1.1), "beside the chest")
	assert_false(_hits(m, 0.0, 2.1), "over the head")
	m.tall = 1.05
	assert_false(_hits(m, 0.0, 1.6), "over one who crouches")
	m.free()


func test_the_first_of_two_is_hit_and_a_wall_covers() -> void:
	var a := _man()
	var b := _man(Vector3(0.1, 0, -35))
	var got := Firearm.pick(Vector3(0, 1.2, 0), Vector3.FORWARD, 100.0, [b, a], 0.6, 1.1, BodyShape.WIDE)
	assert_eq(got.get("node"), a)
	assert_near(float(got.distance), 20.0, 0.5)
	assert_true(Firearm.pick(Vector3(0, 1.2, 0), Vector3.FORWARD, 15.0, [b, a], 0.6, 1.1, BodyShape.WIDE).is_empty(), "behind the wall")
	a.free()
	b.free()


func test_a_leg_costs_less_and_one_lying_keeps_the_old_mark() -> void:
	var m := _man()
	assert_eq(BodyShape.share(m, m.global_position + Vector3.UP * 0.4), BodyShape.LEG)
	assert_eq(BodyShape.share(m, m.global_position + Vector3.UP * 1.2), 1.0)
	m.prone = true
	assert_true(BodyShape.line(m).is_empty())
	assert_eq(BodyShape.share(m, m.global_position), 1.0)
	m.free()


func test_a_far_shot_is_heard_late_and_from_the_far_recording() -> void:
	assert_eq(GunVoice.delay(5.0), 0.0)
	assert_near(GunVoice.delay(343.0), 1.0, 0.001)
	assert_near(GunVoice.blend(10.0).x, 1.0, 0.001)
	assert_near(GunVoice.blend(400.0).y, 1.0, 0.001)
	assert_true(GunVoice.HEARD > 500.0, "a shot carries over the valley")


func test_every_gun_sound_is_there_and_no_two_guns_share_a_report() -> void:
	for id in GunVoice.files():
		assert_true(Sfx.stream(id) != null, str(id))
	var seen := {}
	for g: String in GunModels.ORDER:
		var data := (Sfx.stream(StringName("shot_%s_0" % g)) as AudioStreamWAV).data
		var key := hash(data)
		assert_false(seen.has(key), "%s sounds like %s" % [g, seen.get(key)])
		seen[key] = g


func test_each_way_of_loading_is_heard_once_in_order() -> void:
	for g: String in GunModels.ORDER:
		var whole := GunVoice.loading(g, 0.0, 1.0)
		var parts: Array[StringName] = []
		var was := 0.0
		for i in range(1, 121):
			parts.append_array(GunVoice.loading(g, was, i / 120.0))
			was = i / 120.0
		assert_eq(parts, whole, g)
		assert_true(whole.size() >= 3, "%s: %d parts" % [g, whole.size()])


func test_guns_keep_their_pictures_under_the_detail() -> void:
	for g: String in GunModels.ORDER:
		var m := GunModels.mesh(g)
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s) as ShaderMaterial
			assert_true(mat != null, "%s surface %d" % [g, s])
			if mat:
				assert_true(mat.get_shader_parameter("colour_map") != null, g)
