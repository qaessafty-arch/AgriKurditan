class_name Continent
extends RefCounted
## The one map: every realm is a land on a single continent, laid out on a
## grid of TILE-metre squares with the Kingdom of Ash at the centre. Each
## realm keeps its own coordinates (its centre at 0,0) and is placed at
## its OFFSET on the continent. Neighbours are joined by land passes: a
## raised neck of land with a road, straight across the shared border, at
## the same height on both sides so the two lands meet.
##
## The land you stand in is fully loaded and the nearest neighbour is
## streamed in as you near its border (RegionStreamer); the rest are drawn
## as far terrain (RegionBuilder._far_lands). The waystones stay, as fast
## travel.

const TILE := 160.0
const HALF := TILE * 0.5
## Height of every pass at the border, so both sides of it match.
const PASS_HEIGHT := 2.6
## Half-width of a pass's flat crown; its shoulders fall to the sea past this.
const PASS_HALF := 8.0
## How far in from the coast a pass starts (it begins on solid land).
const PASS_INLAND := 22.0

## Land -> centre on the continent (X east, Y = Z south; north is -Z).
## Between the Kingdom of Ash and each other realm lie two tiles of
## wilderness (WildLands), so a road north to the Frostmarch crosses the
## Greywood and the Whitepine Reach first.
const OFFSET := {
	"ash": Vector2(0, 0),
	"greywood": Vector2(0, -TILE),
	"whitepine": Vector2(0, -TILE * 2.0),
	"frost": Vector2(0, -TILE * 3.0),
	"hushwood": Vector2(-TILE, 0),
	"fading_fen": Vector2(-TILE * 2.0, 0),
	"echo": Vector2(-TILE * 3.0, 0),
	"oakhills": Vector2(0, TILE),
	"sunheath": Vector2(0, TILE * 2.0),
	"greece": Vector2(0, TILE * 3.0),
}

## One pass per shared border: the two lands and the cross-coordinate of
## its road (X for a north-south border, Z for an east-west one), chosen to
## miss every named area on both sides. Each realm keeps the crossing it
## always had; the roads wander between the wilds.
const PASSES := [
	{"a": "ash", "b": "greywood", "at": 22.0},
	{"a": "greywood", "b": "whitepine", "at": -16.0},
	{"a": "whitepine", "b": "frost", "at": 22.0},
	{"a": "ash", "b": "hushwood", "at": -18.0},
	{"a": "hushwood", "b": "fading_fen", "at": 14.0},
	{"a": "fading_fen", "b": "echo", "at": -18.0},
	{"a": "ash", "b": "oakhills", "at": 46.0},
	{"a": "oakhills", "b": "sunheath", "at": -10.0},
	{"a": "sunheath", "b": "greece", "at": 46.0},
]


static func has(id: String) -> bool:
	return OFFSET.has(id)


static func offset(id: String) -> Vector2:
	return OFFSET.get(id, Vector2.ZERO)


## A realm's id from its data (RegionData entries are unique).
static func id_of(data: Dictionary) -> String:
	for id: String in RegionData.REGIONS:
		if RegionData.REGIONS[id] == data:
			return id
	return WildLands.id_of(data)


## True for a tile of wilderness (no village), false for a realm.
static func is_wild(id: String) -> bool:
	return WildLands.DEFS.has(id)


## Tiles between two lands (0 for neighbours), on the continent grid.
static func tiles_apart(a: String, b: String) -> int:
	var d := (offset(a) - offset(b)) / TILE
	return int(roundf(absf(d.x) + absf(d.y)))


## A point in realm `from`'s coordinates, in realm `to`'s.
static func carry(p: Vector2, from: String, to: String) -> Vector2:
	return p + offset(from) - offset(to)


## Which realm's square holds a continent point ("" for open sea).
static func realm_at(world: Vector2) -> String:
	for id: String in OFFSET:
		var d: Vector2 = world - OFFSET[id]
		if absf(d.x) <= HALF and absf(d.y) <= HALF:
			return id
	return ""


## The realm across the border from a point in `id`'s coordinates, or ""
## while the point is still inside `id`'s own square.
static func across(id: String, p: Vector2) -> String:
	if absf(p.x) <= HALF and absf(p.y) <= HALF:
		return ""
	var other := realm_at(p + offset(id))
	return other if other != id else ""


## The passes of one realm in its own coordinates: the other realm, the
## inland end of the road, the point on the border, and the outward
## direction. `ir` is the realm's island radius.
static func passes_of(id: String, ir: float) -> Array:
	var out: Array = []
	if not has(id):
		return out
	for p: Dictionary in PASSES:
		var other := ""
		if p.a == id:
			other = p.b
		elif p.b == id:
			other = p.a
		else:
			continue
		var dir: Vector2 = (offset(other) - offset(id)).normalized()
		var side := Vector2(-dir.y, dir.x).abs()   # the border's own axis
		var at := side * float(p.at)
		out.append({
			"to": other,
			"from": at + dir * (ir - PASS_INLAND),
			"edge": at + dir * HALF,
			"dir": dir,
		})
	return out


## Every realm's neighbours by pass.
static func neighbours(id: String) -> Array:
	var out: Array = []
	for p: Dictionary in passes_of(id, 0.0):
		out.append(p.to)
	return out
