extends TestCase
## Touch layouts in both orientations: inside the safe area, no overlap,
## big enough to hit, mirrored for left-handed play.

const IDS := ["joystick", "attack", "guard", "jump", "blink", "dodge", "power", "power2", "ult", "interact", "lock", "sprint", "crouch", "shoot", "titan", "swap", "pause", "pack"]
var hud: HUD


func before_each() -> void:
	hud = HUD.new()
	add_child(hud)


func _check(L: Dictionary, sr: Rect2, label: String) -> void:
	for id in IDS:
		var c: Vector2 = L[id][0]
		var r: float = L[id][1]
		assert_true(r >= 34.0, "%s %s radius %.0f too small" % [label, id, r])
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		assert_true(sr.encloses(box), "%s %s outside safe area %s" % [label, id, box])
	for i in IDS.size():
		for j in range(i + 1, IDS.size()):
			var a: Array = L[IDS[i]]
			var b: Array = L[IDS[j]]
			var gap: float = (a[0] as Vector2).distance_to(b[0]) - a[1] - b[1]
			assert_true(gap >= 6.0, "%s %s overlaps %s (gap %.1f)" % [label, IDS[i], IDS[j], gap])


func test_landscape_layout() -> void:
	var sr := Rect2(0, 0, 1280, 720)
	_check(hud.compute_layout(false, sr, 1.0, false), sr, "landscape")
	_check(hud.compute_layout(false, sr, 1.25, false), sr, "landscape x1.25")


func test_landscape_phone_with_notch() -> void:
	var sr := Rect2(60, 0, 1480 - 120, 720)   # 20.5:9 phone, cutouts left/right
	_check(hud.compute_layout(false, sr, 1.0, false), sr, "notch")


func test_portrait_layout() -> void:
	var sr := Rect2(0, 0, 720, 1280)
	_check(hud.compute_layout(true, sr, 1.0, false), sr, "portrait")
	_check(hud.compute_layout(true, sr, 1.25, false), sr, "portrait x1.25")
	var tall := Rect2(0, 40, 720, 1480 - 80)
	_check(hud.compute_layout(true, tall, 1.0, false), tall, "portrait tall")


func test_left_handed_mirrors() -> void:
	var sr := Rect2(0, 0, 1280, 720)
	var r := hud.compute_layout(false, sr, 1.0, false)
	var l := hud.compute_layout(false, sr, 1.0, true)
	assert_true((l["joystick"][0] as Vector2).x > 640.0, "joystick moved right")
	assert_true((l["jump"][0] as Vector2).x < 640.0, "jump moved left")
	assert_near((l["jump"][0] as Vector2).x, 1280.0 - (r["jump"][0] as Vector2).x, 0.01)
	_check(l, sr, "left-handed")


func test_rotation_releases_touches_and_blocks_input() -> void:
	hud.joystick.set_output(Vector2(0, -1))
	assert_true(Input.is_action_pressed(InputActions.MOVE_FORWARD), "stick pushes action")
	Events.orientation_changed.emit(true)
	assert_false(Input.is_action_pressed(InputActions.MOVE_FORWARD), "released on rotation")
	assert_true(hud.look.blocked_until > Time.get_ticks_msec(), "look input blocked briefly")
	Events.orientation_changed.emit(false)


func test_vitals_use_fractions() -> void:
	Events.player_vitals_changed.emit(0.5, 1.0, 1.0)
	assert_near(hud.vitals.health, 0.5, 0.001, "health fraction")
	assert_false(hud.btn_dodge.dimmed, "full stamina: dodge usable")
	assert_false(hud.btn_blink.dimmed, "full energy: blink usable")
	Events.player_vitals_changed.emit(0.5, 0.1, 0.1)
	assert_true(hud.btn_dodge.dimmed, "low stamina dims dodge")
	assert_true(hud.btn_blink.dimmed, "low energy dims blink")


func test_boss_bar_clears_the_vitals() -> void:
	hud._layout()
	Events.boss_changed.emit("Test", "A title", 0.7, true)
	assert_true(hud.boss_bar.visible, "boss bar shows")
	var vit := Rect2(hud.vitals.position, hud.vitals.size + Vector2(0, 14))
	var bar := Rect2(hud.boss_bar.position, hud.boss_bar.size)
	assert_false(vit.intersects(bar), "boss bar does not cover the vitals")
	Events.boss_changed.emit("", "", 0.0, false)
	assert_false(hud.boss_bar.visible, "boss bar hides")


func test_guard_and_lock_only_in_combat() -> void:
	assert_false(hud.combat_near(), "no player, no enemies: not in combat")
	hud.in_combat = false
	hud._layout()
	assert_false(hud.btn_guard.visible, "guard hidden while exploring")
	assert_false(hud.btn_lock.visible, "lock hidden while exploring")
	hud.in_combat = true
	hud._layout()
	var touch := Settings.touch_controls_visible()
	assert_eq(hud.btn_guard.visible, touch, "guard shows in combat")
	assert_eq(hud.btn_lock.visible, touch, "lock shows in combat")
	assert_true(hud.btn_attack.primary, "strike is the primary button")


func test_level_lives_on_the_vitals_medallion() -> void:
	hud.vitals.set_xp(120, 3, 20, 80)
	assert_eq(hud.vitals.level, 3, "level shown")
	assert_near(hud.vitals.xp_fraction, 0.25, 0.001, "xp ring fraction")
