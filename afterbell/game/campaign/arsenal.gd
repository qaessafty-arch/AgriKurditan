class_name Arsenal
extends RefCounted
## Powers and blades as data. The ability scripts implement behaviour; this
## table holds names, descriptions, costs and colours for menus and the HUD.

## Powers the player can equip in the two power slots. "ultimate" powers go
## in the ULT slot and spend the Toll gauge instead of energy.
const POWERS := {
	"pulse": {"name": "Veil Pulse", "label": "PULSE", "chapter": 1, "color": "7a4fd0", "energy": 35.0, "cooldown": 6.0,
		"desc": "A shockwave around you that damages, knocks back and staggers everything close."},
	"crescent": {"name": "Crescent Wave", "label": "WAVE", "chapter": 2, "color": "9a86e6", "energy": 25.0, "cooldown": 3.5,
		"desc": "Fling a crescent of moonlight along the ground. It pierces every enemy in its path."},
	"shatter_dash": {"name": "Shatter Dash", "label": "DASH", "chapter": 3, "color": "ece6d6", "energy": 20.0, "cooldown": 4.0,
		"desc": "Dash straight through enemies, untouchable, cutting everything you pass."},
	"lantern_flare": {"name": "Lantern Flare", "label": "FLARE", "chapter": 4, "color": "f2b766", "energy": 30.0, "cooldown": 10.0,
		"desc": "A blinding burst of lamplight. Stuns every enemy nearby and interrupts their attacks."},
	"ember_ward": {"name": "Ember Ward", "label": "WARD", "chapter": 5, "color": "d98a2b", "energy": 30.0, "cooldown": 14.0,
		"desc": "A ward of embers absorbs the next 60 damage and burns whatever strikes it."},
	"mirror_double": {"name": "Mirror Double", "label": "DOUBLE", "chapter": 6, "color": "dfe7f0", "energy": 35.0, "cooldown": 18.0,
		"desc": "Leave a mirror image that draws every enemy's attention, then shatters in a burst of glass."},
	"thorn_snare": {"name": "Thorn Snare", "label": "SNARE", "chapter": 7, "color": "d1a548", "energy": 30.0, "cooldown": 9.0,
		"desc": "Roots burst under the nearest enemy, holding everything around it in place and bleeding it."},
	"warbrand": {"name": "Warbrand", "label": "BRAND", "chapter": 8, "color": "c4463c", "energy": 25.0, "cooldown": 16.0,
		"desc": "Wreathe your blade in foxfire for eight seconds: +50% blade damage and every cut burns."},
	"ink_stillness": {"name": "Ink Stillness", "label": "STILL", "chapter": 9, "color": "7a1c1c", "energy": 40.0, "cooldown": 20.0,
		"desc": "One brushstroke across time. Enemies and their projectiles crawl at a quarter speed for five seconds."},
	"storm_call": {"name": "Storm Call", "label": "STORM", "chapter": 10, "color": "3fa9ff", "energy": 45.0, "cooldown": 12.0,
		"desc": "Call lightning down on up to five enemies around you."},
	"afterbell_toll": {"name": "Afterbell Toll", "label": "TOLL", "chapter": 11, "color": "e0b35a", "energy": 0.0, "cooldown": 1.0, "ultimate": true,
		"desc": "Ultimate. Ring the bell: a vast shockwave that devastates and stuns everything, and heals you. Charged by fighting."},
}

## Blades. family picks the moveset (WeaponFamily); damage/speed multiply
## it; special adds an effect.
const WEAPONS := {
	"veil_blade": {"name": "Veil Blade", "family": "sword", "chapter": 1, "damage": 1.0, "speed": 1.0, "color": "58c8ff", "special": "",
		"desc": "Forged from the bell's first crack. Balanced and quick."},
	"bronze_lance": {"name": "Bronze Lance", "family": "spear", "chapter": 3, "damage": 1.0, "speed": 1.0, "color": "e0a85a", "special": "",
		"desc": "Pulled from Talos's heel when the ichor ran out. Long thrusts that keep foes at a distance."},
	"sunreed_staff": {"name": "Sunreed Staff", "family": "staff", "chapter": 4, "damage": 1.0, "speed": 1.0, "color": "f2d27a", "special": "",
		"desc": "A reed from the Sphinx's river, bound in faience. Wide sweeps; every hit restores energy."},
	"ember_edge": {"name": "Ember Edge", "family": "axe", "chapter": 5, "damage": 1.05, "speed": 0.92, "color": "ff7a2e", "special": "burn",
		"desc": "Kept in the last hall-fire of the Frost Reach. A hall-fire axe: slow, crushing, and every hit burns."},
	"thornbrand": {"name": "Thornbrand", "family": "twin", "chapter": 7, "damage": 0.9, "speed": 1.18, "color": "8fc05a", "special": "bleed",
		"desc": "Cut from the Antlered King's oak. A pair of light blades: cuts leave thorns that bleed."},
	"inkwell_sabre": {"name": "Inkwell Sabre", "family": "sword", "chapter": 9, "damage": 1.05, "speed": 1.05, "color": "b02a2a", "special": "crit",
		"desc": "Inked by the Azure Dragon. One cut in four is a critical."},
	"stormcaller": {"name": "Stormcaller", "family": "spear", "chapter": 10, "damage": 1.1, "speed": 1.08, "color": "7fd0ff", "special": "chain",
		"desc": "Carries the storm that waited in Xibalba. A storm-spear: finishers arc lightning to two more enemies."},
	"afterbell": {"name": "Afterbell", "family": "sword", "chapter": 12, "damage": 1.4, "speed": 1.12, "color": "ffd27a", "special": "all",
		"desc": "The bell's own voice, as a blade. Burns, bleeds, chains and crits."},
}


static func power(id: String) -> Dictionary:
	return POWERS.get(id, {})


static func weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, {})


static func family(id: String) -> String:
	return str(weapon(id).get("family", "sword")) if id != "" else "fists"


static func is_ultimate(id: String) -> bool:
	return power(id).get("ultimate", false)


static func power_color(id: String) -> Color:
	return Color(power(id).get("color", "7a4fd0"))


static func weapon_color(id: String) -> Color:
	return Color(weapon(id).get("color", "58c8ff"))


## Powers granted by completing chapters 1..n (always includes pulse).
static func powers_through(n: int) -> Array[String]:
	var out: Array[String] = ["pulse"]
	for id: String in POWERS:
		if id != "pulse" and int(POWERS[id].chapter) <= n:
			out.append(id)
	return out
