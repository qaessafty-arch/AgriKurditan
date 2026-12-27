extends Node
## Global signal bus. Gameplay emits, UI listens; neither knows the other.

signal interaction_prompt_changed(text: String)      # "" hides the prompt
signal objective_changed(text: String)
signal player_vitals_changed(health: float, stamina: float)
signal haptic_requested(strength: String)            # light | medium | heavy
signal pause_requested
signal pause_state_changed(paused: bool)
signal settings_changed
signal orientation_changed(portrait: bool)
signal camera_shake_requested(amount: float)
signal damage_number(world_pos: Vector3, amount: float, crit: bool, color: Color)
signal toast_requested(text: String)
signal ride_changed(state: Dictionary)   # RideHud: a Rojan ride or car; {} = none
## The player crouched (true) or stood up (false).
signal crouch_changed(on: bool)
## The gun in hand: rounds left, magazine size, reload progress left (1 to 0).
signal firearm_changed(ammo: int, magazine: int, reload_frac: float)
signal player_armor_changed(fraction: float)      # how much of a wound is kept off, 0 to 1
signal mission_notice(heading: String, text: String)   # what a mission must not say unheard (NoticeCard)
