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
