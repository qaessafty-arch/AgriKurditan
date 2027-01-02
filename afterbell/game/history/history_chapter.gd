class_name HistoryChapter
extends Resource
## One chapter of the history anthology as data (docs/HISTORY.md): when and
## where it is, what it rests on, who is in it, what happens and how it ends.
## The same resource serves every chapter; EraScene plays it, HistoryRules
## says what it may hold and HistoryArchive puts it on show.

@export var id := ""
@export var number := 0
@export var title := ""
@export var era := ""                    ## "1609 to 1610"
@export var place := ""                  ## where, in today's names too
@export var summary := ""
## [what it is, where to find it]
@export var sources: Array = []
## "sources read", "needs a historian", "community first"
@export var verification := ""
## who is real, and is seen only from afar or spoken of
@export var real_people: Array[String] = []
## who -> {name, looks [outfit, look, head]}; all invented
@export var characters := {}
## the hero, as in `characters`
@export var hero := ""
## what the army that comes is dressed in (PeriodDress)
@export var army := "safavid"
## what flies over it where a state or a step has `air`: "biplane" or "helicopter"
@export var flies := "biplane"
## state -> what the place is like then: hour, weather, snow, season, army ...
@export var states := {}
## the state it opens in, and the one its place is left in, to walk about in
@export var opens := ""
@export var aftermath := ""
## film -> shots
@export var films := {}
@export var beats: Array = []
## page -> {title, kind (HistoryRules.KINDS), text}
@export var codex := {}
## the scene that builds its land: "" while the chapter is not built
@export var land := ""


func built() -> bool:
	return land != "" and not beats.is_empty()


## The steps that can be gone back to: each first step of a new state.
func checkpoints() -> Array[int]:
	var out: Array[int] = [0]
	for i in beats.size():
		if i > 0 and beats[i].has("state") and beats[i].state != HistoryRules.state_at(self, i - 1):
			out.append(i)
	return out


## Every place on `place` where somebody stands or walks, or something is done,
## in any state: nothing else is put there.
func standing_places(on: EraPlace) -> Array[Vector3]:
	var at: Array = []
	for s: Dictionary in states.values():
		for who: Array in (s.get("people", {}) as Dictionary).values():
			at.append(who[0])
		for f: Array in s.get("folk", []) + s.get("crowd_folk", []):
			at.append(f[2])
			if f.size() > 5:
				var a := on.spot(f[2])
				var b := on.spot(f[5])
				for k in int(a.distance_to(b) / 1.2):
					at.append(a.move_toward(b, k * 1.2))
				at.append(b)
		for b: Array in s.get("beasts", []) + s.get("things", []):
			at.append(b[1])
		if s.has("enter"):
			at.append(s.enter[0])
	for b: Dictionary in beats:
		for key: String in ["at", "to", "from"]:
			if b.has(key):
				at.append(b[key])
		for m: Dictionary in b.get("marks", []):
			at.append(m.at)
	var out: Array[Vector3] = []
	for v: Variant in at:
		if on.has_spot(v):
			out.append(on.spot(v))
	return out
