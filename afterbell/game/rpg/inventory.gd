class_name Inventory
extends RefCounted
## The player's bag of gear, what is equipped, and essence (the crafting
## currency from salvage). Pure rules; Campaign owns one and saves it.

const CAPACITY := 60

var items: Array[Dictionary] = []
var equipped := {}          # slot -> uid
var essence := 0
var next_uid := 1


func clear() -> void:
	items.clear()
	equipped = {}
	essence = 0
	next_uid = 1


func is_full() -> bool:
	return items.size() >= CAPACITY


func find(uid: int) -> Dictionary:
	for it in items:
		if int(it.uid) == uid:
			return it
	return {}


## Adds an item (gives it a uid). Returns the stored item, or {} if full.
func add(item: Dictionary) -> Dictionary:
	if is_full() or ItemDB.base(str(item.get("base", ""))).is_empty():
		return {}
	var it := item.duplicate(true)
	it.uid = next_uid
	next_uid += 1
	items.append(it)
	return it


func equipped_item(slot: String) -> Dictionary:
	return find(int(equipped.get(slot, 0)))


func is_equipped(uid: int) -> bool:
	return equipped.values().has(uid)


func equip(uid: int) -> bool:
	var it := find(uid)
	if it.is_empty():
		return false
	equipped[ItemDB.slot_of(it)] = uid
	return true


func unequip(slot: String) -> bool:
	return equipped.erase(slot)


## Destroys an item for essence. Equipped items are unequipped first.
func salvage(uid: int) -> int:
	var it := find(uid)
	if it.is_empty():
		return 0
	var slot := ItemDB.slot_of(it)
	if int(equipped.get(slot, 0)) == uid:
		unequip(slot)
	items.erase(it)
	var v := ItemDB.salvage_value(it)
	essence += v
	return v


## Spends essence to raise an item's temper rank.
func temper(uid: int) -> bool:
	var it := find(uid)
	if it.is_empty():
		return false
	var cost := ItemDB.temper_cost(it)
	if cost < 0 or essence < cost:
		return false
	essence -= cost
	it.temper = int(it.temper) + 1
	return true


func equipped_items() -> Array:
	var out: Array = []
	for slot: String in ItemDB.SLOTS:
		var it := equipped_item(slot)
		if not it.is_empty():
			out.append(it)
	return out


func totals() -> Dictionary:
	return ItemDB.totals(equipped_items())


## Salvages every unequipped item of rarity index <= max_rarity. Returns
## the essence gained.
func salvage_below(max_rarity: int) -> int:
	var gained := 0
	for it in items.duplicate():
		if not is_equipped(int(it.uid)) and ItemDB.rarity_index(str(it.rarity)) <= max_rarity:
			gained += salvage(int(it.uid))
	return gained


## Unequipped items sorted best first by rarity, then score.
func sorted_bag() -> Array:
	var out: Array = items.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := ItemDB.rarity_index(str(a.rarity))
		var rb := ItemDB.rarity_index(str(b.rarity))
		if ra != rb:
			return ra > rb
		return ItemDB.power_score(a) > ItemDB.power_score(b))
	return out


func to_dict() -> Dictionary:
	var eq := {}
	for k: String in equipped:
		eq[k] = int(equipped[k])
	return {"items": items.duplicate(true), "equipped": eq, "essence": essence, "next_uid": next_uid}


## Loads a saved inventory. Returns false (and changes nothing) if invalid.
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var src: Dictionary = d
	var raw: Variant = src.get("items")
	var eq: Variant = src.get("equipped")
	var es: Variant = src.get("essence")
	var nu: Variant = src.get("next_uid")
	if typeof(raw) != TYPE_ARRAY or typeof(eq) != TYPE_DICTIONARY:
		return false
	if typeof(es) not in [TYPE_INT, TYPE_FLOAT] or typeof(nu) not in [TYPE_INT, TYPE_FLOAT] or int(es) < 0 or int(nu) < 1:
		return false
	if (raw as Array).size() > CAPACITY:
		return false
	var loaded: Array[Dictionary] = []
	var uids := {}
	for it: Variant in raw:
		if not ItemDB.is_valid(it):
			return false
		var item: Dictionary = (it as Dictionary).duplicate(true)
		for k in ["uid", "level", "temper", "origin"]:
			item[k] = int(item[k])
		if uids.has(item.uid) or int(item.uid) >= int(nu):
			return false
		uids[item.uid] = item
		loaded.append(item)
	var eqd := {}
	for slot: Variant in eq:
		var uid: Variant = eq[slot]
		if typeof(slot) != TYPE_STRING or not ItemDB.SLOTS.has(slot) or typeof(uid) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if not uids.has(int(uid)) or ItemDB.slot_of(uids[int(uid)]) != slot:
			return false
		eqd[slot] = int(uid)
	items = loaded
	equipped = eqd
	essence = int(es)
	next_uid = int(nu)
	return true
