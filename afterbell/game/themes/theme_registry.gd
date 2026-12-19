class_name ThemeRegistry
extends RefCounted
## Central registry of the null-mythology visual identity.
##
## The global identity is shared by every screen. Each dimension supplies
## only its accents, palette, materials, lighting and VFX, so a new world
## never restyles the menus. All thirteen are built: the Academy and the
## near shore of the Echo Realm by AcademyBuilder (Chapter 1), the ten
## mythological worlds and the First Gate by DimensionBuilder from
## DimensionStyles (Chapters 2-12).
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
		"name": "Echo Realm", "status": STATUS_BUILT,
		"direction": "Ethereal surrealism", "identity": "Indigo, violet, silver",
		"primary": "1d1b3a", "secondary": "b9b6d6", "accent": "9a86e6", "background": "0d0b1f",
		"materials": "The academy's own stone, drained of colour; fog",
		"lighting": "Soft violet glow with no hard shadows",
		"vfx": "Drifting echo shards, slow ripples",
	},
	"mesopotamia": {
		"name": "Mesopotamia", "status": STATUS_BUILT,
		"direction": "Sun-baked monumental antiquity", "identity": "Mudbrick, sand, lapis blue",
		"primary": "4a3a24", "secondary": "e8d6b0", "accent": "3a7bd5", "background": "1a140c",
		"materials": "Mudbrick terraces, limestone, glazed lapis tile, cedar",
		"lighting": "High hard sun, warm bounce off the brick",
		"vfx": "Drifting dust, lapis glints",
	},
	"greece": {
		"name": "Greece", "status": STATUS_BUILT,
		"direction": "Classical clarity", "identity": "Marble white, Aegean blue, bronze",
		"primary": "1f3a5a", "secondary": "f2eee4", "accent": "d4a24a", "background": "0c1a28",
		"materials": "Fluted marble, plaster, bronze",
		"lighting": "Bright Mediterranean noon, crisp shadow",
		"vfx": "Sea light motes, bronze sparks",
	},
	"egypt": {
		"name": "Egypt", "status": STATUS_BUILT,
		"direction": "Eternal noon", "identity": "Sandstone, gold, turquoise",
		"primary": "5a4020", "secondary": "f0dcae", "accent": "e0b04a", "background": "1c140a",
		"materials": "Sandstone, carved limestone, gold capstones",
		"lighting": "Overhead sun that never moves",
		"vfx": "Blowing sand, heat shimmer",
	},
	"norse": {
		"name": "Norse Realms", "status": STATUS_BUILT,
		"direction": "Frozen saga", "identity": "Ice blue, iron grey, aurora green",
		"primary": "1a2430", "secondary": "d8dee6", "accent": "8fd8ff", "background": "080e16",
		"materials": "Snow-capped rock, carved rune stones, dark timber",
		"lighting": "Low northern sun, aurora overhead",
		"vfx": "Falling snow, frost breath",
	},
	"persia": {
		"name": "Persia", "status": STATUS_BUILT,
		"direction": "Garden and mirror", "identity": "Turquoise, sand gold, evening rose",
		"primary": "26306a", "secondary": "f0e2c4", "accent": "1fa3a8", "background": "120f22",
		"materials": "Glazed tile, brick iwans, mirror work, cypress",
		"lighting": "Long evening light through arches",
		"vfx": "Golden motes, mirror glints",
	},
	"celtic": {
		"name": "Celtic West", "status": STATUS_BUILT,
		"direction": "Thin places", "identity": "Moss green, grey stone, spirit light",
		"primary": "1f2a22", "secondary": "c8d0c0", "accent": "5fd08a", "background": "0e140f",
		"materials": "Standing stones, oak, wet grass",
		"lighting": "Overcast, soft, misty",
		"vfx": "Fireflies and green spirit lights",
	},
	"japan": {
		"name": "Japan", "status": STATUS_BUILT,
		"direction": "Transience", "identity": "Vermilion, blossom pink, ink",
		"primary": "2a2028", "secondary": "f6e8e8", "accent": "e0402a", "background": "140e12",
		"materials": "Lacquered torii, stone lanterns, dark timber",
		"lighting": "Early morning, low and warm",
		"vfx": "Falling blossom, foxfire",
	},
	"china": {
		"name": "China", "status": STATUS_BUILT,
		"direction": "Ink landscape", "identity": "Mist grey, jade, azure",
		"primary": "3a4a48", "secondary": "eef2ec", "accent": "3ab8c8", "background": "141c1c",
		"materials": "Karst stone, red-pillared pagodas, tiled roofs",
		"lighting": "Diffuse mist, soft sky light",
		"vfx": "Drifting mist, azure dragon light",
	},
	"maya": {
		"name": "Maya Lands", "status": STATUS_BUILT,
		"direction": "Night of trials", "identity": "Jungle green, limestone, jade",
		"primary": "0f1a14", "secondary": "d8dcc0", "accent": "5fe0a0", "background": "050a08",
		"materials": "Stepped limestone, carved stelae, jungle",
		"lighting": "Moonlight and torches, distant lightning",
		"vfx": "Fireflies, storm flashes",
	},
	"slavic": {
		"name": "Slavic Forests", "status": STATUS_BUILT,
		"direction": "Folk tale at dusk", "identity": "Birch white, autumn gold, deathless green",
		"primary": "2a2a24", "secondary": "eae4d4", "accent": "b8e04a", "background": "10100c",
		"materials": "Birch, log houses, carved gateposts",
		"lighting": "Low autumn sun under heavy cloud, lantern light",
		"vfx": "Falling leaves, pale green wisps",
	},
	"first_gate": {
		"name": "The First Gate", "status": STATUS_BUILT,
		"direction": "Editorial archive", "identity": "Black, ivory, red ink",
		"primary": "111111", "secondary": "ece6d6", "accent": "c8302a", "background": "0a0a0a",
		"materials": "Ivory plaster, black shelving, glass cases, paper",
		"lighting": "Hard reading-lamp pools in darkness",
		"vfx": "Drifting pages, red ink seams",
	},
}

## Global identity: one set for every screen.
const GLOBAL := {
	"name": "null-mythology",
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
