class_name RadioTuner
extends CanvasLayer
## Sherko's field radio in the hand (RojanSaga): a dial to turn by touch,
## mouse, keys or gamepad, a needle for the strength, and the words that come
## through where something is being sent. `heard` once every station was held
## long enough to be understood; `closed` when it is put down.

signal heard
signal closed

const LOW := 87.0
const HIGH := 108.0
const NEAR := 0.35             ## this close to a station it is clear
const FAINT := 2.4             ## and this close it is heard at all
const HOLD := 1.1              ## seconds held before it counts

var stations: Array = []
var found := {}
var dial: HSlider
var _where: Label
var _strength: ProgressBar
var _words: Label
var _count: Label
var _put_down: UIButton
var _held := 0.0
var _noise: AudioStreamPlayer
var _told := false


func setup(p_stations: Array) -> RadioTuner:
	stations = p_stations
	return self


func _ready() -> void:
	layer = 26
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	root.add_child(panel)
	var sr := Screen.safe_rect()
	var wide := minf(sr.size.x - 40.0, 760.0)
	panel.custom_minimum_size.x = wide
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UITheme.label("Field radio", UITheme.FONT_BODY, UITheme.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_count = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	head.add_child(_count)
	_where = UITheme.label("", UITheme.FONT_TITLE)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_where)
	dial = HSlider.new()
	dial.min_value = LOW
	dial.max_value = HIGH
	dial.step = 0.1
	dial.value = LOW
	dial.tick_count = 8
	dial.ticks_on_borders = true
	dial.custom_minimum_size = Vector2(wide - 60.0, 56.0)
	v.add_child(dial)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	_step_button(row, "Lower", -0.1)
	_strength = ProgressBar.new()
	_strength.max_value = 1.0
	_strength.show_percentage = false
	_strength.custom_minimum_size.y = 12
	_strength.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strength.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_strength)
	_step_button(row, "Higher", 0.1)
	_words = UITheme.label("", UITheme.FONT_BODY)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(wide - 60.0, 96.0)
	v.add_child(_words)
	_put_down = UIButton.new("Put it down")
	_put_down.custom_minimum_size.y = 56
	_put_down.pressed.connect(_close)
	v.add_child(_put_down)
	Lang.page(panel)
	panel.reset_size()
	panel.position = Vector2(sr.get_center().x - wide * 0.5, sr.get_center().y - panel.get_combined_minimum_size().y * 0.5)
	dial.layout_direction = Control.LAYOUT_DIRECTION_LTR
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_noise = AudioStreamPlayer.new()
	_noise.stream = hiss()
	_noise.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_noise)
	_noise.play()
	dial.grab_focus.call_deferred()
	_process(0.0)


func _step_button(row: HBoxContainer, text: String, by: float) -> void:
	var b := UIButton.new(text)
	b.custom_minimum_size = Vector2(130, 56)
	b.pressed.connect(func() -> void: dial.value += by)
	row.add_child(b)


## The nearest station and how clear it is, 0 .. 1.
static func reception(list: Array, at: float) -> Array:
	var best := -1
	var clear := 0.0
	for i in list.size():
		var off := absf(at - float(list[i].on))
		var c := 1.0 if off <= NEAR else clampf(1.0 - (off - NEAR) / (FAINT - NEAR), 0.0, 1.0) * 0.75
		if c > clear:
			clear = c
			best = i
	return [best, clear]


func _process(delta: float) -> void:
	var r := reception(stations, dial.value)
	_where.text = "%.1f" % dial.value
	_strength.value = move_toward(_strength.value, r[1], maxf(delta, 0.001) * 3.0)
	_noise.volume_db = lerpf(-24.0, -44.0, r[1])
	if r[1] >= 1.0:
		_words.text = stations[r[0]].say
		_words.modulate = Color.WHITE
		_held += delta
		if _held > HOLD and not found.has(r[0]):
			found[r[0]] = true
			Sfx.play_ui(&"unlock", -10.0)
	else:
		_held = 0.0
		_words.text = "Something is there, under the noise" if r[1] > 0.0 else "Only noise"
		_words.modulate = Color(1, 1, 1, 0.6)
	_count.text = "%d of %d" % [found.size(), stations.size()]
	if found.size() == stations.size() and not _told:
		_told = true
		_put_down.grab_focus()


func _close() -> void:
	if found.size() == stations.size():
		heard.emit()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


## Two seconds of soft noise that joins its own beginning.
static func hiss() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var n := 22050
	var data := PackedByteArray()
	data.resize(n * 2)
	var low := 0.0
	for i in n:
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.45)
		data.encode_s16(i * 2, int(low * 15000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w
