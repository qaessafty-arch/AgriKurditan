extends Node
## Global signal bus. Gameplay emits, UI listens; neither knows the other.

signal interaction_prompt_changed(text: String)      # "" hides the prompt
signal message_requested(title: String, body: String)
signal objective_changed(text: String)
signal player_vitals_changed(health: float, stamina: float, energy: float)
signal ability_state_changed(ability_id: StringName, cooldown_left: float, cooldown_total: float, usable: bool)
signal ability_failed(ability_id: StringName, reason: String)
signal dimension_changed(dimension: StringName)
signal shards_changed(collected: int, total: int)
signal haptic_requested(strength: String)            # light | medium | heavy
signal pause_requested
signal pause_state_changed(paused: bool)
signal settings_changed
signal orientation_changed(portrait: bool)
