extends TestCase
## The view through the player's own eyes on Rojan: on and off, what stays
## in third person, and what the body and the gun do meanwhile.

var p: Player
var rig: CameraRig
var floor_body: StaticBody3D


func before_each() -> void:
	Campaign.new_campaign()
	floor_body = StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(c)
	add_child(floor_body)
	p = Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.firearm.granted = true
	p.firearm.gun_first = true
	p.firearm.equip("rifle")
	rig = CameraRig.new()
	add_child(rig)
	rig.may_be_first = true
	rig.set_target(p)
	rig.camera.make_current()
	await physics_frames(20)


func after_each() -> void:
	Settings.set_value(FirstPerson.SETTING, false, false)
	for n: Node in [p, rig, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _look(on: bool) -> void:
	Settings.set_value(FirstPerson.SETTING, on, false)
	await physics_frames(30)


func test_in_and_out() -> void:
	assert_false(rig.first_person(), "off until asked")
	assert_true(rig.camera.global_position.distance_to(p.global_position) > 2.5)
	await _look(true)
	assert_true(rig.first_person())
	var off := rig.camera.global_position - p.global_position
	assert_true(off.y > 1.5 and off.y < 1.85 and Vector2(off.x, off.z).length() < 0.4, "at the eyes (%s)" % off)
	assert_eq(p.model._faded, 0.0, "the player's own arms are there to see")
	var hold := RojanKit.hold_of(p.model)
	assert_true(hold.raised, "the gun is up")
	rig.yaw = 1.2
	await physics_frames(40)
	var view := Vector3(-sin(1.2), 0, -cos(1.2))
	assert_true(p.facing.angle_to(view) < 0.35, "the body turns with the view")
	await _look(false)
	assert_false(rig.first_person())
	assert_true(rig.camera.global_position.distance_to(p.global_position) > 2.5, "back behind")
	assert_false(hold.raised, "and the gun down again")
	var sk := p.model.skeleton
	assert_true(sk.get_bone_pose_scale(sk.find_bone(p.model.bone("Head"))).x > 0.9, "the head is back on")


func test_what_stays_in_third_person() -> void:
	await _look(true)
	p.firearm.set_scoped(true)
	await physics_frames(10)
	assert_false(rig.first_person(), "the scope has its own view")
	p.firearm.set_scoped(false)
	await physics_frames(30)
	assert_true(rig.first_person(), "and back")
	rig.may_be_first = false
	await physics_frames(5)
	assert_false(rig.first_person(), "never in the story")


func test_the_eyes_go_down_with_the_body() -> void:
	await _look(true)
	var tall := rig.camera.global_position.y
	p.set_crouch(true)
	await physics_frames(60)
	var low := rig.camera.global_position.y
	assert_true(low < tall - 0.3, "crouched %.2f, standing %.2f" % [low, tall])
	assert_true(p.low.lie())
	await physics_frames(120)
	assert_true(rig.camera.global_position.y < low - 0.3, "and lower lying (%.2f)" % rig.camera.global_position.y)


func test_up_and_down_go_further_through_the_eyes() -> void:
	rig.add_look_drag(Vector2(0, -2000))
	var third := rig.pitch
	await _look(true)
	rig.add_look_drag(Vector2(0, -2000))
	assert_true(rig.pitch > third + 20.0, "%.0f" % rig.pitch)
	await _look(false)
	assert_true(rig.pitch <= CameraRig.PITCH_MAX, "and back in bounds after")


func test_key_setting_and_button() -> void:
	assert_true(InputMap.has_action(InputActions.VIEW) and KeyBinds.NAMES.has(InputActions.VIEW), "a key that can be changed")
	assert_true(SettingsPanel.ROWS.any(func(r: Array) -> bool: return r[0] == FirstPerson.SETTING), "a line in Settings")
	var was: bool = Settings.get_value(FirstPerson.SETTING)
	FirstPerson.toggle()
	assert_eq(Settings.get_value(FirstPerson.SETTING), not was)
	FirstPerson.toggle()
