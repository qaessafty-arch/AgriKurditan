class_name HomesteadRules
extends RefCounted
## The rules of the player's own land (F71): what can be built there and what
## it takes, where it fits, how crops grow and what animals give. Numbers in,
## numbers out; nothing here knows the scene. On the land everything is worked
## for or bartered; money is the market's (Purse).

const AT := Vector2(-950.0, 750.0)      ## level, dry ground above Pasture Hamlet, found by a probe
const RADIUS := 88.0
const MOST := 140                       ## things on the land at once
const ROAD := 5.0                       ## m from a road's middle that stay free
const FLOCK := 6                        ## animals one fold holds

## What the player has: good -> [its name, what is there on the first day].
const GOODS := {
	"wood": ["Wood", 24], "stone": ["Stone", 30], "wheat": ["Wheat", 6], "greens": ["Greens", 4],
	"wool": ["Wool", 0], "milk": ["Milk", 0], "fish": ["Fish", 0],
}
const MOST_GOODS := 999

## name, what it is for, cost, footprint (x along the front, y deep), how much
## fall its ground may have, and how many turns of work it takes.
const BUILDS := {
	"house": {"name": "Stone house", "about": "One room and a hearth. Sleep and cook here.", "cost": {"wood": 24, "stone": 36}, "size": Vector2(6.4, 5.4), "fall": 1.95, "work": 3},
	"clay_house": {"name": "Clay house", "about": "Plastered walls: clay and straw over stone.", "cost": {"wood": 24, "stone": 24, "wheat": 8}, "size": Vector2(6.8, 5.6), "fall": 1.95, "work": 3},
	"family_house": {"name": "Two-room house", "about": "A room to live in and a room for guests.", "cost": {"wood": 40, "stone": 60, "wool": 4}, "size": Vector2(8.2, 6.6), "fall": 1.95, "work": 4},
	"yard_house": {"name": "House with a courtyard", "about": "A walled yard in front, with a gate.", "cost": {"wood": 44, "stone": 84, "wool": 6}, "size": Vector2(8.0, 6.4), "fall": 1.95, "work": 4},
	"stable": {"name": "Stable", "about": "A roof for horses. Your horse rests here and is whole again.", "cost": {"wood": 36, "stone": 16}, "size": Vector2(8.0, 4.6), "fall": 1.6, "work": 3},
	"fold": {"name": "Fold", "about": "A fenced yard for up to six sheep and goats.", "cost": {"wood": 20}, "size": Vector2(11.0, 9.0), "fall": 3.6, "work": 2},
	"well": {"name": "Well", "about": "Water for the fields: watered crops grow twice as fast.", "cost": {"wood": 8, "stone": 22}, "size": Vector2(2.6, 2.6), "fall": 1.1, "work": 2},
	"field": {"name": "Field", "about": "Turned earth for wheat or greens.", "cost": {"wood": 4}, "size": Vector2(10.0, 7.0), "fall": 3.2, "work": 1},
	"arbour": {"name": "Shade", "about": "A cloth on poles, rugs and cushions under it.", "cost": {"wood": 10, "wool": 2}, "size": Vector2(5.4, 4.4), "fall": 1.5, "work": 1},
	"wall": {"name": "Dry-stone wall", "about": "Four metres of wall.", "cost": {"stone": 8}, "size": Vector2(4.0, 0.7), "fall": 1.8, "work": 1},
	"gate": {"name": "Gate", "about": "Two stone posts and a wooden gate that opens.", "cost": {"wood": 6, "stone": 6}, "size": Vector2(4.0, 0.7), "fall": 1.3, "work": 1},
	"fence": {"name": "Woven fence", "about": "Four metres of woven withies.", "cost": {"wood": 5}, "size": Vector2(4.0, 0.4), "fall": 1.8, "work": 1},
	"path": {"name": "Stone path", "about": "Three metres of flat stones.", "cost": {"stone": 4}, "size": Vector2(1.5, 3.0), "fall": 1.8, "work": 1},
	"lamp": {"name": "Lamp post", "about": "An oil lamp that burns at night.", "cost": {"wood": 4}, "size": Vector2(0.6, 0.6), "fall": 0.8, "work": 1},
	"fire": {"name": "Hearth", "about": "A fire in a ring of stones. Cook on it.", "cost": {"wood": 6, "stone": 6}, "size": Vector2(2.0, 2.0), "fall": 0.8, "work": 1},
	"bench": {"name": "Bench", "about": "A seat with a view.", "cost": {"wood": 5}, "size": Vector2(1.9, 0.9), "fall": 0.7, "work": 1},
	"table": {"name": "Table", "about": "A table and stools, with tea on it.", "cost": {"wood": 8}, "size": Vector2(2.4, 1.8), "fall": 0.7, "work": 1},
	"woodpile": {"name": "Woodpile", "about": "Split logs under a lid of boards.", "cost": {"wood": 10}, "size": Vector2(2.6, 0.9), "fall": 0.7, "work": 1},
}
const ORDER := ["house", "clay_house", "family_house", "yard_house", "stable", "fold", "well", "field", "wall", "gate", "fence", "path", "arbour", "fire", "table", "bench", "lamp", "woodpile"]
## Laid piece after piece, each from the end of the last (snap).
const LINES := ["wall", "gate", "fence"]
const LAID := ["wall", "gate", "fence", "path"]
const JOIN := 1.5                       ## m: ends this near each other come together
const BEND := PI / 12.0                 ## pieces meet at these angles
const SQUARE := 0.3                     ## rad: a building this near to square with its neighbour stands square
const BESIDE := 16.0                    ## m: how far that neighbour may be
const NEAR: Array[float] = [0.8, 1.6, 2.6, 4.0]   ## m a thing steps aside to fit
const HOUSES := ["house", "clay_house", "family_house", "yard_house"]

