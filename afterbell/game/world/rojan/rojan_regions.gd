class_name RojanRegions
extends RefCounted
## Whose tradition each civilian place on the Rojan map draws on. Rojan is
## invented and holds no real town, but its people come from all four parts
## of Kurdistan, and their ways are kept apart: each place takes its houses,
## roofs, trees, rugs and clothes from one tradition, never a mixture.
##
## What a source supports and what was filled in, and still needs someone who
## knows it, is told apart in docs/CULTURE_SOURCES.md. Only data here; RojanSettlements, RojanVillage
## and RojanFolk read it.

const PARTS := {
	"south": "Southern Kurdistan",
	"north": "Northern Kurdistan",
	"east": "Eastern Kurdistan",
	"west": "Western Kurdistan",
}

## stone   share of houses in bare stone, the rest in clay render
## wall    what the stone is tinted by; clay: what the render is (the clay's
##         photo is a strong yellow, so a neutral wall needs more blue)
## upper   chance of a room on the roof; stair: of an outside stair
## parapet height of the wall round the roof; 0 leaves the earth roof's edge
## window  size of the window openings, 1 the usual
## yards   true: a walled yard wherever the ground is level enough
## fruit   what the orchards hold
## rug     the floor rug's colours [field, border, line, accent]
const PLACES := {
	"old_village": {"part": "south", "after": "the mountain villages round Soran", "speech": "Sorani", "dress": "villager"},
	"west_terrace": {"part": "south", "after": "the stone hill towns of Badinan, such as Akre", "speech": "Kurmanji (Badini)",
		"dress": "villager_badinan", "stone": 1.0, "wall": Color(1.2, 1.14, 1.04), "clay": Color(0.96, 0.98, 1.12), "upper": 0.5, "stair": 0.8, "parapet": 0.24,
		"window": 1.0, "yards": false, "fruit": "pear",
		"rug": [Color(0.5, 0.13, 0.1), Color(0.13, 0.13, 0.16), Color(0.8, 0.72, 0.56), Color(0.56, 0.36, 0.14)]},
	"mill_hamlet": {"part": "south", "after": "the courtyard houses of the Erbil plain", "speech": "Sorani",
		"dress": "villager", "stone": 0.0, "wall": Color(1.0, 0.98, 0.95), "clay": Color(0.94, 1.0, 1.24), "upper": 0.15, "stair": 0.5, "parapet": 0.55,
		"window": 0.9, "yards": true, "fruit": "pear",
		"rug": [Color(0.42, 0.14, 0.1), Color(0.2, 0.2, 0.3), Color(0.76, 0.67, 0.5), Color(0.6, 0.44, 0.18)]},
	"spring_hamlet": {"part": "north", "after": "the tall stone houses of Hakkari", "speech": "Kurmanji",
		"dress": "villager_north", "stone": 1.0, "wall": Color(0.98, 0.97, 0.95), "clay": Color(0.92, 0.95, 1.1), "upper": 1.0, "stair": 0.35, "parapet": 0.0,
		"window": 0.8, "yards": false, "fruit": "walnut",
		"rug": [Color(0.18, 0.2, 0.3), Color(0.44, 0.12, 0.1), Color(0.78, 0.72, 0.6), Color(0.6, 0.3, 0.12)]},
	"north_hamlet": {"part": "north", "after": "the black basalt courtyards of Amed", "speech": "Kurmanji",
		"dress": "villager_north", "stone": 1.0, "wall": Color(0.42, 0.44, 0.49), "clay": Color(0.8, 0.84, 1.0), "upper": 0.3, "stair": 0.3, "parapet": 0.4,
		"window": 1.0, "yards": true, "fruit": "pear",
		"rug": [Color(0.36, 0.1, 0.09), Color(0.1, 0.1, 0.13), Color(0.74, 0.68, 0.56), Color(0.5, 0.36, 0.14)]},
	"south_hamlet": {"part": "east", "after": "the thick-walled villages of Mukriyan", "speech": "Sorani (Mukriyani)",
		"dress": "villager_east", "stone": 0.0, "wall": Color(1.0, 0.98, 0.94), "clay": Color(1.17, 1.22, 1.38), "upper": 0.1, "stair": 0.35, "parapet": 0.12,
		"window": 0.68, "yards": false, "fruit": "pear",
		"rug": [Color(0.14, 0.17, 0.27), Color(0.48, 0.15, 0.11), Color(0.8, 0.74, 0.6), Color(0.3, 0.4, 0.34)]},
	"lodge_hamlet": {"part": "east", "after": "the dry-stone villages of Hawraman", "speech": "Hawrami",
		"dress": "villager_east", "stone": 1.0, "wall": Color(0.86, 0.83, 0.78), "clay": Color(0.9, 0.93, 1.08), "upper": 0.55, "stair": 0.9, "parapet": 0.0,
		"window": 0.85, "yards": false, "fruit": "walnut",
		"rug": [Color(0.5, 0.16, 0.12), Color(0.16, 0.24, 0.24), Color(0.8, 0.72, 0.55), Color(0.2, 0.22, 0.32)]},
	"pasture_hamlet": {"part": "west", "after": "the olive country of Afrin", "speech": "Kurmanji",
		"dress": "villager_west", "stone": 0.7, "wall": Color(1.35, 1.32, 1.3), "clay": Color(1.34, 1.44, 1.78), "upper": 0.2, "stair": 0.6, "parapet": 0.3,
		"window": 1.0, "yards": true, "fruit": "olive",
		"rug": [Color(0.44, 0.2, 0.12), Color(0.24, 0.28, 0.18), Color(0.8, 0.72, 0.54), Color(0.62, 0.46, 0.2)]},
	"riverside_hamlet": {"part": "west", "after": "the mud-brick villages of the plain round Kobani", "speech": "Kurmanji",
		"dress": "villager_west", "stone": 0.0, "wall": Color(1.0, 0.95, 0.88), "clay": Color(0.8, 0.8, 0.93), "upper": 0.0, "stair": 0.2, "parapet": 0.0,
		"window": 0.75, "yards": true, "fruit": "pear",
		"rug": [Color(0.55, 0.2, 0.12), Color(0.2, 0.18, 0.2), Color(0.82, 0.74, 0.56), Color(0.26, 0.34, 0.3)]},
	# beyond the old mountains (F113): each keeps to a tradition already here
	"long_valley_hamlet": {"part": "west", "after": "the villages of the western plain, as at Riverside Hamlet", "speech": "Kurmanji",
		"dress": "villager_west", "stone": 0.3, "wall": Color(1.12, 1.08, 1.0), "clay": Color(1.0, 1.02, 1.2), "upper": 0.1, "stair": 0.3, "parapet": 0.2,
		"window": 0.85, "yards": true, "fruit": "pear",
		"rug": [Color(0.5, 0.18, 0.12), Color(0.22, 0.2, 0.24), Color(0.8, 0.73, 0.56), Color(0.34, 0.38, 0.28)]},
	"far_hills_hamlet": {"part": "east", "after": "the thick-walled hill villages, as at South Hamlet", "speech": "Sorani (Mukriyani)",
		"dress": "villager_east", "stone": 0.5, "wall": Color(0.98, 0.94, 0.88), "clay": Color(1.05, 1.08, 1.24), "upper": 0.3, "stair": 0.6, "parapet": 0.1,
		"window": 0.75, "yards": false, "fruit": "walnut",
		"rug": [Color(0.2, 0.18, 0.26), Color(0.5, 0.16, 0.12), Color(0.8, 0.73, 0.58), Color(0.28, 0.36, 0.32)]},
	"market_town": {"part": "south", "after": "the market towns between the hills and the plain", "speech": "Sorani",
		"dress": "villager", "stone": 0.45, "wall": Color(1.16, 1.1, 1.0), "clay": Color(1.08, 1.12, 1.28), "upper": 0.85, "stair": 0.45, "parapet": 0.5,
		"window": 1.05, "yards": false, "fruit": "pear",
		"rug": [Color(0.48, 0.12, 0.12), Color(0.12, 0.16, 0.28), Color(0.8, 0.72, 0.55), Color(0.62, 0.46, 0.18)]},
	# the settled land (F115): each builds and dresses like a place already
	# here (`like`), so no new tradition is claimed for it
	"valley_town": {"like": "long_valley_hamlet", "clay": Color(1.24, 1.27, 1.46), "wall": Color(1.26, 1.2, 1.1), "upper": 0.8, "stair": 0.45, "yards": false},
	"hills_town": {"like": "far_hills_hamlet", "upper": 0.95, "stair": 0.55, "stone": 0.75},
	"gate_hamlet": {"like": "long_valley_hamlet", "fruit": "pear"},
	"lower_hills_hamlet": {"like": "far_hills_hamlet", "fruit": "walnut"},
	"reed_hamlet": {"like": "mill_hamlet", "fruit": "pear"},
	"poplar_hamlet": {"like": "long_valley_hamlet", "fruit": "pear"},
	"shepherd_hamlet": {"like": "north_hamlet", "fruit": "pear"},
	"threshing_hamlet": {"like": "riverside_hamlet", "fruit": "pear"},
	"pass_hamlet": {"like": "west_terrace", "fruit": "pear"},
	"ford_hamlet": {"like": "spring_hamlet", "fruit": "walnut"},
	"walnut_hamlet": {"like": "far_hills_hamlet", "fruit": "walnut"},
	"ridge_hamlet": {"like": "spring_hamlet", "fruit": "walnut"},
	"bend_hamlet": {"like": "riverside_hamlet", "fruit": "pear"},
	"wheat_village": {"like": "riverside_hamlet", "fruit": "pear"},
	"orchard_village": {"like": "lodge_hamlet", "fruit": "walnut"},
	"meadow_village": {"like": "mill_hamlet", "fruit": "pear"},
	"scarp_village": {"like": "west_terrace", "fruit": "pear"},
}


static func of(id: String) -> Dictionary:
	var p: Dictionary = PLACES.get(id, {})
	return (PLACES[p.like] as Dictionary).merged(p, true) if p.has("like") else p


## Whose tradition `id` follows: itself, or the place it is like.
static func root(id: String) -> String:
	return str((PLACES.get(id, {}) as Dictionary).get("like", id))


## How a place's houses are built, for RojanHouse.build; empty leaves the
## house as it always was (the Old Village, the citadel, the posts).
static func style(id: String) -> Dictionary:
	var p := of(id)
	return p if p.has("stone") else {}


static func dress(id: String) -> String:
	return str(of(id).get("dress", "villager"))


## The place's second line on the screen: which tradition, which speech.
## "Inspired by": the hamlet is invented and is not in any real region.
static func line(id: String) -> String:
	var p := of(id)
	return "" if p.is_empty() else "Inspired by %s  -  %s" % [PARTS[p.part], p.speech]


## The civilian place whose ground `p` is on, or "".
static func at(p: Vector2, margin := 12.0) -> String:
	for id: String in PLACES:
		if p.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + margin:
			return id
	return ""
