class_name CameraRig
extends Node3D
## Third-person orbit camera.
##
## Follows the player smoothly (independent of its rotation), orbits with
## touch drags / mouse / right stick, collides with the world through a
## SpringArm3D so it never shows the inside of a wall, and gently recentres
## behind the player when the player is moving and not steering the camera.
##
## Landscape and portrait use separate framing: portrait pulls back and up
## and keeps the full width visible (KEEP_WIDTH) so the character and
## nearby threats stay in frame on a tall screen. Orientation changes blend
## smoothly instead of jumping.

const PITCH_MIN := -62.0
const PITCH_MAX := 28.0
const LOOK_SPEED_TOUCH := 0.22       # degrees per canvas unit of drag
const LOOK_SPEED_STICK := 150.0      # degrees per second at full tilt
const RECENTER_DELAY := 1.6
const RECENTER_SPEED := 1.6

var target: Node3D
var yaw := 0.0                       # radians; 0 looks towards -Z
var pitch := -16.0                   # degrees
var arm: SpringArm3D
var camera: Camera3D
var _distance := 4.2
var _height := 1.55
var _fov := 60.0
var _frame := {}                     # current framing target
var _idle_look := 99.0
var _follow := Vector3.ZERO
var _fov_kick := 0.0
var _mouse_look := false
var lock_target: Node3D               # set by the player's lock-on
var _trauma := 0.0                    # camera shake, 0..1
## Rifle scope (Rojan): 1 = no scope; above 1 divides the field of view,
## slows look input by the same factor and pulls the camera to the
## shoulder. Set by PlayerFirearm while scoped.
var scope := 1.0
var _scope_blend := 1.0
## The scope's drift (ScopeSway), degrees: right, up. Not kept in yaw/pitch.
var sway := Vector2.ZERO
const SCOPE_DISTANCE := 0.55
## The mouse steers the camera without a button (Rojan on PC).
var mouse_aim := false
## How far the camera stands to the right of the player (metres). A mode
## with a crosshair uses more, so the player's back does not cover it.
const SHOULDER := 0.35
var shoulder := SHOULDER
## A mode may stand closer and a little higher while the player walks about
## on foot (Rojan): share of the usual distance, metres added to the height.
## It eases back to the usual framing for a fight, a ride or lying down.
var walk_near := 1.0
var walk_lift := 0.0
## A mode whose fights go into stairs and lanes (the history chapters): how
## many metres the camera climbs, and looks down, when a wall right behind the
## player would push it into their back.
var over_walls := 0.0
const OVER_PITCH := -40.0
var _boxed := 0.0
var _boxed_want := 0.0
var _boxed_check := 0.0
const MOUSE_AIM := 0.45               # share of the drag speed
var _recoil := 0.0                    # degrees still to fall back
## Combat framing: with enemies close the camera eases back and widens so
## the player sees who is around them; exploring keeps the closer shot.
const COMBAT_DISTANCE := 1.22
const COMBAT_FOV := 5.0
var combat := 0.0                     # 0 explore .. 1 combat (blended)
var _combat_want := 0.0
var _combat_check := 0.0
## A mode where the player may look through their own eyes (Rojan).
var may_be_first := false
var _first_wanted := false
var _first: FirstPerson
var drive := DriveView.new()


func _ready() -> void:
	top_level = true
	arm = SpringArm3D.new()
	arm.name = "Arm"
	arm.collision_mask = 1
	arm.margin = 0.12
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	arm.shape = sphere
	add_child(arm)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.08
	camera.far = 260.0
	arm.add_child(camera)
	camera.current = true
	Events.orientation_changed.connect(func(_p: bool) -> void: _apply_framing(false))
	Events.settings_changed.connect(func() -> void:
		_first_wanted = Settings.get_value(FirstPerson.SETTING)
		_apply_framing(false))
	_first_wanted = Settings.get_value(FirstPerson.SETTING)
	_apply_framing(true)
	if target:
		snap()