## crop -> its name, hours to ripen when watered, what it gives.
const CROPS := {"wheat": {"name": "Wheat", "hours": 36.0, "gives": 14}, "greens": {"name": "Greens", "hours": 20.0, "gives": 10}}
const SEED := 2                         ## of the crop itself, for one field
const WATERED := 24.0                   ## hours the ground stays wet
const DRY := 0.5                        ## how fast it grows on dry ground

## animal -> its price in the pasture's barter, and what it gives a day.
const STOCK := {"sheep": {"name": "Sheep", "price": {"wheat": 8}, "gives": "wool"}, "goat": {"name": "Goat", "price": {"wheat": 6}, "gives": "milk"}}
## What the hamlet takes and gives for it.
const RAISE := 3                       ## days out on the grass before a young one is born
const TRADES := [[{"greens": 4}, {"wood": 12}], [{"wheat": 5}, {"stone": 18}], [{"milk": 2}, {"wheat": 5}], [{"wool": 2}, {"wood": 14, "stone": 10}], [{"stone": 10}, {"wheat": 2}],
	[{"fish": 2}, {"wheat": 5}], [{"fish": 4}, {"wood": 16, "stone": 8}]]
const MEAL := {"wheat": 2, "greens": 1}


static func first_goods() -> Dictionary:
	var out := {}
	for g: String in GOODS:
		out[g] = int(GOODS[g][1])
	return out


static func affords(goods: Dictionary, cost: Dictionary) -> bool:
	for g: String in cost:
		if int(goods.get(g, 0)) < int(cost[g]):
			return false
	return true


static func pay(goods: Dictionary, cost: Dictionary) -> void:
	for g: String in cost:
		goods[g] = maxi(0, int(goods.get(g, 0)) - int(cost[g]))


static func gain(goods: Dictionary, more: Dictionary) -> void:
	for g: String in more:
		goods[g] = clampi(int(goods.get(g, 0)) + int(more[g]), 0, MOST_GOODS)


## What one turn of work takes, the `turn`th of a build (from 0): an even
## share, and in the last one what is left.
static func share(kind: String, turn: int) -> Dictionary:
	var out := {}
	var b: Dictionary = BUILDS[kind]
	var n := int(b.work)
	for g: String in b.cost:
		var all := int(b.cost[g])
		var each := ceili(float(all) / n)
		var due := clampi(all - each * turn, 0, each)
		if due > 0:
			out[g] = due
	return out


