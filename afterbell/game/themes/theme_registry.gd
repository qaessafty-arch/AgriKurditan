class_name ThemeRegistry
extends RefCounted
## Central registry of the AFTERBELL visual identity.
##
## The global identity is shared by every screen. Each dimension supplies
## only its accents, palette, materials, lighting and VFX, so a new world
## never restyles the menus. Dimensions with status "planned" are documented
## here so the art direction is recorded, but they are not built yet and
## must not be reachable from any screen.
##
## Colours are hex strings without "#". The global palette is read from
## UITheme so the two cannot drift apart.

const STATUS_BUILT := "built"
const STATUS_PLANNED := "planned"

const DIMENSIONS := {
	"academy": {
		"name": "Academy", "status": STATUS_BUILT,
		"direction": "Editorial modern mystery", "identity": "Obsidian, ivory, blue",
		"primary": "26222c", "secondary": "f0e4c8", "accent": "58c8ff", "background": "121019",
		"materials": "Ashlar stone, slate roofs, polished oak, brass fittings",
		"lighting": "Cool daylight from high left, warm lamps at ground level",
		"vfx": "Blue echo rings, dust motes in sunlight",
	},
	"echo_realm": {
		"name": "Echo Realm", "status": STATUS_PLANNED,
		"direction": "Ethereal surrealism", "identity": "Indigo, violet, silver",
		"primary": "1d1b3a", "secondary": "b9b6d6", "accent": "9a86e6", "background": "0d0b1f",
		"materials": "Translucent crystal, fog, silver filigree",
		"lighting": "Soft diffuse glow with no hard shadows",
		"vfx": "Drifting echo afterimages, slow ripples",
	},
	"lost_garden": {
		"name": "Lost Garden", "status": STATUS_PLANNED,
		"direction": "Organic ancient fantasy", "identity": "Forest green, stone, gold",
		"primary": "1f3b2b", "secondary": "8a8068", "accent": "d1a548", "background": "0f1a13",
		"materials": "Moss-covered stone, roots, wet leaves",
		"lighting": "Dappled light through canopy",
		"vfx": "Pollen and fireflies, slow gold pulses",
	},
	"shattered_halls": {
		"name": "Shattered Halls", "status": STATUS_PLANNED,
		"direction": "Geometric brutalism", "identity": "Ivory, black, muted gold",
		"primary": "111111", "secondary": "ece6d6", "accent": "b89a5a", "background": "0b0b0b",
		"materials": "Board-marked concrete, black steel, gold inlay",
		"lighting": "Hard single-source light, deep shadow",
		"vfx": "Sharp shard fractures, minimal particles",
	},
	"forgotten_underground": {
		"name": "Forgotten Underground", "status": STATUS_PLANNED,
		"direction": "Industrial dark fantasy", "identity": "Iron, charcoal, amber",
		"primary": "3a3d42", "secondary": "26282b", "accent": "d98a2b", "background": "141517",
		"materials": "Riveted iron, wet brick, rust",
		"lighting": "Amber lamps in heavy dark",
		"vfx": "Sparks, steam, drifting embers",
	},
	"city_without_sun": {
		"name": "City Without Sun", "status": STATUS_PLANNED,
		"direction": "Cinematic noir", "identity": "Midnight blue, rain, warm light",
		"primary": "142338", "secondary": "7d8fa3", "accent": "f2b766", "background": "080d16",
		"materials": "Wet asphalt, neon-free brick, frosted glass",
		"lighting": "Warm window light against blue night",
		"vfx": "Rain streaks, reflections on wet ground",
	},
	"crimson_frontier": {
		"name": "Crimson Frontier", "status": STATUS_PLANNED,
		"direction": "Dark epic fantasy", "identity": "Oxide red, ash, bronze",
		"primary": "6b2a1f", "secondary": "9b9088", "accent": "b8793a", "background": "1a0e0b",
		"materials": "Weathered oxide metal, ash-grey earth, bronze",
		"lighting": "Low red sun, long shadows",
		"vfx": "Drifting ash, heat shimmer",
	},
	"silent_archive": {
		"name": "Silent Archive", "status": STATUS_PLANNED,
		"direction": "Editorial surrealism", "identity": "Black, ivory, deep red",
		"primary": "0c0c0d", "secondary": "e9e2d0", "accent": "7a1c1c", "background": "070707",
		"materials": "Bookcloth, lacquered wood, paper",
		"lighting": "Single lamp, paper-lit highlights",
		"vfx": "Falling pages, slow ink",
	},
	"mirror_kingdom": {
		"name": "Mirror Kingdom", "status": STATUS_PLANNED,
		"direction": "Reflective royal fantasy", "identity": "Silver, midnight blue",
		"primary": "1b2740", "secondary": "c7ced8", "accent": "dfe7f0", "background": "0b1220",
		"materials": "Polished silver, mirror glass, midnight velvet",
		"lighting": "Reflected light, strong specular",
		"vfx": "Mirror flashes, doubled silhouettes",
	},
	"storm_above": {
		"name": "Storm Above", "status": STATUS_PLANNED,
		"direction": "Atmospheric sky fantasy", "identity": "Storm grey, electric blue",
		"primary": "3c4550", "secondary": "aab4bf", "accent": "3fa9ff", "background": "1a2026",
		"materials": "Cloud, stone sky-platforms, wind-worn metal",
		"lighting": "Flat overcast with lightning accents",
		"vfx": "Wind streaks, lightning arcs",
	},
	"first_gate": {
		"name": "First Gate", "status": STATUS_PLANNED,
		"direction": "Monumental cosmic architecture", "identity": "Fractured monochrome, spectral accents",
		"primary": "161616", "secondary": "d0d0d0", "accent": "9fe8e0", "background": "0a0a0a",
		"materials": "Monolithic stone, fractured glass, star-field",
		"lighting": "Spectral rim light on monochrome",
		"vfx": "Spectral seams, slow orbit particles",
	},
	"curators_domain": {
		"name": "Curator's Domain", "status": STATUS_PLANNED,
		"direction": "Abstract dimensional fusion", "identity": "Controlled combination of all previous identities",
		"primary": "1c1a20", "secondary": "d9cfbd", "accent": "58c8ff", "background": "100e14",
		"materials": "Blend of the other worlds' materials, kept to one per room",
		"lighting": "Borrowed from the worlds it joins",
		"vfx": "Layered echoes from each world, used sparingly",
	},
}