func set_target(t: Node3D) -> void:
	target = t
	snap()


## Places the camera immediately (spawn, teleports between realities).
func snap() -> void:
	if target == null:
		return
	_follow = SmoothStep.at(target).origin
	global_position = _follow + Vector3.UP * _height
	_update_transform()


## The view is from the player's own eyes now.
func first_person() -> bool:
	return _first != null and is_instance_valid(_first) and _first.on


## In or out of the player's own eyes, as asked and as the moment allows.
func _look_out(delta: float) -> bool:
	var p := target as Player
	var on := may_be_first and _first_wanted and p != null and FirstPerson.fits(p, scope)
	if on or first_person():
		_first = FirstPerson.of(p) if p else _first
		if on != _first.on:
			_first.turn(on)
			camera.near = FirstPerson.NEAR if on else FirstPerson.FAR_NEAR
			if not on:
				pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)
	if not on:
		return false
	_follow = SmoothStep.at(p).origin
	_distance = 0.0
	_fov = FirstPerson.FOV
	global_position = _first.eye(delta, yaw)
	return true


func _pitch_in(v: float) -> float:
	return clampf(v, FirstPerson.PITCH_MIN, FirstPerson.PITCH_MAX) if first_person() else clampf(v, PITCH_MIN, PITCH_MAX)


func framing_for(portrait: bool) -> Dictionary:
	var dist_scale: float = Settings.get_value("controls/camera_distance")
	if portrait:
		return {"distance": 5.6 * dist_scale, "height": 1.7, "fov": 66.0, "keep": Camera3D.KEEP_WIDTH, "pitch_bias": -6.0}
	return {"distance": 4.2 * dist_scale, "height": 1.55, "fov": 60.0, "keep": Camera3D.KEEP_HEIGHT, "pitch_bias": 0.0}


func _apply_framing(instant: bool) -> void:
	_frame = framing_for(Screen.is_portrait())
	if camera:
		camera.keep_aspect = _frame["keep"]
	if instant:
		_distance = _frame["distance"]
		_height = _frame["height"]
		_fov = _frame["fov"]


## Look input in canvas units (touch drag delta).
func add_look_drag(delta: Vector2) -> void:
	var sens: float = Settings.get_value("controls/camera_sensitivity")
	var inv := -1.0 if Settings.get_value("controls/invert_y") else 1.0
	sens *= scope_slow()
	yaw -= deg_to_rad(delta.x * LOOK_SPEED_TOUCH * sens)
	pitch = _pitch_in(pitch - delta.y * LOOK_SPEED_TOUCH * sens * inv)
	_idle_look = 0.0


## How much slower the view turns through a scope: by its magnification,
## and by the player's own setting for it.
func scope_slow() -> float:
	var own: float = Settings.get_value("controls/scope_sensitivity")
	return lerpf(1.0, own, clampf((_scope_blend - 1.0) / 0.5, 0.0, 1.0)) / _scope_blend


func kick_fov(amount: float) -> void:
	_fov_kick = amount


## A shot throws the view up; most of it comes back by itself.
func recoil(degrees: float) -> void:
	var d := degrees * (0.35 if Settings.reduced_motion() else 1.0)
	pitch = _pitch_in(pitch + d)
	yaw += deg_to_rad(d * randf_range(-0.22, 0.22))
	_recoil += d * 0.8
	_idle_look = 0.0


