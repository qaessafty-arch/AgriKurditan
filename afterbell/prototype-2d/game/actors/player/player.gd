class_name Player
extends CharacterBody2D
## The player character: movement, movement modes, stamina and interaction.
##
## Input arrives through the InputMap actions (keyboard, gamepad and the
## on-screen joystick all feed the same actions), so this script never knows
## which device is in use. Movement uses acceleration and friction so the
## character starts and stops with weight but still turns instantly enough
## for touch controls.

enum Mode { WALK, RUN, SNEAK, SIT, BUSY }

const WALK_SPEED := 150.0
const RUN_SPEED := 265.0
const SNEAK_SPEED := 78.0
const ACCEL := 1500.0
const FRICTION := 1900.0
const AUTO_RUN_THRESHOLD := 0.92

var mode: Mode = Mode.WALK
var stamina := Stamina.new()
var health := 100.0
var health_max := 100.0
var sneak_toggled := false
## Lets tests and cutscenes drive the player without the InputMap.
var input_override: Variant = null   # Vector2 or null
var run_override: Variant = null     # bool or null

var rig: CharacterRig
var detector: InteractionDetector
var _facing := Vector2.DOWN
var _seat: SeatInteractable = null
var _mode_name := "walk"


func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 1 | (1 << 2)  # world + npc
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CapsuleShape2D.new()
	shape.radius = 11.0
	shape.height = 30.0
	var cs := CollisionShape2D.new()
	cs.name = "Feet"
	cs.shape = shape
	cs.rotation = PI / 2.0
	cs.position = Vector2(0, -6)
	add_child(cs)

	rig = CharacterRig.new()
	rig.name = "Rig"
	rig.set_appearance(GameState.appearance)
	add_child(rig)

	detector = InteractionDetector.new()
	detector.name = "InteractionDetector"
	detector.setup(30.0)
	detector.position = Vector2(0, -8)
	add_child(detector)

	stamina.changed.connect(func(_v, _m, _e): _publish_vitals())
	_publish_vitals()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.INTERACT):
		try_interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.SNEAK):
		toggle_sneak()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var move := _read_move()
	match mode:
		Mode.SIT:
			if move.length() > 0.5:
				stand_up()
			stamina.tick(delta, false)
			return
		Mode.BUSY:
			velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
			move_and_slide()
			stamina.tick(delta, false)
			return

	var wants_run := _wants_run(move)
	var can_run := stamina.tick(delta, wants_run and move.length() > 0.1 and not sneak_toggled)
	var new_mode := Mode.SNEAK if sneak_toggled else (Mode.RUN if can_run else Mode.WALK)
	_set_mode(new_mode)

	var max_speed := WALK_SPEED
	match mode:
		Mode.RUN:
			max_speed = RUN_SPEED
		Mode.SNEAK:
			max_speed = SNEAK_SPEED
	var target := move.limit_length(1.0) * max_speed
	if target.length() > 0.0:
		velocity = velocity.move_toward(target, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	move_and_slide()
	_animate(move)


func _read_move() -> Vector2:
	if input_override != null:
		return input_override
	var v := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN)
	return (v * float(Settings.get_value("controls/sensitivity"))).limit_length(1.0)


func _wants_run(move: Vector2) -> bool:
	if run_override != null:
		return run_override
	if Input.is_action_pressed(InputActions.RUN):
		return true
	return Settings.get_value("controls/auto_run") and move.length() >= AUTO_RUN_THRESHOLD and input_override == null and _stick_input_active()


## Auto-run only applies to analogue sticks / the virtual joystick, not keys.
func _stick_input_active() -> bool:
	for action in [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN]:
		var s := Input.get_action_raw_strength(action)
		if s > 0.0 and s < 0.999:
			return true
	return Input.has_meta("virtual_stick_active") and bool(Input.get_meta("virtual_stick_active"))


func _animate(move: Vector2) -> void:
	var speed := velocity.length()
	if move.length() > 0.1:
		_facing = move.normalized()
		detector.facing = _facing
	rig.face(_facing if speed > 5.0 or move.length() > 0.1 else Vector2.ZERO)
	if speed < 8.0:
		rig.play("idle")
		rig.speed_scale = 1.0
	else:
		var anim := "walk"
		var ref := WALK_SPEED
		match mode:
			Mode.RUN:
				anim = "run"
				ref = RUN_SPEED
			Mode.SNEAK:
				anim = "sneak"
				ref = SNEAK_SPEED
		rig.play(anim)
		rig.speed_scale = clampf(speed / ref, 0.5, 1.3)


func _set_mode(m: Mode) -> void:
	if m == mode:
		return
	mode = m
	_mode_name = ["walk", "run", "sneak", "sit", "busy"][m]
	Events.player_mode_changed.emit(_mode_name)


func mode_name() -> String:
	return _mode_name


func toggle_sneak() -> void:
	if mode == Mode.SIT or mode == Mode.BUSY:
		return
	sneak_toggled = not sneak_toggled
	Events.haptic_requested.emit("light")


func try_interact() -> bool:
	if mode == Mode.SIT:
		stand_up()
		return true
	if mode == Mode.BUSY:
		return false
	detector.refresh()
	var it := detector.current
	if it == null:
		return false
	it.interact(self)
	return true


## Called by SeatInteractable.
func sit_at(seat: SeatInteractable, world_pos: Vector2, facing: Vector2) -> void:
	_seat = seat
	velocity = Vector2.ZERO
	global_position = world_pos
	collision_layer = 0  # let others pass while seated on the bench line
	_set_mode(Mode.SIT)
	_facing = facing
	rig.face(facing)
	rig.play("sit")
	detector.clear()
	Events.haptic_requested.emit("light")


func stand_up() -> void:
	if mode != Mode.SIT:
		return
	if _seat:
		_seat.release(self)
		global_position += Vector2(0, 26) if _facing.y >= 0 else Vector2(0, -26)
	_seat = null
	collision_layer = 1 << 1
	_set_mode(Mode.WALK)
	rig.play("idle")


## Freeze player control (dialogue, menus, cutscenes).
func set_busy(busy: bool) -> void:
	if busy and mode != Mode.SIT:
		_set_mode(Mode.BUSY)
	elif not busy and mode == Mode.BUSY:
		_set_mode(Mode.WALK)


func _publish_vitals() -> void:
	Events.player_vitals_changed.emit({
		"health": health, "health_max": health_max,
		"stamina": stamina.value, "stamina_max": stamina.max_value,
		"exhausted": stamina.exhausted,
	})
