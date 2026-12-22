class_name Equipment
extends RefCounted
## Every piece of equipment as one kind of record: slot, weight,
## behaviour (melee family, firearm or utility) and presentation. A view
## over Arsenal.WEAPONS (blades, unchanged) and Firearm.KINDS, so code that
## only needs "what is this and where does it go" asks one place.
##
## Phase 4, TECHNICAL_ARCHITECTURE.md 3.3. Gear other than blades is owned
## through campaign world flags ("gear_<id>"), so saves need no new format.

## Weight in kilograms by melee family (shown in menus; not yet a burden).
const FAMILY_WEIGHT := {"sword": 1.4, "spear": 2.2, "axe": 2.6, "twin": 1.8, "staff": 1.6}
const FIREARM_WEIGHT := {"sidearm": 1.0, "rifle": 4.4, "automatic": 4.1, "carbine": 3.9, "shotgun": 3.2, "revolver": 1.1, "compact": 0.7}


static func get_def(id: String) -> Dictionary:
	if Arsenal.WEAPONS.has(id):
		var w: Dictionary = Arsenal.WEAPONS[id]
		var fam := str(w.family)
		return {"id": id, "name": w.name, "slot": "main", "behaviour": "melee", "family": fam,
			"weight": float(FAMILY_WEIGHT.get(fam, 1.5)), "presentation": {"scene": "Sword", "socket": "hand_r", "anims": "WeaponFamily"}}
	if Firearm.KINDS.has(id):
		var f: Dictionary = Firearm.KINDS[id]
		if not GunModels.is_short(id):
			return {"id": id, "name": f.name, "slot": "long", "behaviour": "firearm", "family": "firearm",
				"weight": float(FIREARM_WEIGHT[id]), "presentation": {"scene": "RifleModel", "socket": "hand_r", "anims": "Pistol_*"}}
		return {"id": id, "name": f.name, "slot": "sidearm", "behaviour": "firearm", "family": "firearm",
			"weight": float(FIREARM_WEIGHT.get(id, 1.0)), "presentation": {"scene": "GunModel", "socket": "hand_l", "anims": "Pistol_*"}}
	return {}


static func all_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in Arsenal.WEAPONS:
		out.append(id)
	for id: String in Firearm.KINDS:
		out.append(id)
	return out


static func slot(id: String) -> String:
	return str(get_def(id).get("slot", ""))


static func behaviour(id: String) -> String:
	return str(get_def(id).get("behaviour", ""))


static func gear_key(id: String) -> String:
	return "gear_" + id


## Gear that is not a blade (blades stay in Campaign.weapons).
static func owns(flags: Dictionary, id: String) -> bool:
	return Firearm.KINDS.has(id) and flags.get(gear_key(id), false) == true


static func grant(flags: Dictionary, id: String) -> bool:
	if not Firearm.KINDS.has(id) or owns(flags, id):
		return false
	flags[gear_key(id)] = true
	return true
