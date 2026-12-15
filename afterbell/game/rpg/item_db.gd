class_name ItemDB
extends RefCounted
## Gear as data: slots, base items, rarities, affixes, loot rolls,
## salvage and tempering. Pure rules (no scene access), unit-tested.
##
## An item is a Dictionary:
##   {uid: int, base: String, rarity: String, level: int, temper: int,
##    origin: int (chapter), affixes: {stat: value}}
## Stats use the same names as SkillTree effects; "str".."dim" add to
## attributes.

## Gear slots (the blade is the eighth slot, handled by Arsenal).
const SLOTS := ["head", "chest", "hands", "legs", "feet", "charm", "relic"]
const SLOT_NAMES := {"head": "Head", "chest": "Chest", "hands": "Hands", "legs": "Legs",
	"feet": "Feet", "charm": "Charm", "relic": "Relic"}

const RARITIES := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]
const RARITY := {
	"common": {"name": "Common", "color": "c8c2b4", "affixes": 0, "mult": 1.0, "essence": 1},
	"uncommon": {"name": "Uncommon", "color": "6fbf5a", "affixes": 1, "mult": 1.1, "essence": 2},
	"rare": {"name": "Rare", "color": "4a8fe0", "affixes": 2, "mult": 1.25, "essence": 4},
	"epic": {"name": "Epic", "color": "a35ce0", "affixes": 3, "mult": 1.4, "essence": 8},
	"legendary": {"name": "Legendary", "color": "e0a030", "affixes": 3, "mult": 1.6, "essence": 16},
	"mythic": {"name": "Mythic", "color": "e0483a", "affixes": 4, "mult": 1.85, "essence": 32},
}

## Every base item has one implicit stat. growth: fraction added per item
## level above 1. int: the value is rounded to a whole number.
const BASES := {
	"circlet": {"slot": "head", "name": "Circlet", "implicit": "max_energy"},
	"helm": {"slot": "head", "name": "Helm", "implicit": "max_health"},
	"cuirass": {"slot": "chest", "name": "Cuirass", "implicit": "max_health"},
	"robe": {"slot": "chest", "name": "Robe", "implicit": "power_damage"},
	"bracers": {"slot": "hands", "name": "Bracers", "implicit": "attack_speed"},
	"gauntlets": {"slot": "hands", "name": "Gauntlets", "implicit": "blade_damage"},
	"greaves": {"slot": "legs", "name": "Greaves", "implicit": "armor"},
	"wraps": {"slot": "legs", "name": "Leg Wraps", "implicit": "stamina_regen"},
	"sandals": {"slot": "feet", "name": "Sandals", "implicit": "blink_range"},
	"boots": {"slot": "feet", "name": "Boots", "implicit": "dodge_iframes"},
	"amulet": {"slot": "charm", "name": "Amulet", "implicit": "crit_chance"},
	"talisman": {"slot": "charm", "name": "Talisman", "implicit": "kill_heal"},
	"relic": {"slot": "relic", "name": "Echo Relic", "implicit": "toll_gain"},
	"idol": {"slot": "relic", "name": "Idol", "implicit": "energy_regen"},
}

const AFFIXES := {
	"blade_damage": {"label": "%+.0f%% blade damage", "pct": true, "base": 0.03, "growth": 0.06},
	"attack_speed": {"label": "%+.0f%% attack speed", "pct": true, "base": 0.02, "growth": 0.04},
	"crit_chance": {"label": "%+.1f%% critical chance", "pct": true, "base": 0.015, "growth": 0.04},
	"execute": {"label": "%+.0f%% damage to weakened foes", "pct": true, "base": 0.05, "growth": 0.05},
	"max_health": {"label": "%+d health", "int": true, "base": 8.0, "growth": 0.08},
	"armor": {"label": "%+.1f%% damage reduction", "pct": true, "base": 0.012, "growth": 0.03},
	"power_damage": {"label": "%+.0f%% power damage", "pct": true, "base": 0.04, "growth": 0.06},
	"cooldown": {"label": "%+.1f%% shorter cooldowns", "pct": true, "base": 0.015, "growth": 0.03},
	"max_energy": {"label": "%+d energy", "int": true, "base": 6.0, "growth": 0.07},
	"energy_regen": {"label": "%+.0f%% energy regeneration", "pct": true, "base": 0.05, "growth": 0.05},
	"stamina_regen": {"label": "%+.0f%% stamina regeneration", "pct": true, "base": 0.06, "growth": 0.05},
	"kill_heal": {"label": "%+d health per defeat", "int": true, "base": 1.0, "growth": 0.06},
	"blink_range": {"label": "%+.1f m Blink range", "base": 0.3, "growth": 0.04},
	"dodge_iframes": {"label": "%+.2f s dodge window", "base": 0.01, "growth": 0.03},
	"toll_gain": {"label": "%+.0f%% Toll charge", "pct": true, "base": 0.05, "growth": 0.05},
	"str": {"label": "%+d Strength", "int": true, "base": 1.0, "growth": 0.05},
	"agi": {"label": "%+d Agility", "int": true, "base": 1.0, "growth": 0.05},
	"vit": {"label": "%+d Vitality", "int": true, "base": 1.0, "growth": 0.05},
	"int": {"label": "%+d Intellect", "int": true, "base": 1.0, "growth": 0.05},
	"dim": {"label": "%+d Dimensional", "int": true, "base": 1.0, "growth": 0.05},
}

