extends Node
## Player preferences, persisted to user://settings.cfg.
##
## Every value is validated on load and on set, so a hand-edited or corrupt
## settings file can never put the game into an unusable state.

var path := "user://settings.cfg"

## key -> [default, min, max] for numbers; [default, allowed values] for enums;
## [default] for booleans and dictionaries.
const SCHEMA := {
	"audio/master": [1.0, 0.0, 1.0],
	"audio/music": [0.8, 0.0, 1.0],
	"audio/sfx": [0.9, 0.0, 1.0],
	"ui/text_scale": [1.0, 0.85, 1.5],
	"ui/button_scale": [1.0, 0.75, 1.4],
	"ui/touch_controls": ["auto", ["auto", "on", "off"]],
	"ui/left_handed": [false],
	"ui/hud_opacity": [0.9, 0.3, 1.0],
	"ui/left_fire": [false],       # Rojan: a second fire button, for the left hand
	"ui/compass": [true],          # Rojan: the compass along the top
	"ui/map_lines": [false],       # Rojan's whole map: height lines, grid, names
	"ui/map_grid": [false],
	"ui/map_names": [true],
	"ui/map_control": [false],     # who holds what, laid over it
	"ui/map_relief": [true],       # leaning, in relief, or flat from above
	"ui/map_style": ["land", ["land", "heights"]],
	"ui/map_off": [{}],            # layers of signs put away (MapMarks.LAYERS)
	"ui/way_marker": [true],       # the goal's sign in the world, with its distance
	"ui/hud_mode": ["auto", ["auto", "exploration", "combat", "stealth", "driving", "horseback", "cinematic", "multiplayer", "custom"]],   # HudModes
	"ui/hud_custom": [{}],         # the player's own: part -> always, when, off
	"ui/action_names": [false],    # names under the HUD icons (Stage 2: off)
	"ui/layout_landscape": [{}],
	"ui/layout_portrait": [{}],
	"controls/joystick_mode": ["floating", ["floating", "fixed"]],
	"controls/joystick_deadzone": [0.12, 0.05, 0.4],
	"controls/camera_sensitivity": [1.0, 0.3, 2.5],
	"controls/scope_sensitivity": [1.0, 0.3, 2.0],   # times the camera's, through a scope
	"controls/drive_steer": ["wheel", ["wheel", "arrows", "tilt", "stick"]],   # on a touch screen (DrivePad)
	"controls/steer_sensitivity": [1.0, 0.5, 2.0],   # how little the wheel, or the phone, has to turn
	"controls/drive_help": [true],   # steers into a slide, minds the gas (Offroader)
	"controls/bindings": [{}],     # the player's own keys (KeyBinds)
	"controls/invert_y": [false],
	"controls/camera_distance": [1.0, 0.7, 1.4],
	"controls/haptics": [true],
	"graphics/profile": ["auto", ["auto", "ultra", "high", "medium", "low", "mobile", "own"]],   # a set of the values below (DeviceProfile.PROFILES)
	"graphics/quality": ["medium", ["low", "medium", "high", "ultra"]],
	# Windows only (AdvancedGraphics); takes effect at the next start
	"graphics/mode": ["advanced", ["advanced", "standard"]],
	"graphics/window": ["window", ["window", "full"]],   # computers only
	"graphics/resolution_scale": [0.8, 0.5, 1.0],
	"graphics/fps_cap": [60, [30, 60, 120]],
	"graphics/glow": ["auto", ["auto", "off", "soft", "strong"]],   # round lamps and fires at night
	"graphics/water": ["auto", ["auto", "low", "balanced", "high"]],   # puddles, rings, reflections (RojanLook)
	"graphics/motion_blur": ["auto", ["auto", "off", "on"]],   # Rojan: driving and quick turns (RojanLens)
	"graphics/sun_rays": ["auto", ["auto", "off", "on"]],      # past trees and ridges, the sun low
	"graphics/keep_cool": [false],  # the picture gets a little smaller when the device cannot keep up (FramePace)
	"graphics/clear_air": [false],  # Rojan: the thick valley air burns off at midday
	"graphics/brightness": [1.0, 0.7, 1.4],     # bends the middle tones; the HUD is not touched
	"graphics/colour": [1.0, 0.5, 1.3],         # how strong the world's colours are
	"graphics/grading": [true],                 # the colours of each place and weather (RojanLook)
	"ui/reduced_motion": [false],
	"ui/high_contrast": [false],
	"gameplay/camera_shake": [1.0, 0.0, 1.0],
	"gameplay/aim_assist": [1.0, 0.0, 1.0],
	"gameplay/damage_numbers": [true],
	"gameplay/first_person": [false],   # Rojan: through the player's own eyes
	"gameplay/quick_travel": [false],   # history chapters: the pause menu may set you down near the next step
	"gameplay/difficulty": ["normal", ["easy", "normal", "hard"]],
	"net/profile": [{}],          # co-op name and look (net/net.gd)
	"net/clans": [{}],            # the clan server used last (ClansPanel)
	# "auto" follows the device. Only English ships so far, so the menu does
	# not show this yet (docs/IMPLEMENTATION_ROADMAP.md, localisation).
	"ui/language": ["auto", ["auto", "en", "ckb", "kmr", "ar"]],
}

