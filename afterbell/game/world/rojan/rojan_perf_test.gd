class_name RojanPerfTest
extends CanvasLayer
## The owner's device test (docs/PRODUCTION_RULES.md, part 6): puts the
## player in the three required places and under the new cliffs (F117), at the
## same hour and weather, and writes down the frame times while they walk and
## look about. The numbers are the device's own; nothing here judges them.
##
## The short round is a minute a place; the full one, five minutes a place as
## the rules ask, is offered on its report. A place left half-way is still
## reported, with how long it ran.
##
## Only in test builds and only alone (PauseMenu.perf_allowed). The clock,
## the weather and where the player stood are put back, and nothing is saved
## while it runs. Heat has no reading in the engine: a last minute slower
## than the first is the sign to look for, and the report says so.

signal ended
signal full_wanted

const PLACES := [["old_village", "Old Village, elder's square"], ["pasture_hamlet", "Pasture Hamlet"], ["peshmerga_base", "Starting base"], ["cliffs", "Cliffs above the dry gorge"]]
const STAND := {"old_village": Vector2(9.0, 11.0), "pasture_hamlet": Vector2(21.0, 19.0), "peshmerga_base": Vector2(9.0, 9.0)}
## Not a settlement: where to stand, and what to look at. Out of the gorge
## camp's and Cliff Post's sight, so nobody shoots during the test.
const WILD := {"cliffs": [Vector2(2236, 40), Vector2(2262, -60)]}
const HOUR := 11.0
const SHORT := 60.0
const FULL := 300.0
const LONG := 50.0                  ## ms: a frame worth explaining
const FOLDER := "user://performance"

static var round_no := 0            ## this visit's rounds: the second is the warm one

var seconds := SHORT
var settle := 5.0                   ## not counted: the place is still filling in
var rojan: Rojan
var results: Array = []             ## [name, summary] a place, the last perhaps cut short
var finished := 0                   ## places that ran their whole time
var report := ""
var path := ""

var _at := -1
var _t := 0.0
var _last := 0
var _ms := PackedFloat32Array()
var _draws := 0.0
var _memory := 0.0
var _video := 0.0
var _slow: Array = []               ## this place's longest frames: [ms, text]
var _made := 0                      ## pipelines the renderer had made by the last frame
var _nodes := 0
var _began := 0                     ## this frame: when its scripts began, when
var _drew := 0                      ## they were done, and when it was handed over
var _handed := 0
var _label: Label
var _home := {}


func setup(p_rojan: Rojan) -> RojanPerfTest:
	rojan = p_rojan
	name = "PerfTest"
	layer = 20
	return self


func _ready() -> void:
	round_no += 1
	process_priority = -1000            # before everybody else's _process
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	var w := Campaign.world
	# on foot: the places are measured by the person, not by a ride left behind
	rojan.player.exit_vehicle(true)
	rojan.player.saddle.throw_off()
	var from := rojan.player.global_position
	from.y = minf(from.y, rojan.terrain.height(from.x, from.z) + 12.0)   # off a flying eagle
	_home = {"at": from, "hour": w.hour, "day": w.day, "weather": rojan.weather_override}
	if rojan.saver:
		rojan.saver.hold = true
	if rojan.pace:
		rojan.pace.hold = true
	rojan.weather_override = "clear"
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	_label = UITheme.label("", UITheme.FONT_SMALL, UITheme.TEXT)
	var plate := UITheme.panel_box(Color(UITheme.SURFACE, 0.8))
	plate.set_content_margin_all(8)
	_label.add_theme_stylebox_override("normal", plate)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_label)
	_next()


## Clear of the cards, the ride's plate and the thumbs: the middle of the top
## edge, or under the plate on an upright phone.
func _place() -> void:
	var sr := Screen.safe_rect()
	_label.reset_size()
	_label.position = Vector2(sr.get_center().x - _label.size.x * 0.5,
		sr.position.y + (sr.size.y * 0.42 if Screen.is_portrait() else 10.0))


## The words now: getting ready, or how long is left.
func _say() -> void:
	var left := int(maxf(0.0, seconds - _t))
	var line := "%s: %d:%02d left" % [PLACES[_at][1], left / 60, left % 60] if _t > 0.0 else "%s: getting ready" % PLACES[_at][1]
	_label.text = "%d of %d  %s\nWalk and look around. %d fps" % [_at + 1, PLACES.size(), line, Engine.get_frames_per_second()]
	_place()


func _next() -> void:
	_at += 1
	_t = -settle
	_ms.clear()
	_slow.clear()
	_draws = 0.0
	_memory = 0.0
	_video = 0.0
	if _at >= PLACES.size():
		_finish()
		return
	var id: String = PLACES[_at][0]
	Campaign.world.hour = HOUR
	var at: Vector2
	var back: Vector2                   # from what is looked at to the person
	if WILD.has(id):
		at = WILD[id][0]
		back = at - WILD[id][1]
	else:
		back = STAND[id]                # looking at the houses
		at = RojanTerrain.PLACES[id].at + back
	_go(rojan.terrain.ground(at))
	rojan.player.facing = Vector3(-back.x, 0, -back.y).normalized()
	rojan.rig.yaw = atan2(back.x, back.y)
	rojan.rig.snap()
	_say()