## Adds camera shake (0..1). Shake falls off quickly and scales with
## trauma squared, so small hits stay subtle.
func add_shake(amount: float) -> void:
	if Settings.reduced_motion():
		return
	var strength: float = Settings.get_value("gameplay/camera_shake")
	_trauma = clampf(_trauma + amount * strength, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	# Desktop: hold the right mouse button to orbit.
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		_mouse_look = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and mouse_aim and event.device != InputEvent.DEVICE_ID_EMULATION:
		add_look_drag((event as InputEventMouseMotion).relative * MOUSE_AIM)
	elif event is InputEventMouseMotion and _mouse_look:
		add_look_drag((event as InputEventMouseMotion).relative)


func _process(delta: float) -> void:
	if target == null:
		return
	var stick := Input.get_vector(InputActions.LOOK_LEFT, InputActions.LOOK_RIGHT, InputActions.LOOK_UP, InputActions.LOOK_DOWN)
	if stick.length() > 0.05:
		var sens: float = Settings.get_value("controls/camera_sensitivity") * scope_slow()
		var inv := -1.0 if Settings.get_value("controls/invert_y") else 1.0
		yaw -= deg_to_rad(stick.x * LOOK_SPEED_STICK * sens * delta)
		pitch = _pitch_in(pitch - stick.y * LOOK_SPEED_STICK * 0.6 * sens * inv * delta)
		_idle_look = 0.0
	_idle_look += delta
	if _recoil > 0.0:
		var back := minf(_recoil, delta * 7.0)
		_recoil -= back
		pitch = _pitch_in(pitch - back)
	# Lock-on: keep the target in front, a little above the player's shoulder.
	if lock_target and is_instance_valid(lock_target):
		var to := lock_target.global_position - target.global_position
		to.y = 0.0
		if to.length() > 0.3:
			var want_yaw := atan2(-to.x, -to.z)
			yaw = lerp_angle(yaw, want_yaw, clampf(delta * 6.0, 0.0, 1.0))
			pitch = lerpf(pitch, -18.0, clampf(delta * 3.0, 0.0, 1.0))
	# Gentle recentre behind a moving player when the camera is left alone.
	elif target is Player and _idle_look > RECENTER_DELAY and (not first_person() or (target as Player).vehicle != null):
		var p := target as Player
		var hv := Vector3(p.velocity.x, 0, p.velocity.z)
		if hv.length() > 3.0 and p.move_input().y < 0.2:
			var behind := atan2(-p.facing.x, -p.facing.z)
			yaw = lerp_angle(yaw, behind, clampf(RECENTER_SPEED * delta * (hv.length() / 7.0), 0.0, 1.0))
	# framing blends (orientation changes, settings)
	var k := clampf(delta * 4.0, 0.0, 1.0)
	# in the saddle: further out to frame the mount
	var size := 1.0
	if target is Player and (target as Player).saddle.on:
		size = maxf(size, (target as Player).saddle.camera_size())
	var in_car := target is Player and ((target as Player).vehicle is Offroader or (target as Player).seat.carried)
	if in_car:
		size = maxf(size, 1.75)
	drive.step(target as Player if in_car else null, delta)
	size *= 1.0 + drive.back
	_combat_check -= delta
	if _combat_check <= 0.0:
		_combat_check = 0.35
		_combat_want = 1.0 if locked_on() else 0.0
	combat = move_toward(combat, _combat_want, delta * (1.5 if _combat_want > combat else 0.6))
	var cs := smoothstep(0.0, 1.0, combat)
	_scope_blend = move_toward(_scope_blend, scope, delta * maxf(scope, 2.0) * 4.0)
	var scoped := clampf((_scope_blend - 1.0) / 0.5, 0.0, 1.0)
	var walk := (1.0 - cs) if afoot() and size == 1.0 else 0.0
	_distance = lerpf(_distance, lerpf(float(_frame["distance"]) * lerpf(1.0, walk_near, walk) * size * lerpf(1.0, COMBAT_DISTANCE, cs), SCOPE_DISTANCE, scoped), maxf(k, scoped))
	var lowered := 0.42 if target is Player and (target as Player).prone else 1.0
	_height = lerpf(_height, float(_frame["height"]) * lowered * (1.0 + (size - 1.0) * (0.1 if target is Player and ((target as Player).saddle.on or in_car) else 1.6)) + walk_lift * walk, k)
	_fov = lerpf(_fov, float(_frame["fov"]) + COMBAT_FOV * cs + drive.wide, k)
	_fov_kick = move_toward(_fov_kick, 0.0, delta * 30.0)
	if over_walls > 0.0:
		_boxed_check -= delta
		if _boxed_check <= 0.0:
			_boxed_check = 0.2
			_boxed_want = 1.0 if not _takes_aim() and afoot() and not first_person() and boxed_in() else 0.0
		_boxed = move_toward(_boxed, _boxed_want, delta * 2.2)
	_trauma = maxf(0.0, _trauma - delta * 2.2)
	# follow: tight horizontally, softer vertically (jumps don't bob the view)
	var tp := SmoothStep.at(target).origin
	_follow.x = lerpf(_follow.x, tp.x, clampf(delta * 18.0, 0.0, 1.0))
	_follow.z = lerpf(_follow.z, tp.z, clampf(delta * 18.0, 0.0, 1.0))
	_follow.y = lerpf(_follow.y, tp.y, clampf(delta * (14.0 if target is Player and (target as Player).saddle.on else 7.0), 0.0, 1.0))
	if _follow.distance_to(tp) > 6.0:
		_follow = tp   # teleport: catch up instantly
	if not _look_out(delta):
		global_position = _follow + Vector3.UP * (_height + over_walls * smoothstep(0.0, 1.0, _boxed))
	_update_transform()
	if target is Player:
		(target as Player).camera_yaw = yaw


## A wall stands close behind the player where the camera would be, and there
## is open air above them to climb into. Asked from the usual height, so that
## climbing does not answer it.
func boxed_in() -> bool:
	var space := get_world_3d().direct_space_state
	var from := _follow + Vector3.UP * float(_frame["height"])
	var back := Basis.from_euler(Vector3(deg_to_rad(minf(pitch, 0.0)), yaw, 0.0)).z
	var far: float = _frame["distance"]
	var ball := PhysicsShapeQueryParameters3D.new()      # as thick as the arm's own: a wall it only grazes stops it too
	ball.shape = arm.shape
	ball.collision_mask = arm.collision_mask
	ball.transform.origin = from
	ball.motion = back * far
	if space.cast_motion(ball)[0] > 0.45:
		return false
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * (over_walls + 0.8), arm.collision_mask)).is_empty()


