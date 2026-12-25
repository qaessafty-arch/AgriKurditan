extends TestCase
## How a gun is held on the Rojan map: the natural style for the moment, the
## button for another, what each does to a shot, and changing guns quickly.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	Settings.set_value("ui/touch_controls", "auto", false)
	await frames(3)


func _load() -> PlayerFirearm:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)
	return rj.player.firearm


func _now(with := {}) -> Dictionary:
	var n := {"up": false, "scoped": false, "scope": true, "riding": false, "short": false, "speed": 0.0, "support": false}
	n.merge(with, true)
	return n


# --- the rules -----------------------------------------------------------------

func test_the_moment_picks_the_natural_hold() -> void:
	assert_eq(Handling.natural(_now()), "low_ready")
	assert_eq(Handling.natural(_now({"up": true})), "shoulder")
	assert_eq(Handling.natural(_now({"up": true, "speed": 6.0})), "hip")
	assert_eq(Handling.natural(_now({"scoped": true})), "scope")
	assert_eq(Handling.natural(_now({"up": true, "support": true})), "braced")
	assert_eq(Handling.natural(_now({"scoped": true, "support": true})), "braced", "a rest helps the scope")
	assert_eq(Handling.natural(_now({"up": true, "support": true, "speed": 2.0})), "shoulder", "not while walking")
	assert_eq(Handling.natural(_now({"riding": true})), "mounted")
	assert_eq(Handling.natural(_now({"riding": true, "short": true})), "one_hand")


func test_the_button_goes_round_and_back_to_natural() -> void:
	var seen: Array[String] = []
	var c := Handling.NATURAL
	for i in 4:
		c = Handling.after(c, true, false)
		seen.append(c)
	assert_eq(seen, ["shoulder", "hip", "canted", ""] as Array[String])
	assert_false(Handling.choices(false, false).has("canted"), "no scope, nothing to look past")
	assert_eq(Handling.after("", true, true), "", "in the saddle there is no choice")
	assert_eq(Handling.style("canted", _now({"scope": false, "up": true})), "shoulder")
	assert_eq(Handling.style("hip", _now({"scoped": true})), "scope", "the scope goes to the eye all the same")


func test_every_style_and_every_gun_has_its_numbers() -> void:
	assert_eq(Handling.STYLES.size(), 8)
	for id: String in Handling.STYLES:
		for k: String in ["spread", "sway", "pace", "kick"]:
			assert_between(Handling.of(id, k), 0.2, 2.0)
	for id: String in GunModels.ORDER:
		assert_between(Handling.swap_time(id), 0.4, 0.9, "%s: the concept's 0.4 to 0.9 seconds" % id)
	assert_true(Handling.swap_time("rifle") > Handling.swap_time("compact"), "weight tells")


# --- in the scene ----------------------------------------------------------------

func test_a_chosen_hold_changes_the_shot_and_the_arms() -> void:
	var f := await _load()
	await physics_frames(5)
	assert_eq(f.handling.style, "low_ready")
	var before := f.current_spread()
	f.change_hold()
	f.change_hold()
	await physics_frames(20)
	assert_eq(f.handling.style, "hip")
	assert_true(f.current_spread() > before * 1.2, "loose from the hip")
	var hold := RojanKit.hold_of(rj.player.model)
	assert_true(hold.raised and hold._hip > 0.9, "and it looks it")
	f.change_hold()
	await physics_frames(20)
	assert_eq(f.handling.style, "canted")
	assert_true(f.current_spread() < before * 0.8 and hold._cant > 0.9)
	f.take_out("automatic")
	await physics_frames(3)
	assert_true(f.handling.style != "canted", "that gun has no scope")


func test_a_wall_steadies_the_gun() -> void:
	var f := await _load()
	f.change_hold()
	await physics_frames(20)
	assert_eq(f.handling.style, "shoulder")
	var cam := rj.rig.camera
	var ahead := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized()
	var sill := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(0.5, 1.15, 0.5)
	sill.add_child(cs)
	rj.add_child(sill)
	sill.global_position = rj.player.global_position + ahead * 0.95 + Vector3.UP * 0.57
	await physics_frames(20)
	assert_true(f.handling.support, "something to rest on")
	assert_eq(f.handling.style, "braced")
	(cs.shape as BoxShape3D).size.y = 6.0
	await physics_frames(20)
	assert_false(f.handling.support, "but not a wall in the way")


func test_the_gun_before_comes_back_and_takes_its_time() -> void:
	var f := await _load()
	f.gun.cooldown = 0.0
	f.swap_last()
	assert_true(f.gun.id != "rifle", "none before: the next one")
	var second := f.gun.id
	f.swap_last()
	assert_eq(f.gun.id, "rifle")
	assert_true(is_equal_approx(f.gun.cooldown, Handling.swap_time("rifle")), "a heavy one: %.2f s" % f.gun.cooldown)
	var x := InputEventKey.new()
	x.physical_keycode = KEY_X
	x.pressed = true
	rj.player._unhandled_input(x)
	assert_eq(f.gun.id, second, "on X")
	assert_false(rj.player.titan.is_giant())


func test_the_chip_and_the_card_on_a_touch_screen() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	var f := await _load()
	await frames(5)
	var chip: HoldChip = rj.minimap.get_parent().get_node("HoldChip")
	assert_true(chip.visible)
	assert_eq(chip.word(), "Low ready")
	for c in rj.hud._touch_controls:
		if c.visible:
			assert_false(c.get_global_rect().grow(-4.0).intersects(chip.get_global_rect()), "clear of %s" % c.name)
	_tap(chip, chip.get_global_rect().get_center(), Vector2.ZERO)
	await physics_frames(2)
	assert_eq(chip.word(), "Shoulder")
	var card := rj.hud.weapon_card.global_position + Vector2(60, 40)
	_tap(chip, card, Vector2(-60, 0))
	assert_eq(f.gun.id, GunModels.next("rifle", 1), "a swipe is the next gun")
	_tap(chip, card, Vector2.ZERO)
	assert_eq(f.gun.id, "rifle", "a tap the one before")


func _tap(on: HoldChip, at: Vector2, by: Vector2) -> void:
	for down: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 5
		t.position = at if down else at + by
		t.pressed = down
		on._input(t)
