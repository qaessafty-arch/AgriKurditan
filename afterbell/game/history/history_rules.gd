class_name HistoryRules
extends RefCounted
## What a history chapter may hold and how far a player is in one. Pure: no
## scene, no player, no file. EraScene plays by it, HistorySave keeps what it
## says, the tests hold every chapter to it.
##
## A beat is {do, text, at, page ...}, and a film's may name the `state` it
## leads to. `do` is one of DOES:
##   reach   walk or ride to `at` (within `near`)
##   talk    speak with `who`: `lines`
##   use     one thing done at `at`: `prompt`, `lines`
##   gather  several, in any order: `marks` [{id, at, prompt, lines, page}]
##           `ends` names the one mark that is asked for; the others are free
##   fetch   take up `load` at `at`, set it down at `to`
##   lead    `who` walk behind the player to `to`
##   drop    let `count` stones go over the wall at `at`
##   fight   `waves` come at `at` and are beaten: [[kind (DuelRules), where,
##           "take" if they go for what is held, looks]...]. Beside the player
##           stand `friends` [[who or looks, where]]; `keep` {at, near, time,
##           warn, gone} is what they must not take, `burn` [{id, at}] what is
##           set alight meanwhile. It can be lost, and is then fought again.
##           `with` and `rounds` put a rifle in the player's hands, and it is
##           fought with rifles. What burns may be `how` "spike", "roll" (stones
##           down the slope toward `to`), "cut" or "push"; `free` if none of it
##           has to be done. `ground` [[where, near]...], one for each attack
##           and one for the end, is how far the player has to have come first.
##           `dark` is how much wider everybody fires who cannot see well.
##   shoot   tins on a wall: `marks` [{id, at, up}], from `at`
##   raft    step on a raft at `at`, take it from `from` to `to` over the water,
##           with `who` beside the player and `rocks` [[where, radius]...] in it
##   film    a film from the chapter, nothing asked of the player
## Any step may have `air`, an aeroplane after the player while it is on
## (EraAir.hunt).

const DOES := ["reach", "talk", "use", "gather", "fetch", "lead", "drop", "fight", "shoot", "raft", "film"]
## How sure a page of the archive is.
const KINDS := {
	"documented": "In the sources",
	"disputed": "The sources disagree",
	"invented": "Made for the game",
}


static func fresh(chapter: String) -> Dictionary:
	return {"chapter": chapter, "beat": 0, "got": [], "holding": false, "pages": [], "told": false}


static func beat(c: HistoryChapter, s: Dictionary) -> Dictionary:
	return {} if s.told or s.beat >= c.beats.size() else c.beats[s.beat]


## The state of the land while beat `i` is on: that of the last beat to name one.
static func state_at(c: HistoryChapter, i: int) -> String:
	for k in range(mini(i, c.beats.size() - 1), -1, -1):
		if c.beats[k].has("state"):
			return c.beats[k].state
	return c.opens


static func state_now(c: HistoryChapter, s: Dictionary) -> String:
	return c.aftermath if s.told else state_at(c, s.beat)


## One mark of a gathering is found, or one stone dropped. True when that was
## the last of them.
static func gather(c: HistoryChapter, s: Dictionary, mark: String) -> bool:
	var b := beat(c, s)
	if b.is_empty() or not b["do"] in ["gather", "drop", "fight", "shoot"] or s.got.has(mark):
		return false
	if b["do"] in ["gather", "fight", "shoot"] and not _marks(b).any(func(m: Dictionary) -> bool: return m.id == mark):
		return false
	s.got.append(mark)
	return mark == str(b.ends) if b.has("ends") else s.got.size() >= asked(b)


static func asked(b: Dictionary) -> int:
	return _marks(b).size() if b["do"] in ["gather", "fight", "shoot"] else int(b.get("count", 1))


static func _marks(b: Dictionary) -> Array:
	return b.get("burn", []) if b["do"] == "fight" else b.get("marks", [])


