class_name Cheats
extends RefCounted
## Test codes for trying every power without playing the campaign to it.
## Entered in Pause > Cheats (typed, or tapped from the list). Toggles last
## until the game closes; the unlocks are saved like normal progress.
##
## Toggles, read by the systems they bend:
##   god          PlayerStats.damage, TitanController.absorb
##   boundless    PlayerStats (energy, stamina), the Toll gauge
##   no_cooldown  Ability.try_activate, TitanController
##   one_hit      Enemy.take_hit, Hollow.take_hit
##   titan_forever TitanController (the form never times out)
##
## Mount codes (PEGASUS, DIREWOLF, TIDEORCA, MOUNTS) tame the mount as a real
## bond does, and call it to you; they need the player in a land.

## code -> [label, what it does]
const CODES := {
	"GODMODE": ["God mode", "Toggle: you take no damage; a Titan loses no Stability."],
	"BOUNDLESS": ["Boundless", "Toggle: energy, stamina and the Toll gauge stay full."],
	"NOCOOLDOWN": ["No cooldowns", "Toggle: powers, Blink, the Titan and its moves are ready at once."],
	"ONEHIT": ["One-hit kills", "Toggle: every hit you land kills, bosses too."],
	"TITANFOREVER": ["Endless Titan", "Toggle: the Titan form never runs out of time."],
	"ALLPOWERS": ["All powers", "Unlock every power, blade and Titan form, and fill the Toll gauge."],
	"TOLLFULL": ["Fill Toll", "Fill the ultimate gauge now."],
	"ALLCHAPTERS": ["All chapters", "Unlock every chapter in chapter select."],
	"LEVELUP": ["+5 levels", "Gain five levels, with their skill and attribute points."],
	"HEAL": ["Heal", "Restore health, energy and stamina."],
	"TESTER": ["Tester pack", "God mode, Boundless, No cooldowns and All powers at once."],
	"PEGASUS": ["Pegasus", "Tame the Pegasus (the flyer) and call it to you now."],
	"DIREWOLF": ["Dire Wolf", "Tame the Dire Wolf (the land mount) and call it to you now."],
	"TIDEORCA": ["Tide Orca", "Tame the Tide Orca (the sea mount) and call it to you now."],
	"MOUNTS": ["All mounts", "Tame all three mounts and call them to you now."],
	"RESET": ["All off", "Turn every toggle off (unlocks stay)."],
}
const TOGGLES := {"GODMODE": "god", "BOUNDLESS": "boundless", "NOCOOLDOWN": "no_cooldown",
	"ONEHIT": "one_hit", "TITANFOREVER": "titan_forever"}

static var god := false
static var boundless := false
static var no_cooldown := false
static var one_hit := false
static var titan_forever := false


static func is_on(code: String) -> bool:
	var key: String = TOGGLES.get(code, "")
	return key != "" and bool(Cheats.get_toggle(key))


static func get_toggle(key: String) -> bool:
	match key:
		"god": return god
		"boundless": return boundless
		"no_cooldown": return no_cooldown
		"one_hit": return one_hit
		"titan_forever": return titan_forever
	return false


static func set_toggle(key: String, on: bool) -> void:
	match key:
		"god": god = on
		"boundless": boundless = on
		"no_cooldown": no_cooldown = on
		"one_hit": one_hit = on
		"titan_forever": titan_forever = on


static func any_on() -> bool:
	return god or boundless or no_cooldown or one_hit or titan_forever


