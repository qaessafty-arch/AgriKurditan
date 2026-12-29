class_name RojanFilm
extends CanvasLayer
## Plays a chapter's film on the Rojan map (RojanChapter's shots): words on
## black, then slow camera moves over the real land, each behind a short fade
## while the land there is streamed in. Skipped at any moment with the button,
## the pause key or the action key. Alone only.
##
## While it plays the player stands still, held off physics: the solid ground
## follows the camera (RojanChunks), and must be back under the player before
## they may move again.

signal over

const FADE := 0.45
## The longest wait on black for the land to be drawn: a slow phone starts
## the shot with coarser hills rather than keep the player waiting.
const SETTLE := 2.6
const DRIVE_SPEED := 9.0
const LIFT := 1.6             ## the camera never comes nearer to the ground
const TRUCK := "pickup"

## Whether the map plays its films: set when a game is started from the
## title, so that tests, tools and co-op go straight to the map.
static var on := false

var rojan: Rojan
var playing := false
var skipped := false
var shown: Array[String] = [] ## the lines of this film so far (tests)
var skip_button: UIButton
var _root: Control
var _black: ColorRect
var _over: Label
var _title: Label
var _name: Label             ## of the place a drone shows, in the upper corner
var _line: Label
var _line_plate: PanelContainer
var _cam: CinematicCamera
var _truck: Car
var _tween: Tween
var _props: FilmProps         ## the board and who writes on it (a shot with `board`)


func setup(p_rojan: Rojan) -> RojanFilm:
	rojan = p_rojan
	name = "Film"
	return self


func _ready() -> void:
	layer = 27
	visible = false
	_cam = CinematicCamera.new()
	add_child(_cam)
	_cam.camera.far = Rojan.CAMERA_FAR
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(_root)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_black)
	var mid := VBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override("separation", 10)
	_root.add_child(mid)
	_over = _words(UITheme.FONT_BODY, UITheme.ACCENT)
	_title = _words(52, UITheme.TEXT)
	mid.add_child(_over)
	mid.add_child(_title)
	_name = _words(38, UITheme.TEXT)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.add_theme_constant_override("outline_size", 8)
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_root.add_child(_name)
	_line_plate = PanelContainer.new()
	var box := UITheme.plate()
	box.set_content_margin_all(12)
	_line_plate.add_theme_stylebox_override("panel", box)
	_line_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = _words(UITheme.FONT_BODY, UITheme.TEXT)
	_line_plate.add_child(_line)
	_root.add_child(_line_plate)
	skip_button = UIButton.new("Skip")
	skip_button.custom_minimum_size = Vector2(120, 60)
	skip_button.pressed.connect(skip)
	_root.add_child(skip_button)
	_root.resized.connect(_layout)
	_layout.call_deferred()
	rojan.player.combat.downed.connect(skip)


