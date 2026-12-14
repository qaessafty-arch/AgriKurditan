class_name InputActions
## Registers the game's input actions at startup.
##
## Actions are defined in code rather than in project.godot so bindings are
## readable, reviewable in diffs, and can later be rebound from settings.

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"
const RUN := &"run"
const SNEAK := &"sneak"
const INTERACT := &"interact"
const PAUSE := &"pause"

const BINDINGS := {
	MOVE_LEFT: {"keys": [KEY_A, KEY_LEFT], "axis": [JOY_AXIS_LEFT_X, -1.0], "buttons": [JOY_BUTTON_DPAD_LEFT]},
	MOVE_RIGHT: {"keys": [KEY_D, KEY_RIGHT], "axis": [JOY_AXIS_LEFT_X, 1.0], "buttons": [JOY_BUTTON_DPAD_RIGHT]},
	MOVE_UP: {"keys": [KEY_W, KEY_UP], "axis": [JOY_AXIS_LEFT_Y, -1.0], "buttons": [JOY_BUTTON_DPAD_UP]},
	MOVE_DOWN: {"keys": [KEY_S, KEY_DOWN], "axis": [JOY_AXIS_LEFT_Y, 1.0], "buttons": [JOY_BUTTON_DPAD_DOWN]},
	RUN: {"keys": [KEY_SHIFT], "buttons": [JOY_BUTTON_RIGHT_SHOULDER]},
	SNEAK: {"keys": [KEY_C, KEY_CTRL], "buttons": [JOY_BUTTON_LEFT_STICK]},
	INTERACT: {"keys": [KEY_E, KEY_SPACE, KEY_ENTER], "buttons": [JOY_BUTTON_A]},
	PAUSE: {"keys": [KEY_ESCAPE, KEY_P], "buttons": [JOY_BUTTON_START]},
}


static func register() -> void:
	for action: StringName in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var b: Dictionary = BINDINGS[action]
		for key: int in b.get("keys", []):
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		for btn: int in b.get("buttons", []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = btn
			InputMap.action_add_event(action, jb)
		if b.has("axis"):
			var jm := InputEventJoypadMotion.new()
			jm.axis = b["axis"][0]
			jm.axis_value = b["axis"][1]
			InputMap.action_add_event(action, jm)
