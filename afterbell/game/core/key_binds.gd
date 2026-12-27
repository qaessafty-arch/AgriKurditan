class_name KeyBinds
extends RefCounted
## The player's own keys and gamepad buttons over InputActions' defaults.
## Stored in Settings ("controls/bindings") as {action: {"key": physical
## keycode, "pad": gamepad button}}; whatever is read from disk is cleaned
## first. Mouse buttons, sticks and triggers keep their places.
##
## A key given to one action leaves every other action. One that would be
## left with no key at all gets the key given up in exchange, so nothing the
## list shows is ever out of a keyboard's reach. A gamepad has fewer buttons
## than there are actions: there the other action may be left without one.

## What the Keys page lists, in its order: action -> its name there.
const NAMES := {
	&"move_forward": "Move forward", &"move_back": "Move back", &"move_left": "Move left", &"move_right": "Move right",
	&"sprint": "Sprint, hold breath", &"jump": "Jump", &"crouch": "Crouch, lie down", &"dodge": "Dodge",
	&"interact": "Talk, use, get in", &"shoot": "Shoot", &"reload": "Reload", &"swap_gun": "Next gun", &"last_gun": "The gun before", &"hold": "Hold the gun another way",
	&"power2": "Grenade (story: second power)", &"lock_on": "Scope (story: lock on)", &"attack": "Strike",
	&"guard": "Guard", &"whistle": "Call the ride", &"map": "Map", &"view": "First person and back", &"track": "Read tracks (hold)", &"order": "Your people: come or hold", &"sit": "Sit down on the ground, get up", &"blink": "Blink", &"power": "First power",
	&"ultimate": "Toll (story)", &"titan": "Titan (story)", &"use_item": "Quick item (story)",
}
## On a gamepad these are the sticks and triggers, which stay.
const FIXED_PAD := {&"move_forward": "Left stick", &"move_back": "Left stick", &"move_left": "Left stick", &"move_right": "Left stick",
	&"shoot": "Right trigger", &"power2": "Left trigger", &"ultimate": "Right trigger"}