const HAPTIC_MS := {"light": 12, "medium": 25, "heavy": 45}

var _values: Dictionary = {}
## The device profile picked on the first run (DeviceProfile), "" when the
## player's saved settings were used instead.
var detected_profile := ""
var _quality_saved := false


func _ready() -> void:
	SmoothStep.off(get_tree().root)
	InputActions.register()
	KeyBinds.remember()
	reset_to_defaults(false)
	load_settings()
	# First run (no quality chosen yet) on a real display: start from what
	# this device can carry. Headless runs (tests, servers) keep the defaults.
	if not _quality_saved and DisplayServer.get_name() != "headless":
		apply_device_profile(DeviceProfile.classify(DeviceProfile.probe()))
	_ensure_audio_buses()
	apply()
	Events.haptic_requested.connect(_on_haptic_requested)


func reset_to_defaults(emit := true) -> void:
	for key in SCHEMA:
		_values[key] = _copy(SCHEMA[key][0])
	if emit:
		apply()
		Events.settings_changed.emit()


func get_value(key: String) -> Variant:
	assert(SCHEMA.has(key), "Unknown setting: " + key)
	return _values.get(key, SCHEMA[key][0])


## Sets a value after validating it. Returns false (and changes nothing)
## when the value is invalid.
func set_value(key: String, value: Variant, save := true) -> bool:
	if not SCHEMA.has(key):
		push_warning("Unknown setting: %s" % key)
		return false
	var valid: Variant = validate(key, value)
	if valid == null:
		return false
	_values[key] = valid
	if key == "graphics/profile":
		_take_profile(str(valid))
	elif key in DeviceProfile.IN_PROFILE:
		_values["graphics/profile"] = "own"      # changed by hand: no longer one of the sets
	apply()
	if save:
		save_settings()
	Events.settings_changed.emit()
	return true


## Returns the sanitised value, or null if it cannot be made valid.
func validate(key: String, value: Variant) -> Variant:
	var spec: Array = SCHEMA[key]
	var default: Variant = spec[0]
	match typeof(default):
		TYPE_FLOAT:
			if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
				return null
			return clampf(float(value), spec[1], spec[2])
		TYPE_BOOL:
			return value if typeof(value) == TYPE_BOOL else null
		TYPE_INT:
			if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
				return null
			return int(value) if (spec[1] as Array).has(int(value)) else null
		TYPE_STRING:
			if typeof(value) != TYPE_STRING:
				return null
			return value if (spec[1] as Array).has(value) else null
		TYPE_DICTIONARY:
			if key == "controls/bindings" and typeof(value) == TYPE_DICTIONARY:
				return KeyBinds.clean(value)
			return (value as Dictionary).duplicate(true) if typeof(value) == TYPE_DICTIONARY else null
	return null


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key: String in _values:
		var parts := key.split("/")
		cfg.set_value(parts[0], parts[1], _values[key])
	var err := cfg.save(path)
	if err != OK:
		push_warning("Could not save settings (%s)" % error_string(err))
	if AdvancedGraphics.can_choose():
		AdvancedGraphics.remember(get_value("graphics/mode"))


func load_settings() -> void:
	_quality_saved = false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return  # first run or unreadable file: defaults stay in place
	_quality_saved = cfg.has_section_key("graphics", "quality")
	for key in SCHEMA:
		var parts: PackedStringArray = key.split("/")
		if cfg.has_section_key(parts[0], parts[1]):
			var valid: Variant = validate(key, cfg.get_value(parts[0], parts[1]))
			if valid != null:
				_values[key] = valid


