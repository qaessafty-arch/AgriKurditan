class_name TitleStage
extends Control
## Behind the first screen's menu: the player's own Rojan fighter, live, in
## the clothes they chose, before a picture of the map's own valley (taken in
## the game: assets/ui/SOURCE.txt). Drag to turn them round. The fitting room
## (FittingRoom) uses the same stage: it comes closer, changes the fighter as
## things are picked, and shows them moving.

const VALLEY := "res://assets/ui/title_valley.jpg"
const FOV := 26.0
const EYE := Vector3(0.0, 1.32, 3.1)       ## from the knees up, so no feet hang in the air
const LOOK_AT := Vector3(0.0, 1.18, 0.0)
const TURN := 0.012                        ## radians a pixel
## As near as the fitting room comes: the face from the same distance through a
## longer lens (nearer, and the model would hide itself from the camera).
const CLOSE_FOV := 8.0
const CLOSE_EYE := Vector3(0.0, 1.70, 3.1)
const CLOSE_AT := Vector3(0.0, 1.665, 0.0)
## What the fighter can be seen doing: [name, clip, raised gun].
const MOVES := [["Stand", &"Idle", false], ["Walk", &"Walk", false], ["Run", &"Jog_Fwd", false], ["Aim", &"Idle", true]]

var fighter: CharacterModel
var _flames: ColorRect
var fire: RojanFire                        ## burning beside them, its foot below the picture
var look := 0
var person := PersonLook.new()
var gun := "rifle"
var turned := 0.35
var _view: SubViewport
var _cam: Camera3D
var _holding := false
## While the fitting room is open: how close (0 the body .. 1 the face), and
## where the fighter stands on the screen, as a share of its width and height.
var fitting := false
var close := 0.0
var middle := Vector2(0.72, 0.5)
var move := 0
var _near := 0.0
var _face: PersonFace
var _touches := {}
var _pinch := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := TextureRect.new()
	back.texture = load(VALLEY) as Texture2D
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_flames = ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/rojan/fire_flat.gdshader")
	_flames.material = mat
	_flames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flames)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.handle_input_locally = false
	frame.add_child(_view)
	_light()
	fire = RojanFire.light_at(_view_root(), Vector3.ZERO, 1.0, false)
	fire.hour = 0.55
	_cam = Camera3D.new()
	_cam.fov = FOV
	_view.add_child(_cam)
	resized.connect(_aim)
	add_to_group(Lang.FOLLOW)
	_aim()
	wear(look)


## The last of the sun from one side and the valley's mauve air from the other,
## as in the valley's picture (F66).
func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.80, 0.58)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	# one shadow picture round the fighter alone: a clean edge on a near face
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 4.4
	sun.shadow_blur = 0.5
	sun.rotation_degrees = Vector3(-24, 52, 0)
	_view.add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.60, 0.62)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = e
	_view.add_child(we)


func _view_root() -> Node3D:
	var n := Node3D.new()
	_view.add_child(n)
	return n


## Beside the menu's panel, or above it on an upright phone.
func _aim() -> void:
	# in the open between the menu and the fighter, a step behind them; the
	# fitting room does without
	fire.visible = not fitting
	_flames.visible = not fitting
	fire.position = Vector3((0.66 if Lang.ALL[Lang.now][2] else -0.66) if not Screen.is_portrait() else -0.5, 0.36, -0.6)
	if fitting:
		var size_ := Vector2(maxf(1.0, size.x), maxf(1.0, size.y))
		var wide := FOV * (1.9 if Screen.is_portrait() else 1.0)
		var tight := CLOSE_FOV * (1.75 if Screen.is_portrait() else 1.0)
		_cam.fov = lerpf(wide, tight, _near)
		_cam.look_at_from_position(EYE.lerp(CLOSE_EYE, _near), LOOK_AT.lerp(CLOSE_AT, _near))
		# moved aside by the same share of the picture however close it is
		var half := tan(deg_to_rad(_cam.fov * 0.5)) * EYE.z
		_cam.h_offset = -(middle.x - 0.5) * 2.0 * half * size_.x / size_.y
		_cam.v_offset = (middle.y - 0.5) * 2.0 * half
		return
	_cam.look_at_from_position(EYE, LOOK_AT)
	if Screen.is_portrait():
		_cam.fov = FOV * 1.9
		_cam.h_offset = 0.0
		_cam.v_offset = -0.52
	else:
		_cam.fov = FOV
		_cam.h_offset = 0.5 if Lang.ALL[Lang.now][2] else -0.5   # the menu is on the side the language starts
		_cam.v_offset = 0.0
	# the flames stand on the logs, whatever the screen's shape
	var tall := maxf(1.0, size.y) / (2.0 * tan(deg_to_rad(_cam.fov * 0.5)) * (_cam.global_position - fire.position).length())
	var foot := size * 0.5 + Vector2(fire.position.x - _cam.h_offset, 0) * tall
	foot.y -= (_cam.global_basis.inverse() * (fire.position - _cam.global_position)).y * tall - _cam.v_offset * tall
	_flames.size = Vector2(1.05, 1.15) * tall
	_flames.position = foot - Vector2(_flames.size.x * 0.5, _flames.size.y * 0.97)


