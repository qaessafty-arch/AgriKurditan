extends Node
## Campaign progress across all twelve chapters: experience and level,
## skill points and skills, unlocked and equipped powers, blades, chapter
## completion, lore found and play statistics.
##
## Saved to its own file so the chapter-1 slice save (GameState) keeps its
## format. Loading validates everything; an invalid file is ignored and
## never overwritten until the player makes progress again.

signal xp_changed(xp: int, level: int, into_level: int, level_span: int)
signal leveled_up(level: int)
signal unlocked(kind: String, id: String)      # kind: power | weapon | chapter
signal loadout_changed
signal item_found(item: Dictionary)

const SAVE_VERSION := 2
const SAVE_PATH := "user://afterbell_campaign.json"
const MAX_LEVEL := 40

var save_path := SAVE_PATH
var autosave_enabled := true

var chapter := 1                 # chapter being played / to continue
var unlocked_chapter := 1        # highest playable chapter
var completed: Array[int] = []
var xp := 0
var level := 1
var skill_points := 0
var skills := {}                 # id -> rank
var powers: Array[String] = ["pulse"]
var slot_a := "pulse"
var slot_b := ""
var ultimate := ""
var weapons: Array[String] = []
var weapon := ""                 # "" = bare hands (chapter 1 before the blade)
var lore: Array[String] = []
var shards := {}                 # "chapter" -> count of echo shards found
var kills := 0
var deaths := 0
var play_seconds := 0.0
var attributes := Attributes.empty()   # points spent per attribute
var attr_points := 0                   # unspent attribute points
var inventory := Inventory.new()
var quests := QuestLog.new()
var satchel := Satchel.new()     # potions, food, crafting materials
## Open-region state: clock, destroyed props (by id) and story flags.
var world := default_world()
var titans: Array[String] = []   # unlocked Titan forms (TitanDB ids)
var bestiary := {}               # bestiary id -> kills (BestiaryDB)
var _stats_cache := {}


func _ready() -> void:
	load_from_disk()


# --------------------------------------------------------------------------
# experience

## XP needed to go from `lvl` to lvl+1.
static func level_span(lvl: int) -> int:
	return int(round(80.0 * pow(float(lvl), 1.35)))


## Total XP needed to reach `lvl` from level 1.
static func xp_to_reach(lvl: int) -> int:
	var t := 0
	for l in range(1, lvl):
		t += level_span(l)
	return t


## Adds XP and returns the number of levels gained.
func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_to_reach(level + 1):
		level += 1
		skill_points += 1
		attr_points += Attributes.POINTS_PER_LEVEL
		gained += 1
		leveled_up.emit(level)
	_emit_xp()
	return gained


func _emit_xp() -> void:
	var base := xp_to_reach(level)
	xp_changed.emit(xp, level, xp - base, level_span(level))


func emit_state() -> void:
	_emit_xp()


# --------------------------------------------------------------------------
# skills

func buy_skill(id: String) -> bool:
	if SkillTree.purchase_error(id, skills, skill_points) != "":
		return false
	skill_points -= int(SkillTree.node(id).cost)
	skills[id] = int(skills.get(id, 0)) + 1
	_stats_cache = {}
	loadout_changed.emit()
	_autosave()
	return true


func refund_skills() -> void:
	skill_points += SkillTree.spent(skills)
	skills = {}
	_stats_cache = {}
	loadout_changed.emit()
	_autosave()


## Summed effect of skills, attributes and equipped gear (0 if nothing
## provides it).
func stat(name: String) -> float:
	if _stats_cache.is_empty():
		_stats_cache = SkillTree.totals(skills)
		var gear := inventory.totals()
		for k: String in gear:
			if not Attributes.is_key(k):
				_stats_cache[k] = float(_stats_cache.get(k, 0.0)) + float(gear[k])
		var derived := Attributes.derived(attribute_totals())
		for k: String in derived:
			_stats_cache[k] = float(_stats_cache.get(k, 0.0)) + float(derived[k])
		_stats_cache["_"] = 0.0
	return float(_stats_cache.get(name, 0.0))


## Spent attribute points plus attribute bonuses from gear.
func attribute_totals() -> Dictionary:
	var gear := inventory.totals()
	var out := {}
	for k: String in Attributes.KEYS:
		out[k] = int(attributes.get(k, 0)) + int(round(float(gear.get(k, 0.0))))
	return out


