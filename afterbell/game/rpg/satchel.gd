class_name Satchel
extends RefCounted
## Stackable things the player carries beside gear: potions, food and the
## crafting materials they are made from. Gear lives in Inventory.
##
## Potions act at once (health, energy). Food gives a timed buff that
## PlayerStats keeps (see BUFFS). Materials are gathered in the world and
## turned into the rest by RECIPES at a hearth (or anywhere, from the
## satchel panel: there is no crafting station gate in this slice).

const STACK := 20

const ITEMS := {
	# potions
	"salve": {"name": "Ash Salve", "kind": "potion", "heal": 45.0,
		"desc": "Restores 45 health."},
	"draught": {"name": "Ember Draught", "kind": "potion", "energy": 60.0,
		"desc": "Restores 60 energy."},
	# food: a buff for a while (only one food buff at a time)
	"flatbread": {"name": "Hearth Flatbread", "kind": "food", "buff": "hearty", "secs": 180.0,
		"desc": "Regenerate health slowly for 3 minutes."},
	"pepper_stew": {"name": "Pepper Stew", "kind": "food", "buff": "fervor", "secs": 120.0,
		"desc": "Deal 15% more damage for 2 minutes."},
	"smoked_fish": {"name": "Smoked Fish", "kind": "food", "buff": "stride", "secs": 180.0,
		"desc": "Move 12% faster and recover stamina quicker for 3 minutes."},
	# materials
	"emberleaf": {"name": "Emberleaf", "kind": "material", "desc": "A red herb that grows from warm ash."},
	"ashroot": {"name": "Ashroot", "kind": "material", "desc": "A bitter root. Burns slow."},
	"grain": {"name": "Grain", "kind": "material", "desc": "From the village stores."},
	"pepper": {"name": "Fire Pepper", "kind": "material", "desc": "Grows where the ground is hottest."},
	"river_fish": {"name": "River Fish", "kind": "material", "desc": "Caught in the ford."},
	"coal": {"name": "Coal", "kind": "material", "desc": "Hard black coal from the old mine."},
}

const RECIPES := {
	"salve": {"emberleaf": 2},
	"draught": {"ashroot": 1, "coal": 1},
	"flatbread": {"grain": 2},
	"pepper_stew": {"pepper": 1, "grain": 1, "coal": 1},
	"smoked_fish": {"river_fish": 1, "coal": 1},
}

## Food buffs: what each one changes while it lasts.
const BUFFS := {
	"hearty": {"name": "Hearty", "regen": 2.5},
	"fervor": {"name": "Fervor", "damage": 1.15},
	"stride": {"name": "Stride", "speed": 1.12, "stamina_regen": 1.3},
}

var counts := {}   # id -> count


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func is_item(id: String) -> bool:
	return ITEMS.has(id)


func clear() -> void:
	counts = {}


func count(id: String) -> int:
	return int(counts.get(id, 0))


## Adds up to n; returns how many fit.
func add(id: String, n := 1) -> int:
	if not is_item(id) or n <= 0:
		return 0
	var fit := mini(n, STACK - count(id))
	if fit > 0:
		counts[id] = count(id) + fit
	return fit


func take(id: String, n := 1) -> bool:
	if count(id) < n or n <= 0:
		return false
	counts[id] = count(id) - n
	if int(counts[id]) == 0:
		counts.erase(id)
	return true


func can_craft(id: String) -> bool:
	if not RECIPES.has(id) or count(id) >= STACK:
		return false
	var r: Dictionary = RECIPES[id]
	for m: String in r:
		if count(m) < int(r[m]):
			return false
	return true


func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var r: Dictionary = RECIPES[id]
	for m: String in r:
		take(m, int(r[m]))
	add(id)
	return true


## Ids of the given kind the player holds, in table order.
func held(kind: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if String(ITEMS[id].kind) == kind and count(id) > 0:
			out.append(id)
	return out


## Uses one of `id` on `stats`. Returns a message for a toast, or "" when
## it can't be used (none left, a material, nothing to restore).
func use(id: String, stats: PlayerStats) -> String:
	var it := item(id)
	if it.is_empty() or count(id) <= 0 or stats == null:
		return ""
	match String(it.kind):
		"potion":
			if it.has("heal"):
				if stats.health >= stats.max_health:
					return ""
				stats.heal(float(it.heal))
			if it.has("energy"):
				if stats.energy >= stats.max_energy:
					return ""
				stats.add_energy(float(it.energy))
		"food":
			stats.set_buff(String(it.buff), float(it.secs))
		_:
			return ""
	take(id)
	return "%s used" % it.name


## What the quick-use button drinks: a salve when hurt, else a draught
## when short of energy, else "" (nothing worth using).
func quick_pick(stats: PlayerStats) -> String:
	if count("salve") > 0 and stats.health < stats.max_health * 0.95:
		return "salve"
	if count("draught") > 0 and stats.energy < stats.max_energy * 0.8:
		return "draught"
	return ""


func to_dict() -> Dictionary:
	return counts.duplicate()


## Loads saved counts. Returns false (changing nothing) when invalid.
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var out := {}
	for k: Variant in d:
		var v: Variant = d[k]
		if typeof(k) != TYPE_STRING or not is_item(k) or typeof(v) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if float(v) != floorf(float(v)) or int(v) < 0 or int(v) > STACK:
			return false
		if int(v) > 0:
			out[k] = int(v)
	counts = out
	return true