## One of the named sets of graphics values; "auto" is what suits the device.
func _take_profile(id: String) -> void:
	var values: Dictionary = DeviceProfile.PROFILES.get(id, {})
	if id == "auto":
		values = DeviceProfile.PRESETS[DeviceProfile.classify(DeviceProfile.probe())]
	for key: String in values:
		_values[key] = validate(key, values[key])


## Starts the graphics settings from a DeviceProfile key and saves them, so
## the player sees (and can change) them in the settings menu.
func apply_device_profile(profile: String) -> void:
	if not DeviceProfile.PRESETS.has(profile):
		return
	detected_profile = profile
	var values: Dictionary = DeviceProfile.PRESETS[profile]
	for key: String in values:
		var valid: Variant = validate(key, values[key])
		if valid != null:
			_values[key] = valid
	_quality_saved = true
	save_settings()
	print("Graphics: %s -> %s preset" % [DeviceProfile.NAMES.get(profile, profile), get_value("graphics/quality")])


## Per-control layout offsets for the adjustable HUD.
func _layout_key() -> String:
	return "ui/layout_portrait" if Screen.is_portrait() else "ui/layout_landscape"


func get_layout_offset(control_id: String) -> Vector2:
	return HudLayout.offset(control_id)


func set_layout_offset(control_id: String, offset: Vector2) -> void:
	HudLayout.set_offset(control_id, offset)


func reset_layout() -> void:
	HudLayout.reset()


## "phone" or "tablet", from the physical screen diagonal.
func device_profile() -> String:
	var dpi := float(DisplayServer.screen_get_dpi())
	var size := Vector2(DisplayServer.screen_get_size())
	if dpi <= 0.0:
		return "phone"
	var inches := size.length() / dpi
	return "tablet" if inches >= 7.0 else "phone"


func touch_controls_visible() -> bool:
	match get_value("ui/touch_controls"):
		"on":
			return true
		"off":
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


## True when the player asked for less motion. Effects read this directly.
func reduced_motion() -> bool:
	return get_value("ui/reduced_motion")


func apply() -> void:
	_apply_volume("Master", get_value("audio/master"))
	_apply_volume("Music", get_value("audio/music"))
	_apply_volume("SFX", get_value("audio/sfx"))
	var dz: float = get_value("controls/joystick_deadzone")
	for action in [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_FORWARD, InputActions.MOVE_BACK]:
		if InputMap.has_action(action):
			InputMap.action_set_deadzone(action, dz)
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = get_value("graphics/resolution_scale")
		# 4x multisampling on ultra, and on high for a computer; else the project's 2x
		vp.msaa_3d = Viewport.MSAA_4X if get_value("graphics/quality") in (["ultra"] if as_phone else ["high", "ultra"]) \
				else ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_2X)
	Engine.max_fps = get_value("graphics/fps_cap")
	KeyBinds.apply(get_value("controls/bindings"))
	_apply_window()
	var lang: String = get_value("ui/language")
	Lang.use("en" if lang == "auto" else lang)   # the drafts are only for who chooses them


## Only a computer's own window can fill the screen or leave it.
func can_window() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func _apply_window() -> void:
	if not can_window():
		return
	var full: bool = get_value("graphics/window") == "full"
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)


## Values that depend on the quality preset; world builders read these.
## Ultra uses `ultra` where given, else the high value.
func quality_value(low: Variant, medium: Variant, high: Variant, ultra: Variant = null) -> Variant:
	match get_value("graphics/quality"):
		"low":
			return low
		"high":
			return high
		"ultra":
			return high if ultra == null else ultra
	return medium


## On a phone or tablet. Tests and tools set it to see what a phone gets.
var as_phone := OS.has_feature("mobile")


## `phone` on a phone at medium, `otherwise` everywhere else: a phone's
## medium draws less than a computer's (performance.md: 300 draws, 500k
## triangles). Low is lean already, high is for phones that can take it.
func phone_value(phone: Variant, otherwise: Variant) -> Variant:
	return phone if as_phone and str(get_value("graphics/quality")) == "medium" else otherwise


## True at `level` or a richer preset (low < medium < high < ultra).
func quality_at_least(level: String) -> bool:
	var order := ["low", "medium", "high", "ultra"]
	return order.find(str(get_value("graphics/quality"))) >= order.find(level)


func _exit_tree() -> void:
	Lang.put_away()


func _apply_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(idx, linear <= 0.001)


func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _on_haptic_requested(strength: String) -> void:
	if get_value("controls/haptics") and (OS.has_feature("android") or OS.has_feature("ios")):
		Input.vibrate_handheld(HAPTIC_MS.get(strength, 20))


func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	return v
