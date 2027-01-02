class_name HistorySave
extends RefCounted
## The history chapters' own save, apart from Rojan's and What Remains': how
## far each chapter is told, which pages of the archive are read, and where
## the player last stood in each, so that a chapter is entered where it was
## left. Read as untrusted.

const VERSION := 1

static var path := "user://history.json"
## Off for tests and pictures, which must not touch a real save.
static var keeps := false
## The chapter to be entered next (the archive sets it, EraScene reads it).
static var enter := ""


static func exists() -> bool:
	return SafeFile.exists(path)


## chapter -> {state, at, hour}
static func read() -> Dictionary:
	var d := SafeFile.read_json(path, parse, "history save") if keeps else {}
	return d.get("chapters", {})


static func write(id: String, state: Dictionary, at: Vector3) -> bool:
	if not keeps:
		return false
	var all := read()
	all[id] = {"state": state, "at": [at.x, at.y, at.z]}
	return _put(all)


static func forget(id: String) -> bool:
	if not keeps:
		return false
	var all := read()
	all.erase(id)
	return _put(all)


static func _put(all: Dictionary) -> bool:
	var out := {}
	for id: String in all:
		var c: Dictionary = all[id]
		out[id] = {"state": c.state, "at": [c.at.x, c.at.y, c.at.z] if c.at is Vector3 else c.at}
	return SafeFile.write_json(path, {"version": VERSION, "chapters": out}, "history save")


static func parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or not _num(v.get("version"), VERSION) or typeof(v.get("chapters")) != TYPE_DICTIONARY:
		return {}
	var out := {}
	for id: Variant in v.chapters:
		var e: Variant = v.chapters[id]
		if typeof(id) != TYPE_STRING or typeof(e) != TYPE_DICTIONARY:
			continue
		var state := HistoryRules.parse(HistoryBook.chapter(id), e.get("state"))
		var at: Variant = e.get("at")
		if state.is_empty() or typeof(at) != TYPE_ARRAY or at.size() != 3 or not at.all(func(n: Variant) -> bool: return _num(n, 4000.0)):
			continue
		out[id] = {"state": state, "at": Vector3(at[0], at[1], at[2])}
	return {"version": VERSION, "chapters": out}


static func _num(v: Variant, reach: float) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and absf(float(v)) <= reach
