extends TestCase
## Phase 2: crouch. A shorter capsule, a slower walk, the crouch clips, no
## standing up under a low ceiling, and enemies that see and hear a
## crouching player from closer.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	p = TestWorld.player(self, Vector3(0, 0.05, 10))
	await physics_frames(6)


func _capsule() -> CapsuleShape3D:
	return p._body_shape.shape as CapsuleShape3D


func test_crouch_lowers_the_capsule_and_swaps_the_clips() -> void:
	var seen: Array[bool] = []
	p.crouch_changed.connect(func(on: bool) -> void: seen.append(on))
	assert_true(p.toggle_crouch(), "crouches")
	assert_true(p.crouching)
	assert_near(_capsule().height, Player.CROUCH_HEIGHT, 0.001, "short capsule")
	assert_near(p._body_shape.position.y, Player.CROUCH_HEIGHT * 0.5, 0.001, "feet stay on the ground")
	assert_eq(p.animator.mode, "crouch", "crouch clips")
	await physics_frames(10)
	assert_true(p.is_on_floor(), "still standing on the floor")
	assert_eq(p.animator.mode, "crouch", "the clips stay crouched while moving about")
	assert_true(p.toggle_crouch(), "stands")
	assert_near(_capsule().height, Player.STAND_HEIGHT, 0.001, "full capsule")
	assert_eq(p.animator.mode, "ground", "ground clips again")
	assert_eq(seen, [true, false] as Array[bool], "signal both ways")


func test_crouch_walk_is_slow() -> void:
	p.set_crouch(true)
	p.move_override = Vector2(0, -1)
	await physics_frames(60)
	var v := Vector3(p.velocity.x, 0, p.velocity.z).length()
	assert_true(v <= Player.CROUCH_SPEED + 0.01, "crouch speed cap (%.2f)" % v)
	assert_true(v > Player.CROUCH_SPEED * 0.8, "but still moving (%.2f)" % v)


func test_no_standing_under_a_low_ceiling() -> void:
	p.set_crouch(true)
	# A slab at 1.3 m: room for the crouched body (1.1 m), not the standing one.
	TestWorld.box(self, p.global_position + Vector3(0, 1.55, 0), Vector3(3, 0.5, 3))
	await physics_frames(3)
	assert_false(p.has_headroom(), "the slab is in the way")
	assert_false(p.set_crouch(false), "refused")
	assert_true(p.crouching, "still crouched")
	# sprinting asks to stand too: refused the same way
	p.sprint_toggled = true
	p.move_override = Vector2(0, -1)
	await physics_frames(5)
	assert_true(p.crouching, "sprint can't stand you up under the slab")
	p.sprint_toggled = false
	p.move_override = Vector2.ZERO


func test_sprint_and_jump_stand_you_up() -> void:
	p.set_crouch(true)
	p.sprint_toggled = true
	p.move_override = Vector2(0, -1)
	await physics_frames(3)
	assert_false(p.crouching, "sprint stands up")
	p.sprint_toggled = false
	p.move_override = Vector2.ZERO
	await physics_frames(20)
	p.set_crouch(true)
	var ev := InputEventAction.new()
	ev.action = InputActions.JUMP
	ev.pressed = true
	p._unhandled_input(ev)
	assert_false(p.crouching, "jump stands up first")
	await physics_frames(10)
	assert_true(p.is_on_floor(), "no jump on that press")


func test_crouch_key_toggles() -> void:
	var ev := InputEventAction.new()
	ev.action = InputActions.CROUCH
	ev.pressed = true
	p._unhandled_input(ev)
	assert_true(p.crouching, "crouch action crouches")
	p._unhandled_input(ev)
	assert_false(p.crouching, "and stands")
	assert_true(InputMap.has_action(InputActions.CROUCH), "bound in the input map")


func test_crouch_refused_while_down() -> void:
	p.dead = true
	assert_false(p.set_crouch(true), "no crouching while down")
	p.dead = false
	p.set_crouch(true)
	p._on_downed()
	assert_false(p.crouching, "falling down stands the body (for the death clip)")
	assert_near(_capsule().height, Player.STAND_HEIGHT, 0.001)


func test_enemies_see_and_hear_a_crouching_player_from_closer() -> void:
	var e := Node3D.new()
	add_child(e)
	e.global_position = Vector3(40, 0, 0)
	await physics_frames(2)
	var s := EnemySenses.new()
	var ahead := Vector3(40, 0, 9)
	assert_true(s.perceives(e, Vector3(0, 0, 1), ahead, 12.0, false), "standing: seen at 9 m")
	assert_false(s.perceives(e, Vector3(0, 0, 1), ahead, 12.0, true), "crouched: 9 m is past 12 x 0.55")
	var behind := Vector3(40, 0, -4)
	assert_true(s.perceives(e, Vector3(0, 0, 1), behind, 12.0, false), "standing: heard 4 m behind")
	assert_false(s.perceives(e, Vector3(0, 0, 1), behind, 12.0, true), "crouched: not heard 4 m behind")
	p.set_crouch(true)
	assert_true(EnemySenses.is_low(p), "a crouching player keeps low")
	p.set_crouch(false)
	assert_false(EnemySenses.is_low(p))
	var other := Node3D.new()
	assert_false(EnemySenses.is_low(other), "a target with no crouch is never low (no error)")
	other.free()
	e.queue_free()


func test_a_low_wall_hides_a_crouching_player() -> void:
	var e := Node3D.new()
	add_child(e)
	e.global_position = Vector3(-40, 0, 0)
	# a chest-high wall (1.2 m) between the enemy and a target 6 m ahead
	TestWorld.box(self, Vector3(-40, 0.6, 3), Vector3(4, 1.2, 0.4))
	await physics_frames(3)
	var s := EnemySenses.new()
	var at := Vector3(-40, 0, 6)
	assert_true(s.perceives(e, Vector3(0, 0, 1), at, 20.0, false), "standing: seen over the wall")
	assert_false(s.perceives(e, Vector3(0, 0, 1), at, 20.0, true), "crouched: hidden behind it")
	e.queue_free()


func test_hud_has_a_crouch_toggle() -> void:
	var hud := HUD.new()
	add_child(hud)
	await frames(2)
	assert_true(hud.btn_crouch != null, "crouch button")
	assert_eq(hud.btn_crouch.action, InputActions.CROUCH)
	assert_eq(hud.btn_crouch.icon_name, "crouch", "icon from the line-icon family")
	assert_true(Icons.has("crouch"))
	assert_true(HudLayout.OPTIONAL.has("crouch"), "can be hidden")
	Events.crouch_changed.emit(true)
	assert_true(hud.btn_crouch.active, "lit while crouched")
	Events.crouch_changed.emit(false)
	assert_false(hud.btn_crouch.active)
	hud.queue_free()