## Never given away: leaving a menu, and the keys that take out a gun.
const KEPT_KEYS := [KEY_ESCAPE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const KEPT_PADS := [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]

static var _defaults := {}      ## action -> {"key": [codes], "pad": [buttons]}
static var _applied := {}


## Remembers what InputActions registered. Called once, right after.
static func remember() -> void:
	if not _defaults.is_empty():
		return
	for a: StringName in NAMES.keys() + [InputActions.PAUSE]:
		var d := {"key": [], "pad": []}
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				d.key.append(int((e as InputEventKey).physical_keycode))
			elif e is InputEventJoypadButton:
				d.pad.append(int((e as InputEventJoypadButton).button_index))
		_defaults[a] = d


## Only known actions with possible codes survive.
static func clean(raw: Dictionary) -> Dictionary:
	var out := {}
	for a: Variant in raw:
		if not (a is String or a is StringName) or not NAMES.has(StringName(a)) or not raw[a] is Dictionary:
			continue
		var d := {}
		for kind: String in ["key", "pad"]:
			var v: Variant = (raw[a] as Dictionary).get(kind)
			if v is int and (allowed(kind, v) or (kind == "pad" and v == -1)) and not (kind == "pad" and FIXED_PAD.has(StringName(a))):
				d[kind] = v
		if not d.is_empty():
			out[String(a)] = d
	return out


static func allowed(kind: String, code: int) -> bool:
	if kind == "pad":
		return code >= 0 and code < JOY_BUTTON_SDL_MAX and not KEPT_PADS.has(code)
	return code > 0 and code < KEY_CODE_MASK and code not in KEPT_KEYS and OS.get_keycode_string(code) != ""


## Every code of `kind` that works `action` under these bindings.
static func codes(action: StringName, kind: String, binds: Dictionary) -> Array:
	var own: Dictionary = binds.get(String(action), {})
	if own.has(kind):
		return [own[kind]] if int(own[kind]) >= 0 else []
	var out: Array = (_defaults[action][kind] as Array).duplicate()
	for other: String in binds:
		out.erase((binds[other] as Dictionary).get(kind, -1))
	return out


## The bindings after `action` is given `code`; unchanged if not allowed.
static func assign(binds: Dictionary, action: StringName, kind: String, code: int) -> Dictionary:
	if not allowed(kind, code) or not NAMES.has(action) or (kind == "pad" and FIXED_PAD.has(action)):
		return binds
	var before := codes(action, kind, binds)
	var out := binds.duplicate(true)
	for other: StringName in NAMES:
		var had := codes(other, kind, binds)
		if other == action or not had.has(code):
			continue
		if had.size() == 1:
			_put(out, other, kind, -1 if before.is_empty() else int(before[0]))
		elif (out.get(String(other), {}) as Dictionary).has(kind):
			(out[String(other)] as Dictionary).erase(kind)
	_put(out, action, kind, code)
	# the key given up may be one that two actions shared: whoever is left
	# with none by that gets the first letter nobody has
	if kind == "key":
		for other: StringName in NAMES:
			if codes(other, kind, out).is_empty() and not codes(other, kind, binds).is_empty():
				_put(out, other, kind, _free_key(out))
	return out


static func _free_key(binds: Dictionary) -> int:
	var taken := {}
	for a: StringName in NAMES:
		for c: int in codes(a, "key", binds):
			taken[c] = true
	for c: int in range(KEY_A, KEY_Z + 1) + [KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_COMMA, KEY_PERIOD, KEY_SLASH] + range(KEY_F1, KEY_F12 + 1):
		if not taken.has(c):
			return c
	return -1


static func _put(d: Dictionary, action: StringName, kind: String, code: int) -> void:
	var own: Dictionary = d.get(String(action), {})
	own[kind] = code
	d[String(action)] = own


## Makes the InputMap follow. Held presses are let go first.
static func apply(binds: Dictionary) -> void:
	if _defaults.is_empty() or binds == _applied:
		return
	_applied = binds.duplicate(true)
	for a: StringName in _defaults:
		Input.action_release(a)
		for e in InputMap.action_get_events(a):
			if e is InputEventKey or e is InputEventJoypadButton:
				InputMap.action_erase_event(a, e)
		for code: int in codes(a, "key", binds):
			var k := InputEventKey.new()
			k.physical_keycode = code as Key
			InputMap.action_add_event(a, k)
		for code: int in codes(a, "pad", binds):
			var b := InputEventJoypadButton.new()
			b.button_index = code as JoyButton
			InputMap.action_add_event(a, b)


## True when the player gave this key to something themselves.
static func taken(code: int) -> bool:
	return _applied.values().any(func(d: Dictionary) -> bool: return d.get("key", -1) == code)


static func changed(action: StringName, kind := "key") -> bool:
	return (_applied.get(String(action), {}) as Dictionary).has(kind)


## The name of the first code of `action` now, "" for none.
static func word(action: StringName, kind := "key") -> String:
	if kind == "pad" and FIXED_PAD.has(action):
		return FIXED_PAD[action]
	var c := codes(action, kind, _applied)
	return "" if c.is_empty() else code_name(kind, c[0])


static func code_name(kind: String, code: int) -> String:
	if kind == "pad":
		return str({JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
			JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
			JOY_BUTTON_LEFT_STICK: "Left stick", JOY_BUTTON_RIGHT_STICK: "Right stick",
			JOY_BUTTON_DPAD_UP: "Pad up", JOY_BUTTON_DPAD_DOWN: "Pad down",
			JOY_BUTTON_DPAD_LEFT: "Pad left", JOY_BUTTON_DPAD_RIGHT: "Pad right"}.get(code, "Button %d" % code))
	# the letter printed on this keyboard's key, where the system can say
	var shown := code
	if DisplayServer.get_name() != "headless":
		shown = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
	return OS.get_keycode_string(shown if shown != 0 else code)
