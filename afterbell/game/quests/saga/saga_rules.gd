class_name SagaRules
extends RefCounted
## The owner's story as rules (docs/SAGA.md): which tales there are, what a
## line, a choice and a step mean, how the choices add up and how it ends.
## Pure: no scene, no player. RojanSaga plays it.
##
## A tale is a chapter, a side story or a legend: {id, title, summary, cast,
## beats, ...}. A beat's `do` is one of DOES. Everything that was decided is
## kept as one table, `chose` {question: answer}; what follows from it (flags
## and points) is worked out afresh each time, so nothing counts twice.

const DOES := ["reach", "talk", "look", "gather", "radio", "puzzle", "sneak", "guide", "ending"]
const POINTS := ["truth", "family", "loyalty", "trust", "revenge"]
## Gundê Bêdeng is of the story alone: it stands only while the story is
## played. Level, dry ground west of the North Hamlet, found by a probe.
const BEDENG := Vector2(-1120.0, -1180.0)
## who -> [outfit, look, head]. The rest are given one by their name.
const LOOKS := {
	"aras": ["villager", "2", "young"], "sherko": ["peshmerga", "1", ""], "dayika": ["villager", "1", ""], "avin": ["villager", "3", ""],
	"dilan": ["peshmerga", "2", ""], "kamran": ["villager", "0", "adult"], "commander": ["peshmerga", "3", ""], "stranger": ["villager", "2", ""],
	"stranger_two": ["villager", "0", "adult"], "clerk": ["villager", "2", ""], "driver": ["villager", "0", ""], "tailor": ["villager", "2", ""],
	"engineer": ["villager", "2", ""], "keeper": ["villager", "0", ""], "father": ["villager", "2", ""], "boatman": ["villager", "0", ""], "neighbour": ["villager", "0", ""],
	"shepherd": ["villager", "0", ""], "roj_elder": ["villager", "0", ""], "baran_elder": ["villager", "0", ""], "soran_elder": ["villager", "0", ""],
}
const WOMEN := ["woman", "widow", "grandmother", "mother", "bride", "wife", "child", "painter", "weaver", "dayika", "avin", "dilan"]
const EVERY_ENDING := ["light", "banner", "silent", "fire"]

static var _all := {}


# --- the tales ----------------------------------------------------------------

static func chapters() -> Array:
	return SagaOne.CHAPTERS + SagaTwo.CHAPTERS + SagaThree.CHAPTERS


static func sides() -> Array:
	return SagaSides.FIRST + SagaSidesTwo.SECOND


static func legends() -> Array:
	return SagaLegends.ALL


static func tale(id: String) -> Dictionary:
	if _all.is_empty():
		for t: Dictionary in chapters() + sides() + legends():
			_all[t.id] = t
	return _all.get(id, {})


static func kind_of(id: String) -> String:
	var t := tale(id)
	return "" if t.is_empty() else ("chapter" if t.has("number") else ("legend" if t.has("over") else "side"))


## The first chapter not yet behind the player; "" after the last.
static func next_chapter(state: Dictionary) -> String:
	for c: Dictionary in chapters():
		if not state.done.has(c.id):
			return c.id if Demo.has_tale(c.id) else ""
	return ""


static func chapters_done(state: Dictionary) -> int:
	return chapters().filter(func(c: Dictionary) -> bool: return state.done.has(c.id)).size()


## A side story or a legend waits until the chapter before it is told.
static func is_open(id: String, state: Dictionary) -> bool:
	var t := tale(id)
	if t.is_empty() or not Demo.has_tale(id):
		return false
	if t.has("number"):
		return state.done.has(id) or id == next_chapter(state)
	return chapters_done(state) >= int(t.after)


static func hero(id: String) -> String:
	return str(tale(id).get("hero", "aras"))


# --- places -------------------------------------------------------------------

## [place, metres east, metres south] on the map.
static func spot(at: Array) -> Vector2:
	return centre(at[0]) + Vector2(at[1], at[2])


static func centre(place: String) -> Vector2:
	return BEDENG if place == "bedeng" else RojanTerrain.PLACES[place].at


static func start(id: String) -> Vector2:
	var t := tale(id)
	if t.has("start"):
		return spot(t.start)
	return spot(t.at) + Vector2(6, 10)


