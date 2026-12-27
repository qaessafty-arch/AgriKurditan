class_name SagaSave
extends RefCounted
## The story's own save, apart from Rojan's and the mythology's: how far it is
## told (SagaRules' state) and where its hero stands. Read as untrusted.

const VERSION := 1

static var path := "user://rojan_saga.json"
## Set by the title screen: the map is loaded for the story.
static var on := false
## Off for tests and pictures, which must not touch a real save.
static var keeps := false
## A state to begin from instead of the file (the title's "Start again", and
## the scene's own reload when the hero changes).
static var begin := {}


static func exists() -> bool:
	return SafeFile.exists(path)


static func read() -> Dictionary:
	return SafeFile.read_json(path, parse, "story save")


static func write(state: Dictionary, at: Vector3, hour: float) -> bool:
	return keeps and SafeFile.write_json(path, {"version": VERSION, "state": state, "at": [at.x, at.z], "hour": hour}, "story save")


static func remove() -> void:
	SafeFile.remove(path)


static func parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or not _num(v.get("version"), VERSION, VERSION) or not _num(v.get("hour"), 0.0, 24.0):
		return {}
	var at: Variant = v.get("at")
	var edge := RojanTerrain.HALF - 20.0
	if typeof(at) != TYPE_ARRAY or (at as Array).size() != 2 or not _num(at[0], -edge, edge) or not _num(at[1], -edge, edge):
		return {}
	var state := SagaRules.parse(v.get("state"))
	if state.is_empty():
		return {}
	return {"version": VERSION, "state": state, "at": Vector2(at[0], at[1]), "hour": minf(float(v.hour), 23.99)}


static func _num(v: Variant, lo: float, hi: float) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and float(v) >= lo and float(v) <= hi


## The title's word under the entry.
static func line(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var id := SagaRules.next_chapter(d.state)
	return "" if id == "" else "Chapter %d: %s" % [SagaRules.tale(id).number, SagaRules.tale(id).title]


## What the map needs before it is built: whose story it is, and where they
## stand. Called by Rojan.
static func opening() -> Dictionary:
	if not begin.is_empty():
		return {"state": begin, "at": Vector2.INF}
	var d := read() if keeps else {}
	return d if not d.is_empty() else {"state": SagaRules.fresh(), "at": Vector2.INF}
