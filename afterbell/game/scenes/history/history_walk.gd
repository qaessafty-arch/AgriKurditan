class_name HistoryWalk
extends Node3D
## Somebody walking about in the history anthology: the player, the camera,
## the HUD without weapons, the pause menu and the questions. The archive
## (HistoryArchive) and every chapter (EraScene) are made on it. Alone only.

## Old doorsteps and the edges of yards are walked on to, not jumped.
const DOORSTEP := 0.45

var building := true
var progress := 0.0
var load_ms := {}
var player: Player
var arms: PlayerArms              ## what they fight with, where a chapter has a fight
var rig: CameraRig
var hud: HUD
var pause_menu: PauseMenu
var ask: ConfirmDialog
var _ask_layer: CanvasLayer
var _bend: Node
var _still := false
var _down := false


func _make_player(looks: Array, person := "") -> void:
	_body(looks, person)
	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.set_target(player)
	rig.camera.far = EraLight.FAR
	rig.shoulder = 0.55
	rig.walk_near = 0.72
	rig.over_walls = 1.5
	rig.walk_lift = 0.12
	rig.may_be_first = true
	hud = HUD.new()
	hud.face_outfit = player.outfit
	hud.face_look = player.outfit_look
	hud.face_person = player.person
	add_child(hud)
	hud.look_drag.connect(rig.add_look_drag)
	hud.pause_pressed.connect(_toggle_pause)
	hud.sprint_toggled.connect(func(on: bool) -> void: player.sprint_toggled = on)
	hud.combat_overlay.camera = rig.camera
	hud.set_peaceful()
	hud.show_view_button()
	Events.camera_shake_requested.connect(rig.add_shake)
	Events.pause_requested.connect(_toggle_pause)
	_wire()


## The hero as they are now: a new body, since clothes are made with it.
func _body(looks: Array, person := "") -> void:
	player = Player.new()
	player.name = "Player"
	player.outfit = looks[0]
	player.outfit_look = looks[1]
	player.outfit_head = looks[2]
	player.person = person
	add_child(player)
	player.peaceful = true
	player.step_height = DOORSTEP
	arms = PlayerArms.new().setup(player)
	player.add_child(arms)
	RojanHouse.light_people(player.model)


## Everything that follows the hero about.
func _wire() -> void:
	player.low.changed.connect(hud.set_low)
	player.respawned.connect(func() -> void: rig.snap())
	player.combat.downed.connect(_fell)
	player.combat.hurt.connect(func(_h: Hit) -> void: hud.combat_overlay.flash_hurt())
	player.combat.lock_changed.connect(func(t: Node3D) -> void:
		rig.lock_target = t
		hud.combat_overlay.lock_target = t)
	if _bend:
		_bend.queue_free()
	_bend = GroundBend.new().setup(player)
	add_child(_bend)


func _fell() -> void:
	pass


func free_mouse(free: bool) -> void:
	var hold_it := not free and not Settings.touch_controls_visible() and DisplayServer.get_name() != "headless"
	rig.mouse_aim = hold_it
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if hold_it else Input.MOUSE_MODE_VISIBLE


## The controls taken, or given back.
func hold(still: bool) -> void:
	_still = still
	hud.release_all()
	player.input_enabled = not still and not _down
	free_mouse(still)


## The goal card. A wrapped label keeps the height of its first, narrow
## measure, so it is let shrink once the HUD has given it its width.
func goal(text: String) -> void:
	if hud.objective_label.text == text:
		return
	hud.objective_label.text = text
	hud.director.note_goal(text)
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		hud.objective_label.size.y = 0.0


# --- pausing and asking -------------------------------------------------------------

func _before_pause() -> void:
	pass


## The rows of the pause menu that belong to this scene (PauseMenu.extra).
func _pause_rows() -> Array:
	return []


func _toggle_pause() -> void:
	if ask or building:
		return
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
		get_tree().paused = false
		free_mouse(_still)
		return
	free_mouse(true)
	hud.release_all()
	_before_pause()
	pause_menu = PauseMenu.new()
	pause_menu.extra = _pause_rows()
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_toggle_pause)
	pause_menu.quit_requested.connect(func() -> void:
		get_tree().paused = false
		SceneLoader.go(TitleScreen.SCENE_PATH))
	get_tree().paused = true


## A question over the stopped world; the safe answer changes nothing.
func question(title: String, text: String, yes: String, no: String, then: Callable) -> void:
	if ask:
		return
	free_mouse(true)
	hud.release_all()
	_ask_layer = CanvasLayer.new()
	_ask_layer.layer = 31
	_ask_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ask_layer)
	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	_ask_layer.add_child(UITheme.dim())
	_ask_layer.add_child(root)
	Lang.page(root)
	ask = ConfirmDialog.new()
	ask.setup(title, text, yes, no)
	root.add_child(ask)
	ask.focus_default()
	get_tree().paused = true
	ask.cancelled.connect(_answered.bind(Callable()))
	ask.confirmed.connect(_answered.bind(then))


func _answered(then: Callable) -> void:
	get_tree().paused = false
	_ask_layer.queue_free()
	ask = null
	free_mouse(_still)
	if then.is_valid():
		then.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.VIEW) and not event.is_echo():
		FirstPerson.toggle()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Events.pause_requested.is_connected(_toggle_pause):
		Events.pause_requested.disconnect(_toggle_pause)