## The language changed, and with it perhaps the menu's side.
func language_changed() -> void:
	_aim()


## The fighter in look `i`, as they will stand on the map; `who` is the person
## chosen in the fitting room (the one they are, if left out).
func wear(i: int, who: PersonLook = null) -> void:
	look = posmod(i, FieldClothes.LOOKS)
	if who:
		person = who
	var at := fighter.anim_player.current_animation_position if fighter and fighter.anim_player.is_playing() else 0.0
	_drop_face()
	if fighter:
		fighter.queue_free()
	fighter = CharacterModel.new()
	fighter.outfit = "peshmerga"
	fighter.outfit_variant = str(look)
	fighter.person = person
	fighter.hair = ""
	fighter.merge = not fitting      # in parts, so a head can be changed by itself
	_view.add_child(fighter)
	RojanKit.rifle_attachment(fighter, gun)
	show_move(move if fitting else 0, at)
	fighter.rotation.y = turned
	_take_face()


## Changes only the head, hair and hands: quick enough to follow a slider.
func wear_head(who: PersonLook, shape_too := true) -> void:
	person = who
	fighter.person = who
	var sk := fighter.skeleton
	var head := sk.get_node_or_null("Man") as MeshInstance3D
	var skin := head.get_surface_override_material(0) as ShaderMaterial if head else null
	if skin == null or who.face == 0:
		wear(look, who)
		return
	FaceKit.skin(who, skin)
	var hands := sk.get_node_or_null("Hands") as MeshInstance3D
	if hands:
		hands.set_surface_override_material(0, FaceKit.hands_skin(who))
	var hair := sk.get_node_or_null("Hair") as MeshInstance3D
	if not shape_too:
		if hair:
			hair.set_surface_override_material(0, FaceKit.hair_material(who))
		return
	head.mesh = FaceKit.head(who)[0]
	head.set_surface_override_material(0, skin)
	if hair:
		sk.remove_child(hair)
		hair.queue_free()
	FaceKit.add_hair(sk, who)


## MOVES' number `i`, from `at` seconds into the clip.
func show_move(i: int, at := 0.0) -> void:
	move = clampi(i, 0, MOVES.size() - 1)
	fighter.anim_player.play(MOVES[move][1], 0.2 if at == 0.0 and fitting else -1.0)
	if at > 0.0:
		fighter.anim_player.seek(at, true)
	var hold := RojanKit.hold_of(fighter)
	if hold:
		hold.raised = MOVES[move][2]


## The fitting room opens or closes.
func fit(on: bool) -> void:
	if fitting == on:
		return
	fitting = on
	close = 0.0
	_near = 0.0
	move = 0
	_touches.clear()
	wear(look)
	_aim()


## A fighter in parts has no PersonFace of their own: this one blinks for them.
func _take_face() -> void:
	if not fitting:
		return
	_face = PersonFace.new()
	_face._mesh = fighter.skeleton.get_node_or_null("Man") as MeshInstance3D


func _drop_face() -> void:
	if _face:
		_face.free()
		_face = null


func _exit_tree() -> void:
	_drop_face()


func _process(delta: float) -> void:
	if not fitting:
		return
	if _face and is_instance_valid(_face._mesh):
		_face.step(delta)
	if not is_equal_approx(_near, close):
		_near = close if Settings.reduced_motion() else move_toward(lerpf(_near, close, 1.0 - exp(-9.0 * delta)), close, delta * 0.05)
		_aim()


func _gui_input(event: InputEvent) -> void:
	if fitting and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		close = clampf(close + (0.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.12), 0.0, 1.0)
	elif fitting and event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch = _apart()
	elif fitting and event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() == 2:      # two fingers: closer or further off
			var now := _apart()
			close = clampf(close + (now - _pinch) / 420.0, 0.0, 1.0)
			_pinch = now
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_holding = event.pressed
	elif event is InputEventMouseMotion and _holding and _touches.size() < 2:
		turned = wrapf(turned + event.relative.x * TURN, -PI, PI)
		fighter.rotation.y = turned


func _apart() -> float:
	var at := _touches.values()
	return (at[0] as Vector2).distance_to(at[1]) if at.size() == 2 else 0.0