func _changed() -> void:
	_stats_cache = {}
	loadout_changed.emit()
	_autosave()


# --------------------------------------------------------------------------
# attributes

func spend_attribute(key: String) -> bool:
	if Attributes.spend_error(key, attributes, attr_points) != "":
		return false
	attributes[key] = int(attributes.get(key, 0)) + 1
	attr_points -= 1
	_changed()
	return true


func reset_attributes() -> void:
	for k: String in Attributes.KEYS:
		attr_points += int(attributes.get(k, 0))
	attributes = Attributes.empty()
	_changed()


# --------------------------------------------------------------------------
# gear

## Adds a found item. A full bag salvages the new item for essence instead.
## Returns the stored item, or {} when it was salvaged.
func loot(item: Dictionary) -> Dictionary:
	var stored := inventory.add(item)
	if stored.is_empty():
		inventory.essence += ItemDB.salvage_value(item)
	else:
		# An empty slot is filled straight away so new players benefit.
		var slot := ItemDB.slot_of(stored)
		if inventory.equipped_item(slot).is_empty():
			inventory.equip(int(stored.uid))
			_stats_cache = {}
			loadout_changed.emit()
	item_found.emit(stored if not stored.is_empty() else item)
	_autosave()
	return stored


func equip_item(uid: int) -> bool:
	if not inventory.equip(uid):
		return false
	_changed()
	return true


func unequip_item(slot: String) -> bool:
	if not inventory.unequip(slot):
		return false
	_changed()
	return true


func salvage_item(uid: int) -> int:
	var v := inventory.salvage(uid)
	if v > 0:
		_changed()
	return v


## Salvages every spare item up to a rarity index; returns essence gained.
func salvage_spare(max_rarity: int) -> int:
	var v := inventory.salvage_below(max_rarity)
	if v > 0:
		_changed()
	return v


func temper_item(uid: int) -> bool:
	if not inventory.temper(uid):
		return false
	_changed()
	return true


# --------------------------------------------------------------------------
# loadout

func has_power(id: String) -> bool:
	return powers.has(id)


## slot: "a" | "b" | "ult". Equipping a power already in the other slot
## swaps them, so the same power is never in two slots.
func equip_power(slot: String, id: String) -> bool:
	if id != "" and not has_power(id):
		return false
	if slot == "ult":
		if id != "" and not Arsenal.is_ultimate(id):
			return false
		ultimate = id
	else:
		if id != "" and Arsenal.is_ultimate(id):
			return false
		if slot == "a":
			if id == slot_b:
				slot_b = slot_a
			slot_a = id
		elif slot == "b":
			if id == slot_a:
				slot_a = slot_b
			slot_b = id
		else:
			return false
	loadout_changed.emit()
	_autosave()
	return true


func equip_weapon(id: String) -> bool:
	if id != "" and not weapons.has(id):
		return false
	weapon = id
	loadout_changed.emit()
	_autosave()
	return true


func unlock_power(id: String) -> void:
	if id == "" or has_power(id) or Arsenal.power(id).is_empty():
		return
	powers.append(id)
	if Arsenal.is_ultimate(id):
		if ultimate == "":
			ultimate = id
	elif slot_b == "":
		slot_b = id
	elif slot_a == "":
		slot_a = id
	unlocked.emit("power", id)
	loadout_changed.emit()


func unlock_weapon(id: String) -> void:
	if id == "" or weapons.has(id) or Arsenal.weapon(id).is_empty():
		return
	weapons.append(id)
	# A new blade is always at least as good as the old one: wield it.
	weapon = id
	unlocked.emit("weapon", id)
	loadout_changed.emit()


# --------------------------------------------------------------------------
# chapters

func is_unlocked(n: int) -> bool:
	return n >= 1 and n <= unlocked_chapter


## Grants a chapter's rewards once and unlocks the next chapter. Returns a
## summary for the results screen.
func complete_chapter(n: int) -> Dictionary:
	var data := ChapterData.get_chapter(n)
	var first := not completed.has(n)
	var out := {"first": first, "power": "", "weapon": "", "points": 0}
	if first:
		completed.append(n)
		skill_points += 1
		out.points = 1
		if data.reward_power != "":
			unlock_power(data.reward_power)
			out.power = data.reward_power
		if data.reward_weapon != "":
			unlock_weapon(data.reward_weapon)
			out.weapon = data.reward_weapon
	var tf := titan_for_chapter(n)
	if tf != "" and not titans.has(tf):
		titans.append(tf)
		out["titan"] = tf
		unlocked.emit("titan", tf)
	if n < ChapterData.COUNT:
		if unlocked_chapter < n + 1:
			unlocked_chapter = n + 1
			unlocked.emit("chapter", str(n + 1))
		chapter = n + 1
	loadout_changed.emit()
	_autosave()
	return out


