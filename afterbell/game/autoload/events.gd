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
signal camera_shake_requested(amount: float)
signal stillness_changed(active: bool)
signal boss_changed(boss_name: String, title: String, fraction: float, visible: bool)
signal damage_number(world_pos: Vector3, amount: float, crit: bool, color: Color)
signal toll_changed(fraction: float)
signal dialogue_requested(lines: Array)                # [[speaker, text], ...]
signal power_slots_changed
signal buff_changed(id: String, seconds: float)    # food buff started ("" = ended)
signal satchel_changed
signal toast_requested(text: String)
signal area_discovered(region: String, area: String)   # area first seen, or shrine attuned
signal ride_changed(state: Dictionary)   # RideHud: a Rojan ride or car; {} = none
signal mount_changed(phase: String, stamina: float, medium: String)   # "" = on foot
## The player crouched (true) or stood up (false).
signal crouch_changed(on: bool)
## The sidearm: rounds left, magazine size, reload progress left (1 to 0).
signal firearm_changed(ammo: int, magazine: int, reload_frac: float)
signal player_armor_changed(fraction: float)      # how much of a wound is kept off, 0 to 1
signal mission_notice(heading: String, text: String)   # what a mission must not say unheard (NoticeCard)
signal land_entered(region: String)   # walked over a border into another land (no reload)
