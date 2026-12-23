class_name TitleStage
extends Control
## Behind the first screen's menu: the player's own Rojan fighter, live, in
## the clothes they chose, before a picture of the map's own valley (taken in
## the game: assets/ui/SOURCE.txt). Drag to turn them round.

const VALLEY := "res://assets/ui/title_valley.jpg"
const FOV := 26.0
const EYE := Vector3(0.0, 1.32, 3.1)       ## from the knees up, so no feet hang in the air
const LOOK_AT := Vector3(0.0, 1.18, 0.0)
const TURN := 0.012                        ## radians a pixel

var fighter: CharacterModel
var look := 0
var gun := "rifle"
var turned := 0.35
var _view: SubViewport
var _cam: Camera3D
var _holding := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := TextureRect.new()
	back.texture = load(VALLEY) as Texture2D
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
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
	_cam = Camera3D.new()
	_cam.fov = FOV
	_view.add_child(_cam)
	_cam.look_at_from_position(EYE, LOOK_AT)
	resized.connect(_aim)
	_aim()
	wear(look)


## Sun and open sky as in the valley's picture.
func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	sun.rotation_degrees = Vector3(-42, 40, 0)
	_view.add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.74, 0.82, 0.95)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = e
	_view.add_child(we)


## Beside the menu's panel, or above it on an upright phone.
func _aim() -> void:
	if Screen.is_portrait():
		_cam.fov = FOV * 1.9
		_cam.h_offset = 0.0
		_cam.v_offset = -0.52
	else:
		_cam.fov = FOV
		_cam.h_offset = -0.5
		_cam.v_offset = 0.0


## The fighter in look `i`, as they will stand on the map.
func wear(i: int) -> void:
	look = posmod(i, FieldClothes.LOOKS)
	if fighter:
		fighter.queue_free()
	fighter = CharacterModel.new()
	fighter.outfit = "peshmerga"
	fighter.outfit_variant = str(look)
	fighter.hair = ""
	_view.add_child(fighter)
	RojanKit.rifle_attachment(fighter, gun)
	fighter.anim_player.play(&"Idle")
	fighter.rotation.y = turned


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_holding = event.pressed
	elif event is InputEventMouseMotion and _holding:
		turned = wrapf(turned + event.relative.x * TURN, -PI, PI)
		fighter.rotation.y = turned