## Before playing chapter n from the chapter list, make sure the rewards of
## every earlier chapter are present (they always are on a normal run; this
## protects saves edited by hand and test setups).
func ensure_rewards_before(n: int) -> void:
	# Every earlier chapter's power and blade, even when this chapter was
	# reached another way (chapter select, a debug jump): later chapters are
	# balanced around having them.
	for c in range(1, n):
		var d := ChapterData.get_chapter(c)
		if d.reward_power != "" and not has_power(d.reward_power):
			unlock_power(d.reward_power)
		if d.reward_weapon != "" and not weapons.has(d.reward_weapon):
			unlock_weapon(d.reward_weapon)
		var tf := titan_for_chapter(c)
		if tf != "" and not titans.has(tf):
			titans.append(tf)


func find_lore(id: String) -> bool:
	if lore.has(id):
		return false
	lore.append(id)
	_autosave()
	return true


func add_shard(n: int) -> void:
	var k := str(n)
	shards[k] = int(shards.get(k, 0)) + 1


## The Titan form a chapter's completion awakens ("" for none). Only the
## Stone Titan is playable in this build (TitanDB marks the rest).
static func titan_for_chapter(n: int) -> String:
	for id: String in TitanDB.FORMS:
		if int(TitanDB.FORMS[id].get("unlock_chapter", 0)) == n and bool(TitanDB.FORMS[id].get("implemented", false)):
			return id
	return ""


## Counts a defeat in the bestiary. Returns true on the first one (a new
## entry).
func record_kill(id: String) -> bool:
	if id == "":
		return false
	var first := not bestiary.has(id)
	bestiary[id] = int(bestiary.get(id, 0)) + 1
	return first


static func default_world() -> Dictionary:
	return {"hour": 9.0, "day": 1, "destroyed": [], "flags": {}}


## Marks a breakable/prop in an open region as gone for good.
func destroy_prop(id: String) -> void:
	var d: Array = world.destroyed
	if not d.has(id):
		d.append(id)


func is_destroyed(id: String) -> bool:
	return (world.destroyed as Array).has(id)


func new_campaign() -> void:
	chapter = 1
	unlocked_chapter = 1
	completed.clear()
	xp = 0
	level = 1
	skill_points = 0
	skills = {}
	powers.assign(["pulse"])
	slot_a = "pulse"
	slot_b = ""
	ultimate = ""
	weapons.clear()
	weapon = ""
	lore.clear()
	shards = {}
	kills = 0
	deaths = 0
	play_seconds = 0.0
	attributes = Attributes.empty()
	attr_points = 0
	inventory.clear()
	quests.clear()
	satchel.clear()
	world = default_world()
	titans.clear()
	bestiary = {}
	_stats_cache = {}
	loadout_changed.emit()


# --------------------------------------------------------------------------
# save

func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "chapter": chapter, "unlocked_chapter": unlocked_chapter,
		"completed": completed.duplicate(), "xp": xp, "level": level, "skill_points": skill_points,
		"skills": skills.duplicate(), "powers": powers.duplicate(), "slot_a": slot_a, "slot_b": slot_b,
		"ultimate": ultimate, "weapons": weapons.duplicate(), "weapon": weapon, "lore": lore.duplicate(),
		"shards": shards.duplicate(), "kills": kills, "deaths": deaths, "play_seconds": play_seconds,
		"attributes": attributes.duplicate(), "attr_points": attr_points, "inventory": inventory.to_dict(),
		"quests": quests.to_dict(), "satchel": satchel.to_dict(), "world": world.duplicate(true), "titans": titans.duplicate(), "bestiary": bestiary.duplicate()}


