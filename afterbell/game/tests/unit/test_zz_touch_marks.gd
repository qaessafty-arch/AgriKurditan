extends TestCase
## The goal's sign in the world never lies over a button (B63).


func test_a_sign_is_not_drawn_on_a_button() -> void:
	var b := TouchButton.new()
	add_child(b)
	b.stand(Vector2(900, 500), 50.0)
	await frames(1)
	assert_true(TouchControl.any_at(get_tree(), Vector2(900, 500)), "on it")
	assert_true(TouchControl.any_at(get_tree(), Vector2(900, 420)), "its text would be")
	assert_false(TouchControl.any_at(get_tree(), Vector2(640, 200)), "free there")
	b.visible = false
	assert_false(TouchControl.any_at(get_tree(), Vector2(900, 500)), "nothing is shown there")
	b.queue_free()