## A rifle goes where the view looks: it must not be turned to the ground.
func _takes_aim() -> bool:
	var p := target as Player
	return scope > 1.0 or (p != null and p.firearm.gun_first and p.firearm.owned())


## On their own feet, upright: the closer framing may be used.
func afoot() -> bool:
	var p := target as Player
	return p != null and not p.prone and p.vehicle == null and not p.saddle.on


## Whether a target is held.
func locked_on() -> bool:
	return lock_target != null and is_instance_valid(lock_target)


func _update_transform() -> void:
	# in the air the view leans a little with the turn
	var lean := 0.0
	if target is Player and (target as Player).saddle.on and (target as Player).saddle.mount.medium == "air":
		lean = (target as Player).saddle.mount.roll * 0.22 * (1.0 if float(Settings.get_value("gameplay/camera_shake")) > 0.0 else 0.0)
	var look := lerpf(pitch, minf(pitch, OVER_PITCH), smoothstep(0.0, 1.0, _boxed))
	rotation = Vector3(deg_to_rad(look + (0.0 if first_person() else float(_frame.get("pitch_bias", 0.0))) + sway.y), yaw - deg_to_rad(sway.x) + (0.0 if first_person() else drive.into), lean + drive.lean)
	arm.spring_length = _distance
	if camera:
		camera.fov = (_fov + _fov_kick) / _scope_blend
		# slight over-the-shoulder offset in landscape
		camera.position.x = shoulder if not Screen.is_portrait() else (shoulder - SHOULDER) * 1.5
		if first_person():
			camera.position.x = 0.0
		var shake := _trauma * _trauma
		camera.h_offset = (randf() * 2.0 - 1.0) * 0.18 * shake + drive.shiver.x
		camera.v_offset = (randf() * 2.0 - 1.0) * 0.14 * shake + drive.shiver.y