static func _is_int(v: Variant) -> bool:
	return (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and float(v) == floorf(float(v))


static func _str_array(v: Variant, valid: Callable) -> Variant:
	if typeof(v) != TYPE_ARRAY:
		return null
	var out: Array[String] = []
	for item in v:
		if typeof(item) != TYPE_STRING or out.has(item) or not valid.call(item):
			return null
		out.append(item)
	return out


## Validated copy of a save, or {} when invalid. Changes nothing.
static func parse_save(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = data
	var version: Variant = d.get("version")
	if version != 1 and version != SAVE_VERSION:
		return {}
	for k in ["chapter", "unlocked_chapter", "xp", "level", "skill_points", "kills", "deaths"]:
		if not _is_int(d.get(k)) or int(d[k]) < 0:
			return {}
	var out := {}
	for k in ["chapter", "unlocked_chapter", "xp", "level", "skill_points", "kills", "deaths"]:
		out[k] = int(d[k])
	if out.chapter < 1 or out.chapter > ChapterData.COUNT or out.unlocked_chapter < 1 or out.unlocked_chapter > ChapterData.COUNT:
		return {}
	if out.chapter > out.unlocked_chapter or out.level < 1 or out.level > MAX_LEVEL:
		return {}
	var comp: Variant = d.get("completed")
	if typeof(comp) != TYPE_ARRAY:
		return {}
	var c: Array[int] = []
	for v in comp:
		if not _is_int(v) or int(v) < 1 or int(v) > ChapterData.COUNT or c.has(int(v)):
			return {}
		c.append(int(v))
	out.completed = c
	var pw: Variant = _str_array(d.get("powers"), func(s: String) -> bool: return not Arsenal.power(s).is_empty())
	var wp: Variant = _str_array(d.get("weapons"), func(s: String) -> bool: return not Arsenal.weapon(s).is_empty())
	var lr: Variant = _str_array(d.get("lore"), func(s: String) -> bool: return s.length() < 32)
	if pw == null or wp == null or lr == null:
		return {}
	out.powers = pw
	out.weapons = wp
	out.lore = lr
	for k in ["slot_a", "slot_b", "ultimate"]:
		var v: Variant = d.get(k)
		if typeof(v) != TYPE_STRING or (v != "" and not (pw as Array).has(v)):
			return {}
		out[k] = v
	var w: Variant = d.get("weapon")
	if typeof(w) != TYPE_STRING or (w != "" and not (wp as Array).has(w)):
		return {}
	out.weapon = w
	var sk: Variant = d.get("skills")
	if typeof(sk) != TYPE_DICTIONARY:
		return {}
	var skd := {}
	for id in sk:
		var n := SkillTree.node(str(id))
		if n.is_empty() or not _is_int(sk[id]) or int(sk[id]) < 0 or int(sk[id]) > int(n.max):
			return {}
		skd[str(id)] = int(sk[id])
	out.skills = skd
	var sh: Variant = d.get("shards", {})
	if typeof(sh) != TYPE_DICTIONARY:
		return {}
	var shd := {}
	for k in sh:
		if not _is_int(sh[k]):
			return {}
		shd[str(k)] = int(sh[k])
	out.shards = shd
	var ps: Variant = d.get("play_seconds", 0.0)
	out.play_seconds = float(ps) if typeof(ps) in [TYPE_INT, TYPE_FLOAT] else 0.0
	if version == 1:
		# Version 1 saves predate attributes and gear: grant the attribute
		# points the player's level has earned, with an empty bag.
		out.attributes = Attributes.empty()
		out.attr_points = Attributes.points_for_level(out.level)
		out.inventory = Inventory.new().to_dict()
		out.quests = {}
		out.satchel = {}
		out.world = default_world()
		out.titans = []
		out.bestiary = {}
		return out
	var at: Variant = d.get("attributes")
	if typeof(at) != TYPE_DICTIONARY or not _is_int(d.get("attr_points")) or int(d.attr_points) < 0:
		return {}
	var atd := Attributes.empty()
	var spent := 0
	for k: Variant in at:
		if typeof(k) != TYPE_STRING or not Attributes.is_key(k) or not _is_int(at[k]):
			return {}
		var n := int(at[k])
		if n < 0 or n > Attributes.MAX_SPENT:
			return {}
		atd[k] = n
		spent += n
	if spent + int(d.attr_points) > Attributes.points_for_level(out.level):
		return {}
	out.attributes = atd
	out.attr_points = int(d.attr_points)
	if not Inventory.new().from_dict(d.get("inventory")):
		return {}
	out.inventory = d.inventory
	# Quests and world state arrived after version 2 first shipped: absent
	# keys default, present ones must be valid.
	var qd: Variant = d.get("quests", {})
	if not QuestLog.new().from_dict(qd):
		return {}
	out.quests = qd
	var sd: Variant = d.get("satchel", {})
	if not Satchel.new().from_dict(sd):
		return {}
	out.satchel = sd
	var wd: Variant = parse_world(d.get("world", default_world()))
	if wd == null:
		return {}
	out.world = wd
	var tt: Variant = _str_array(d.get("titans", []), func(t: String) -> bool: return TitanDB.is_form(t))
	if tt == null:
		return {}
	out.titans = tt
	var bd: Variant = d.get("bestiary", {})
	if typeof(bd) != TYPE_DICTIONARY:
		return {}
	var best := {}
	for k: Variant in bd:
		if typeof(k) != TYPE_STRING or (k as String).length() > 48 or not _is_int(bd[k]) or int(bd[k]) < 0:
			return {}
		best[k] = int(bd[k])
	out.bestiary = best
	return out


static func parse_world(w: Variant) -> Variant:
	if typeof(w) != TYPE_DICTIONARY:
		return null
	var hour: Variant = w.get("hour")
	var day: Variant = w.get("day")
	if typeof(hour) not in [TYPE_INT, TYPE_FLOAT] or float(hour) < 0.0 or float(hour) >= 24.0:
		return null
	if not _is_int(day) or int(day) < 1:
		return null
	var ds: Variant = _str_array(w.get("destroyed", []), func(s: String) -> bool: return s.length() <= 48)
	var fl: Variant = w.get("flags", {})
	if ds == null or typeof(fl) != TYPE_DICTIONARY:
		return null
	var flags := {}
	for k: Variant in fl:
		if typeof(k) != TYPE_STRING or typeof(fl[k]) not in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
			return null
		flags[k] = fl[k]
	return {"hour": float(hour), "day": int(day), "destroyed": Array(ds as Array), "flags": flags}


## Writes the save atomically: the new file is written beside the old one
## and renamed over it only once complete, and the previous good save is
## kept as .bak. A crash or a full disk mid-write can then never leave a
## half-written save as the only copy.
func save_to_disk() -> bool:
	var tmp := ProjectSettings.globalize_path(save_path + ".tmp")
	var main := ProjectSettings.globalize_path(save_path)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write campaign save (%s)" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		push_warning("Campaign save write failed; the previous save is kept")
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(main):
		var bak := main + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(main, bak)
	if DirAccess.rename_absolute(tmp, main) != OK:
		push_warning("Could not move the new save into place")
		return false
	return true


## The parsed save, falling back to the backup if the main file is missing
## or invalid. {} if neither can be used.
func _read_save() -> Dictionary:
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var v := parse_save(JSON.parse_string(FileAccess.get_file_as_string(path)))
		if not v.is_empty():
			if path != save_path:
				push_warning("Campaign save was invalid; restored the backup")
			return v
		push_warning("Campaign save %s is invalid and was ignored" % path.get_file())
	return {}


func load_from_disk() -> bool:
	var v := _read_save()
	if v.is_empty():
		return false
	chapter = v.chapter
	unlocked_chapter = v.unlocked_chapter
	completed.assign(v.completed)
	xp = v.xp
	level = v.level
	skill_points = v.skill_points
	skills = v.skills
	powers.assign(v.powers)
	if not powers.has("pulse"):
		powers.insert(0, "pulse")
	slot_a = v.slot_a
	slot_b = v.slot_b
	ultimate = v.ultimate
	weapons.assign(v.weapons)
	weapon = v.weapon
	lore.assign(v.lore)
	shards = v.shards
	kills = v.kills
	deaths = v.deaths
	play_seconds = v.play_seconds
	attributes = v.attributes
	attr_points = v.attr_points
	inventory.from_dict(v.inventory)
	quests.from_dict(v.quests)
	satchel.from_dict(v.satchel)
	world = v.world
	titans.assign(v.titans)
	bestiary = v.bestiary
	_stats_cache = {}
	return true


func has_progress() -> bool:
	return unlocked_chapter > 1 or not completed.is_empty()


func delete_save() -> void:
	# The backup goes too, or a deleted game would come back on next load.
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _autosave() -> void:
	if autosave_enabled:
		save_to_disk()
