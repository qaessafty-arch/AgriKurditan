class_name QuestLog
extends RefCounted
## Quest progress. Pure rules: events come in through notify(); the region
## scene turns the returned updates into dialogue, toasts and rewards.

## id -> {step: int, count: int, done: bool, [outcome: String], [failed: bool]}
## outcome: the choice that decided the quest (dialogue choices); failed:
## the quest ended badly (a choice, or a fail condition).
var states := {}


func clear() -> void:
	states = {}


func is_started(id: String) -> bool:
	return states.has(id)


func is_done(id: String) -> bool:
	return states.has(id) and bool(states[id].done)


func is_active(id: String) -> bool:
	return states.has(id) and not bool(states[id].done)


func can_start(id: String) -> bool:
	var q := QuestDB.quest(id)
	if q.is_empty() or states.has(id):
		return false
	var req: String = q.get("requires", "")
	if req != "" and not is_done(req):
		return false
	# Phase 4: a quest may ask for standing with a faction
	# ("min_standing": {faction: value}).
	var ms: Dictionary = q.get("min_standing", {})
	if not ms.is_empty():
		var c: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Campaign")
		var flags: Dictionary = c.get(&"world").flags if c else {}
		return Factions.meets(flags, ms)
	return true


func start(id: String) -> bool:
	if not can_start(id):
		return false
	states[id] = {"step": 0, "count": 0, "done": false}
	return true


func is_failed(id: String) -> bool:
	return states.has(id) and bool(states[id].get("failed", false))


func outcome(id: String) -> String:
	return String(states[id].get("outcome", "")) if states.has(id) else ""


## A dialogue choice decides quest `id`. A current step of type "choose"
## maps options to what happens next:
##   {"type": "choose", "target": topic, "options": {"spare": 2, "slay": "end", "refuse": "fail"}}
## a step index, "end" (complete now) or "fail". Without a choose step the
## choice is only recorded (rewards and lines can still depend on it).
func choose(id: String, option: String) -> Array:
	if not states.has(id):
		return []
	var st: Dictionary = states[id]
	st["outcome"] = option
	var s := current_step(id)
	if s.is_empty() or s.type != "choose":
		return []
	var to: Variant = (s.get("options", {}) as Dictionary).get(option, null)
	if to == null:
		return []
	if String(to) == "fail":
		fail(id)
		return [{"id": id, "event": "failed"}]
	if String(to) == "end":
		_finish(id)
		return [{"id": id, "event": "done"}]
	st.step = int(to)
	st.count = 0
	return [{"id": id, "event": "step"}]


func fail(id: String) -> void:
	if not states.has(id):
		states[id] = {"step": 0, "count": 0, "done": false}
	_finish(id)
	states[id]["failed"] = true


func _finish(id: String) -> void:
	var st: Dictionary = states[id]
	st.step = (QuestDB.quest(id).steps as Array).size()
	st.count = 0
	st.done = true


func active_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in states:
		if not bool(states[id].done):
			out.append(id)
	return out


func current_step(id: String) -> Dictionary:
	if not is_active(id):
		return {}
	var steps: Array = QuestDB.quest(id).steps
	return steps[int(states[id].step)]


func objective_text(id: String) -> String:
	var s := current_step(id)
	if s.is_empty():
		return ""
	var t: String = s.text
	return t % [int(states[id].count), int(s.count)] if t.contains("%d") else t


## An event happened. ctx may hold {night: bool, area: String}. Returns a list of
## {id, event: "progress" | "step" | "done"}.
func notify(kind: String, target: String, ctx := {}) -> Array:
	var out: Array = []
	for id in active_ids():
		var s := current_step(id)
		if s.type != kind or s.target != target:
			continue
		if s.get("night", false) and not ctx.get("night", false):
			continue
		if s.has("area") and ctx.get("area", "") != s.area:
			continue
		var st: Dictionary = states[id]
		st.count = int(st.count) + 1
		if int(st.count) < int(s.count):
			out.append({"id": id, "event": "progress"})
			continue
		st.step = int(s.get("goto", int(st.step) + 1))
		st.count = 0
		if bool(s.get("end", false)) or int(st.step) >= (QuestDB.quest(id).steps as Array).size():
			_finish(id)
			out.append({"id": id, "event": "done"})
		else:
			out.append({"id": id, "event": "step"})
	return out


func to_dict() -> Dictionary:
	return states.duplicate(true)


## Loads saved progress. Returns false (changing nothing) when invalid.
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var out := {}
	for id: Variant in d:
		var q := QuestDB.quest(str(id))
		var st: Variant = d[id]
		if q.is_empty() or typeof(st) != TYPE_DICTIONARY:
			return false
		var step: Variant = st.get("step")
		var count: Variant = st.get("count")
		var done: Variant = st.get("done")
		if typeof(step) not in [TYPE_INT, TYPE_FLOAT] or typeof(count) not in [TYPE_INT, TYPE_FLOAT] or typeof(done) != TYPE_BOOL:
			return false
		var n := (q.steps as Array).size()
		if done:
			if int(step) != n:
				return false
		elif int(step) < 0 or int(step) >= n or int(count) < 0 or int(count) >= int((q.steps[int(step)] as Dictionary).get("count", 1)):
			return false
		out[str(id)] = {"step": int(step), "count": int(count), "done": done}
		var oc: Variant = st.get("outcome", "")
		var failed: Variant = st.get("failed", false)
		if typeof(oc) != TYPE_STRING or typeof(failed) != TYPE_BOOL:
			return false
		if oc != "":
			out[str(id)]["outcome"] = oc
		if failed:
			out[str(id)]["failed"] = true
	states = out
	return true
