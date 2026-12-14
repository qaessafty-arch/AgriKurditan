class_name Player
extends CharacterBody3D
## Third-person player controller.
##
## Camera-relative movement with short acceleration and turning times so the
## character answers the stick immediately; analogue stick magnitude chooses
## walk -> jog; sprint costs stamina. Jump has coyote time and an input
## buffer; dodge is a roll with a short burst. Abilities (Blink) are child
## nodes that ask the player for state. Gameplay never reads touch input
## directly: everything arrives through InputMap actions, set by the HUD,
## a keyboard or a gamepad.

signal landed(fall_speed: float)
signal respawned
signal jumped

const WALK_SPEED := 2.0
const JOG_SPEED := 4.6
const SPRINT_SPEED := 7.2
const ACCEL := 26.0
const DECEL := 34.0
const AIR_CONTROL := 0.35
const TURN_SPEED := 14.0
const GRAVITY := 22.0
const JUMP_VELOCITY := 7.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15
const DODGE_SPEED := 8.5
const DODGE_TIME := 0.45
const DODGE_STAMINA := 18.0
const SPRINT_STAMINA_PER_S := 16.0
const KILL_Y := -14.0

@export var camera_path: NodePath

var model: CharacterModel
var animator: PlayerAnimator
var stats: PlayerStats
var blink: Blink
var pulse: Pulse
var combat: PlayerCombat
var team: StringName = &"player"
var interaction: InteractionDetector
var camera_yaw := 0.0                 # set by the camera rig every frame
var input_enabled := true
var sprint_toggled := false           # touch HUD sprint toggle
var move_override := Vector2.INF      # tests: forced stick vector
var facing := Vector3.FORWARD
var last_safe_position := Vector3.ZERO
var _coyote := 0.0
var _jump_buffer := 0.0
var _dodge_time := 0.0
var _dodge_dir := Vector3.ZERO
var _was_on_floor := true
var _air_peak_speed := 0.0
var _safe_timer := 0.0
var _busy := 0.0                      # seconds of locked movement (casting etc.)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4   # world, enemies
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_to_group(&"player")
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	safe_margin = 0.02
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.72
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.86
	add_child(cs)
	model = CharacterModel.new()
	model.name = "Model"
	add_child(model)
	stats = PlayerStats.new()
	stats.name = "Stats"
	add_child(stats)
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	blink = Blink.new()
	blink.name = "Blink"
	add_child(blink)
	pulse = Pulse.new()
	pulse.name = "Pulse"
	add_child(pulse)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)
	interaction = InteractionDetector.new()
	interaction.name = "Interaction"
	add_child(interaction)
	last_safe_position = global_position


## World-space desired move direction (length 0..1) from the stick, relative
## to the camera yaw.
func move_input() -> Vector2:
	if move_override != Vector2.INF:
		return move_override.limit_length(1.0)
	if not input_enabled:
		return Vector2.ZERO
	return Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)


func wish_direction() -> Vector3:
	var v := move_input()
	var d := Vector3(v.x, 0, v.y).rotated(Vector3.UP, camera_yaw)
	return d


func is_sprinting() -> bool:
	if not is_on_floor() or stats.exhausted:
		return false
	var held := input_enabled and (Input.is_action_pressed(InputActions.SPRINT) or sprint_toggled)
	return held and move_input().length() > 0.3


func is_dodging() -> bool:
	return _dodge_time > 0.0


func lock_movement(seconds: float) -> void:
	_busy = maxf(_busy, seconds)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event.is_action_pressed(InputActions.JUMP):
		request_jump()
	elif event.is_action_pressed(InputActions.DODGE):
		request_dodge()
	elif event.is_action_pressed(InputActions.BLINK):
		blink.try_activate()
	elif event.is_action_pressed(InputActions.INTERACT):
		if is_on_floor() and _busy <= 0.0:
			interaction.interact()
	elif event.is_action_pressed(InputActions.ATTACK):
		combat.request_attack()
	elif event.is_action_pressed(InputActions.POWER):
		pulse.try_activate()
	elif event.is_action_pressed(InputActions.LOCK):
		combat.toggle_lock(view_direction())
	elif event is InputEventMouseButton:
		# A real mouse click attacks; clicks emulated from touch never do.
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and mb.device != InputEvent.DEVICE_ID_EMULATION:
			combat.request_attack()