## The beat is behind us; its page is in the archive. True if there is more.
static func pass_beat(c: HistoryChapter, s: Dictionary) -> bool:
	var b := beat(c, s)
	if b.is_empty():
		return false
	learn(c, s, str(b.get("page", "")))
	s.beat += 1
	s.got = []
	s.holding = false
	if s.beat >= c.beats.size():
		s.beat = c.beats.size()
		s.told = true
	return not s.told


static func learn(c: HistoryChapter, s: Dictionary, page: String) -> bool:
	if page == "" or not c.codex.has(page) or s.pages.has(page):
		return false
	s.pages.append(page)
	return true


## What the goal card says.
static func goal_text(c: HistoryChapter, s: Dictionary) -> String:
	var b := beat(c, s)
	if b.is_empty():
		return ""
	if b["do"] in ["gather", "drop", "shoot"] and str(b.text).contains("%d"):
		return str(b.text) % [s.got.size(), asked(b)]
	if b["do"] == "fight" and str(b.text).contains("%d"):
		if b.has("keep") and s.get("held", 5) == 5:
			return str(b.text).replace(" (%d of %d)", "")      # nothing is lost yet
		return str(b.text) % ([s.get("held", 5), 5] if b.has("keep") else [s.got.size(), asked(b)])
	return str(b.get("text_to", b.text)) if s.holding else str(b.text)


## Where the player is asked to go now: names of spots or points on the land.
static func goals(c: HistoryChapter, s: Dictionary) -> Array:
	var b := beat(c, s)
	if b.is_empty():
		return []
	match b["do"]:
		"gather":
			return b.marks.filter(func(m: Dictionary) -> bool: return not s.got.has(m.id)).map(func(m: Dictionary) -> Variant: return m.at)
		"fight":
			var left := _marks(b).filter(func(m: Dictionary) -> bool: return not s.got.has(m.id))
			return left.map(func(m: Dictionary) -> Variant: return m.at) if s.holding else [b.at]
		"shoot":
			return [] if s.holding else [b.at]
		"fetch", "raft":
			return [b.to if s.holding else b.at]
		"lead":
			return [b.to]
		"film":
			return []
	return [b.at] if b.has("at") else []


## A state read from a file, made whole and safe; {} if it is no such thing.
static func parse(c: HistoryChapter, v: Variant) -> Dictionary:
	if c == null or typeof(v) != TYPE_DICTIONARY or v.get("chapter") != c.id:
		return {}
	var n: Variant = v.get("beat")
	if not typeof(n) in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(n)) or n < 0 or n > c.beats.size():
		return {}
	var s := fresh(c.id)
	s.beat = int(n)
	s.told = s.beat >= c.beats.size()
	var pages: Variant = v.get("pages")
	if typeof(pages) == TYPE_ARRAY:
		for p: Variant in pages:
			if typeof(p) == TYPE_STRING:
				learn(c, s, p)
	var b := beat(c, s)
	var got: Variant = v.get("got")
	if typeof(got) == TYPE_ARRAY and not b.is_empty() and b["do"] == "gather":
		for g: Variant in got:
			if typeof(g) == TYPE_STRING and s.got.size() < asked(b) - 1:
				gather(c, s, g)
	return s


## Everything wrong with a chapter, in words; none when it can be played.
static func faults(c: HistoryChapter) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["id", "title", "era", "place", "summary", "verification", "hero", "opens", "aftermath"]:
		if str(c.get(key)) == "":
			out.append("no " + key)
	if c.sources.size() < 2:
		out.append("fewer than two sources")
	for st: String in [c.opens, c.aftermath]:
		if not c.states.has(st):
			out.append("no state " + st)
	if not c.characters.has(c.hero):
		out.append("the hero is nobody")
	for who: String in c.characters:
		if c.real_people.has(c.characters[who].name):
			out.append("%s is a real person" % who)
	for page: String in c.codex:
		if not KINDS.has(c.codex[page].kind):
			out.append("page %s says not how sure it is" % page)
	for i in c.beats.size():
		_beat_faults(c, i, out)
	for f: String in c.films:
		for shot: Dictionary in c.films[f]:
			if not shot.has("card") and not (shot.has("from") and shot.has("to") and shot.has("look")):
				out.append("film %s has a shot of nothing" % f)
	return out


