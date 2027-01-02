class_name HistoryPerfTest
extends CanvasLayer
## How a history chapter runs on the device it is on: goes through every state
## of the chapter by itself, stands where the player would come in, turns once
## all the way round, and writes down the frame times, the most that was drawn
## and how long the chapter took to load. The numbers are the device's own;
## nothing here judges them.
##
## Only in test builds (PauseMenu.perf_allowed). Nothing is saved while it
## runs, and the chapter opens again afterwards where the player left it.

const SECONDS := 12.0              ## a state
const SETTLE := 3.0                ## not counted: the state is still filling in

var era: EraScene
var seconds := SECONDS
var settle := SETTLE
var results: Array = []            ## [state, summary]
var report := ""
var _states: Array = []
var _at := -1
var _t := 0.0
var _last := 0
var _yaw := 0.0
var _ms := PackedFloat32Array()
var _most := Vector3.ZERO          ## draw calls, triangles, video memory
var _label: Label


func setup(p_era: EraScene) -> HistoryPerfTest:
	era = p_era
	name = "PerfTest"
	layer = 20
	_states = era.chapter.states.keys()
	return self


func _ready() -> void:
	era.measuring = true
	era.film.skip()
	era.player.saddle.throw_off()
	era.hold(true)
	era.marker.visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	_label = UITheme.label("", UITheme.FONT_SMALL, UITheme.TEXT)
	var plate := UITheme.panel_box(Color(UITheme.SURFACE, 0.8))
	plate.set_content_margin_all(8)
	_label.add_theme_stylebox_override("normal", plate)
	_label.position = Screen.safe_rect().position + Vector2(12, 12)
	root.add_child(_label)
	_next()


func _next() -> void:
	_at += 1
	_t = -settle
	_last = 0
	_ms.clear()
	_most = Vector3.ZERO
	if _at >= _states.size():
		_finish()
		return
	var id: String = _states[_at]
	era.weather(id)
	era.stage.put(id)
	era.wear(id)
	era.player.input_enabled = false
	var to: Array = era.story._entry(id)
	_yaw = to[1]
	era.put_player(to[0], _yaw)
	_label.text = "%d of %d  %s\nIt goes by itself. Keep the game open." % [_at + 1, _states.size(), id.capitalize()]


## Time away (a call, another app) is no frame of the game's.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_UNPAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_last = 0


func _process(_delta: float) -> void:
	if _at >= _states.size():
		return
	var now := Time.get_ticks_usec()
	if _last > 0:
		var ms := float(now - _last) / 1000.0
		_t += ms / 1000.0
		if _t > 0.0:
			_ms.append(ms)
			era.rig.yaw = _yaw + PI + TAU * _t / seconds
			_most = _most.max(Vector3(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	_last = now
	if _t >= seconds:
		var s := PerfStats.summary(_ms)
		s.merge({"draws": _most.x, "triangles": _most.y, "video": _most.z})
		results.append([_states[_at], s])
		_next()


func text() -> String:
	var size := DisplayServer.window_get_size()
	var out := PackedStringArray(["Afsanay Chiakan, history chapter test: %s" % era.chapter.title,
		"%s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"%s, version %s" % [RenderingServer.get_video_adapter_name(), ProjectSettings.get_setting("application/config/version")],
		"Quality %s, render scale %d%%, frame limit %d, %d x %d" % [Settings.get_value("graphics/quality"),
			roundi(float(Settings.get_value("graphics/resolution_scale")) * 100.0), Settings.get_value("graphics/fps_cap"), size.x, size.y],
		"Loaded in %.1f s (the place itself %.1f s)" % [float(era.load_ms.get("all", 0)) / 1000.0, float(era.load_ms.get("place", 0)) / 1000.0], ""])
	for r: Array in results:
		var s: Dictionary = r[1]
		if s.is_empty():
			continue
		out.append("%s: %.0f fps, slowest hundredth %.0f fps, worst frame %.0f ms, hitches %d" % [str(r[0]).capitalize(), s.fps, s.low, s.worst_ms, s.stutter])
		out.append("  at most %d draw calls, %dk triangles, %d MB video memory" % [s.draws, s.triangles / 1000.0, s.video])
	return "\n".join(out)


func _finish() -> void:
	report = text()
	print(report)
	_label.visible = false
	era.free_mouse(true)
	var root := _label.get_parent() as Control
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var view := get_viewport().get_visible_rect().size
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(minf(900.0, view.x - 80.0), minf(560.0, view.y - 160.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := UITheme.label(report, UITheme.FONT_SMALL, UITheme.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var copy := UIButton.new("Copy results", UIButton.Variant.PRIMARY)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(report)
		copy.text = "Copied")
	row.add_child(copy)
	var close := UIButton.new("Close", UIButton.Variant.SECONDARY)
	close.pressed.connect(func() -> void: SceneLoader.go(EraScene.SCENE_PATH, era.chapter.title))
	row.add_child(close)
