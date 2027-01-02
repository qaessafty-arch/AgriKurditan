class_name Purse
extends RefCounted
## The player's money on the Rojan map, and the guns they own (owner,
## 2026-12-26: currency should matter). Prices and rules only; RojanMarket
## carries them out. Round numbers for a game, not today's prices.

const START := 60
const MOST := 999999
## good or game -> what a trader pays, and asks.
const GOODS := {"wood": [2, 4], "stone": [2, 4], "wheat": [5, 9], "greens": [4, 8], "wool": [12, 20], "milk": [6, 10], "fish": [8, 14]}
const GAME := {"hare": 10, "doe": 35, "stag": 50, "wolf": 25, "billy": 45, "nanny": 30, "ram": 50, "boar": 30}
const STOCK := {"sheep": 60, "goat": 45}
const LOT := 5                           ## goods bought and sold five at a time
const MEAL := 8
const GRENADE := 15
const OWN := ["rifle", "sidearm"]         ## carried from the first day
const EARNED := {"road": 150, "medicine": 200, "fort": 400, "race": 80}

var dinars := START
var guns: Array[String] = []


func _init() -> void:
	guns.assign(first_guns())


static func first_guns() -> Array:
	return GunModels.ORDER.filter(func(id: String) -> bool: return gun_price(id) == 0)


## What a gun costs: by what it does. The bolt rifle and the pistol are the
## player's from the first day.
static func gun_price(id: String) -> int:
	if id in OWN or not Firearm.KINDS.has(id):
		return 0
	var k: Dictionary = Firearm.KINDS[id]
	var worth := float(k.get("damage", 20.0)) * int(k.get("pellets", 1)) / maxf(0.08, float(k.get("interval", 0.5)))
	return clampi(roundi((120.0 + worth * 0.7) / 10.0) * 10, 120, 600)


func can(cost: int) -> bool:
	return cost >= 0 and dinars >= cost


func pay(cost: int) -> bool:
	if not can(cost):
		return false
	dinars -= cost
	return true


func earn(n: int) -> void:
	dinars = clampi(dinars + n, 0, MOST)


func to_dict() -> Dictionary:
	return {"dinars": dinars, "guns": guns.duplicate()}


## A checked raw purse (untrusted), or null. {} is a save from before there
## was money: that player had every gun, and keeps them.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	if v.is_empty():
		return {"dinars": START, "guns": GunModels.ORDER.duplicate()}
	var n: Variant = v.get("dinars")
	var g: Variant = v.get("guns")
	if not typeof(n) in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(n)) or float(n) < 0.0 or float(n) > MOST \
			or typeof(g) != TYPE_ARRAY or (g as Array).size() > GunModels.ORDER.size():
		return null
	var out: Array = first_guns()
	for id: Variant in g:
		if typeof(id) != TYPE_STRING or not id in GunModels.ORDER:
			return null
		if not id in out:
			out.append(id)
	return {"dinars": int(n), "guns": out}


func from_dict(d: Dictionary) -> void:
	dinars = d.dinars
	guns.assign(d.guns)


## "120 dinars", in the player's language.
static func words(n: int) -> String:
	return "%d %s" % [n, Lang.words("dinars")]
