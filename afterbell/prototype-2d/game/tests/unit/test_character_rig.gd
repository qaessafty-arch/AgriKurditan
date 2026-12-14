extends TestCase


func test_facing_and_animation() -> void:
	var rig := CharacterRig.new()
	add_child(rig)
	rig.face(Vector2(-1, 0.2))
	assert_eq(rig.direction, "side")
	assert_true(rig.flip)
	rig.face(Vector2(0.3, 1))
	assert_eq(rig.direction, "down")
	assert_false(rig.flip)
	rig.play("walk")
	await frames(30)
	assert_true(rig.current_frame() > 0, "frames advance")
	rig.play("sit")
	assert_eq(rig.current_frame(), 0, "restarts on change")
	rig.queue_free()


func test_layout_matches_textures() -> void:
	var layout: Dictionary = Assets.character_layout
	var rows := 0
	for a: String in layout["animations"]:
		rows += (layout["animations"][a]["rows"] as Dictionary).size()
	for layer in ["shoes", "legs", "torso", "body", "face", "hair_short", "hair_long"]:
		var tex := Assets.character_texture(layer)
		assert_eq(tex.get_width(), int(layout["frame_size"][0]) * int(layout["columns"]), layer + " width")
		assert_eq(tex.get_height(), int(layout["frame_size"][1]) * rows, layer + " height")


func test_appearance_roundtrip() -> void:
	var a := CharacterAppearance.new()
	a.hair_style = "bun"
	a.top = Color("2f7f7a")
	var b := CharacterAppearance.from_dict(a.to_dict(), Assets.character_layout["hair_styles"])
	assert_eq(b.hair_style, "bun")
	assert_true(b.top.is_equal_approx(a.top))
	var bad := CharacterAppearance.from_dict({"hair_style": "mohawk-of-doom", "top": "not-a-colour"}, Assets.character_layout["hair_styles"])
	assert_eq(bad.hair_style, "short", "unknown style rejected")
