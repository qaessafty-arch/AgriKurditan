extends Node2D
## Runs one explorable area: builds it from map data, spawns the player,
## camera and HUD, and owns pause handling. See docs/ARCHITECTURE.md.

const DEFAULT_MAP := "res://data/maps/campus.json"

var map: MapData
var builder: WorldBuilder
var entities: Node2D
var player: Player
var camera: CameraRig
var hud: HUD
var tutorial: Tutorial
var _pause_menu: PauseMenu


func _ready() -> void:
	if GameState.objective_key == "" and not GameState.has_flag("tutorial_done"):
		GameState.new_game()
	map = MapData.load_file(DEFAULT_MAP)
	if not map.is_valid():
		push_error("Map errors: %s" % ", ".join(map.errors))
	builder = WorldBuilder.new(map)
	builder.quality = Settings.get_value("graphics/quality")
	entities = builder.build(self)

	player = Player.new()
	player.name = "Player"
	player.position = map.spawn_point("default")
	entities.add_child(player)

	camera = CameraRig.new()
	camera.name = "Camera"
	add_child(camera)
	camera.target = player
	camera.set_bounds(Rect2(Vector2.ZERO, map.pixel_size()))
	camera.make_current()
	camera.snap_to_target()

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.set_player(player)
	hud.set_map_image(builder.minimap_image())
	hud.layout_edit_finished.connect(_on_layout_edit_finished)

	tutorial = Tutorial.new()
	tutorial.name = "Tutorial"
	add_child(tutorial)
	tutorial.setup(builder, player)

	Events.pause_requested.connect(open_pause)
	Events.message_requested.connect(func(_t, _b): player.set_busy(true))
	Events.message_closed.connect(func(): player.set_busy(false))
	GameClock.running = true


func _exit_tree() -> void:
	GameClock.running = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		open_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Pause automatically when the app goes to the background on mobile.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("mobile"):
			open_pause()


func open_pause() -> void:
	if _pause_menu != null or hud.is_editing_layout():
		return
	_release_touch()
	get_tree().paused = true
	Events.pause_state_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resume_requested.connect(close_pause)
	_pause_menu.quit_requested.connect(_quit_to_title)
	_pause_menu.edit_layout_requested.connect(_begin_layout_edit)
	add_child(_pause_menu)


func close_pause() -> void:
	if _pause_menu:
		_pause_menu.queue_free()
		_pause_menu = null
	get_tree().paused = false
	Events.pause_state_changed.emit(false)


func _begin_layout_edit() -> void:
	_pause_menu.visible = false
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.begin_layout_edit()


func _on_layout_edit_finished() -> void:
	hud.process_mode = Node.PROCESS_MODE_INHERIT
	if _pause_menu:
		_pause_menu.visible = true


func _release_touch() -> void:
	hud.joystick.release()
	for action in [InputActions.RUN, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_UP, InputActions.MOVE_DOWN]:
		Input.action_release(action)


func _quit_to_title() -> void:
	close_pause()
	get_tree().change_scene_to_file("res://scenes/title/title.tscn")
