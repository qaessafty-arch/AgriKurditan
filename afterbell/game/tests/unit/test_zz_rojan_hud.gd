extends TestCase
## The interface audit's faults on Rojan (docs/claude/UI_AUDIT.md, 2 to 6):
## the gun is named with its magazine, touch can reload, Blink and Pulse
## stay away until asked for, nothing lies over anything, shakes arrive.

const SCREENS := [[false, Rect2(0, 0, 1280, 720)], [false, Rect2(0, 0, 1560, 720)], [false, Rect2(0, 0, 960, 720)], [true, Rect2(0, 0, 720, 1280)], [true, Rect2(0, 0, 720, 1560)]]
var _hud: HUD


func before_each() -> void:
	Campaign.new_campaign()
	Settings.set_value("ui/touch_controls", "on", false)
	Settings.set_value("ui/rojan_powers", false, false)
	_hud = HUD.new()
	add_child(_hud)
	await frames(2)
	_hud.set_armed(true, true)
	_hud.weapon_card.set_gun("automatic")


func after_each() -> void:
	_hud.queue_free()
	Settings.set_value("ui/touch_controls", "auto", false)
	Settings.set_value("ui/rojan_powers", false, false)


func test_the_card_names_the_gun_and_counts_its_rounds() -> void:
	Events.firearm_changed.emit(7, 30, 0.0)
	var c := _hud.weapon_card
	assert_true(c.visible, "shown with a gun")
	assert_eq(c.gun_name, "Automatic rifle")
	assert_eq([c.ammo, c.magazine], [7, 30])
	assert_true(c.is_low(), "a quarter left is low")
	for id: String in GunModels.ORDER:
		c.set_gun(id)
		assert_true(c.picture != null, "%s has its own picture" % id)
	_hud.set_grenades(2)
	assert_eq(c.grenades, 2)


func test_touch_can_reload() -> void:
	assert_true(_hud.btn_reload.visible, "on the screen")
	assert_eq(_hud.btn_reload.action, InputActions.RELOAD)
	Events.firearm_changed.emit(30, 30, 0.0)
	assert_true(_hud.btn_reload.dimmed, "a full magazine dims it")
	Events.firearm_changed.emit(12, 30, 0.0)
	assert_false(_hud.btn_reload.dimmed)
	_hud.set_armed(false, false)
	assert_false(_hud.btn_reload.visible, "the story has no such button")
	assert_false(_hud.weapon_card.visible, "nor the card")


func test_story_powers_wait_to_be_asked_for() -> void:
	assert_false(_hud.btn_blink.visible or _hud.btn_power.visible, "away on Rojan")
	Settings.set_value("ui/rojan_powers", true, false)
	_hud._on_settings()
	assert_true(_hud.btn_blink.visible and _hud.btn_power.visible, "back when asked for")
	assert_true(_hud.btn_reload.visible, "and reload has another place")
	Settings.set_value("ui/rojan_powers", false, false)
	_hud.set_armed(false, false)
	assert_true(_hud.btn_blink.visible and _hud.btn_power.visible, "the story keeps them")


func test_the_card_is_under_nothing() -> void:
	for scr: Array in SCREENS:
		var L := _hud.compute_layout(scr[0], scr[1], 1.0, false)
		var taken: Array[Rect2] = []
		for k: String in ["joystick", "attack", "jump", "dodge", "blink", "guard", "interact", "crouch", "sprint", "swap", "lock"]:
			var r: float = L[k][1]
			taken.append(Rect2(L[k][0] - Vector2(r, r), Vector2(r, r) * 2.0))
		for touch: bool in [true, false]:
			var at := Rect2(WeaponCard.spot(scr[0], scr[1], touch, taken), WeaponCard.SIZE)
			assert_true((scr[1] as Rect2).encloses(at), "on the screen %s" % [scr])
			if touch:
				for t: Rect2 in taken:
					assert_false(t.intersects(at), "clear of the buttons %s" % [scr])
	_hud.dialogue.visible = true
	assert_false(_hud.weapon_card.visible, "put away while someone talks")
	_hud.dialogue.visible = false
	assert_true(_hud.weapon_card.visible)


func test_get_out_stands_clear_of_the_ride_plate() -> void:
	Settings.set_value("ui/touch_controls", "off", false)
	Events.ride_changed.emit({"speed": 10.0, "health": 1.0, "words": {"jump": "LEAP"}})
	Events.interaction_prompt_changed.emit("Get out")
	await frames(2)
	if not Screen.is_portrait():
		assert_true(_hud.prompt_label.position.y + 40.0 <= _hud.ride_hud.position.y, "above the plate")
	assert_false(_hud.weapon_card.visible, "no gun card in the saddle")
	Events.ride_changed.emit({})
	Events.interaction_prompt_changed.emit("")


func test_a_rider_keeps_the_gun_s_buttons() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	Events.ride_changed.emit({"speed": 10.0, "health": 1.0, "words": {"jump": "LEAP", "shoot": "SHOOT", "swap": "NEXT GUN", "reload": "RELOAD"}})
	assert_true(_hud.btn_shoot.visible and _hud.btn_swap.visible and _hud.btn_reload.visible, "fire, next gun, reload")
	assert_eq(_hud.btn_shoot.icon_name, "fire")
	assert_false(_hud.btn_attack.visible, "nothing that does nothing there")
	_hud.set_firearm(3, 5, 0.0)
	assert_eq(_hud.btn_shoot.badge, "3")
	assert_eq(_hud.btn_jump.mode, "tap", "a leap, not a pedal")
	Events.ride_changed.emit({"speed": 10.0, "health": 1.0, "words": {"shoot": "GAS", "attack": "BRAKE"}})
	assert_eq(_hud.btn_shoot.badge, "", "a pedal has no rounds")
	_hud.set_firearm(0, 5, 0.5)
	assert_true(_hud.btn_shoot.cooldown == 0.0 and not _hud.btn_shoot.dimmed, "nor a reload")
	_hud.set_firearm(5, 5, 0.0)
	Events.ride_changed.emit({})


func test_in_the_map_shakes_arrive_and_the_button_reloads() -> void:
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	await physics_frames(20)
	rj.rig._trauma = 0.0
	Events.camera_shake_requested.emit(0.6)
	assert_true(rj.rig._trauma > 0.3, "a blast shakes the view")
	var was: Variant = Settings.get_value("gameplay/camera_shake")
	Settings.set_value("gameplay/camera_shake", 0.0, false)
	rj.rig._trauma = 0.0
	Events.camera_shake_requested.emit(0.6)
	assert_eq(rj.rig._trauma, 0.0, "and the setting turns it off")
	Settings.set_value("gameplay/camera_shake", was, false)
	assert_eq(rj.hud.weapon_card.gun_name, "Rifle")
	var gun := rj.player.firearm.gun
	gun.ammo = 2
	rj.hud.btn_reload._push_action(true)
	await physics_frames(3)
	assert_true(gun.reloading > 0.0, "the button starts a reload")
	rj.queue_free()
	await frames(2)
