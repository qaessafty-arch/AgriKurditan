class_name HudLayout
extends RefCounted
## The player's HUD layout (P4): per control an offset from its default
## place, a size, an opacity and whether it is hidden; plus the minimap size
## and the scale of the text panels. One layout per orientation, stored in
## Settings (ui/layout_landscape, ui/layout_portrait). Pure rules: the HUD
## and the editor read and write through these functions.
##
## Entry formats: legacy [x, y] (an offset only, from before P4) or
## {"o": [x, y], "s": size, "a": opacity, "h": hidden}. Reserved keys start
## with "_": _preset, _map (minimap scale), _panels (text panel scale).

const SIZE_MIN := 0.6
const SIZE_MAX := 1.6
const ALPHA_MIN := 0.2
const ALPHA_MAX := 1.0
const MAP_MIN := 0.7
const MAP_MAX := 1.6
const PANELS_MIN := 0.8
const PANELS_MAX := 1.3
const GRID := 8.0
const SNAP := 14.0

## Controls the player may hide. Moving, striking, jumping, dodging,
## talking and pausing always stay.
const OPTIONAL := ["sprint", "crouch", "shoot", "blink", "power", "power2", "guard", "lock", "ult", "titan", "item", "swap", "reload", "fire2"]
const NAMES := {"joystick": "Move stick", "sprint": "Sprint", "crouch": "Crouch", "shoot": "Shoot", "dodge": "Dodge", "blink": "Blink",
	"jump": "Jump", "interact": "Interact", "attack": "Strike", "guard": "Guard", "power": "Power 1",
	"lock": "Scope", "power2": "Grenade", "ult": "Toll (ultimate)", "titan": "Titan", "item": "First aid", "swap": "Next gun", "reload": "Reload", "fire2": "Left fire",
	"pause": "Pause", "pack": "Backpack"}

## Presets are whole layouts over the default positions.
const PRESETS := {
	"default": {},
	"minimal": {"_map": 0.8, "_panels": 0.9,
		"sprint": {"h": true}, "crouch": {"h": true}, "shoot": {"h": true}, "lock": {"h": true}, "item": {"h": true}, "power2": {"h": true},
		"joystick": {"a": 0.55}, "attack": {"a": 0.7}, "jump": {"a": 0.6, "s": 0.9},
		"dodge": {"a": 0.6, "s": 0.9}, "blink": {"a": 0.6, "s": 0.9}, "power": {"a": 0.6, "s": 0.9}},
	"combat": {"_map": 0.8,
		"attack": {"s": 1.2}, "dodge": {"s": 1.15}, "guard": {"s": 1.15}, "lock": {"s": 1.1},
		"jump": {"s": 0.9}, "sprint": {"s": 0.85}, "item": {"s": 0.9}},
	"exploration": {"_map": 1.4, "_panels": 1.1,
		"jump": {"s": 1.15}, "sprint": {"s": 1.15}, "attack": {"s": 0.9},
		"lock": {"h": true}, "guard": {"h": true}, "power2": {"h": true}},
	# Rojan: fire has the strike's place there, and the lock is the scope
	"rifle": {"_map": 1.1,
		"attack": {"s": 1.15}, "lock": {"s": 1.25}, "crouch": {"s": 1.2}, "reload": {"s": 1.1},
		"jump": {"s": 0.9}, "dodge": {"s": 0.9}, "shoot": {"s": 0.85}},
}
const PRESET_NAMES := {"default": "Default", "minimal": "Minimal", "combat": "Combat",
	"exploration": "Exploration", "rifle": "Rifle", "custom": "Custom"}


static func _key() -> String:
	return "ui/layout_portrait" if Screen.is_portrait() else "ui/layout_landscape"


static func data() -> Dictionary:
	var d: Variant = Settings.get_value(_key())
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


static func _store(d: Dictionary) -> void:
	Settings.set_value(_key(), d)


