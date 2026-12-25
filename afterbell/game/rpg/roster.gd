class_name Roster
extends RefCounted
## The people who chose to come (concept v4, section 9): who is willing, who
## has joined, who walks along now, and how each one feels about it. Pure
## rules; RojanBase shows the volunteers and RojanSquad the ones who walk.
##
## Nobody dies here for good: whoever falls is carried back to the camp and
## is well again after HEAL_HOURS. A harder setting can come later.

signal changed
## Someone left; their name and why.
signal left(id: String, why: String)

const PEOPLE := RecruitsRojan.PEOPLE
const WAITING_AT_ONCE := 3        ## how many stand in the diwan together
const CAMP_SQUAD := 4             ## the most a camp can send out (the next tiers send more)
const HEAL_HOURS := 8.0        ## a night at the camp
const GOES_BELOW := 22            ## loyalty under this: they go home
const MORALE_START := 60

## id -> {loyalty, morale, well_at (hour; 0 when not hurt)}
var members := {}
## Those who walk along, in the order they were asked to.
var along: Array[String] = []
## Those who went home: they do not come back.
var gone: Array[String] = []


## How many follow at once at this leadership.
static func squad_size(leadership: int) -> int:
	return CAMP_SQUAD if leadership >= 60 else (3 if leadership >= 47 else 2)


## Whether `id` would come to a commander of this reputation.
static func willing(id: String, values: Dictionary) -> bool:
	for v: String in PEOPLE[id].asks:
		if int(values.get(v, 0)) < int(PEOPLE[id].asks[v]):
			return false
	return true


## Who waits in the diwan now.
func waiting(values: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in PEOPLE:
		if not members.has(id) and not gone.has(id) and willing(id, values) and out.size() < WAITING_AT_ONCE:
			out.append(id)
	return out


## Joins, and walks along when there is room.
func join(id: String, leadership: int) -> bool:
	if not PEOPLE.has(id) or members.has(id) or gone.has(id):
		return false
	members[id] = {"loyalty": int(PEOPLE[id].loyalty), "morale": MORALE_START, "well_at": 0.0}
	if along.size() < squad_size(leadership):
		along.append(id)
	changed.emit()
	return true


func hurt(id: String, now: float) -> bool:
	return members.has(id) and float(members[id].well_at) > now


## Asks one along, or to stay at the camp. False when there is no room, or
## they are not well.
func take(id: String, on: bool, leadership: int, now: float) -> bool:
	if not members.has(id) or along.has(id) == on:
		return false
	if on and (along.size() >= squad_size(leadership) or hurt(id, now)):
		return false
	if on:
		along.append(id)
	else:
		along.erase(id)
	changed.emit()
	return true


## Fell in a fight: carried back, out until they are well.
func fell(id: String, now: float) -> void:
	if not members.has(id):
		return
	members[id].well_at = now + HEAL_HOURS
	along.erase(id)
	_feel(id, -5, -14)
	for other in along:
		_feel(other, -1, -6)
	changed.emit()


## Everyone's mood: a meal, a won mission, a word that was broken.
func all_feel(loyalty: int, morale: int) -> void:
	for id: String in members.keys():
		_feel(id, loyalty, morale)
	changed.emit()


func _feel(id: String, loyalty: int, morale: int) -> void:
	var m: Dictionary = members[id]
	m.loyalty = clampi(int(m.loyalty) + loyalty, 0, 100)
	m.morale = clampi(int(m.morale) + morale, 0, 100)
	if int(m.loyalty) < GOES_BELOW:
		members.erase(id)
		along.erase(id)
		gone.append(id)
		left.emit(id, "%s went home" % PEOPLE[id].name)


## Whether a squad's size still fits; the last to join stay behind first.
func trim(leadership: int) -> void:
	var most := squad_size(leadership)
	if along.size() <= most:
		return
	along.resize(most)
	changed.emit()


## How `id` fights today: a good mood lifts them one level, a poor one costs
## them one.
func level(id: String) -> String:
	var order: Array = RojanSoldier.LEVELS.keys()
	var at := order.find(str(PEOPLE[id].level))
	var mood := int(members[id].morale) if members.has(id) else MORALE_START
	return order[clampi(at + (1 if mood >= 80 else (-1 if mood < 30 else 0)), 0, order.size() - 1)]


func to_dict() -> Dictionary:
	return {"members": members.duplicate(true), "along": along.duplicate(), "gone": gone.duplicate()}


## Checks a saved roster (untrusted); null when any field is wrong. Empty: a
## save from before there was one.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = v
	if d.is_empty():
		return {"members": {}, "along": [] as Array[String], "gone": [] as Array[String]}
	var raw: Variant = d.get("members")
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var out := {}
	for id: Variant in raw:
		var m: Variant = raw[id]
		if typeof(id) != TYPE_STRING or not PEOPLE.has(id) or typeof(m) != TYPE_DICTIONARY \
				or not Reputation._whole(m.get("loyalty"), 0, 100) or not Reputation._whole(m.get("morale"), 0, 100):
			return null
		var well: Variant = m.get("well_at")
		if not typeof(well) in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(well)) or float(well) < 0.0 or float(well) > 1.0e9:
			return null
		out[id] = {"loyalty": int(m.loyalty), "morale": int(m.morale), "well_at": float(well)}
	var lists := {}
	for key: String in ["along", "gone"]:
		var l: Variant = d.get(key)
		if typeof(l) != TYPE_ARRAY or (l as Array).size() > PEOPLE.size():
			return null
		var clean: Array[String] = []
		for id: Variant in l:
			if typeof(id) != TYPE_STRING or not PEOPLE.has(id) or clean.has(id) or out.has(id) != (key == "along"):
				return null
			clean.append(id)
		lists[key] = clean
	if (lists.along as Array).size() > CAMP_SQUAD:
		return null
	return {"members": out, "along": lists.along, "gone": lists.gone}


## Takes what parse() let through.
func from_dict(clean: Dictionary) -> void:
	members = (clean.members as Dictionary).duplicate(true)
	along.assign(clean.along)
	gone.assign(clean.gone)
	changed.emit()
