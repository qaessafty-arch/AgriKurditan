class_name CameraRig
extends Camera2D
## Follows a target with smoothing and a small look-ahead in the direction of
## travel, clamped to the world bounds. The look-ahead shows more of where
## the player is heading, which matters on short landscape phone screens.

@export var look_ahead := 70.0
@export var look_ahead_speed := 3.0
var target: Node2D
var _ahead := Vector2.ZERO


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func set_bounds(rect: Rect2) -> void:
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func snap_to_target() -> void:
	if target:
		global_position = target.global_position
		reset_smoothing()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var vel := Vector2.ZERO
	if target is CharacterBody2D:
		vel = (target as CharacterBody2D).velocity
	var desired := Vector2.ZERO
	if vel.length() > 20.0:
		desired = vel.normalized() * look_ahead * Vector2(1.0, 0.6)
	_ahead = _ahead.lerp(desired, clampf(look_ahead_speed * delta, 0.0, 1.0))
	global_position = target.global_position + Vector2(0, -40) + _ahead
