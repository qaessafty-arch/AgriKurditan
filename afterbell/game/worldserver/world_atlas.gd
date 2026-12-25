class_name WorldAtlas
extends RefCounted
## What the world is made of, as the servers and the map count it:
## world > region > sector > chunk. A region is what one server process
## keeps; a sector (1024 m) is what a map square or an event covers; a chunk
## (256 m) is what RojanChunks streams on a player's device.
##
## Only the Rojan map exists today, so its two halves are the regions: the
## split proves servers and crossings on land that is built, and a new region
## is one more row here once there is land for it
## (docs/claude/WORLD_CLANS_PLAN.md). Data the game does not have yet, such
## as resources, is not listed.

const SECTOR := 1024.0
const CHUNK := 256.0

## rect        world metres: x east, y (z) south
## spawns      place ids (RojanTerrain.PLACES) a new player may begin at
const REGIONS := {
	"rojan_west": {"name": "Rojan, the west", "map": "rojan", "rect": Rect2(-2048, -2048, 2048, 4096),
		"biome": "river valley and hills", "neighbours": ["rojan_east"], "spawns": ["old_village", "west_terrace"]},
	"rojan_east": {"name": "Rojan, the east", "map": "rojan", "rect": Rect2(0, -2048, 2048, 4096),
		"biome": "high mountains", "neighbours": ["rojan_west"], "spawns": ["south_hamlet", "lodge_hamlet"]},
}


## The region holding this point, "" outside the world. On a border it is
## the one to the east or south, so every point has one owner.
static func region_at(p: Vector2, among := REGIONS) -> String:
	for id: String in among:
		if (among[id].rect as Rect2).has_point(p):
			return id
	return ""


static func sector_of(p: Vector2) -> Vector2i:
	return Vector2i((p / SECTOR).floor())


static func chunk_of(p: Vector2) -> Vector2i:
	return Vector2i((p / CHUNK).floor())


## How far a point is outside a region; 0 inside it.
static func beyond(p: Vector2, id: String, among := REGIONS) -> float:
	var r: Rect2 = among[id].rect
	return p.distance_to(p.clamp(r.position, r.end))


## The points of interest in a region: places of the built map.
static func places_in(id: String) -> Array[String]:
	var out: Array[String] = []
	for place: String in RojanTerrain.PLACES:
		if region_at(RojanTerrain.PLACES[place].at) == id:
			out.append(place)
	return out


## What is wrong with an atlas, in words; empty when it holds together.
static func faults(among := REGIONS) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in among:
		var r: Dictionary = among[id]
		var rect: Rect2 = r.rect
		if rect.size.x <= 0.0 or rect.size.y <= 0.0 or fposmod(rect.position.x, CHUNK) != 0.0 or fposmod(rect.position.y, CHUNK) != 0.0 \
				or fposmod(rect.size.x, CHUNK) != 0.0 or fposmod(rect.size.y, CHUNK) != 0.0:
			out.append("%s is not made of whole chunks" % id)
		for other: String in among:
			if other != id and rect.intersects(among[other].rect):
				out.append("%s lies over %s" % [id, other])
		for n: String in r.neighbours:
			if not among.has(n):
				out.append("%s names a neighbour that is not there: %s" % [id, n])
			elif not id in among[n].neighbours:
				out.append("%s does not know its neighbour %s" % [n, id])
			elif not rect.intersects(among[n].rect, true):
				out.append("%s does not touch %s" % [id, n])
		if r.spawns.is_empty():
			out.append("%s has nowhere to begin" % id)
		for s: String in r.spawns:
			if not RojanTerrain.PLACES.has(s) or region_at(RojanTerrain.PLACES[s].at, among) != id:
				out.append("%s begins outside itself: %s" % [id, s])
	return out
