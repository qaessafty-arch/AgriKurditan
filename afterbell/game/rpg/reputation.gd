class_name Reputation
extends RefCounted
## What people think of the commander (concept v4, section 9): five values
## from 0 to 100, each moved only by something the player did, and every move
## kept with its reason so that a debrief and the profile can say why.
##
## Pure rules: RojanCommander turns what happens on the map into deeds here
## and keeps the result in Rojan's save. The numbers are first guesses, to be
## tuned by play, and all of them stand in this one file.

signal changed

const VALUES: Array[String] = ["bravery", "honor", "loyalty", "leadership", "trust"]
const NAMES := {"bravery": "Bravery of the clan", "honor": "Honor", "loyalty": "Loyalty",
	"leadership": "Leadership", "trust": "People's trust"}
const MEANING := {
	"bravery": "How fearsome your people look in a fight",
	"honor": "Whether people believe your word",
	"loyalty": "How likely your people are to stay when things go badly",
	"leadership": "How well you lead, and how many will follow",
	"trust": "Whether villagers help you, warn you and shelter you",
}
const START := {"bravery": 40, "honor": 50, "loyalty": 50, "leadership": 40, "trust": 45}
const MOST := 100
## The reasons kept: enough for a long evening, small enough for a save.
const KEPT := 60
const WHY_LENGTH := 120

## deed -> its reason and what it moves. `%s` takes a name of ours (a place),
## never text from a player or a file.
const DEEDS := {
	"road": {"why": "You opened the road to the Old Village", "moves": {"bravery": 6, "leadership": 4, "trust": 8}},
	"medicine": {"why": "You brought the medicine in time", "moves": {"honor": 4, "trust": 8}},
	"fort": {"why": "You brought the teacher and the driver home", "moves": {"bravery": 8, "loyalty": 4, "trust": 6}},
	"spare": {"why": "You let the two captured fighters go home", "moves": {"honor": 6, "trust": 2, "bravery": -2}},
	"hand_over": {"why": "You handed the two captured fighters over", "moves": {"leadership": 3, "loyalty": 4, "honor": -1}},
	"word": {"why": "You did what you promised the %s", "moves": {"honor": 3}},
	"lost": {"why": "The attack at %s failed", "moves": {"bravery": -3, "leadership": -2}},
	"shared": {"why": "You shared your game at %s", "moves": {"trust": 3, "honor": 1}},
	"lodge": {"why": "You brought game to the Hunting Lodge", "moves": {"trust": 1}},
	"found": {"why": "You followed a wounded animal and found it", "moves": {"honor": 1}},
	"left": {"why": "You left an animal you had shot to lie", "moves": {"honor": -2, "trust": -1}},
	"doe": {"why": "You shot a doe in spring, when she has young", "moves": {"honor": -3, "trust": -2}},
	"wolf": {"why": "You killed a wolf that had not attacked", "moves": {"honor": -4, "trust": -2}},
	"bear": {"why": "You killed a bear that had not attacked", "moves": {"honor": -5, "trust": -3}},
	"fox": {"why": "You shot a fox for nothing", "moves": {"honor": -2, "trust": -1}},
	"nanny": {"why": "You shot a wild goat nanny, and the flock with her", "moves": {"honor": -3, "trust": -2}},
	"season": {"why": "You hunted mountain game out of its season", "moves": {"honor": -3, "trust": -1}},
	"young": {"why": "You shot a young animal", "moves": {"honor": -5, "trust": -3}},
	"joined": {"why": "%s came to follow you", "moves": {"leadership": 2}},
	"led": {"why": "You led your people through a fight and nobody fell", "moves": {"leadership": 2, "loyalty": 1}},
	"fallen": {"why": "%s was badly hurt following you", "moves": {"loyalty": -1}},
	"meal": {"why": "You cooked for your people", "moves": {"loyalty": 1}},
	"homes": {"why": "You fired your gun among the homes of %s", "moves": {"trust": -3}},
}
## Rojan's opinion of the player, from the worst: [name, from this standing].
const OPINIONS := [["Hostile", 0], ["Wary", 25], ["Neutral", 42], ["Friendly", 60], ["Allied", 82]]

