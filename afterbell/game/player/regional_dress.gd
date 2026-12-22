class_name RegionalDress
extends RefCounted
## What the people of Rojan's communities wear, beside FieldClothes' own
## three sets: the dress of Badinan, of the north, the east and the west,
## each kept to itself. Cut in code from the same pieces as FieldClothes.
##
## Sourced and unsourced details are told apart in docs/CULTURE_SOURCES.md;
## all of it waits for a reviewer. The women's long dresses need a model the
## project does not have: they wear the same cut as the men below the coat.

## As FieldClothes.DYES: jacket, trousers, sash, headwear, its second
## colour, neck scarf.
const DYES := {
	"villager_badinan": [
		["7d7566", "7d7566", "6f3a30", "d8d0c0", "9a2620", ""],
		["5d6a5a", "57533f", "a9885a", "d8d0c0", "6a5a48", ""],
		["8c8270", "8c8270", "3f3a34", "d8d0c0", "9a2620", ""],
		["7a4a52", "4d4640", "b09a6a", "cbbfa8", "7a4a52", ""],
	],
	"villager_north": [
		["8f8672", "8f8672", "5a2f28", "c9c0ad", "2e2c2a", "c9c0ad"],
		["6a3f4a", "4a4038", "9a8250", "d2c8b4", "8a6a50", ""],
		["5e584c", "5e584c", "7a5a34", "3a3733", "8d8574", "9c8a68"],
		["4a5a52", "50483c", "8a4a34", "cfc4ae", "4a5a52", ""],
	],
	"villager_east": [
		["6b6252", "59513f", "a08a66", "2d2c2a", "b9b0a0", ""],
		["3e4a5e", "4b4038", "b7a274", "3a2230", "a8743c", ""],
		["c3b799", "4b4a48", "6a3a30", "2d2c2a", "b9b0a0", ""],
		["6e3038", "453c38", "a99a78", "23303c", "9a5a40", ""],
	],
	"villager_west": [
		["6a5d4c", "5c5040", "4a3c30", "d6cdbb", "3a3632", ""],
		["70463a", "4c423a", "a88a54", "2f2a34", "c0a070", ""],
		["57606a", "4d5258", "7c6a50", "d6cdbb", "8a3a30", ""],
		["59614a", "50483e", "9c5a3c", "3c2a2a", "cbb894", ""],
	],
}
const HEADS := {
	"villager_badinan": ["bearded", "", "elder", ""],
	"villager_north": ["elder", "", "bearded", ""],
	"villager_east": ["adult", "", "elder", ""],
	"villager_west": ["elder", "", "young", ""],
}
## How each is cut. fitted: full above the knee, close below it; sleeve: a shirt's sleeve
## under a waistcoat; check: the scarf is a plain check, not a scattered
## one; women: what the women wear on their heads.
const CUTS := {
	"villager_badinan": {"check": true, "women": "scarf"},
	"villager_north": {"fitted": true, "sleeve": "c6bda9", "women": "scarf"},
	"villager_east": {"sleeve": "d0c8b6", "women": "hat"},
	"villager_west": {"women": "kofi"},
}


static func cut(side: String) -> Dictionary:
	return CUTS.get(side, {})


## A round cloth-covered hat with a scarf wound about it: low in the east
## (the scarf is most of it), tall in the west (the kofi), a scarf's end
## falling behind.
static func hat(m: FieldClothes._Made, tall: float, hat_col: Color, scarf: Color) -> void:
	var c := FieldClothes.HEAD_C
	m.tube(32, 9, func(u: float, t: float) -> Array:
		var ang := u * TAU
		var up := minf(t * 1.35, 1.0)
		var inn := 1.0 if t < 0.74 else cos((t - 0.74) / 0.26 * PI * 0.5)
		var wound := t < 0.42
		var out := 0.011 * sin(clampf(t / 0.42, 0.0, 1.0) * PI) if wound else 0.0
		var y := c.y + 0.012 + tall * up + 0.012 * sin(ang)
		return [Vector3(cos(ang) * (0.092 + out) * inn, y, c.z + sin(ang) * (0.111 + out) * inn),
			(scarf * (0.84 + 0.16 * absf(sin(ang * 3.0 + t * 16.0)))) if wound else hat_col, "Head"])
	m.strip(9, func(t: float, s: float) -> Array:
		return [Vector3(s * lerpf(0.06, 0.085, t), lerpf(c.y + 0.045, 1.42, t), -0.122 - 0.022 * sin(t * PI) - 0.02 * t),
			scarf * (0.86 + 0.1 * s), "Head" if t < 0.6 else "neck_01"])
