extends TestCase
## The HUD's presets (HudModes, HudDirector), its parts as scenes, and the
## parts the owner's brief of 2026-12-27 added.

var _hud: HUD


func before_each() -> void:
	Campaign.new_campaign()
	Settings.set_value("ui/hud_mode", "auto", false)
	Settings.set_value("ui/hud_custom", {}, false)
	Settings.set_value("ui/reduced_motion", true, false)
	Settings.set_value("ui/touch_controls", "off", false)
	_hud = HUD.new()
	add_child(_hud)
	_hud.set_armed(true, true)
	_hud.weapon_card.set_gun("automatic")
	Events.firearm_changed.emit(30, 30, 0.0)
	await frames(2)
	_rest()


func after_each() -> void:
	_hud.queue_free()
	for k: String in ["ui/hud_mode", "ui/hud_custom", "ui/reduced_motion", "ui/touch_controls"]:
		Settings.set_value(k, Settings.SCHEMA[k][0], false)


## As if the last news were long ago.
func _rest() -> void:
	_hud.director._news.clear()
	_hud.director._fight_until = 0
	_hud.director.refresh()


func test_the_preset_follows_what_the_player_does() -> void:
	assert_eq(HudModes.fitting({}, "auto"), "exploration")
	assert_eq(HudModes.fitting({"together": true}, "auto"), "multiplayer")
	assert_eq(HudModes.fitting({"low": true, "together": true}, "auto"), "stealth")
	assert_eq(HudModes.fitting({"ride": "car", "low": true}, "auto"), "driving")
	assert_eq(HudModes.fitting({"ride": "horse"}, "auto"), "horseback")
	assert_eq(HudModes.fitting({"ride": "horse", "fight": true}, "auto"), "combat", "a fight goes before all")
	assert_eq(HudModes.fitting({"fight": true}, "cinematic"), "cinematic", "the player's choice stands")
	assert_eq(HudModes.fitting({}, "nonsense"), "exploration")


func test_every_preset_speaks_of_every_part() -> void:
	assert_eq(HudModes.TABLE.size() + 2, HudModes.NAMES.size(), "seven, automatic and custom")
	for m: String in HudModes.TABLE:
		for part: String in HudModes.PARTS:
			assert_true((HudModes.TABLE[m] as Dictionary).has(part), "%s: %s" % [m, part])
	for m: String in HudModes.NAMES:
		assert_true(Settings.validate("ui/hud_mode", m) != null, m)


func test_quiet_until_there_is_news() -> void:
	var d := _hud.director
	assert_eq(d.mode, "exploration")
	assert_eq(_hud.vitals.modulate.a, 0.0, "whole and rested: away")
	assert_eq(_hud.weapon_card.modulate.a, 0.0)
	assert_true(_hud.objective_label.modulate.a > 0.5, "the goal stays readable")
	Events.player_vitals_changed.emit(0.7, 1.0)
	assert_eq(_hud.vitals.modulate.a, 1.0, "a wound brings it up")
	assert_eq(d.mode, "combat", "and is a fight")
	assert_eq(_hud.weapon_card.modulate.a, 1.0)
	_rest()
	assert_eq(d.mode, "exploration")
	assert_eq(_hud.vitals.modulate.a, 0.0)


func test_what_is_critical_is_never_hidden() -> void:
	Settings.set_value("ui/hud_mode", "cinematic", false)
	Events.player_vitals_changed.emit(0.2, 1.0)
	Events.firearm_changed.emit(2, 30, 0.0)
	_rest()
	assert_eq(_hud.vitals.modulate.a, 1.0, "low health")
	assert_eq(_hud.weapon_card.modulate.a, 1.0, "a nearly empty magazine")
	assert_eq(_hud.minimap.modulate.a, 0.0, "the rest is away")
	Events.player_vitals_changed.emit(1.0, 1.0)
	Events.firearm_changed.emit(30, 30, 0.0)
	_rest()
	assert_eq(_hud.vitals.modulate.a, 0.0)