## Material names by the chapter an item comes from.
const ORIGIN_MATERIAL := ["Academy", "Lapis", "Bronze", "Faience", "Rune-iron", "Plumed",
	"Oaken", "Lacquered", "Jade", "Obsidian", "Birchbark", "Curator's"]

const MAX_LEVEL := 40
const MAX_TEMPER := 5
const TEMPER_STEP := 0.08       # each temper rank adds 8% to every value
const LOW_ROLL := 0.7           # rolls land between 70% and 100% of the maximum


static func base(id: String) -> Dictionary:
	return BASES.get(id, {})


static func rarity(id: String) -> Dictionary:
	return RARITY.get(id, {})


static func rarity_index(id: String) -> int:
	return RARITIES.find(id)


static func rarity_color(id: String) -> Color:
	return Color(rarity(id).get("color", "c8c2b4"))


static func slot_of(item: Dictionary) -> String:
	return str(base(str(item.get("base", ""))).get("slot", ""))


static func bases_for(slot: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in BASES:
		if BASES[id].slot == slot:
			out.append(id)
	return out


static func display_name(item: Dictionary) -> String:
	var o := clampi(int(item.get("origin", 1)), 1, ORIGIN_MATERIAL.size())
	var n := "%s %s" % [ORIGIN_MATERIAL[o - 1], base(str(item.base)).get("name", "?")]
	if int(item.get("temper", 0)) > 0:
		n += " +%d" % int(item.temper)
	return n


## Highest value an affix can roll on an item of this level and rarity
## (before tempering).
static func affix_max(stat: String, level: int, rarity_id: String) -> float:
	var a: Dictionary = AFFIXES.get(stat, {})
	if a.is_empty():
		return 0.0
	var v := float(a.base) * (1.0 + float(a.growth) * float(maxi(level, 1) - 1)) * float(rarity(rarity_id).get("mult", 1.0))
	return maxf(1.0, roundf(v)) if a.get("int", false) else v


static func _round(stat: String, v: float) -> float:
	if AFFIXES[stat].get("int", false):
		return maxf(1.0, roundf(v))
	return snappedf(v, 0.001)


## Value of one affix on an item, including tempering.
static func affix_value(item: Dictionary, stat: String) -> float:
	var raw := float((item.affixes as Dictionary).get(stat, 0.0))
	var v := raw * (1.0 + TEMPER_STEP * int(item.get("temper", 0)))
	return roundf(v) if AFFIXES.get(stat, {}).get("int", false) else v


static func describe_affix(stat: String, value: float) -> String:
	var a: Dictionary = AFFIXES.get(stat, {})
	if a.is_empty():
		return stat
	if a.get("int", false):
		return str(a.label) % int(value)
	return str(a.label) % (value * 100.0 if a.get("pct", false) else value)


## Lines describing an item's stats, implicit first.
static func describe(item: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for stat: String in item.affixes:
		out.append(describe_affix(stat, affix_value(item, stat)))
	return out


## Rolls a rarity. chapter 1..12; boss drops skew higher and can be Mythic.
static func roll_rarity(rng: RandomNumberGenerator, chapter: int, boss: bool) -> String:
	var c := float(clampi(chapter, 1, 12))
	var w := [60.0, 28.0, 9.0 + c * 0.5, 2.0 + c * 0.35, 0.3 + c * 0.12, 0.0]
	if boss:
		w = [0.0, 0.0, 55.0, 30.0 + c, 10.0 + c * 1.2, maxf(0.0, (c - 8.0) * 2.5)]
	var total := 0.0
	for x: float in w:
		total += x
	var r := rng.randf() * total
	for i in w.size():
		r -= float(w[i])
		if r < 0.0:
			return RARITIES[i]
	return RARITIES[RARITIES.size() - 1]


## A new item. base_id "" picks a random base; rarity_id "" rolls one.
static func roll(rng: RandomNumberGenerator, chapter: int, boss := false, base_id := "", rarity_id := "") -> Dictionary:
	var ch := clampi(chapter, 1, 12)
	if base_id == "" or base(base_id).is_empty():
		var keys := BASES.keys()
		base_id = keys[rng.randi_range(0, keys.size() - 1)]
	if rarity_id == "" or rarity(rarity_id).is_empty():
		rarity_id = roll_rarity(rng, ch, boss)
	var level := clampi(ch * 3 + rng.randi_range(0, 2) + (2 if boss else 0), 1, MAX_LEVEL)
	var b := base(base_id)
	var affixes := {}
	var implicit: String = b.implicit
	affixes[implicit] = _round(implicit, affix_max(implicit, level, rarity_id) * rng.randf_range(LOW_ROLL, 1.0))
	var pool: Array = AFFIXES.keys()
	pool.erase(implicit)
	for i in int(rarity(rarity_id).affixes):
		var stat: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(stat)
		affixes[stat] = _round(stat, affix_max(stat, level, rarity_id) * rng.randf_range(LOW_ROLL, 1.0))
	return {"uid": 0, "base": base_id, "rarity": rarity_id, "level": level, "temper": 0,
		"origin": ch, "affixes": affixes}


## Stat totals of a set of items (attributes included under str..dim).
static func totals(items: Array) -> Dictionary:
	var out := {}
	for it: Dictionary in items:
		for stat: String in it.affixes:
			out[stat] = float(out.get(stat, 0.0)) + affix_value(it, stat)
	return out


static func salvage_value(item: Dictionary) -> int:
	return int(rarity(str(item.rarity)).get("essence", 1)) * (1 + int(item.get("temper", 0)))


## Essence needed for the next temper rank, or -1 when maxed.
static func temper_cost(item: Dictionary) -> int:
	var t := int(item.get("temper", 0))
	if t >= MAX_TEMPER:
		return -1
	return 4 * (t + 1) * (rarity_index(str(item.rarity)) + 1)


## Score for comparing items in one slot (sum of value / max at level 1).
static func power_score(item: Dictionary) -> float:
	var s := 0.0
	for stat: String in item.affixes:
		s += affix_value(item, stat) / maxf(0.0001, affix_max(stat, 1, "common"))
	return s


## True when a saved item is well formed and its values are reachable.
static func is_valid(item: Variant) -> bool:
	if typeof(item) != TYPE_DICTIONARY:
		return false
	var it: Dictionary = item
	for k in ["uid", "level", "temper", "origin"]:
		var v: Variant = it.get(k)
		if not (typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and float(v) == floorf(float(v)))):
			return false
	if typeof(it.get("base")) != TYPE_STRING or base(it.base).is_empty():
		return false
	if typeof(it.get("rarity")) != TYPE_STRING or rarity(it.rarity).is_empty():
		return false
	if int(it.level) < 1 or int(it.level) > MAX_LEVEL or int(it.temper) < 0 or int(it.temper) > MAX_TEMPER:
		return false
	if int(it.origin) < 1 or int(it.origin) > 12 or int(it.uid) < 1:
		return false
	var af: Variant = it.get("affixes")
	if typeof(af) != TYPE_DICTIONARY or (af as Dictionary).size() > int(rarity(it.rarity).affixes) + 1:
		return false
	if not (af as Dictionary).has(base(it.base).implicit):
		return false
	for stat: Variant in af:
		var v: Variant = af[stat]
		if typeof(stat) != TYPE_STRING or not AFFIXES.has(stat) or typeof(v) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if float(v) <= 0.0 or float(v) > affix_max(stat, int(it.level), it.rarity) * 1.001 + 0.0005:
			return false
	return true
