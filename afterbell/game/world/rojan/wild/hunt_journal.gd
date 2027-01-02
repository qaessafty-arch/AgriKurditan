class_name HuntJournal
extends RefCounted
## What the hunter has learned (docs/HUNTING.md): how well they read tracks,
## what they know of each species, the places they found, and the lodge's
## tasks. It grows by reading signs, following them and watching, never by
## killing. Kept in Rojan's save ("hunt.journal"); nothing here decides what
## is true of an animal: that is WildKinds.

signal learned(line: String)
signal changed

const LEVELS := [0, 12, 40, 100]
const TITLES := ["Beginner", "Tracker", "Skilled tracker", "Master tracker"]
const DOINGS := ["feed", "drink", "rest", "watch", "run", "warn", "hunt"]
const KNOWN := ["Not met yet", "Seen", "Known", "Well known"]
const PLACE_KINDS := ["water", "bed", "den"]
const MOST_PLACES := 60
const MOST := 1000000.0
## The lodge's tasks: what has to have happened, and what it is worth.
const TASKS := {
	"first": {"name": "Read the ground", "text": "Read ten signs in the tracking view.", "pay": 20, "what": "signs", "need": 10},
	"trail": {"name": "To the end of the trail", "text": "Follow tracks until you see the animal that made them.", "pay": 30, "what": "found", "need": 1},
	"drink": {"name": "At the water", "text": "Watch an animal drink without frightening it.", "pay": 35, "what": "drink", "need": 1},
	"goats": {"name": "High ground", "text": "Watch wild goats for half a minute.", "pay": 40, "what": "billy+nanny", "need": 30},
	"sheep": {"name": "The flock on the ridge", "text": "Watch mountain sheep for half a minute.", "pay": 40, "what": "ram", "need": 30},
	"boar": {"name": "Who digs the fields?", "text": "Find where wild boar have been digging.", "pay": 30, "what": "dug", "need": 1},
	"night": {"name": "After dark", "text": "Watch a fox.", "pay": 40, "what": "fox", "need": 10},
	"bear": {"name": "Let it be", "text": "Watch a bear for twenty seconds and walk away unharmed.", "pay": 60, "what": "bear", "need": 20},
	"wolves": {"name": "The pack", "text": "See wolves hunt or feed.", "pay": 60, "what": "hunt", "need": 1},
	"book": {"name": "A full book", "text": "Know six species well.", "pay": 120, "what": "well_known", "need": 6},
}

var xp := 0.0
var species := {}               ## species -> {signs, watched, did: [..]}
var places: Array = []          ## {kind, species, x, y}
var counts := {}                ## signs, found, dug, followed (metres), clean (one-shot kills), lost
var paid: Array = []            ## tasks handed in


func skill() -> int:
	var n := 0
	for i in LEVELS.size():
		if xp >= LEVELS[i]:
			n = i
	return n


func title() -> String:
	return TITLES[skill()]


## How far to the next title, 0..1.
func progress() -> float:
	var i := skill()
	return 1.0 if i == LEVELS.size() - 1 else (xp - LEVELS[i]) / float(LEVELS[i + 1] - LEVELS[i])


func of(sp: String) -> Dictionary:
	if not species.has(sp):
		species[sp] = {"signs": 0, "watched": 0.0, "did": []}
	return species[sp]


## 0 not met, 1 seen, 2 known, 3 well known.
func level(sp: String) -> int:
	if not species.has(sp):
		return 0
	var s: Dictionary = species[sp]
	var did: int = s.did.size()
	if did >= 4 and float(s.watched) >= 40.0 and int(s.signs) >= 5:
		return 3
	if did >= 2 and (float(s.watched) >= 12.0 or int(s.signs) >= 5):
		return 2
	return 1 if did > 0 or float(s.watched) > 0.0 or int(s.signs) >= 3 else 0


## What is known of it, line by line; more with each level.
func lines(sp: String) -> Array[String]:
	var d := WildKinds.of(sp)
	var n := level(sp)
	var out: Array[String] = []
	if n >= 1:
		out.append({"wood": "Keeps to the woods", "rock": "Keeps to the high rocks", "open": "Lives in the open land"}[d.home])
	if n >= 2:
		out.append(WildKinds.when(sp))
		out.append("Sees far" if float(d.sight) >= 120.0 else ("Sees badly" if float(d.sight) < 50.0 else "Sees well"))
		out.append("Smells you from far off" if float(d.nose) >= 1.3 else "Smells you when the wind is behind you")
	if n >= 3:
		if d.has("guard"):
			out.append("Warns before it charges. Step back and it lets you go")
		if d.has("hunts"):
			out.append("Hunts when it is hungry, and hides before it runs")
		elif d.get("hides", false):
			out.append("Runs out of breath soon, then lies low")
		else:
			out.append("Runs with its herd and tires late")
	return out


func _earn(points: float, line := "") -> void:
	var was := skill()
	xp = minf(xp + points, MOST)
	if line != "":
		learned.emit(line)
	if skill() > was:
		learned.emit("You are now a %s" % title().to_lower())
	changed.emit()


func _count(what: String, by := 1.0) -> void:
	counts[what] = minf(float(counts.get(what, 0.0)) + by, MOST)