var values := START.duplicate()
## Oldest first: {value, by, why, day}.
var log: Array[Dictionary] = []
## How many of `log`, from its end, no debrief has shown yet.
var fresh := 0


## Something the player did. The changes it made, for whoever wants to say so;
## a value already at its end moves less, or not at all.
func deed(id: String, day: int, what := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DEEDS.has(id):
		return out
	var why: String = DEEDS[id].why
	if why.contains("%s"):
		why = why % what
	for v: String in DEEDS[id].moves:
		var c := move(v, int(DEEDS[id].moves[v]), why, day)
		if not c.is_empty():
			out.append(c)
	if not out.is_empty():
		changed.emit()
	return out


## Moves one value, with its reason. {} when nothing moved.
func move(value: String, by: int, why: String, day: int) -> Dictionary:
	if not values.has(value):
		return {}
	var was: int = values[value]
	values[value] = clampi(was + by, 0, MOST)
	var moved: int = values[value] - was
	if moved == 0:
		return {}
	var entry := {"value": value, "by": moved, "why": why.left(WHY_LENGTH), "day": day}
	log.append(entry)
	fresh = mini(fresh + 1, KEPT)
	while log.size() > KEPT:
		log.pop_front()
	return entry


func of(value: String) -> int:
	return int(values.get(value, 0))


## What no debrief has shown yet.
func unshown() -> Array[Dictionary]:
	return log.slice(log.size() - mini(fresh, log.size()))


func shown() -> void:
	fresh = 0


## The value as it stood before `entries` were made.
func before(value: String, entries: Array[Dictionary]) -> int:
	var n := of(value)
	for e in entries:
		if e.value == value:
			n -= int(e.by)
	return n


## Honor and trust together: how a clan sees you.
func standing() -> int:
	return roundi((of("honor") + of("trust")) * 0.5)


func opinion() -> String:
	return opinion_at(standing())


static func opinion_at(n: int) -> String:
	var out: String = OPINIONS[0][0]
	for o: Array in OPINIONS:
		if n >= int(o[1]):
			out = o[0]
	return out


func to_dict() -> Dictionary:
	return {"values": values.duplicate(), "log": log.duplicate(true), "fresh": fresh}


## Checks a saved reputation (untrusted); null when any field is wrong. The
## empty dictionary is a save from before there was one: the start.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = v
	if d.is_empty():
		return {"values": START.duplicate(), "log": [] as Array[Dictionary], "fresh": 0}
	var vals: Variant = d.get("values")
	var entries: Variant = d.get("log")
	if typeof(vals) != TYPE_DICTIONARY or (vals as Dictionary).size() != VALUES.size() or typeof(entries) != TYPE_ARRAY \
			or (entries as Array).size() > KEPT or not _whole(d.get("fresh"), 0, KEPT):
		return null
	var clean := {}
	for id in VALUES:
		if not _whole(vals.get(id), 0, MOST):
			return null
		clean[id] = int(vals[id])
	var out: Array[Dictionary] = []
	for e: Variant in entries:
		if typeof(e) != TYPE_DICTIONARY or not e.get("value") in VALUES or not _whole(e.get("by"), -MOST, MOST) \
				or not _whole(e.get("day"), 0, 1000000) or typeof(e.get("why")) != TYPE_STRING or (e.why as String).length() > WHY_LENGTH:
			return null
		out.append({"value": str(e.value), "by": int(e.by), "why": str(e.why), "day": int(e.day)})
	return {"values": clean, "log": out, "fresh": mini(int(d.fresh), out.size())}


## Takes what parse() let through.
func from_dict(clean: Dictionary) -> void:
	values = (clean.values as Dictionary).duplicate()
	log.assign(clean.log)
	fresh = int(clean.fresh)
	changed.emit()


static func _whole(v: Variant, lo: int, hi: int) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and float(v) == floorf(float(v)) and float(v) >= lo and float(v) <= hi
