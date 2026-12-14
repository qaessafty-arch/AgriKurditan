extends Node
## Global signal bus.
##
## Gameplay systems and UI never hold references to each other; they talk
## through these signals. That keeps the HUD replaceable (phone vs tablet
## layouts) and lets systems be tested without the UI.

## The best interaction in reach changed. `prompt` is {} when nothing is in
## reach, otherwise {"text": String, "icon": String, "id": String}.
signal interaction_prompt_changed(prompt: Dictionary)

## Show a readable message (notice boards, signs, tutorial hints).
signal message_requested(title: String, body: String)
signal message_closed

## Player vitals changed: {"health", "health_max", "stamina", "stamina_max", "exhausted"}.
signal player_vitals_changed(vitals: Dictionary)

## Player movement mode changed: "walk", "run", "sneak", "sit".
signal player_mode_changed(mode: String)

signal objective_changed(text: String)
signal money_changed(amount: int)

## Request a short vibration: "light", "medium" or "heavy".
signal haptic_requested(strength: String)

signal pause_requested
signal pause_state_changed(paused: bool)
signal settings_changed