## A sign was read for the first time.
func read_sign(sp: String, kind: String) -> void:
	var was := level(sp)
	of(sp).signs = mini(int(of(sp).signs) + 1, 99999)
	_count("signs")
	if kind == "dug":
		_count("dug")
	_earn(1.0, _rise(sp, was))


## The animal at the end of the signs was found.
func found(sp: String, metres: float) -> void:
	_count("found")
	_count("followed", metres)
	_earn(6.0, "You followed the trail to its end")


## An animal was watched, unaware, for `secs`.
func watched(sp: String, secs: float, doing: String) -> void:
	var was := level(sp)
	var s := of(sp)
	s.watched = minf(float(s.watched) + secs, MOST)
	var new: bool = doing in DOINGS and not doing in s.did
	if new:
		s.did.append(doing)
		_count(doing)
	var line := _rise(sp, was)
	if new or line != "":
		_earn(2.0 if new else 0.0, line)


func _rise(sp: String, was: int) -> String:
	var now := level(sp)
	return "%s: %s" % [WildKinds.of(sp).name, KNOWN[now].to_lower()] if now > was else ""


func shot(one: bool) -> void:
	_count("clean" if one else "wounded")
	changed.emit()


## Remembers a place wild animals use. False when it is known already.
func place(kind: String, sp: String, at: Vector2) -> bool:
	if not kind in PLACE_KINDS or places.size() >= MOST_PLACES:
		return false
	for p: Dictionary in places:
		if p.kind == kind and Vector2(p.x, p.y).distance_to(at) < 60.0:
			return false
	places.append({"kind": kind, "species": sp, "x": at.x, "y": at.y})
	_earn(3.0, {"water": "You found where they drink", "bed": "You found where they lie", "den": "You found a den"}[kind])
	return true


# --- the lodge's tasks --------------------------------------------------------

func done(id: String) -> float:
	var t: Dictionary = TASKS[id]
	var have := 0.0
	match str(t.what):
		"well_known":
			have = WildKinds.ALL.keys().filter(func(k: String) -> bool: return level(k) == 3).size()
		"signs", "found", "drink", "dug", "hunt":
			have = float(counts.get(t.what, 0.0))
		_:
			for sp in str(t.what).split("+"):
				have += float(species[sp].watched) if species.has(sp) else 0.0
	return clampf(have / float(t.need), 0.0, 1.0)


## Hands in what is finished; the coins it is worth.
func settle() -> int:
	var pay := 0
	for id: String in TASKS:
		if not id in paid and done(id) >= 1.0:
			paid.append(id)
			pay += int(TASKS[id].pay)
	if pay > 0:
		changed.emit()
	return pay


# --- the save -----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"xp": xp, "species": species.duplicate(true), "places": places.duplicate(true), "counts": counts.duplicate(), "paid": paid.duplicate()}


func from_dict(d: Dictionary) -> void:
	xp = d.xp
	species = (d.species as Dictionary).duplicate(true)
	places = (d.places as Array).duplicate(true)
	counts = (d.counts as Dictionary).duplicate()
	paid = (d.paid as Array).duplicate()
	changed.emit()


## Checks raw JSON; {} in gives an empty journal, null when a field is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = v
	var out := {"xp": 0.0, "species": {}, "places": [], "counts": {}, "paid": []}
	if not RojanSave._num(d.get("xp", 0.0), 0.0, MOST):
		return null
	out.xp = float(d.get("xp", 0.0))
	var sp: Variant = d.get("species", {})
	var pl: Variant = d.get("places", [])
	var co: Variant = d.get("counts", {})
	var pa: Variant = d.get("paid", [])
	if typeof(sp) != TYPE_DICTIONARY or typeof(pl) != TYPE_ARRAY or typeof(co) != TYPE_DICTIONARY or typeof(pa) != TYPE_ARRAY \
			or pl.size() > MOST_PLACES or co.size() > 40 or pa.size() > TASKS.size():
		return null
	for k: Variant in sp:
		var s: Variant = sp[k]
		if typeof(k) != TYPE_STRING or not WildKinds.ALL.has(k) or typeof(s) != TYPE_DICTIONARY or not RojanSave._num(s.get("signs"), 0, 99999) \
				or not RojanSave._num(s.get("watched"), 0.0, MOST) or typeof(s.get("did")) != TYPE_ARRAY or s.did.size() > DOINGS.size():
			return null
		for w: Variant in s.did:
			if not w in DOINGS:
				return null
		out.species[k] = {"signs": int(s.signs), "watched": float(s.watched), "did": (s.did as Array).duplicate()}
	for p: Variant in pl:
		if typeof(p) != TYPE_DICTIONARY or not p.get("kind") in PLACE_KINDS or not WildKinds.ALL.has(p.get("species")) \
				or not RojanSave._num(p.get("x"), -RojanTerrain.HALF, RojanTerrain.HALF) or not RojanSave._num(p.get("y"), -RojanTerrain.HALF, RojanTerrain.HALF):
			return null
		out.places.append({"kind": p.kind, "species": p.species, "x": float(p.x), "y": float(p.y)})
	for k: Variant in co:
		if typeof(k) != TYPE_STRING or k.length() > 20 or not RojanSave._num(co[k], 0.0, MOST):
			return null
		out.counts[k] = float(co[k])
	for id: Variant in pa:
		if typeof(id) != TYPE_STRING or not TASKS.has(id) or id in out.paid:
			return null
		out.paid.append(id)
	return out
