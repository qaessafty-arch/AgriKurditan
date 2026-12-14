extends Node
## Session state for the single-player slice. Saved locally only; the
## campaign never needs a network connection.
##
## Progress saves automatically each time the objective changes (shards,
## portal, return). Continue restores shards, the portal and the objective.
## The player's exact position is not saved: a resumed game starts at the
## courtyard spawn, which is where the player began the current objective.

const SHARDS_TOTAL := 3
const SHARD_IDS: Array[StringName] = [&"shard_0", &"shard_1", &"shard_2"]
const SAVE_VERSION := 1
const SAVE_PATH := "user://afterbell_save.json"

## Tests point this at a scratch file.
var save_path := SAVE_PATH
## Set by the title screen; consumed by the main scene when it starts.
var resume_requested := false
## Off until a session has started, so loading or starting a game never
## writes a half-built state.
var autosave_enabled := false

var dimension: StringName = &"academy"   # academy | veil
var shards: Array[StringName] = []
var portal_awakened := false
var objective_key := "OBJ_FIND_RING":
	set(v):
		objective_key = v
		Events.objective_changed.emit(objective_text())
		if autosave_enabled:
			save_to_disk()

const OBJECTIVES := {
	"OBJ_FIND_RING": "Investigate the old stone ring in the courtyard",
	"OBJ_ENTER_PORTAL": "Step through the portal",
	"OBJ_FIND_SHARDS": "Recover the echo shards (%d/%d)",
	"OBJ_RETURN": "Return through the portal",
	"OBJ_DONE": "Explore freely",
}


func objective_text() -> String:
	var t: String = OBJECTIVES.get(objective_key, objective_key)
	if objective_key == "OBJ_FIND_SHARDS":
		t = t % [shards.size(), SHARDS_TOTAL]
	return t


func new_game() -> void:
	dimension = &"academy"
	shards.clear()
	portal_awakened = false
	objective_key = "OBJ_FIND_RING"


## Called by the main scene on start. Resumes from the save when asked and
## the save is valid; otherwise starts a new game. Either way, autosave is
## on for the rest of the session.
func start_session(resume: bool) -> bool:
	autosave_enabled = false
	var resumed := resume and load_from_disk()
	if not resumed:
		new_game()
		save_to_disk()
	resume_requested = false
	autosave_enabled = true
	Events.shards_changed.emit(shards.size(), SHARDS_TOTAL)
	return resumed


func collect_shard(id: StringName) -> bool:
	if shards.has(id) or not SHARD_IDS.has(id):
		return false
	shards.append(id)
	Events.shards_changed.emit(shards.size(), SHARDS_TOTAL)
	if shards.size() >= SHARDS_TOTAL:
		objective_key = "OBJ_RETURN"
	else:
		objective_key = "OBJ_FIND_SHARDS"
	return true


func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "dimension": String(dimension),
		"shards": shards.map(func(s): return String(s)),
		"portal_awakened": portal_awakened, "objective": objective_key}


## Returns the validated save data, or an empty dictionary if the data is not
## a valid save. Nothing is changed in the game state by this function.
static func parse_save(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = data
	if d.get("version") != SAVE_VERSION:
		return {}
	var objective: Variant = d.get("objective")
	if typeof(objective) != TYPE_STRING or not OBJECTIVES.has(objective):
		return {}
	if typeof(d.get("portal_awakened")) != TYPE_BOOL:
		return {}
	var raw: Variant = d.get("shards")
	if typeof(raw) != TYPE_ARRAY:
		return {}
	var found: Array[StringName] = []
	for item in raw:
		if typeof(item) != TYPE_STRING:
			return {}
		var id := StringName(item)
		if not SHARD_IDS.has(id) or found.has(id):
			return {}
		found.append(id)
	return {"shards": found, "portal_awakened": d["portal_awakened"], "objective": objective}


func save_to_disk() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save (%s)" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


## Loads and applies the save. Returns false, leaving the state unchanged,
## when the file is missing, unreadable or invalid.
func load_from_disk() -> bool:
	if not has_save():
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	var valid := parse_save(parsed)
	if valid.is_empty():
		push_warning("Save file is invalid and was ignored")
		return false
	dimension = &"academy"   # the slice always resumes in the courtyard
	shards.assign(valid.shards)
	portal_awakened = valid.portal_awakened
	objective_key = valid.objective
	return true


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