## A control's entry, normalised: {o: Vector2, s, a, h}.
static func entry(id: String, d: Variant = null) -> Dictionary:
	var src: Dictionary = data() if d == null else d
	var v: Variant = src.get(id, null)
	var out := {"o": Vector2.ZERO, "s": 1.0, "a": 1.0, "h": false}
	if v is Array and (v as Array).size() == 2:
		out.o = Vector2(float(v[0]), float(v[1]))
	elif v is Dictionary:
		var o: Variant = v.get("o", [0, 0])
		if o is Array and (o as Array).size() == 2:
			out.o = Vector2(float(o[0]), float(o[1]))
		out.s = clampf(float(v.get("s", 1.0)), SIZE_MIN, SIZE_MAX)
		out.a = clampf(float(v.get("a", 1.0)), ALPHA_MIN, ALPHA_MAX)
		out.h = bool(v.get("h", false)) and OPTIONAL.has(id)
	return out


static func _set_entry(id: String, e: Dictionary) -> void:
	var d := data()
	var o: Vector2 = e.o
	d[id] = {"o": [o.x, o.y], "s": e.s, "a": e.a, "h": e.h}
	d["_preset"] = "custom"
	_store(d)


static func offset(id: String) -> Vector2:
	return entry(id).o


static func set_offset(id: String, o: Vector2) -> void:
	var e := entry(id)
	e.o = o.round()
	_set_entry(id, e)


static func size_of(id: String) -> float:
	return entry(id).s


static func change_size(id: String, by: float) -> float:
	var e := entry(id)
	e.s = snappedf(clampf(float(e.s) + by, SIZE_MIN, SIZE_MAX), 0.05)
	_set_entry(id, e)
	return e.s


static func alpha_of(id: String) -> float:
	return entry(id).a


static func change_alpha(id: String, by: float) -> float:
	var e := entry(id)
	e.a = snappedf(clampf(float(e.a) + by, ALPHA_MIN, ALPHA_MAX), 0.05)
	_set_entry(id, e)
	return e.a


static func is_hidden(id: String) -> bool:
	return entry(id).h


## Returns the new hidden state (always false for controls that must stay).
static func toggle_hidden(id: String) -> bool:
	if not OPTIONAL.has(id):
		return false
	var e := entry(id)
	e.h = not bool(e.h)
	_set_entry(id, e)
	return e.h


static func map_scale() -> float:
	return clampf(float(data().get("_map", 1.0)), MAP_MIN, MAP_MAX)


static func change_map(by: float) -> float:
	var d := data()
	d["_map"] = snappedf(clampf(map_scale() + by, MAP_MIN, MAP_MAX), 0.05)
	d["_preset"] = "custom"
	_store(d)
	return d["_map"]


static func panel_scale() -> float:
	return clampf(float(data().get("_panels", 1.0)), PANELS_MIN, PANELS_MAX)


static func change_panels(by: float) -> float:
	var d := data()
	d["_panels"] = snappedf(clampf(panel_scale() + by, PANELS_MIN, PANELS_MAX), 0.05)
	d["_preset"] = "custom"
	_store(d)
	return d["_panels"]


static func preset() -> String:
	var p := str(data().get("_preset", "default"))
	return p if PRESET_NAMES.has(p) else "custom"


## Replaces the layout of this orientation with a preset.
static func apply_preset(name: String) -> void:
	if not PRESETS.has(name):
		return
	var d: Dictionary = (PRESETS[name] as Dictionary).duplicate(true)
	d["_preset"] = name
	_store(d)


static func reset() -> void:
	apply_preset("default")


## Where a dragged control should settle: on another control's centre line
## when within SNAP, else on the grid. Returns [point, guide_x or NAN,
## guide_y or NAN] so the editor can draw what it snapped to.
static func snap(p: Vector2, others: Array) -> Array:
	var gx := NAN
	var gy := NAN
	var out := p
	var bx := SNAP
	var by := SNAP
	for o: Vector2 in others:
		if absf(o.x - p.x) < bx:
			bx = absf(o.x - p.x)
			out.x = o.x
			gx = o.x
		if absf(o.y - p.y) < by:
			by = absf(o.y - p.y)
			out.y = o.y
			gy = o.y
	if is_nan(gx):
		out.x = snappedf(p.x, GRID)
	if is_nan(gy):
		out.y = snappedf(p.y, GRID)
	return [out, gx, gy]
