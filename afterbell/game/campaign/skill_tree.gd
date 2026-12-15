class_name SkillTree
extends RefCounted
## Passive skills bought with skill points (one per level, plus one per
## chapter cleared). Pure data and rules: no scene access, unit-tested.
##
## Three branches: Blade (sword craft), Veil (powers and energy) and Body
## (survival). A node needs its prerequisite at rank 1 or more.

const BRANCHES := ["blade", "veil", "body"]

## effect: stat -> amount per rank (stats are summed across all skills)
const NODES := {
	# --- Blade
	"keen_edge": {"branch": "blade", "name": "Keen Edge", "max": 3, "cost": 1, "requires": "",
		"desc": "+10% blade damage per rank.", "effect": {"blade_damage": 0.10}},
	"fleet_hand": {"branch": "blade", "name": "Fleet Hand", "max": 2, "cost": 1, "requires": "keen_edge",
		"desc": "+8% attack speed per rank.", "effect": {"attack_speed": 0.08}},
	"fourth_verse": {"branch": "blade", "name": "Fourth Verse", "max": 1, "cost": 2, "requires": "fleet_hand",
		"desc": "Adds a fourth strike to the blade chain: a spinning cleave.", "effect": {"fourth_strike": 1.0}},
	"red_margin": {"branch": "blade", "name": "Red Margin", "max": 3, "cost": 1, "requires": "keen_edge",
		"desc": "+6% critical chance per rank. Criticals deal double damage.", "effect": {"crit_chance": 0.06}},
	"executioner": {"branch": "blade", "name": "Executioner", "max": 1, "cost": 2, "requires": "red_margin",
		"desc": "+40% damage to enemies under 30% health.", "effect": {"execute": 0.4}},
	# --- Veil
	"deep_well": {"branch": "veil", "name": "Deep Well", "max": 3, "cost": 1, "requires": "",
		"desc": "+15 maximum energy per rank.", "effect": {"max_energy": 15.0}},
	"quick_tide": {"branch": "veil", "name": "Quick Tide", "max": 3, "cost": 1, "requires": "deep_well",
		"desc": "+25% energy regeneration per rank.", "effect": {"energy_regen": 0.25}},
	"short_echo": {"branch": "veil", "name": "Short Echo", "max": 3, "cost": 1, "requires": "deep_well",
		"desc": "-8% power cooldowns per rank.", "effect": {"cooldown": 0.08}},
	"resonance": {"branch": "veil", "name": "Resonance", "max": 3, "cost": 1, "requires": "short_echo",
		"desc": "+15% power damage per rank.", "effect": {"power_damage": 0.15}},
	"bell_heart": {"branch": "veil", "name": "Bell Heart", "max": 2, "cost": 2, "requires": "resonance",
		"desc": "The Toll gauge charges 35% faster per rank.", "effect": {"toll_gain": 0.35}},
	"long_step": {"branch": "veil", "name": "Long Step", "max": 2, "cost": 1, "requires": "",
		"desc": "+1.5 m Blink range per rank.", "effect": {"blink_range": 1.5}},
	# --- Body
	"iron_lungs": {"branch": "body", "name": "Iron Lungs", "max": 3, "cost": 1, "requires": "",
		"desc": "+20 maximum health per rank.", "effect": {"max_health": 20.0}},
	"second_wind": {"branch": "body", "name": "Second Wind", "max": 2, "cost": 1, "requires": "iron_lungs",
		"desc": "+30% stamina regeneration per rank.", "effect": {"stamina_regen": 0.3}},
	"slip": {"branch": "body", "name": "Slip", "max": 2, "cost": 1, "requires": "second_wind",
		"desc": "+0.08 s dodge invulnerability per rank.", "effect": {"dodge_iframes": 0.08}},
	"drink_the_echo": {"branch": "body", "name": "Drink the Echo", "max": 3, "cost": 1, "requires": "iron_lungs",
		"desc": "Each defeated enemy restores 4 health per rank.", "effect": {"kill_heal": 4.0}},
	"stone_skin": {"branch": "body", "name": "Stone Skin", "max": 2, "cost": 2, "requires": "drink_the_echo",
		"desc": "-10% damage taken per rank.", "effect": {"armor": 0.10}},
	"warden_stance": {"branch": "body", "name": "Warden Stance", "max": 2, "cost": 1, "requires": "iron_lungs",
		"desc": "Blocking costs 20% less stamina per rank.", "effect": {"guard_cost": 0.20}},
	"riposte": {"branch": "body", "name": "Riposte", "max": 2, "cost": 1, "requires": "warden_stance",
		"desc": "+0.05 s parry window per rank.", "effect": {"parry_window": 0.05}},
}


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


static func ids_in(branch: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in NODES:
		if NODES[id].branch == branch:
			out.append(id)
	return out


## Why a rank cannot be bought ("" = it can). ranks: id -> current rank.
static func purchase_error(id: String, ranks: Dictionary, points: int) -> String:
	var n := node(id)
	if n.is_empty():
		return "unknown"
	var r: int = ranks.get(id, 0)
	if r >= int(n.max):
		return "maxed"
	var req: String = n.requires
	if req != "" and int(ranks.get(req, 0)) < 1:
		return "locked"
	if points < int(n.cost):
		return "points"
	return ""


## Sum of every effect for the given ranks.
static func totals(ranks: Dictionary) -> Dictionary:
	var out := {}
	for id: String in ranks:
		var n := node(id)
		if n.is_empty():
			continue
		var r := clampi(int(ranks[id]), 0, int(n.max))
		for stat: String in n.effect:
			out[stat] = float(out.get(stat, 0.0)) + float(n.effect[stat]) * r
	return out


## Total points spent, for refunds.
static func spent(ranks: Dictionary) -> int:
	var s := 0
	for id: String in ranks:
		var n := node(id)
		if not n.is_empty():
			s += int(n.cost) * clampi(int(ranks[id]), 0, int(n.max))
	return s