func _words(size: int, col: Color) -> Label:
	var l := UITheme.label("", size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _layout() -> void:
	var sr := Screen.safe_rect()
	skip_button.size = skip_button.custom_minimum_size
	skip_button.position = Vector2(sr.end.x - skip_button.size.x - 20.0, sr.position.y + 20.0)
	_name.position = sr.position + Vector2(24.0, 20.0)
	_name.size = Vector2(skip_button.position.x - _name.position.x - 16.0, 0.0)
	var wide := minf(sr.size.x - 40.0, 860.0)
	# the words are given their width first: wrapped at none, they would ask
	# for a line a letter and the plate would cover the picture
	_line.custom_minimum_size.x = wide - 24.0
	_line.size.x = wide - 24.0
	_line_plate.size = Vector2(wide, 0.0)
	var high := _line_plate.get_combined_minimum_size().y
	_line_plate.size.y = high
	_line_plate.position = Vector2(sr.get_center().x - wide * 0.5, sr.end.y - high - 24.0)


## Plays `shots` and gives the game back. Awaitable; a second film waits for
## nothing and does not play.
func play(shots: Array) -> void:
	if playing:
		return
	playing = true
	skipped = false
	shown.clear()
	_black.modulate.a = 1.0
	_say({})
	visible = true
	_hold(true)
	for s: Dictionary in shots:
		if skipped or not is_inside_tree():
			break
		if s.has("card"):
			await _card(s)
		else:
			await _shot(s)
	if not is_inside_tree():
		return
	await _give_back()


func skip() -> void:
	if not playing or skipped:
		return
	skipped = true
	if _tween and _tween.is_valid():
		_tween.kill()
	_cam.stop()


func _input(event: InputEvent) -> void:
	if playing and not skipped and (event.is_action_pressed(InputActions.INTERACT) or event.is_action_pressed(&"ui_accept")):
		skip()
		get_viewport().set_input_as_handled()


## The player stands still and unseen by the controls, or is let go again.
func _hold(still: bool) -> void:
	rojan.mission.talking = still
	rojan.hud.release_all()
	rojan.hud.visible = not still
	rojan.free_mouse(still)
	rojan.player.set_physics_process(not still)
	rojan.player.input_enabled = not still and not rojan.is_down()
	if still:
		skip_button.grab_focus.call_deferred()


func _say(s: Dictionary) -> void:
	_over.text = str(s.get("over", ""))
	_title.text = str(s.get("card", ""))
	_name.text = str(s.get("title", ""))
	_line.text = str(s.get("say", ""))
	_line_plate.visible = _line.text != ""
	if _line.text != "":
		shown.append(_line.text)
		_set_words()


## The words are wrapped a frame after they are given: unseen until then.
func _set_words() -> void:
	_line_plate.modulate.a = 0.0
	_layout()
	await get_tree().process_frame
	if is_inside_tree():
		_layout()
		_line_plate.modulate.a = 1.0


func _card(s: Dictionary) -> void:
	_black.modulate.a = 1.0
	_say(s)
	await _wait(float(s.time))


func _shot(s: Dictionary) -> void:
	await _fade(1.0)
	if skipped:
		return
	_say({})
	if s.has("board"):
		await _at_board(s)
		return
	if s.has("orbit"):
		await _drone(s)
		return
	var from := _lift(s.from)
	var to := from if bool(Settings.get_value("ui/reduced_motion")) else _lift(s.to)
	var look := _lift(s.look)
	_cam._place(from, look)
	rojan._shot_camera = _cam.camera
	if s.has("drive"):
		_start_truck(s.drive)
	await _settle()
	if skipped:
		return
	_say(s)
	_cam.play([{"from": from, "to": to, "look": look, "fov": s.fov, "time": float(s.time)}], rojan.rig.camera)
	await _fade(0.0)
	await _wait(float(s.time) - FADE * 2.0)
	await _fade(1.0)
	_cam.stop()


## A flight round a place (PlaceGuide.shots), even and slow, as a drone goes.
func _drone(s: Dictionary) -> void:
	var o: Dictionary = s.orbit
	var look := Vector3((o.at as Vector2).x, o.look, (o.at as Vector2).y)
	var still: bool = Settings.get_value("ui/reduced_motion")
	await _along(s, func(k: float) -> Vector3: return PlaceGuide.fly(o, 0.5 if still else k), look)


## The school board, and the answer written on it.
func _at_board(s: Dictionary) -> void:
	_props = FilmProps.school(rojan, s.board, float(s.time) - FADE)
	var still: bool = Settings.get_value("ui/reduced_motion")
	await _along(s, func(k: float) -> Vector3: return _props.eye(1.0 if still else smoothstep(0.0, 0.75, k)), _props.look())
	_props.queue_free()
	_props = null


## One shot whose camera goes along `path` (0..1 -> where).
func _along(s: Dictionary, path: Callable, look: Vector3) -> void:
	_cam._place(path.call(0.0), look)
	rojan._shot_camera = _cam.camera
	await _settle()
	if skipped:
		return
	_say(s)
	_cam.play([{"path": path, "look": look, "fov": s.fov, "time": float(s.time)}], rojan.rig.camera)
	await _fade(0.0)
	await _wait(float(s.time) - FADE * 2.0)
	await _fade(1.0)
	_cam.stop()


## A point of a shot in the world: its height is above the ground there.
func _lift(p: Vector3) -> Vector3:
	return Vector3(p.x, rojan.terrain.height(p.x, p.z) + maxf(p.y, LIFT), p.z)


func _wait(t: float) -> void:
	var left := t
	while left > 0.0 and not skipped and is_inside_tree():
		await get_tree().process_frame
		if is_inside_tree():
			left -= get_process_delta_time()


func _fade(to: float) -> void:
	if skipped or is_equal_approx(_black.modulate.a, to):
		return
	_tween = create_tween()
	_tween.tween_property(_black, "modulate:a", to, FADE)
	await _wait(FADE)
	_black.modulate.a = 1.0 if skipped else to


## Until the land round the camera is drawn as finely as it should be.
func _settle() -> void:
	var left := SETTLE
	var frame := 0
	while left > 0.0 and not skipped and is_inside_tree():
		await get_tree().process_frame
		frame += 1
		if not is_inside_tree() or (frame > 6 and rojan.chunks.settled()):
			return
		left -= get_process_delta_time()


## The land comes back round the player first, and solid, then the picture.
func _give_back() -> void:
	_black.modulate.a = 1.0
	_say({})
	if _truck:
		_truck.queue_free()
		_truck = null
	if _props:
		_props.queue_free()
		_props = null
	_cam.stop()
	rojan.rig.camera.make_current()
	rojan._shot_camera = null
	var at := rojan.player.global_position
	rojan.chunks.build_all_now(at)
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	playing = false
	_hold(false)
	rojan.rig.snap()
	over.emit()
	_tween = create_tween()
	_tween.tween_property(_black, "modulate:a", 0.0, FADE)
	_tween.tween_callback(func() -> void: visible = playing)


# --- the truck on the road ---------------------------------------------------

func _start_truck(way: Array) -> void:
	_truck = Car.make(TRUCK)
	_truck.wreck = true      # nobody gets in: it is only passing
	_truck.freeze = true
	_truck.set_meta("way", way)
	_truck.set_meta("gone", 0.0)
	rojan.add_child(_truck)
	_roll(0.0)


func _process(delta: float) -> void:
	if _truck and is_instance_valid(_truck) and playing and _black.modulate.a < 1.0:
		_roll(delta)
	if _props and is_instance_valid(_props) and playing and _black.modulate.a < 1.0:
		_props.step(delta)


func _roll(delta: float) -> void:
	var way: Array = _truck.get_meta("way")
	var gone: float = _truck.get_meta("gone") + delta * DRIVE_SPEED
	_truck.set_meta("gone", gone)
	var here := along(way, gone)
	var ahead := along(way, gone + 1.4)
	var behind := along(way, gone - 1.4)
	var a := rojan.terrain.ground(ahead)
	var b := rojan.terrain.ground(behind)
	if a.distance_to(b) < 0.1:
		return
	_truck.global_position = rojan.terrain.ground(here) + Vector3.UP * 0.42
	_truck.look_at(_truck.global_position + (a - b), Vector3.UP)


## The point `gone` metres along a way of straight pieces, kept on it.
static func along(way: Array, gone: float) -> Vector2:
	var left := maxf(gone, 0.0)
	for i in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var d := a.distance_to(b)
		if left <= d or i == way.size() - 2:
			return a.lerp(b, clampf(left / maxf(d, 0.01), 0.0, 1.0))
		left -= d
	return way[0]
