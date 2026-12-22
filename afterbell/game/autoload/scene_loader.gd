extends Node
## Loads scenes on a worker thread behind a loading screen, then swaps.
##
## go(path) shows the overlay, requests the scene with
## ResourceLoader.load_threaded_request (one thread: see fetch),
## fills the bar from load_threaded_get_status, changes scene, and fades
## the overlay once the new scene has built (procedural scenes build in
## _ready, so the overlay hides that frame as well). A failed load falls
## back to change_scene_to_file so the game never strands the player.

signal loaded(path: String)

const FADE := 0.25

var loading := ""
var progress := 0.0
var _layer: CanvasLayer
var _bar: ProgressBar
var _label: Label
var _shade: ColorRect
var _result: Resource       # the last finished load, for its waiters


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.visible = false
	add_child(_layer)
	_shade = ColorRect.new()
	_shade.color = Color("0b0a10")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_shade)
	_label = Label.new()
	_label.text = "Loading"
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color("d9c9ff"))
	_label.set_anchors_preset(Control.PRESET_CENTER)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-160, -50)
	_label.size = Vector2(320, 40)
	_shade.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.set_anchors_preset(Control.PRESET_CENTER)
	_bar.position = Vector2(-160, 4)
	_bar.size = Vector2(320, 10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("a98bff")
	fill.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("background", bg)
	_shade.add_child(_bar)


func is_busy() -> bool:
	return loading != ""


## Loads `path` on a thread. Awaitable; returns null on failure.
func fetch(path: String) -> PackedScene:
	if ResourceLoader.has_cached(path):
		return load(path) as PackedScene
	if loading != "" and loading != path:
		push_warning("SceneLoader: %s requested while %s loads" % [path, loading])
	if loading == "":
		# not sub-resources on threads too: many materials made at once can
		# leave no worker free to compile their shaders, a freeze (B17)
		if ResourceLoader.load_threaded_request(path) != OK:
			push_error("SceneLoader: cannot request %s" % path)
			return null
		loading = path
		progress = 0.0
		_result = null
	while loading == path:
		await get_tree().process_frame
	return _result as PackedScene


func _process(_delta: float) -> void:
	if loading == "":
		return
	var p: Array = []
	var st := ResourceLoader.load_threaded_get_status(loading, p)
	if not p.is_empty():
		progress = float(p[0])
		_bar.value = progress
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var path := loading
	var res: Resource = null
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		res = ResourceLoader.load_threaded_get(path)
		progress = 1.0
		_bar.value = 1.0
	else:
		push_error("SceneLoader: loading %s failed (%d)" % [path, st])
	_result = res
	loading = ""
	loaded.emit(path)


## Waits while a scene that builds in slices (LoadPacer) is not whole yet;
## the bar shows how far it is.
func _built(scene: Node) -> void:
	while is_instance_valid(scene) and scene.get(&"building") == true:
		_bar.value = float(scene.get(&"progress"))
		await get_tree().process_frame


## Loading screen, threaded load, scene change, fade out.
func go(path: String, title := "") -> void:
	_label.text = title if title != "" else "Loading"
	_bar.value = 0.0
	_shade.modulate.a = 1.0
	_layer.visible = true
	await get_tree().process_frame
	var ps := await fetch(path)
	var tree := get_tree()
	LoadPacer.begin()
	if ps:
		tree.change_scene_to_packed(ps)
	else:
		tree.change_scene_to_file(path)
	# change_scene is deferred; let the new scene build and draw twice
	await tree.process_frame
	await tree.process_frame
	await _built(tree.current_scene)
	LoadPacer.end()
	await tree.process_frame
	var tw := create_tween()
	tw.tween_property(_shade, "modulate:a", 0.0, FADE)
	await tw.finished
	_layer.visible = false