func view_direction() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, camera_yaw)


# --- combatant interface (see PlayerCombat.candidates_for) ---------------

func is_alive() -> bool:
	return not stats.is_down()


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.3}


func take_hit(hit: Hit) -> bool:
	return combat.take_hit(hit)


func request_jump() -> void:
	_jump_buffer = JUMP_BUFFER


func request_dodge() -> bool:
	if _dodge_time > 0.0 or not is_on_floor() or not input_enabled:
		return false
	if _busy > 0.0 and not combat.is_attacking():
		return false   # dodge cancels attacks, not stagger
	if not stats.spend_stamina(DODGE_STAMINA):
		return false
	var d := wish_direction()
	_dodge_dir = (d if d.length() > 0.2 else facing).normalized()
	facing = _dodge_dir
	_dodge_time = DODGE_TIME
	_busy = 0.0
	combat.on_dodge()
	animator.play_action(&"Roll", 1.35)
	Events.haptic_requested.emit("light")
	return true


func _physics_process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	var on_floor := is_on_floor()
	_coyote = COYOTE_TIME if on_floor else maxf(0.0, _coyote - delta)

	var wish := wish_direction()
	var speed := 0.0
	if wish.length() > 0.01:
		var mag := wish.length()
		speed = lerpf(WALK_SPEED, JOG_SPEED, smoothstep(0.35, 0.85, mag)) if mag < 0.98 else JOG_SPEED
		if is_sprinting():
			speed = SPRINT_SPEED
			stats.drain_stamina(SPRINT_STAMINA_PER_S * delta)
	var hv := Vector3(velocity.x, 0, velocity.z)
	if _dodge_time > 0.0:
		_dodge_time -= delta
		var k := clampf(_dodge_time / DODGE_TIME, 0.0, 1.0)
		hv = _dodge_dir * DODGE_SPEED * (0.35 + 0.65 * k)
	elif _busy > 0.0:
		hv = hv.move_toward(Vector3.ZERO, DECEL * delta)
	else:
		var target := wish.normalized() * speed
		var rate := (ACCEL if target.length() > hv.length() else DECEL) * (1.0 if on_floor else AIR_CONTROL)
		hv = hv.move_toward(target, rate * delta)
		if wish.length() > 0.05:
			facing = facing.slerp(wish.normalized(), clampf(TURN_SPEED * delta, 0.0, 1.0)).normalized()
	velocity.x = hv.x
	velocity.z = hv.z

	if not on_floor:
		velocity.y -= GRAVITY * delta
		_air_peak_speed = minf(_air_peak_speed, velocity.y)
	if _jump_buffer > 0.0 and _coyote > 0.0 and _dodge_time <= 0.0 and _busy <= 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		animator.on_jump()
		jumped.emit()

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		landed.emit(-_air_peak_speed)
		animator.on_land(-_air_peak_speed)
		_air_peak_speed = 0.0
	_was_on_floor = is_on_floor()
	model.rotation.y = atan2(facing.x, facing.z)
	_track_safe_ground(delta)
	if global_position.y < KILL_Y:
		respawn()
	animator.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), is_on_floor(), velocity.y)


## Remembers the last position with solid ground well inside a floor, so a
## fall into the Veil's chasm returns the player to a sensible place.
func _track_safe_ground(delta: float) -> void:
	_safe_timer -= delta
	if _safe_timer > 0.0 or not is_on_floor() or _dodge_time > 0.0:
		return
	_safe_timer = 0.25
	var space := get_world_3d().direct_space_state
	var ok := true
	for off: Vector3 in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		var from := global_position + off + Vector3.UP * 0.5
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, 1)   # world only
		if space.intersect_ray(q).is_empty():
			ok = false
			break
	if ok:
		last_safe_position = global_position


func respawn() -> void:
	global_position = last_safe_position + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	_dodge_time = 0.0
	stats.damage(10.0)
	respawned.emit()


## Teleports (used by Blink and portals). The caller validates the target.
func teleport_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3(velocity.x, 0, velocity.z) * 0.4
	_was_on_floor = false
	_air_peak_speed = 0.0
