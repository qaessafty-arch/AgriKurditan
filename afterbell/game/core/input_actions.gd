class_name InputActions
extends RefCounted
## All input actions are registered in code so they are reviewable in one
## place and identical for keyboard, gamepad and the touch HUD.

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const LOOK_LEFT := &"look_left"
const LOOK_RIGHT := &"look_right"
const LOOK_UP := &"look_up"
const LOOK_DOWN := &"look_down"
const JUMP := &"jump"
const SPRINT := &"sprint"
const DODGE := &"dodge"
const BLINK := &"blink"
const INTERACT := &"interact"
const PAUSE := &"pause"
const ATTACK := &"attack"
const POWER := &"power"
const LOCK := &"lock_on"
const POWER2 := &"power2"
const ULT := &"ultimate"
const GUARD := &"guard"
const TITAN := &"titan"
const ITEM := &"use_item"
const CROUCH := &"crouch"
const SHOOT := &"shoot"
const SWAP_GUN := &"swap_gun"
const WHISTLE := &"whistle"
const RELOAD := &"reload"
const MAP := &"map"
const VIEW := &"view"
const TRACK := &"track"
const ORDER := &"order"
const LAST_GUN := &"last_gun"
const HOLD := &"hold"
const SIT := &"sit"
const BACKPACK := &"backpack"


static func register() -> void:
	_add(MOVE_LEFT, [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_add(MOVE_RIGHT, [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_add(MOVE_FORWARD, [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add(MOVE_BACK, [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add(LOOK_LEFT, [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_add(LOOK_RIGHT, [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_add(LOOK_UP, [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_add(LOOK_DOWN, [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_add(JUMP, [KEY_SPACE], [JOY_BUTTON_A])
	_add(SPRINT, [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK])
	_add(DODGE, [KEY_CTRL, KEY_C], [JOY_BUTTON_B])
	_add(BLINK, [KEY_Q], [JOY_BUTTON_RIGHT_SHOULDER])
	_add(INTERACT, [KEY_E, KEY_ENTER], [JOY_BUTTON_Y])
	_add(ATTACK, [KEY_J], [JOY_BUTTON_X])   # real mouse clicks: PlayerCombat
	_add(POWER, [KEY_R], [JOY_BUTTON_LEFT_SHOULDER])
	_add(POWER2, [KEY_T], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_add(ULT, [KEY_G], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_add(GUARD, [KEY_K, KEY_V], [JOY_BUTTON_DPAD_DOWN], [], [MOUSE_BUTTON_RIGHT])
	_add(LOCK, [KEY_F], [JOY_BUTTON_RIGHT_STICK], [], [MOUSE_BUTTON_MIDDLE])
	_add(TITAN, [KEY_Y, KEY_X], [JOY_BUTTON_DPAD_UP])   # hold 0.4 s
	_add(ITEM, [KEY_H], [JOY_BUTTON_PADDLE4])   # first aid; the D-pad's left calls the ride
	_add(CROUCH, [KEY_Z], [JOY_BUTTON_DPAD_RIGHT])   # toggles
	_add(SHOOT, [KEY_L, KEY_B], [])   # on a gamepad the right trigger (Player)
	# Rojan's own share their gamepad buttons with what only the story has
	_add(SWAP_GUN, [KEY_N], [JOY_BUTTON_RIGHT_SHOULDER], [], [MOUSE_BUTTON_WHEEL_DOWN])   # Rojan: the next gun
	_add(WHISTLE, [KEY_U], [JOY_BUTTON_DPAD_LEFT])   # Rojan: calls the horse
	_add(RELOAD, [KEY_R], [JOY_BUTTON_LEFT_SHOULDER])   # with a gun of the mode's own (Rojan); elsewhere R is POWER
	_add(MAP, [KEY_M], [])   # Rojan: the whole map (a gamepad has it in the pause menu)
	_add(VIEW, [KEY_I], [JOY_BUTTON_DPAD_UP])   # Rojan: through the player's own eyes and back
	_add(TRACK, [KEY_Q], [JOY_BUTTON_DPAD_DOWN])   # Rojan: the tracking view while held; a short press of Q is still Blink
	_add(ORDER, [KEY_O], [JOY_BUTTON_MISC1])   # Rojan: the squad comes along, or holds here
	_add(LAST_GUN, [KEY_X], [JOY_BUTTON_PADDLE1])   # Rojan: the gun before this one (X is the Titan's in the story)
	_add(HOLD, [KEY_V], [JOY_BUTTON_PADDLE2])   # Rojan: another way to hold the gun (K still guards)
	_add(SIT, [KEY_COMMA], [JOY_BUTTON_PADDLE3])   # Rojan: down on the ground, legs crossed, and up again
	_add(BACKPACK, [KEY_TAB], [JOY_BUTTON_BACK])   # Rojan: what is carried
	_add(PAUSE, [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])


static func _add(action: StringName, keys: Array, buttons: Array, axes: Array = [], mouse: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for k: int in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b: int in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)
	for m: int in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(action, e)
	for a: Array in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		InputMap.action_add_event(action, e)