func test_riding_and_crouching_choose_their_presets() -> void:
	Events.ride_changed.emit({"speed": 20.0, "health": 1.0, "gear": "2", "words": {}})
	assert_eq(_hud.director.mode, "driving")
	Events.ride_changed.emit({"speed": 20.0, "health": 1.0, "words": {}})
	assert_eq(_hud.director.mode, "horseback")
	Events.ride_changed.emit({})
	Events.crouch_changed.emit(true)
	assert_eq(_hud.director.mode, "stealth")
	Events.crouch_changed.emit(false)
	assert_eq(_hud.director.mode, "exploration")


func test_the_player_s_own_preset() -> void:
	HudOwnList.choose("map", "off")
	assert_eq(Settings.get_value("ui/hud_mode"), "custom")
	HudOwnList.choose("vitals", "always")
	_rest()
	assert_eq(_hud.minimap.modulate.a, 0.0)
	assert_eq(_hud.vitals.modulate.a, 1.0)
	_hud.director.press("map", true)
	assert_eq(_hud.minimap.modulate.a, 0.0, "off is off")
	# a damaged file still gives a whole HUD
	var c := HudModes.custom({"map": 7, "vitals": "sideways", "nothing": "always"})
	assert_eq(c.map, 1.0)
	assert_eq(c.vitals, 0.0)
	assert_false(c.has("nothing"))


func test_walking_towards_a_goal_is_not_news() -> void:
	assert_eq(HudModes.goal_of("Reach the ford (1.2\u00a0km)\nmore"), HudModes.goal_of("Reach the ford (340\u00a0m)"))
	assert_true(HudModes.goal_of("Reach the ford (340\u00a0m)") != HudModes.goal_of("Clear the ridge (340\u00a0m)"))


func test_touch_never_loses_its_controls() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	_rest()
	assert_true(_hud.weapon_card.modulate.a >= HudModes.TOUCH_LEAST, "the card is swiped")
	assert_false(_hud.equipment.visible, "the buttons carry the counts")
	assert_false(_hud.prompt_label.visible)


func test_every_part_opens_as_its_own_scene() -> void:
	for id: String in HudParts.ALL:
		var c := HudParts.make(id)
		assert_true(c != null and c.get_script() != null, id)
		c.free()


func test_armour_fire_mode_and_equipment_are_the_game_s_own_values() -> void:
	Events.player_armor_changed.emit(0.2)
	assert_near(_hud.vitals.armor, 0.2, 0.001)
	assert_eq(_hud.weapon_card.action, "Automatic")
	_hud.weapon_card.set_gun("rifle")
	assert_eq(_hud.weapon_card.action, "Bolt action")
	assert_eq(Firearm.action_word("shotgun"), "Two barrels")
	_hud.set_grenades(2)
	assert_eq(_hud.equipment.tiles()[-1].slice(0, 2), ["grenade", 2])
	assert_true(_hud.equipment.visible, "with keys, over the gun's card")
	assert_false(_hud.equipment.get_rect().intersects(Rect2(_hud.weapon_card.position, WeaponCard.SIZE)))


func test_mission_notices_wait_for_each_other_and_for_speech() -> void:
	var n := _hud.notices
	n.hold(true)
	Events.mission_notice.emit("Mission", "One")
	Events.mission_notice.emit("Mission", "Two")
	Events.mission_notice.emit("Mission", "Two")
	assert_eq(n.waiting(), 2, "each once")
	assert_false(n.is_up())
	n.hold(false)
	assert_true(n.is_up())
	assert_eq([n.text, n.waiting()], ["One", 1])
	for i in 9:
		n.say("Mission", "Line %d" % i)
	assert_true(n.waiting() <= NoticeCard.MOST)