## Half of what went into it, when it is taken down.
static func back(kind: String, done: int) -> Dictionary:
	var out := {}
	for t in mini(done, int(BUILDS[kind].work)):
		gain(out, share(kind, t))
	for g: String in out:
		out[g] = int(out[g]) / 2
	return out


## "2 wood, 8 stone" in the player's language.
static func words(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for g: String in GOODS:
		if int(cost.get(g, 0)) > 0:
			parts.append("%d %s" % [int(cost[g]), Lang.words(str(GOODS[g][0]))])
	return ", ".join(parts)


# --- where it fits ---------------------------------------------------------------

static func corners(kind: String, at: Vector2, turn: float, grow := 0.0) -> PackedVector2Array:
	var h: Vector2 = (BUILDS[kind].size as Vector2) * 0.5 + Vector2.ONE * grow
	var side := Vector2(cos(turn), -sin(turn))
	var out := Vector2(sin(turn), cos(turn))
	# a courtyard reaches out in front of its house
	var front := h.y + (4.6 if kind == "yard_house" else 0.0)
	return PackedVector2Array([at - side * h.x - out * h.y, at + side * h.x - out * h.y, at + side * h.x + out * front, at - side * h.x + out * front])


## Whether two footprints touch (each a convex four-sided shape).
static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for shape: PackedVector2Array in [a, b]:
		for i in 4:
			var axis := (shape[(i + 1) % 4] - shape[i]).orthogonal()
			var lo := [INF, INF]
			var hi := [-INF, -INF]
			for k in 2:
				for p: Vector2 in [a, b][k]:
					var d := axis.dot(p)
					lo[k] = minf(lo[k], d)
					hi[k] = maxf(hi[k], d)
			if hi[0] <= lo[1] or hi[1] <= lo[0]:
				return false
	return true


## "" when `kind` may stand at `at` turned `turn` among `things`
## ([{kind, at, turn}]), or the reason it may not. `height` gives the ground,
## `road` how far the nearest road is.
static func refusal(kind: String, at: Vector2, turn: float, things: Array, height: Callable, road := Callable()) -> String:
	if things.size() >= MOST:
		return "There is no room left on your land"
	var shape := corners(kind, at, turn)
	var lo := INF
	var hi := -INF
	for p in shape + PackedVector2Array([at]):
		if p.distance_to(AT) > RADIUS:
			return "Off your land"
		var h: float = height.call(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		if road.is_valid() and float(road.call(p.x, p.y)) < ROAD:
			return "The road runs here"
	var wide := corners(kind, at, turn, 0.0 if kind in LAID or kind in ["lamp", "woodpile", "bench"] else 0.7)
	for t: Dictionary in things:
		if _joins(kind, at, t):
			continue
		if overlap(wide, corners(t.kind, t.at, t.turn)):
			return "Too close to the %s" % str(BUILDS[t.kind].name).to_lower()
	if hi - lo > float(BUILDS[kind].fall):
		return "The ground is too steep"
	return ""


## The nearest way `kind` fits about `at`: a step aside, or a turn with it.
## {at, turn, why}; `why` is "" when it fits, else why it does not at `at`.
static func settle(kind: String, at: Vector2, turn: float, things: Array, height: Callable, road := Callable()) -> Dictionary:
	var out := {"at": at, "turn": turn, "why": refusal(kind, at, turn, things, height, road)}
	if out.why == "" or kind in LAID:
		return out
	for r in NEAR:
		for i in 8:
			var p := at + Vector2.from_angle(i * TAU / 8.0) * r
			if refusal(kind, p, turn, things, height, road) == "":
				return {"at": p, "turn": turn, "why": ""}
	return out


## Whether a laid piece may touch this one: ends and corners of walls meet, a
## path runs on and goes through a gate. Never one on top of another.
static func _joins(kind: String, at: Vector2, t: Dictionary) -> bool:
	var other := str(t.kind)
	if (kind == "path" and other == "gate") or (kind == "gate" and other == "path"):
		return true
	var alike: bool = (kind in LINES and other in LINES) or (kind == "path" and other == "path")
	return alike and at.distance_to(t.at) > (1.9 if kind in LINES else 1.4)


## The two ends of a laid piece.
static func ends(kind: String, at: Vector2, turn: float) -> PackedVector2Array:
	var size: Vector2 = BUILDS[kind].size
	var along := Vector2(sin(turn), cos(turn)) * size.y * 0.5 if kind == "path" else Vector2(cos(turn), -sin(turn)) * size.x * 0.5
	return PackedVector2Array([at - along, at + along])


## Where `kind` comes to stand when the player holds it about here: a laid
## piece with its end at the nearest free end of another, a building square
## with the one beside it. {at, turn, joined}
static func snap(kind: String, at: Vector2, turn: float, things: Array) -> Dictionary:
	var out := {"at": at, "turn": turn, "joined": false}
	if kind in LAID:
		var family: Array = LINES if kind in LINES else ["path"]
		var least := JOIN
		for t: Dictionary in things:
			if not t.kind in family:
				continue
			var theirs := ends(t.kind, t.at, t.turn)
			var bent := wrapf(float(t.turn) + snappedf(wrapf(turn - float(t.turn), -PI, PI), BEND), -PI, PI)
			var mine := ends(kind, at, bent)
			for a in theirs:
				for b in mine:
					var d := a.distance_to(b)
					if d < least and (at + a - b).distance_to(t.at) > 1.9:
						least = d
						out = {"at": at + a - b, "turn": bent, "joined": true}
		return out
	var near := BESIDE
	for t: Dictionary in things:
		if t.kind in ["lamp", "bench", "table", "fire", "path"]:
			continue
		var d := at.distance_to(t.at)
		if d < near:
			var off := wrapf(turn - float(t.turn), -PI, PI)
			var square := snappedf(off, PI * 0.5)
			if absf(wrapf(off - square, -PI, PI)) < SQUARE:
				near = d
				out = {"at": at, "turn": wrapf(float(t.turn) + square, -PI, PI), "joined": true}
	return out


# --- the fields --------------------------------------------------------------------

## A field on from `hours` ago: {crop, grown (hours), wet (hours left)}.
## Nothing grows in winter; dry ground grows at half the pace.
static func grow(f: Dictionary, hours: float, winter: bool, rain := false) -> void:
	if hours <= 0.0:
		return
	if rain:
		f.wet = maxf(float(f.wet), hours)
	var wet := minf(hours, float(f.wet))
	f.wet = maxf(0.0, float(f.wet) - hours)
	if str(f.crop) != "" and not winter:
		f.grown = minf(float(f.grown) + wet + (hours - wet) * DRY, float(CROPS[f.crop].hours))


## How far a field is, 0..1.
static func ripeness(f: Dictionary) -> float:
	return 0.0 if str(f.crop) == "" else clampf(float(f.grown) / float(CROPS[f.crop].hours), 0.0, 1.0)


static func ripe(f: Dictionary) -> bool:
	return ripeness(f) >= 1.0


# --- the animals ---------------------------------------------------------------------

## What tending `stock` ({sheep: n, goat: n}) takes and gives, once a day.
static func fodder(stock: Dictionary) -> Dictionary:
	var n := int(stock.get("sheep", 0)) + int(stock.get("goat", 0))
	return {"greens": ceili(n / 3.0)} if n > 0 else {}


## After a day on fresh grass they give twice as much.
static func tended(stock: Dictionary, grazed := false) -> Dictionary:
	var out := {}
	for s: String in STOCK:
		if int(stock.get(s, 0)) > 0:
			out[STOCK[s].gives] = int(stock[s]) * (2 if grazed else 1)
	return out


## Which kind has a young one now: there are two of it, room in the folds, and
## they have grazed RAISE days. "" when none has.
static func young(stock: Dictionary, days: int, room: int) -> String:
	if days < RAISE or int(stock.get("sheep", 0)) + int(stock.get("goat", 0)) >= room:
		return ""
	for s: String in ["goat", "sheep"]:
		if int(stock.get(s, 0)) >= 2 and int(stock[s]) <= int(stock.get("sheep" if s == "goat" else "goat", 0)):
			return s
	for s: String in ["goat", "sheep"]:
		if int(stock.get(s, 0)) >= 2:
			return s
	return ""


# --- the save -------------------------------------------------------------------------

static func empty() -> Dictionary:
	return {"claimed": false, "goods": first_goods(), "things": [], "stock": {"sheep": 0, "goat": 0}, "tended": 0, "clock": -1.0, "grazed": 0, "days": 0}


## Checks the raw field of a save: clean, a fresh land when it is not there,
## or null when it is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = v
	var out := empty()
	if d.is_empty():
		return out
	if typeof(d.get("claimed")) != TYPE_BOOL or typeof(d.get("goods")) != TYPE_DICTIONARY or typeof(d.get("things")) != TYPE_ARRAY \
			or typeof(d.get("stock")) != TYPE_DICTIONARY or not _num(d.get("tended"), 0, 1000000) or not _num(d.get("clock"), -1.0, 24000024.0) \
			or not _num(d.get("grazed", 0), 0, 1000000) or not _num(d.get("days", 0), 0, RAISE):
		return null
	out.grazed = int(d.get("grazed", 0))       # a save from before there was grazing has neither
	out.days = int(d.get("days", 0))
	out.claimed = d.claimed
	out.tended = int(d.tended)
	out.clock = float(d.clock)
	for g: Variant in d.goods:
		if typeof(g) != TYPE_STRING or not GOODS.has(g) or not _num(d.goods[g], 0, MOST_GOODS):
			return null
		out.goods[g] = int(d.goods[g])
	if (d.things as Array).size() > MOST:
		return null
	for t: Variant in d.things:
		var clean: Variant = _thing(t)
		if clean == null:
			return null
		out.things.append(clean)
	var room: int = (out.things as Array).filter(func(t: Dictionary) -> bool: return t.kind == "fold" and t.done >= int(BUILDS.fold.work)).size() * FLOCK
	for s: Variant in d.stock:
		if typeof(s) != TYPE_STRING or not STOCK.has(s) or not _num(d.stock[s], 0, MOST * FLOCK):
			return null
		out.stock[s] = int(d.stock[s])
	if int(out.stock.sheep) + int(out.stock.goat) > room:
		return null
	return out


static func _thing(t: Variant) -> Variant:
	if typeof(t) != TYPE_DICTIONARY or typeof(t.get("kind")) != TYPE_STRING or not BUILDS.has(t.kind):
		return null
	if not _num(t.get("x"), AT.x - RADIUS, AT.x + RADIUS) or not _num(t.get("z"), AT.y - RADIUS, AT.y + RADIUS) \
			or not _num(t.get("turn"), -7.0, 7.0) or not _num(t.get("done"), 0, int(BUILDS[t.kind].work)) or not _num(t.get("seed"), 0, 1 << 30):
		return null
	var out := {"kind": str(t.kind), "at": Vector2(float(t.x), float(t.z)), "turn": float(t.turn), "done": int(t.done), "seed": int(t.seed)}
	if t.kind == "field":
		var crop: Variant = t.get("crop", "")
		if typeof(crop) != TYPE_STRING or (crop != "" and not CROPS.has(crop)) or not _num(t.get("grown", 0.0), 0.0, 1000.0) or not _num(t.get("wet", 0.0), 0.0, 1000.0):
			return null
		out.merge({"crop": crop, "grown": float(t.get("grown", 0.0)), "wet": float(t.get("wet", 0.0))})
	return out


## A thing as the save writes it.
static func written(t: Dictionary) -> Dictionary:
	var out := {"kind": t.kind, "x": t.at.x, "z": t.at.y, "turn": t.turn, "done": t.done, "seed": t.seed}
	if t.kind == "field":
		out.merge({"crop": t.crop, "grown": t.grown, "wet": t.wet})
	return out


static func _num(v: Variant, lo: float, hi: float) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and float(v) >= lo and float(v) <= hi
