extends TestCase
## Lying down and stepping aside (Rojan): crouch held goes flat, a press
## comes up again, jump stands; flat, the body is low, crawls, is seen from
## less far and is still hit by a round at its height; with the rifle up a
## player goes sideways facing the aim, the feet along the ground; and a
## friend is seen to do the same.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func _load() -> Player:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var g := rj.terrain.ground(Vector2(-1290.0, 1010.0))
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(20)
	_watch(rj.player.model)
	return rj.player


func _crouch(down: bool) -> void:
	var e := InputEventAction.new()
	e.action = InputActions.CROUCH
	e.pressed = down
	Input.parse_input_event(e)


## Where a bone is drawn: the modifiers' work is gone again by the time
## anyone else looks, so it is caught as the skeleton is updated.
var _seen := {}
func _watch(m: CharacterModel) -> void:
	m.skeleton.skeleton_updated.connect(func() -> void:
		for n: String in ["Head", "pelvis", "foot_l", "foot_r", "calf_l", "calf_r", "hand_l", "hand_r", "ball_l", "ball_r"]:
			_seen[n] = m.bone_global_position(n))


func _bone(_p: Player, n: String) -> Vector3:
	return _seen.get(n, Vector3.ZERO)


func test_holding_crouch_lies_down_and_a_press_gets_up() -> void:
	var p := await _load()
	_crouch(true)
	await physics_frames(4)
	assert_true(p.crouching and not p.prone, "a press crouches")
	_crouch(false)
	await physics_frames(4)
	_crouch(true)
	await physics_frames(4)
	assert_true(p.crouching, "still down until let go")
	_crouch(false)
	await physics_frames(4)
	assert_false(p.crouching, "a second press stands")
	_crouch(true)
	await physics_frames(int(60 * PlayerLow.HOLD) + 6)
	assert_true(p.prone, "held, it goes flat")
	assert_eq(rj.hud.btn_crouch.icon_name, "prone", "and the button shows it")
	_crouch(false)
	await physics_frames(70)
	assert_true(p.prone, "and stays there")
	var y := p.global_position.y
	assert_true(_bone(p, "Head").y - y < 0.62 and _bone(p, "Head").y - y > 0.25, "head up a little (%.2f m)" % (_bone(p, "Head").y - y))
	assert_true(_bone(p, "pelvis").y - y < 0.3, "hips on the ground (%.2f m)" % (_bone(p, "pelvis").y - y))
	for n: String in ["foot_l", "foot_r", "calf_l", "calf_r", "hand_l", "hand_r"]:
		assert_true(_bone(p, n).y - y > -0.02 and _bone(p, n).y - y < 0.6, "%s by the ground (%.2f m)" % [n, _bone(p, n).y - y])
	assert_true((_bone(p, "Head") - _bone(p, "foot_l")).dot(p.facing) > 1.1, "stretched out along the way it faces")
	assert_true(p._body_shape.shape.height < 0.7, "low")
	p.move_override = Vector2(0, -1)
	await physics_frames(60)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	assert_between(v, 0.5, PlayerLow.CRAWL + 0.05, "it crawls (%.2f m/s)" % v)
	p.move_override = Vector2.INF
	assert_true(p.firearm.current_spread() < p.firearm.gun.def().spread * 0.6, "and shoots steadier")
	_crouch(true)
	await physics_frames(4)
	_crouch(false)
	assert_true(p.crouching and not p.prone, "a press comes up to a crouch")
	p.low.lie()
	var jump := InputEventAction.new()
	jump.action = InputActions.JUMP
	jump.pressed = true
	Input.parse_input_event(jump)
	await physics_frames(60)
	jump.pressed = false
	Input.parse_input_event(jump)
	assert_false(p.crouching or p.prone, "jump stands")
	assert_true(_bone(p, "Head").y - p.global_position.y > 1.3, "upright again")


func test_flat_is_hard_to_see_but_not_safe() -> void:
	var p := await _load()
	var at := rj.terrain.ground(Vector2(p.global_position.x, p.global_position.z - 30.0))
	var s := RojanSoldier.new().setup("militia", "rifleman", "regular", at, p.global_position - at, 9)
	rj.add_child(s)
	s.set_physics_process(false)
	p.low.lie()
	await physics_frames(5)
	assert_near(s._point_of(p).y - p.global_position.y, 0.3, 0.05, "aimed at where the body is")
	assert_true(RojanSoldier.FLAT_SIGHT < RojanSoldier.LOW_SIGHT, "seen from less far than crouched")
	var from := p.global_position + Vector3(0, 0.3, -10.0)
	assert_false(Firearm.pick(from, Vector3.BACK, 40.0, [p], 0.42, 1.1).is_empty(), "a low round hits")
	assert_true(Firearm.pick(from + Vector3.UP * 0.8, Vector3.BACK, 40.0, [p], 0.42, 1.1).is_empty(), "one at chest height goes over")


func test_aside_with_the_rifle_up() -> void:
	assert_near(SideStep.laid(Vector3(0.09, 0.1, 0.4), 0.0).z, 0.4, 0.001, "straight on: as the clip has it")
	var out := SideStep.laid(Vector3(0.09, 0.1, 0.4), PI * 0.5)
	assert_true(out.x > 0.3 and absf(out.z) < 0.15, "aside: the stride runs sideways")
	var p := await _load()
	p.firearm._shown = 60.0
	rj.rig.yaw = 0.0
	p.move_override = Vector2(1, 0)
	await physics_frames(60)
	var v := Vector3(p.velocity.x, 0, p.velocity.z)
	assert_true(v.length() > 2.0 and v.length() <= Footwork.SIDE_SPEED + 0.1, "sideways at a careful pace (%.1f m/s)" % v.length())
	assert_true(rad_to_deg(p.facing.angle_to(p.firearm.aiming_along())) < 32.0, "still facing the aim (%.0f degrees off)" % rad_to_deg(p.facing.angle_to(p.firearm.aiming_along())))
	p.move_override = Vector2.INF


func test_a_friend_is_seen_to_lie_down() -> void:
	await _load()
	var r := RemotePlayer.new().setup(7, "Friend", 0, "peshmerga")
	rj.add_child(r)
	_watch(r.model)
	var at := rj.player.global_position + Vector3(3, 0, 0)
	r.set_state(at, 0.0, 0.0, true, 0.0, 1.0, "rojan")
	r.play(&"Low_2", 1.0)
	assert_true(r.prone and r.crouching, "flat, as they say")
	await physics_frames(70)
	assert_true(_bone(null, "Head").y - r.global_position.y < 0.7, "and drawn so")
	r.play(&"Low_99", 1.0)
	r.play(&"Low_nonsense", 1.0)
	assert_false(r.prone, "anything else is not taken for more than it is")