## The film's shots as RojanFilm wants them.
static func shots(list: Array) -> Array:
	var out := []
	for s: Dictionary in list:
		if s.has("card"):
			out.append(s)
			continue
		if s.has("board"):
			out.append({"board": s.at, "fov": s.fov, "time": s.time, "say": s.say})
			continue
		var c := spot(s.at)
		var on := func(o: Array) -> Vector3: return Vector3(c.x + o[0], o[1], c.y + o[2])
		out.append({"from": on.call(s.from), "to": on.call(s.to), "look": Vector3(c.x, 3.0, c.y), "fov": s.fov, "time": s.time, "say": s.say})
	return out


## Everyone a tale needs standing at `beat`: who -> [place, east, south].
static func cast(id: String, beat: int) -> Dictionary:
	var t := tale(id)
	var out: Dictionary = (t.get("cast", {}) as Dictionary).duplicate()
	if t.has("giver"):
		out["giver"] = t.at
	for i in (t.beats as Array).size():
		var b: Dictionary = t.beats[i]
		if b.has("as") and b.has("at"):
			out[b.who] = b.at
		if i <= beat and b.has("with"):
			out.merge(b.with, true)
		if b["do"] == "guide":            # where they wait, and where they were brought
			for k in (b.who as Array).size():
				if i < beat:
					out[b.who[k]] = [b.at[0], b.at[1] + 1.5 * (k + 1), b.at[2] + 1.0]
				elif b.has("from") and not _met_before(t, b.who[k], i, beat):
					out[b.who[k]] = b.from
	return out


## Whether an earlier step, not yet behind us, still needs them at home.
static func _met_before(t: Dictionary, who: String, until: int, from: int) -> bool:
	for i in range(from, until):
		if t.beats[i].get("who", "") is String and t.beats[i].get("who", "") == who:
			return true
	return false


## What someone of a tale is called, and so how they are dressed.
static func called(id: String, who: String) -> String:
	var t := tale(id)
	if who == "giver" and t.has("giver"):
		return t.giver
	for b: Dictionary in t.beats:
		if b.get("who", "") is String and b.get("who", "") == who and b.has("as"):
			return b["as"]
	for b: Dictionary in t.beats:       # only ever spoken for: the first name that is not the giver's
		if (b.get("with", {}) as Dictionary).has(who):
			for l: Variant in b.lines:
				if l is Array and not l[0] in [" ", "Aras", t.get("giver", "")]:
					return l[0]
	return who.capitalize()


static func looks(id: String, who: String) -> Array:
	var word := called(id, who).to_lower()
	for key: String in [who, word]:
		if LOOKS.has(key):
			return LOOKS[key]
	for w: String in WOMEN:
		if word.contains(w):
			return ["villager", "1" if word.contains("old") or word.contains("grand") else "3", ""]
	return ["villager", "0" if word.contains("old") or word.contains("elder") or word.contains("grand") else "2", ""]


# --- what was decided -----------------------------------------------------------

## Every question of a tale: its key -> its options.
static func asks(id: String) -> Dictionary:
	var out := {}
	var t := tale(id)
	for i in (t.get("beats", []) as Array).size():
		var b: Dictionary = t.beats[i]
		var lists := [b.get("lines", [])]
		for m: Dictionary in b.get("marks", []):
			lists.append(m.get("lines", []))
		var n := 0
		for list: Array in lists:
			for l: Variant in list:
				if l is Dictionary and l.has("choices"):
					out["%s.%d.%d" % [id, i, n]] = l.choices
					n += 1
	return out


static func option(key: String, answer: String) -> Dictionary:
	for o: Dictionary in asks(key.get_slice(".", 0)).get(key, []):
		if o.id == answer:
			return o
	return {}


static func flags(state: Dictionary) -> Dictionary:
	var out := {}
	for key: String in state.chose:
		out.merge(option(key, state.chose[key]).get("set", {}), true)
	return out


static func points(state: Dictionary) -> Dictionary:
	var out := {}
	for p: String in POINTS:
		out[p] = 0
	for key: String in state.chose:
		var add: Dictionary = option(key, state.chose[key]).get("add", {})
		for p: String in add:
			out[p] += int(add[p])
	return out


## Whether something said or asked only "if" holds.
static func holds(d: Dictionary, f: Dictionary) -> bool:
	for k: String in d.get("if", {}):
		if f.get(k) != d["if"][k]:
			return false
	for k: String in d.get("unless", {}):
		if f.get(k) == d["unless"][k]:
			return false
	return true