func test_signs_follow_the_hands() -> void:
	Events.interaction_prompt_changed.emit("Talk")
	assert_true(_hud.prompt_label.visible)
	assert_eq(_hud.prompt_label.key, KeyBinds.word(InputActions.INTERACT, "key"))
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_X
	e.pressed = true
	_hud._input(e)
	assert_eq(_hud.prompt_label.key, KeyBinds.word(InputActions.INTERACT, "pad"))
	_hud._input(InputEventKey.new())
	assert_eq(_hud.prompt_label.key, KeyBinds.word(InputActions.INTERACT, "key"))
	Events.interaction_prompt_changed.emit("")


func test_the_line_is_told_by_shape() -> void:
	assert_eq([NetStatus.bars(-1), NetStatus.bars(40), NetStatus.bars(120), NetStatus.bars(250), NetStatus.bars(900)], [0, 4, 3, 2, 1])
	var s := NetStatus.new()
	add_child(s)
	assert_eq(s.measure(), -1, "alone there is no line, and none is made up")
	s.queue_free()


func test_words_stand_out_on_the_hud_s_ground() -> void:
	for p: Array in [[HudStyle.SOFT, HudStyle.CHARCOAL], [HudStyle.MUTED, HudStyle.CHARCOAL], [HudStyle.GOLD, HudStyle.CHARCOAL], [HudStyle.OLIVE, HudStyle.CHARCOAL], [HudStyle.SOFT, HudStyle.OLIVE_DEEP]]:
		var a := (p[0] as Color).srgb_to_linear().get_luminance() + 0.05
		var b := (p[1] as Color).srgb_to_linear().get_luminance() + 0.05
		assert_true(maxf(a, b) / minf(a, b) >= 4.5, "%s on %s" % p)


func test_nothing_upright_or_beside_the_map_is_covered() -> void:
	for scr: Array in [[false, Rect2(0, 0, 1280, 720)], [false, Rect2(0, 0, 1560, 720)], [false, Rect2(40, 0, 1480, 700)], [true, Rect2(0, 0, 720, 1280)], [true, Rect2(0, 60, 720, 1440)]]:
		var strip := CompassStrip.room(scr[0], scr[1], 1.0, true)
		var map: Rect2 = HudPlaces.panels(scr[0], scr[1], 1.0, true).minimap
		assert_true((scr[1] as Rect2).encloses(strip) and strip.size.x > 200.0, "the strip fits %s" % [scr])
		assert_false(strip.intersects(map), "clear of the map %s" % [scr])
		if scr[0]:
			var none: Array[Rect2] = []
			assert_false(Rect2(WeaponCard.spot(true, scr[1], true, none), WeaponCard.SIZE).intersects(strip), "the gun's card under it")
			assert_true(RideHud.spot(true, scr[1]).y >= strip.end.y)
		else:
			assert_true(strip.end.x <= map.position.x - 30.0 - HudPlaces.R_UTILITY * 4.0, "room for the small buttons %s" % [scr])


func test_notices_and_equipment_stay_on_every_screen() -> void:
	var sr := Screen.safe_rect()
	assert_true(sr.encloses(_hud.notices.get_rect()))
	assert_true(sr.encloses(_hud.equipment.get_rect()))


func test_buttons_seldom_used_fade_but_can_always_be_found() -> void:
	for mode: String in HudModes.TABLE:
		if mode != "cinematic":
			assert_true(HudModes.strength(mode, "buttons", false, false, true, {}) >= HudModes.TRACE, mode)
	assert_true(HudModes.strength("custom", "buttons", false, false, true, {"buttons": "off"}) >= HudModes.TRACE, "nobody loses a button they may still press")
	assert_true(HudModes.strength("exploration", "buttons", false, false, true, {}) < 0.5, "quiet while nothing happens")
	assert_near(HudModes.strength("combat", "buttons", false, false, true, {}), 1.0, 0.001)
	assert_near(HudModes.strength("exploration", "buttons", true, false, true, {}), 1.0, 0.001)
	assert_near(HudModes.strength("exploration", "buttons", false, true, true, {}), 1.0, 0.001, "an empty magazine brings the reload up")
