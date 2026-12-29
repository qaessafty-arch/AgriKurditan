extends TestCase
## The first screen: the player's own Rojan fighter, their clothes, and where
## the Rojan missions stand.


func after_each() -> void:
	Screen.force("")


func test_the_line_says_where_rojan_stands() -> void:
	assert_true(TitleScreen.rojan_line({}).contains("The Road to the Village"), "no save: the first mission")
	var log := QuestLog.new()
	log.start(QuestsRojan.ROAD)
	assert_true(TitleScreen.rojan_line({"mission": log.to_dict()}).contains("Speak with the commander"), "under way: what is asked now")
	for s: Dictionary in QuestDB.quest(QuestsRojan.ROAD).steps:
		log.notify(s.type, s.target)
	assert_true(TitleScreen.rojan_line({"mission": log.to_dict()}).contains("The Medicine Box"), "done: the next one")


func test_the_clothes_change_and_are_kept() -> void:
	var was: int = Net.profile.outfit
	Net.profile.outfit = 3
	var t := (load(TitleScreen.SCENE_PATH) as PackedScene).instantiate() as TitleScreen
	add_child(t)
	await frames(2)
	assert_eq(t.stage.fighter.outfit_variant, "3", "the fighter wears the chosen look")
	assert_true(RojanKit.hold_of(t.stage.fighter) != null, "with a rifle in hand")
	var b := t._card.find_children("*", "Button", true, false)
	(b[0] as Button).pressed.emit()
	assert_true(t.fitting != null, "the fitting room opens")
	assert_true(not t._card.is_visible_in_tree(), "in place of the menu")
	t.fitting.show_page(3)
	t.fitting.look = 1
	t.fitting._show_all()
	t.fitting.done()
	await frames(2)
	assert_eq([t.stage.look, int(Net.profile.outfit)], [1, 1], "other clothes, and kept")
	assert_true(t._card.is_visible_in_tree(), "and the menu is back")
	Screen.force("portrait")
	t._fit_panels()
	await frames(4)
	assert_true(t._card.get_rect().end.y <= t._side.position.y, "upright, the card is above the menu")
	assert_true(t._card.position.y > 0.0, "and not over the fighter's face")
	t.queue_free()
	Net.profile.outfit = was
	Net.set_player_name(str(Net.profile.name))
	await frames(2)


## Asked by the owner (2026-12-29): with a save there was no way back out of
## "Start again or Continue?".
func test_the_question_can_be_left_without_an_answer() -> void:
	var t := (load(TitleScreen.SCENE_PATH) as PackedScene).instantiate() as TitleScreen
	add_child(t)
	await frames(2)
	for d: ConfirmDialog in [t._rojan_ask, t._saga_ask]:
		for way: String in ["button", "cancel", "phone"]:
			t._open_ask(d)
			await frames(2)
			assert_true(d.visible and t._dim.visible, "it asks")
			assert_false(get_tree().quit_on_go_back, "a phone's Back does not close the game now")
			match way:
				"button": d._back.pressed.emit()
				"cancel":
					var e := InputEventAction.new()
					e.action = &"ui_cancel"
					e.pressed = true
					d._unhandled_input(e)
				"phone": d.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await frames(3)
			assert_false(d.visible or t._dim.visible, "gone, by %s" % way)
			assert_true(t._side.is_visible_in_tree(), "the menu is there")
			assert_eq((t._menu.get_child(0) as Control).focus_mode, Control.FOCUS_ALL, "and can be used")
			assert_true(get_tree().quit_on_go_back, "Back at the menu closes the game, as before")
	assert_false(RojanSave.resume or SagaSave.on, "nothing was begun")
	t._open_ask(t._rojan_ask)
	await frames(2)
	assert_true(t._rojan_ask._confirm.global_position.x - t._rojan_ask._cancel.get_global_rect().end.x >= 40.0, "the answers stand well apart")
	assert_true(t._rojan_ask._back.global_position.y - t._rojan_ask._cancel.get_global_rect().end.y >= 28.0, "and Back apart from both")
	t.queue_free()
	await frames(2)
