extends TestCase
## Gate, notice board and bench interactions through the real detector.

var player: Player
var messages: Array = []


func before_each() -> void:
	messages.clear()
	Events.message_requested.connect(_on_message)
	player = Player.new()
	add_child(player)
	await physics_frames(2)


func after_each() -> void:
	Events.message_requested.disconnect(_on_message)
	for c in get_children():
		c.queue_free()


func _on_message(t: String, b: String) -> void:
	messages.append([t, b])


func test_gate_open_close_and_pass_through() -> void:
	var gate := Gate.create_gate(false)
	gate.position = Vector2(0, -60)
	add_child(gate)
	await physics_frames(3)
	assert_true(player.detector.current == gate.interactable, "gate detected")
	assert_eq(player.detector.current.get_prompt()["text"], tr("PROMPT_OPEN"))
	# closed: walking north is blocked
	player.input_override = Vector2.UP
	await physics_frames(40)
	assert_true(player.global_position.y > -60.0, "blocked by closed gate")
	player.input_override = Vector2.ZERO
	assert_true(player.try_interact(), "interacted")
	assert_true(gate.is_open, "gate opened")
	await physics_frames(2)
	assert_eq(player.detector.current.get_prompt()["text"], tr("PROMPT_CLOSE"))
	# standing in the opening: refuses to close
	player.global_position = Vector2(0, -62)
	await physics_frames(2)
	gate.interactable.interact(player)
	assert_true(gate.is_open, "did not close on the player")
	assert_eq(messages.size(), 1, "explained why")
	# walk through
	player.input_override = Vector2.UP
	await physics_frames(40)
	assert_true(player.global_position.y < -100.0, "walked through: %.1f" % player.global_position.y)


func test_read_notice() -> void:
	var board := Prop.create("notice_board")
	board.position = Vector2(0, -20)
	var r := ReadInteractable.new()
	r.title_key = "NOTICE_TITLE"
	r.body_key = "NOTICE_BODY"
	r.prompt_key = "PROMPT_READ"
	r.set_reach_rect(Rect2(-52, -8, 104, 56))
	board.add_child(r)
	add_child(board)
	await physics_frames(3)
	assert_true(player.try_interact(), "interacted")
	assert_eq(messages.size(), 1)
	assert_eq(messages[0][1], tr("NOTICE_BODY"))


func test_sit_and_stand() -> void:
	var bench := Prop.create("bench")
	bench.position = Vector2(0, -40)
	var seat := SeatInteractable.new()
	seat.seats.append(Vector2(-30, -14))
	seat.seats.append(Vector2(30, -14))
	seat.prompt_key = "PROMPT_SIT"
	seat.set_reach_rect(Rect2(-64, -36, 128, 56))
	bench.add_child(seat)
	add_child(bench)
	await physics_frames(3)
	assert_true(player.try_interact())
	assert_eq(player.mode_name(), "sit")
	assert_eq(player.rig.anim, "sit")
	assert_near(player.global_position.distance_to(bench.position + Vector2(-30, -14)), 0.0, 32.0 + 0.1, "seated on a seat")
	# second character cannot take the same seat
	var other := Player.new()
	add_child(other)
	other.global_position = player.global_position + Vector2(0, 20)
	var free := seat.free_seat_near(other)
	assert_true(free >= 0 and seat.to_global(seat.seats[free]).distance_to(player.global_position) > 1.0, "other seat offered")
	# moving stands up
	player.input_override = Vector2.DOWN
	await physics_frames(3)
	assert_eq(player.mode_name(), "walk")
	other.queue_free()


func test_no_prompt_when_nothing_near() -> void:
	await physics_frames(2)
	assert_true(player.detector.current == null)
	assert_false(player.try_interact())