## Global identity: one set for every screen.
const GLOBAL := {
	"name": "AFTERBELL",
	"identity": "Premium editorial dark fantasy",
	"reference": "Editorial game key art: obsidian, ivory, restrained blue",
	"primary": "26222c", "secondary": "f0e4c8", "accent": "e0b35a", "background": "121019",
	"typography": "One serif display face for titles; one sans for UI. Body 22, small 18, title 34, all scaled by the text-size setting.",
	"icon_style": "Single-weight line icons, 2 px stroke, ivory on obsidian",
	"ui_rules": "Corner radius 14 px at most. One accent per screen. No glowing borders, no neon gradients, no decorative panels.",
	"animation": "Input response 90-160 ms; story moments 300-600 ms. Reduced motion replaces swirls and shake with fades.",
	"lighting": "Set by the active dimension, never by the menus.",
	"vfx": "Set by the active dimension. Menus use no particles.",
}


static func dimension_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: String in DIMENSIONS:
		out.append(StringName(k))
	return out


static func dimension(id: StringName) -> Dictionary:
	return DIMENSIONS.get(String(id), {})


static func is_built(id: StringName) -> bool:
	return dimension(id).get("status", "") == STATUS_BUILT


static func accent(id: StringName) -> Color:
	var d := dimension(id)
	if d.is_empty():
		return Color(GLOBAL.accent)
	return Color(d.accent)


static func global_theme() -> Dictionary:
	return GLOBAL
