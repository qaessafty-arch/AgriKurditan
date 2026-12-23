extends TestCase
## The giant eagle of Rojan (F47): it is mounted low, takes off with room to,
## trades height for speed, turns by banking, tires, keeps off the land,
## comes down only where it can stand, comes when called, and is saved.

var floor_body: StaticBody3D
var e: RojanEagle
var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	RideMount.terrain = null
	RideMount.surface_of = Callable()
	floor_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(cs)
	add_child(floor_body)
	e = RojanEagle.new()
	add_child(e)
	p = Player.new()
	add_child(p)
	p.global_position = Vector3(1.9, 0.1, 0.8)
	await physics_frames(12)


func after_each() -> void:
	for a: StringName in [InputActions.JUMP, InputActions.CROUCH]:
		Input.action_release(a)
	RideMount.terrain = null
	for n: Node in [p, e, floor_body]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _mount() -> void:
	assert_true(p.saddle.get_on(e), "the rider gets on")
	await physics_frames(95)
	assert_true(p.saddle.riding())


func _box(size: Vector3, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = at
	floor_body.add_child(c)


func test_it_lies_down_to_be_mounted_and_stands_up_after() -> void:
	var tall := e.seat().origin.y
	p.saddle.get_on(e)
	await physics_frames(60)
	var low := e.seat().origin.y
	assert_true(low < tall - 0.5, "the saddle comes down (%.2f from %.2f)" % [low, tall])
	await physics_frames(110)
	assert_true(e.seat().origin.y > tall - 0.2, "and rises with the rider")
	assert_near(p.global_position.y + PlayerSaddle.HIPS, e.seat().origin.y, 0.08, "who is in it")


func test_take_off_fly_and_land_again() -> void:
	await _mount()
	assert_true(e.take_off())
	assert_eq(e.phase, "takeoff")
	await physics_frames(130)
	assert_eq(e.phase, "air")
	assert_true(e.height > 2.0, "off the ground (%.1f)" % e.height)
	assert_false(p.saddle.get_off(), "nobody gets down in the air")
	Input.action_press(InputActions.JUMP)
	await physics_frames(120)
	Input.action_release(InputActions.JUMP)
	var high := e.height
	assert_true(high > 8.0, "JUMP climbs (%.1f)" % high)
	assert_true(e.beats > 2, "by beating")
	# the stick let go it glides: sinks a little, gets its breath back
	await physics_frames(60)
	var y0 := e.global_position.y
	var s0 := e.stamina
	await physics_frames(120)
	var sank := y0 - e.global_position.y
	assert_between(sank, 0.3, 6.0, "gliding sinks a little (%.1f)" % sank)
	assert_true(e.stamina > s0, "and rests it")
	assert_true(e.land())
	var n := 0
	while e.phase != "ground" and n < 900:
		n += 1
		await physics_frames(1)
	assert_eq(e.phase, "ground", "down in %.1f s" % (n / 60.0))
	assert_near(e.global_position.y, 0.0, 0.1)
	assert_true(e.speed <= RojanEagle.WALK + 0.1, "gently")
	assert_eq(e.health, e.max_health)
	await physics_frames(60)
	assert_true(p.saddle.get_off(), "and now they can")


## The owner's phone, 2026-12-23: the bird did not fly. A held touch button
## marks its action as down but sends no event, so FLY did nothing.
func test_one_touch_on_the_fly_button_takes_off_and_climbs_clear() -> void:
	await _mount()
	var hud := HUD.new()
	add_child(hud)
	await frames(2)
	hud.set_ride(e.hud_state())
	assert_eq(hud.btn_jump.text, "FLY")
	_touch(hud.btn_jump, true)
	await physics_frames(5)
	_touch(hud.btn_jump, false)
	assert_eq(e.phase, "takeoff", "the button takes off")
	await physics_frames(420)
	assert_eq(e.phase, "air")
	assert_true(e.height > 12.0, "and it climbs clear by itself (%.1f)" % e.height)
	var high := e.height
	p.move_override = Vector2(0, -1)
	await physics_frames(240)
	assert_true(e.height > high - 4.0, "the stick keeps its height (%.1f from %.1f)" % [e.height, high])
	hud.set_ride(e.hud_state())
	assert_eq(hud.btn_dodge.text, "LAND")
	_touch(hud.btn_dodge, true)
	await physics_frames(3)
	_touch(hud.btn_dodge, false)
	await physics_frames(2)
	assert_eq(e.phase, "landing", "and LAND lands")
	hud.set_ride(e.hud_state())
	_touch(hud.btn_jump, true)
	await physics_frames(3)
	_touch(hud.btn_jump, false)
	assert_eq(e.phase, "air", "CLIMB breaks the landing off")
	hud.queue_free()


func _touch(b: TouchButton, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = down
	t.position = b.get_global_rect().get_center()
	b._touch_input(t)


func test_with_a_wall_close_ahead_it_leaves_straight_up() -> void:
	await _mount()
	_box(Vector3(12, 6, 1), e.global_position + e.forward() * 6.0 + Vector3.UP * 3.0)
	await physics_frames(3)
	assert_true(e.take_off(), "something ahead does not hold it down")
	await physics_frames(260)
	assert_true(e.phase == "air" and e.height > 6.0, "%s at %.1f" % [e.phase, e.height])
	assert_eq(e.crashes, 0)


func test_a_dive_gains_speed_and_does_not_hit_the_ground() -> void:
	e.global_position.y = 90.0
	e.height = 90.0
	e.speed = 14.0
	e._to_phase("air")
	e.down_held = true
	var top := 0.0
	var low := INF
	for i in 420:
		e._fly_or_walk(1.0 / 60.0, Vector3.ZERO, false)
		top = maxf(top, e.speed)
		low = minf(low, e.global_position.y)
	assert_true(top > 26.0, "a dive is fast (%.0f m/s)" % top)
	assert_true(top <= RojanEagle.TOP + 0.01)
	assert_true(low >= 0.0, "never under the land")
	assert_true(e.is_alive())


func test_it_turns_by_leaning_and_a_turn_is_wide_when_fast() -> void:
	e.global_position.y = 60.0
	e.height = 60.0
	e.speed = 16.0
	e._to_phase("air")
	for i in 50:
		e._fly_or_walk(1.0 / 60.0, Vector3.RIGHT, false)
	assert_true(e.bank > 0.4, "it leans into it (%.2f)" % e.bank)
	assert_true(e.yaw > 0.15, "and comes round (%.2f)" % e.yaw)
	assert_between(e.yaw_rate, 0.2, 1.2)
	for i in 240:
		e._fly_or_walk(1.0 / 60.0, Vector3.RIGHT, false)
	assert_near(e.yaw, PI * 0.5, 0.15, "to where the stick points")
	assert_near(e.bank, 0.0, 0.15, "and levels")


func test_worn_out_it_glides_and_cannot_climb() -> void:
	e.global_position.y = 60.0
	e.height = 60.0
	e.speed = 15.0
	e.stamina = 0.0
	e._to_phase("air")
	e.up_held = true
	for i in 90:
		e.stamina = 0.0
		e._fly_or_walk(1.0 / 60.0, Vector3.FORWARD, true)
	assert_true(e.gamma <= 0.02, "no more climbing (%.2f)" % e.gamma)
	assert_true(e.speed > RojanEagle.STALL * 0.8, "but it still flies (%.1f)" % e.speed)
	e._to_phase("ground")
	assert_false(e.take_off(), "too tired to take off")


func test_it_needs_room_above_and_ground_it_can_stand_on() -> void:
	_box(Vector3(12, 0.4, 12), Vector3(0, 6, 0))
	await physics_frames(3)
	assert_false(e.take_off(), "not under a roof")
	assert_eq(e.unfit(Vector3(60, 0.5, 60)), "", "open level ground will do")
	_box(Vector3(1.2, 6, 1.2), Vector3(60, 3, 60))
	await physics_frames(3)
	assert_true(e.unfit(Vector3(60, 0.5, 60)) != "", "a pillar will not")
	var t := RojanTerrain.new()
	RideMount.terrain = t
	var found := {}
	for x in range(-1900, 1900, 60):
		for z in range(-1900, 1900, 60):
			var why := e.unfit(Vector3(x, t.height(x, z), z))
			found[why] = int(found.get(why, 0)) + 1
	assert_true(int(found.get("", 0)) > 500, "much of the map is fit %s" % str(found))
	assert_true(int(found.get("Water below", 0)) > 0, "the river is not")
	assert_true(int(found.get("Too steep to land", 0)) > 100, "nor the crags")


func test_struck_hard_it_is_hurt_but_brings_its_rider_down_first() -> void:
	await _mount()
	e.take_off()
	await physics_frames(130)
	e.hurt(10000.0)
	assert_eq(e.phase, "landing", "it comes down")
	assert_true(p.saddle.on, "with its rider")
	var n := 0
	while p.saddle.on and n < 900:
		n += 1
		await physics_frames(1)
	assert_false(p.saddle.on, "who is set down")
	assert_true(p.global_position.y < 1.0, "on the ground (%.1f)" % p.global_position.y)
	assert_true(e.down_t > 0.0)
	assert_false(p.saddle.get_on(e), "it must rest")


func test_called_from_afar_it_flies_over() -> void:
	p.global_position = Vector3(20, 0.1, 150)
	assert_true(p.saddle.whistle())
	var n := 0
	var top := 0.0
	while e.coming and n < 3000:
		n += 1
		await physics_frames(1)
		top = maxf(top, e.global_position.y)
	assert_true(top > 6.0, "through the air (%.0f m)" % top)
	assert_true(e.global_position.distance_to(p.global_position) < 14.0, "to them (%.1f m, %.0f s)" % [e.global_position.distance_to(p.global_position), n / 60.0])
	assert_eq(e.phase, "ground")


func test_its_place_is_in_the_save_and_bad_ones_are_refused() -> void:
	var ok := {"eagle": [10.0, 300.0, 5.0, 1.0, 0.5], "horse": [0, 0, 0, 0, 1]}
	assert_true(RojanRides.parse(ok) is Dictionary)
	for bad: Variant in [{"eagle": [1, 2, 3]}, {"eagle": [NAN, 0, 0, 0, 1]}, {"roc": [0, 0, 0, 0, 1]}, {"eagle": [9e9, 0, 0, 0, 1]}]:
		assert_eq(RojanRides.parse(bad), null)


func test_the_wings_fold_and_open_and_the_panel_says_what_it_does() -> void:
	var tip := func() -> float: return absf(e.pose.carried("prim4L", Vector3(4.6, 2.1, 0.3)).x)
	await physics_frames(60)
	var shut: float = tip.call()
	e.pose.fold = 0.0
	e.pose.air = 1.0
	for i in 90:
		e.pose.step(1.0 / 60.0)
	var wide: float = tip.call()
	assert_true(wide > 3.5 and shut < 1.9, "folded %.1f m out, open %.1f" % [shut, wide])
	for k: String in ["mode", "speed", "health", "stamina", "altitude", "heading", "words"]:
		assert_true(e.hud_state().has(k), k)
	assert_eq(RideHud.compass(rad_to_deg(atan2(1.0, 0.0))), "E")