static func _beat_faults(c: HistoryChapter, i: int, out: Array[String]) -> void:
	var b: Dictionary = c.beats[i]
	var here := "beat %d: " % i
	if not DOES.has(b.get("do", "")):
		out.append(here + "does nothing known")
		return
	if b["do"] != "film" and str(b.get("text", "")) == "":
		out.append(here + "no words for the goal")
	if b.has("state") and not c.states.has(b.state):
		out.append(here + "no state " + str(b.state))
	if b.has("state") and b["do"] != "film":
		out.append(here + "the land may change only behind a film")
	if b.has("film") and not c.films.has(b.film):
		out.append(here + "no film " + str(b.film))
	var pages: Array = [b.get("page", "")] + (b.get("marks", []) as Array).map(func(m: Dictionary) -> String: return m.get("page", ""))
	for p: String in pages:
		if p != "" and not c.codex.has(p):
			out.append(here + "no page " + p)
	var needs: Array = {"reach": ["at"], "talk": ["who", "lines"], "use": ["at", "prompt"], "gather": ["marks"], "fetch": ["at", "to", "load"],
		"lead": ["who", "to"], "drop": ["at", "count", "screens"], "fight": ["at", "waves"], "shoot": ["at", "marks"], "raft": ["at", "from", "to", "prompt"], "film": ["film"]}[b["do"]]
	for n: String in needs:
		if not b.has(n):
			out.append(here + "no " + n)
	if b["do"] == "fight":
		_fight_faults(c, b, here, out)
	if b.has("air") and not (b.air.has("every") and b.air.has("first")):
		out.append(here + "the aeroplane is not told when")
	var there: Dictionary = c.states.get(state_at(c, i), {}).get("people", {})
	var who: Array = (b.who if b["do"] in ["lead", "raft"] else [b.who]) if b.has("who") else []
	for w: String in who:
		if not there.has(w):
			out.append(here + "%s is not there" % w)
	if b["do"] == "lead" and not b.has("near"):
		out.append(here + "how near they have to be")
	for l: Variant in _lines_of(b):
		var said: String = l[0] if l is Array else l.speaker
		if c.real_people.has(said):
			out.append(here + "words given to " + said)


static func _fight_faults(c: HistoryChapter, b: Dictionary, here: String, out: Array[String]) -> void:
	if (b.get("waves", []) as Array).is_empty():
		out.append(here + "nobody comes")
	if b.has("ground") and b.ground.size() != b.waves.size() + 1:
		out.append(here + "ground for each attack and for the end")
	for w: Array in b.get("waves", []):
		for f: Array in w:
			if not DuelRules.KINDS.has(f[0]) and not RifleRules.KINDS.has(f[0]):
				out.append(here + "nobody fights like a " + str(f[0]))
			if f.size() > 2 and f[2] == "take" and not b.has("keep"):
				out.append(here + "there is nothing to take")
	for f: Array in b.get("friends", []):
		if f[0] is String and not c.characters.has(f[0]):
			out.append(here + "%s is nobody" % f[0])
	for key: String in ["at", "near", "time", "warn", "gone"]:
		if b.has("keep") and not b.keep.has(key):
			out.append(here + "what is held has no " + key)


static func _lines_of(b: Dictionary) -> Array:
	var out: Array = (b.get("lines", []) as Array).duplicate()
	for m: Dictionary in b.get("marks", []):
		out.append_array(m.get("lines", []))
	return out
