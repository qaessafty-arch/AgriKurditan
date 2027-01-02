class_name EraFilm
extends CanvasLayer
## A history chapter's films: words on black and slow looks over its land,
## each behind a short fade. Skipped at any moment. RojanFilm's twin for the
## chapters, which stand on their own land and have no truck to drive.

signal over

const FADE := 0.45
const LIFT := 1.6

var scene: EraScene
var playing := false
var skipped := false
var shown: Array[String] = []
var skip_button: UIButton
var _black: ColorRect
var _over: Label
var _title: Label
var _said: Label
var _line: Label
var _plate: PanelContainer
var _cam: CinematicCamera
var _tween: Tween


func setup(p_scene: EraScene) -> EraFilm:
	scene = p_scene
	name = "Film"
	return self


func _ready() -> void:
	layer = 27
	visible = false
	_cam = CinematicCamera.new()
	add_child(_cam)
	_cam.camera.far = EraLight.FAR
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	Lang.page(root)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_black)
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.add_theme_constant_override("separation", 14)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mid)
	_over = _words(UITheme.FONT_BODY, UITheme.ACCENT)
	_title = _words(52, UITheme.TEXT)
	_said = _words(UITheme.FONT_BODY + 2, UITheme.TEXT)
	for l: Label in [_over, _title, _said]:
		mid.add_child(l)
	_plate = PanelContainer.new()
	var box := UITheme.plate()
	box.set_content_margin_all(12)
	_plate.add_theme_stylebox_override("panel", box)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = _words(UITheme.FONT_BODY, UITheme.TEXT)
	_plate.add_child(_line)
	root.add_child(_plate)
	skip_button = UIButton.new("Skip")
	skip_button.custom_minimum_size = Vector2(120, 60)
	skip_button.pressed.connect(skip)
	root.add_child(skip_button)
	root.resized.connect(_layout)
	_layout.call_deferred()


func _words(size: int, col: Color) -> Label:
	var l := UITheme.label("", size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _layout() -> void:
	var sr := Screen.safe_rect()
	skip_button.size = skip_button.custom_minimum_size
	skip_button.position = Vector2(sr.end.x - skip_button.size.x - 20.0, sr.position.y + 20.0)
	var wide := minf(sr.size.x - 40.0, 860.0)
	for l: Label in [_over, _title, _said]:
		l.custom_minimum_size.x = wide
	_line.custom_minimum_size.x = wide - 24.0
	_line.size.x = wide - 24.0
	_plate.size = Vector2(wide, 0.0)
	var high := _plate.get_combined_minimum_size().y
	_plate.size.y = high
	_plate.position = Vector2(sr.get_center().x - wide * 0.5, sr.end.y - high - 24.0)


## Plays `shots`; `behind` is called on black, once the first card stands, to
## change the land unseen. Leaves the screen black until `lift`.
func play(shots: Array, behind := Callable()) -> void:
	if playing:
		return
	playing = true
	skipped = false
	shown.clear()
	_say({})
	visible = true
	if behind.is_valid():
		await _fade(1.0, true)
	else:
		_black.modulate.a = 1.0
	scene.hold(true)
	skip_button.grab_focus.call_deferred()
	for i in shots.size():
		if i == 0 and shots[0].has("card"):
			_say(shots[0])
		if i == 0 and behind.is_valid():
			await get_tree().process_frame
			await get_tree().process_frame
			await behind.call()
		if skipped or not is_inside_tree():
			break
		if shots[i].has("card"):
			await _card(shots[i])
		else:
			await _shot(shots[i])
	if not is_inside_tree():
		return
	_say({})
	_cam.stop()
	scene.rig.camera.make_current()
	_black.modulate.a = 1.0
	scene.rig.snap()
	for i in 2:
		await get_tree().process_frame
	scene.hold(false)
	playing = false
	await _fade(0.0, true)
	if not playing:
		visible = false
	over.emit()


## A look somewhere else for `secs`, with no black and no words: what a deed
## of the player does further down.
func glance(from: Vector3, look: Vector3, secs: float) -> void:
	if playing:
		return
	scene.hold(true)
	scene.hud.visible = false
	_cam.play([{"from": from, "to": from + (look - from) * 0.04, "look": look, "fov": 50.0, "time": secs}], scene.rig.camera)
	var left := secs
	while left > 0.0 and is_inside_tree():
		await get_tree().process_frame
		if is_inside_tree():
			left -= get_process_delta_time()
	if is_inside_tree():
		_cam.stop()
		scene.rig.camera.make_current()
		scene.hold(false)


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


func _say(s: Dictionary) -> void:
	var card := s.has("card")
	_over.text = str(s.get("over", ""))
	_title.text = str(s.get("card", ""))
	_title.visible = _title.text != ""
	_said.text = str(s.get("say", "")) if card else ""
	_line.text = "" if card else str(s.get("say", ""))
	_plate.visible = _line.text != ""
	if s.get("say", "") != "":
		shown.append(s.say)
		_plate.modulate.a = 0.0
		_layout()
		await get_tree().process_frame
		if is_inside_tree():
			_layout()
			_plate.modulate.a = 1.0


func _card(s: Dictionary) -> void:
	_black.modulate.a = 1.0
	_say(s)
	await _wait(float(s.time))


func _shot(s: Dictionary) -> void:
	await _fade(1.0)
	if skipped:
		return
	_say(s)
	var from := _lift(s.from)
	var to := from if Settings.reduced_motion() else _lift(s.to)
	_cam.play([{"from": from, "to": to, "look": s.look, "fov": s.fov, "time": float(s.time)}], scene.rig.camera)
	await _fade(0.0)
	await _wait(float(s.time) - FADE * 2.0)
	await _fade(1.0)
	_cam.stop()


## Never under the ground, whatever the land is changed to.
func _lift(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, scene.place.land.height(p.x, p.z) + LIFT), p.z)


func _wait(t: float) -> void:
	var left := t
	while left > 0.0 and not skipped and is_inside_tree():
		await get_tree().process_frame
		if is_inside_tree():
			left -= get_process_delta_time()


func _fade(to: float, even_so := false) -> void:
	if (skipped and not even_so) or is_equal_approx(_black.modulate.a, to):
		if even_so:
			_black.modulate.a = to
		return
	_tween = create_tween()
	_tween.tween_property(_black, "modulate:a", to, FADE)
	var left := FADE
	while left > 0.0 and is_inside_tree() and (even_so or not skipped):
		await get_tree().process_frame
		if is_inside_tree():
			left -= get_process_delta_time()
	if is_inside_tree() and even_so:
		_black.modulate.a = to
