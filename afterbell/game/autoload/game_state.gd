extends Node
## Session state for the single-player slice. Saved locally only; the
## campaign never needs a network connection.

const SHARDS_TOTAL := 3

var dimension: StringName = &"academy"   # academy | veil
var shards: Array[StringName] = []
var portal_awakened := false
var objective_key := "OBJ_FIND_RING":
	set(v):
		objective_key = v
		Events.objective_changed.emit(objective_text())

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


func collect_shard(id: StringName) -> bool:
	if shards.has(id):
		return false
	shards.append(id)
	Events.shards_changed.emit(shards.size(), SHARDS_TOTAL)
	if shards.size() >= SHARDS_TOTAL:
		objective_key = "OBJ_RETURN"
	else:
		objective_key = "OBJ_FIND_SHARDS"
	return true


func to_dict() -> Dictionary:
	return {"version": 1, "dimension": String(dimension), "shards": shards.map(func(s): return String(s)),
		"portal_awakened": portal_awakened, "objective": objective_key}