func _go(p: Vector3) -> void:
	rojan.chunks.build_all_now(p)
	rojan.scatter.build_all_now(p)
	rojan.crags.build_all_now(p)
	rojan.player.teleport_to(p + Vector3.UP * 0.1)
	_last = 0


## Time away (a pause, a call) is no frame of the game's.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_UNPAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_last = 0


func _process(_delta: float) -> void:
	if _at < 0 or _at >= PLACES.size():
		return
	var now := Time.get_ticks_usec()
	if _last > 0:
		var ms := float(now - _last) / 1000.0
		_t += ms / 1000.0
		if _t > 0.0:
			_ms.append(ms)
			if ms > LONG:
				_explain(ms, now)
			_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			if _ms.size() % 60 == 1:
				_memory = maxf(_memory, memory_mb())
				_video = maxf(_video, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
				_say()
	_last = now
	_began = now
	_made = _pipelines()
	_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if _t >= seconds:
		_keep()
		finished += 1
		_next()


func _on_pre_draw() -> void:
	_drew = Time.get_ticks_usec()


func _on_post_draw() -> void:
	_handed = Time.get_ticks_usec()


## What the frame that just ended was busy with. The game's part, the
## drawing's, and the rest: waiting for the graphics chip or the screen, or the
## phone doing something else.
func _explain(ms: float, now: int) -> void:
	var game := maxf(0.0, (_drew - _began) / 1000.0) if _drew > _began else 0.0
	var draw := maxf(0.0, (_handed - _drew) / 1000.0) if _handed > _drew and _drew > _began else 0.0
	_slow.append([ms, "%.0f ms at %.0f s: game %.0f, drawing %.0f, waiting %.0f; %d new pipelines, %+d nodes" % [ms, _t, game, draw,
		maxf(0.0, (now - maxi(_handed, _began)) / 1000.0), _pipelines() - _made, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - _nodes]])


## Every pipeline made so far that a frame may have waited for.
static func _pipelines() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS))


## The game's own memory in MB. The engine counts it only in debug builds
## (a phone's report said 0); Linux and Android tell it themselves.
static func memory_mb() -> float:
	var own := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	if own > 0.0:
		return own
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	for i in 80 if f else 0:
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return float(line.trim_prefix("VmRSS:").strip_edges().split(" ")[0]) / 1024.0
	return 0.0


func _keep() -> void:
	var s := PerfStats.summary(_ms)
	s.merge({"draws": _draws / maxi(1, _ms.size()), "memory": _memory, "video": _video / 1048576.0})
	_slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	s.slow = _slow.slice(0, 4).map(func(a: Array) -> String: return a[1])
	results.append([PLACES[_at][1], s])


## Stops early; what was measured so far is still reported.
func stop() -> void:
	if _at < PLACES.size():
		if not _ms.is_empty():
			_keep()
		_at = PLACES.size()
		_finish()


func _finish() -> void:
	var w := Campaign.world
	w.hour = _home.hour
	w.day = _home.day
	rojan.weather_override = _home.weather
	_go(_home.at)
	if rojan.saver:
		rojan.saver.hold = false
	if rojan.pace:
		rojan.pace.hold = false
	report = text()
	path = "%s/%s-round-%d.txt" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "-"), round_no]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(report)
		f.close()
	_show()


func text() -> String:
	var size := DisplayServer.window_get_size()
	var out := PackedStringArray(["Afsanay Chiakan performance test, round %d%s" % [round_no, " (first since the game was opened)" if round_no == 1 else " (warm)"],
		"%s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"%s, version %s, co-op %d" % [RenderingServer.get_video_adapter_name(), ProjectSettings.get_setting("application/config/version"), Net.PROTOCOL],
		"Quality %s, render scale %d%%, frame limit %d, %d x %d" % [Settings.get_value("graphics/quality"),
			roundi(float(Settings.get_value("graphics/resolution_scale")) * 100.0), Settings.get_value("graphics/fps_cap"), size.x, size.y], ""])
	for r: Array in results:
		out.append(PerfStats.lines(r[0], r[1]))
		if not (r[1] as Dictionary).is_empty():
			out.append("  draw calls %d, game memory %s, video memory %d MB (highest seen)" % [r[1].draws, "%d MB" % r[1].memory if r[1].memory > 0.0 else "not told", r[1].video])
			for line: String in r[1].slow:
				out.append("  long: " + line)
		out.append("")
	if finished < PLACES.size():
		out.append("Stopped early: %d of %d places finished%s." % [finished, PLACES.size(), ", the last one above was cut short" if results.size() > finished else ""])
	if seconds < FULL:
		out.append("Short round: %d s a place. The full test is five minutes a place." % roundi(seconds))
	out.append("Heat is not measured. If the last minute is slower than the first, the device may be slowing itself down.")
	return "\n".join(out)


func _show() -> void:
	_label.visible = false
	rojan.free_mouse(true)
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
	if seconds < FULL:
		var full := UIButton.new("Full test (20 min)", UIButton.Variant.SECONDARY)
		full.pressed.connect(func() -> void:
			rojan.free_mouse(false)
			full_wanted.emit())
		row.add_child(full)
	var close := UIButton.new("Close", UIButton.Variant.SECONDARY)
	close.pressed.connect(func() -> void:
		rojan.free_mouse(false)
		ended.emit())
	row.add_child(close)