## A beat's lines as the dialogue box takes them: what does not hold is left
## out, and each option carries its question's key.
static func lines(id: String, beat: int, mark := "", f := {}) -> Array:
	var b: Dictionary = tale(id).beats[beat]
	var before := 0
	var list: Array = b.get("lines", [])
	if mark != "":
		before = _count(list)
		for m: Dictionary in b.marks:
			list = m.get("lines", [])
			if m.id == mark:
				break
			before += _count(list)
	var out := []
	for l: Variant in list:
		if l is Array:
			out.append(l)
		elif l.has("choices"):
			var opts := []
			for o: Dictionary in l.choices:
				var c := o.duplicate()
				c["key"] = "%s.%d.%d" % [id, beat, before]
				opts.append(c)
			before += 1
			out.append({"speaker": l.speaker, "text": l.text, "choices": opts})
		elif holds(l, f):
			out.append_array(l.say)
	return out


static func _count(list: Array) -> int:
	return list.filter(func(l: Variant) -> bool: return l is Dictionary and l.has("choices")).size()


# --- the end --------------------------------------------------------------------

## What stands between this player and The Light: UNDONE rows that apply.
static func undone(state: Dictionary) -> Array:
	var f := flags(state)
	return SagaThree.UNDONE.filter(func(u: Array) -> bool: return f.get(u[0]) in u[1])


## The ending a last answer brings. Telling all of it is only The Light when
## nothing was left undone.
static func ending(answer: String, state: Dictionary) -> String:
	if not answer in EVERY_ENDING:
		return ""
	return "banner" if answer == "light" and not undone(state).is_empty() else answer


static func ending_lines(answer: String, state: Dictionary) -> Array:
	if answer == "light" and not undone(state).is_empty():
		return undone(state)[0][2]
	return SagaThree.ENDINGS[answer].lines


# --- the save -------------------------------------------------------------------

static func fresh() -> Dictionary:
	return {"tale": "", "beat": 0, "got": [], "chose": {}, "found": [], "done": [], "endings": [], "going": false}


## Checks a raw state (untrusted): a whole and sensible one, or {}.
static func parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = v
	var out := fresh()
	for k: String in ["got", "found", "done", "endings"]:
		var a: Variant = d.get(k)
		if typeof(a) != TYPE_ARRAY or (a as Array).size() > 100:
			return {}
		for x: Variant in a:
			if typeof(x) != TYPE_STRING or out[k].has(x):
				return {}
			out[k].append(x)
	if not out.found.all(func(x: String) -> bool: return SagaThree.EVIDENCE.has(x)) \
			or not out.done.all(func(x: String) -> bool: return not tale(x).is_empty()) \
			or not out.endings.all(func(x: String) -> bool: return x in EVERY_ENDING):
		return {}
	var chose: Variant = d.get("chose")
	if typeof(chose) != TYPE_DICTIONARY or (chose as Dictionary).size() > 200:
		return {}
	for k: Variant in chose:
		if typeof(k) != TYPE_STRING or typeof(chose[k]) != TYPE_STRING or option(k, chose[k]).is_empty():
			return {}
		out.chose[k] = chose[k]
	var at: Variant = d.get("tale")
	var beat: Variant = d.get("beat")
	if typeof(at) != TYPE_STRING or not typeof(beat) in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(beat)):
		return {}
	if at != "":
		if tale(at).is_empty() or not is_open(at, out) or int(beat) < 0 or int(beat) >= (tale(at).beats as Array).size():
			return {}
		out.tale = at
		out.beat = int(beat)
		var marks: Array = (tale(at).beats[out.beat] as Dictionary).get("marks", [])
		out.got = out.got.filter(func(x: String) -> bool: return marks.any(func(m: Dictionary) -> bool: return m.id == x))
		out.going = d.get("going") is bool and d.going and out.beat == 0      # not in older saves
	else:
		out.got = []
	return out


static func hero_of(st: Dictionary) -> String:
	return hero(st.tale) if st.tale != "" else "aras"


## The hero of this part, before the player is built.
static func dress(p: Player, st: Dictionary) -> void:
	var looks: Array = LOOKS[hero_of(st)]
	p.outfit = looks[0]
	p.outfit_look = looks[1]
	p.outfit_head = looks[2]
	p.person = ""