## Runs a code (case and spaces ignored). `player` may be null (main menu).
## Returns the message to show, or "" for an unknown code.
static func enter(raw: String, player: Player = null) -> String:
	var code := raw.strip_edges().to_upper().replace(" ", "")
	if not CODES.has(code):
		return ""
	if TOGGLES.has(code):
		var key: String = TOGGLES[code]
		set_toggle(key, not get_toggle(key))
		if key == "boundless" and boundless and player:
			_fill(player)
		return "%s %s" % [CODES[code][0], "ON" if get_toggle(key) else "off"]
	match code:
		"ALLPOWERS":
			unlock_everything()
			if player:
				_fill(player)
			return "Every power, blade and Titan form unlocked"
		"TOLLFULL":
			if player:
				player.toll = Player.TOLL_MAX
				player.toll_changed.emit(player.toll)
			return "Toll gauge full"
		"ALLCHAPTERS":
			Campaign.unlocked_chapter = ChapterData.COUNT
			Campaign.save_to_disk()
			return "All %d chapters unlocked" % ChapterData.COUNT
		"LEVELUP":
			var target := Campaign.level + 5
			Campaign.add_xp(Campaign.xp_to_reach(target) - Campaign.xp)
			return "Level %d" % Campaign.level
		"HEAL":
			if player:
				player.stats.heal_full()
			return "Healed"
		"TESTER":
			god = true
			boundless = true
			no_cooldown = true
			unlock_everything()
			if player:
				_fill(player)
			return "Tester pack ON: god mode, boundless, no cooldowns, all powers"
		"PEGASUS", "DIREWOLF", "TIDEORCA":
			return tame_mount(MOUNT_CODES[code], player)
		"MOUNTS":
			var names: Array[String] = []
			for sp: String in MOUNT_CODES.values():
				names.append(tame_mount(sp, player))
			return " · ".join(names)
		"RESET":
			for key: String in TOGGLES.values():
				set_toggle(key, false)
			return "All toggles off"
	return ""


## Code -> the creature species it tames.
const MOUNT_CODES := {"PEGASUS": "pegasus", "DIREWOLF": "dire_wolf", "TIDEORCA": "tide_orca"}


## Tames a mount for testing, the way a real bond does: the saved bond
## flag, full trust, and the creature itself. A wild one of that kind in
## this land is bonded where it stands (so it goes with you on from here);
## otherwise a companion is called to you. Returns the message to show.
static func tame_mount(species: String, player: Player) -> String:
	var name := String(Creature.SPECIES.get(species, {}).get("name", species))
	if not Creature.SPECIES.has(species) or not Creature.SPECIES[species].has("ride"):
		return ""
	if Campaign.world == null:
		return "%s: no world yet" % name
	var flags: Dictionary = Campaign.world.flags
	flags[Creature.mount_flag(species)] = true
	flags[Creature.mount_flag(species) + "_trust"] = 100.0
	Campaign.save_to_disk()
	var rg := _region_of(player)
	if rg == null:
		return "%s tamed. It will be with you in the next land" % name
	for c: Creature in rg.companions:
		if is_instance_valid(c) and c.species == species:
			return "%s is already with you" % name
	for c: Creature in rg.creatures:
		if is_instance_valid(c) and c.species == species and not c.bonded:
			c.bond(player)
			return "%s tamed. It is with you" % name
	if rg.summon_companion(species) == null:
		return "%s tamed. There is no open water near you for it" % name
	return "%s tamed. It is with you" % name


## The Region the player stands in (the node that calls companions).
static func _region_of(player: Player) -> Node:
	if player == null:
		return null
	var n: Node = player.get_parent()
	while n:
		if n.has_method("summon_companion"):
			return n
		n = n.get_parent()
	return null


static func unlock_everything() -> void:
	for id: String in Arsenal.POWERS:
		Campaign.unlock_power(id)
	for id: String in Arsenal.WEAPONS:
		if not Campaign.weapons.has(id):
			Campaign.weapons.append(id)
	if Campaign.weapon == "":
		Campaign.weapon = "veil_blade"
	for id: String in TitanDB.FORMS:
		if bool(TitanDB.form(id).get("implemented", false)) and not Campaign.titans.has(id):
			Campaign.titans.append(id)
	Campaign.loadout_changed.emit()
	Campaign.save_to_disk()


## Equips a power for testing, unlocking it first. slot: "a", "b" or "ult".
static func try_power(id: String, slot: String) -> bool:
	Campaign.unlock_power(id)
	if Arsenal.is_ultimate(id):
		slot = "ult"
	return Campaign.equip_power(slot, id)


static func _fill(player: Player) -> void:
	player.stats.heal_full()
	player.toll = Player.TOLL_MAX
	player.toll_changed.emit(player.toll)
	if player.titan:
		player.titan.cooldown_left = 0.0


## True for hits the player (or something of theirs) lands.
static func from_player(hit: Hit) -> bool:
	var s: Node = hit.source
	while s:
		if s is Player or s.is_in_group(&"player") or s.get("player") is Player:
			return true
		s = s.get_parent()
	return false
