class_name JournalStore
extends RefCounted
## A service's file, safe against being killed at any moment.
##
## Every change is one line at the end of a journal, written and flushed
## before it counts, holding all the rows it touches: a change is either
## whole on the disk or it never happened. A line cut short by a crash is
## dropped at the next start. Now and then the whole state is written out
## (SafeFile, with a backup) and the journal begun again; each line carries a
## number, so one already in the state is never applied twice.
##
## ClanStore and WorldStore say what the rows and the state are.

const JOURNAL_MOST := 4_000_000          ## bytes before the state is written out

var folder := ""                         ## "" keeps everything in memory only
var number := 0                          ## of the last change
var dropped := 0                         ## lines not understood at the start
var broken := false                      ## the disk refused: nothing more is taken

var _journal: FileAccess
var _bytes := 0


## The state file's name; also what warnings call it.
func called() -> String:
	return "state"


func version() -> int:
	return 1


func _state() -> Dictionary:
	return {}


func _take(_d: Dictionary) -> void:
	pass


func _apply(_rows: Array) -> void:
	pass


func _row_ok(_r: Array) -> bool:
	return false


## Which parts of the state must be dictionaries for it to be believed.
func _tables() -> Array:
	return []


func open(p_folder: String) -> bool:
	folder = p_folder
	if folder == "":
		return true
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		return false
	var state := folder + "/%s.json" % called()
	if SafeFile.exists(state):
		var d := SafeFile.read_json(state, _parse, called())
		if d.is_empty():
			return false                  # never start empty over a state that cannot be read
		_take(d)
		number = int(d.number)
	_replay(folder + "/journal.jsonl")
	return write_out()


## Writes the whole state and starts the journal again.
func write_out() -> bool:
	if folder == "":
		return true
	if _journal:
		_journal.close()
		_journal = null
	var ok := SafeFile.write_json(folder + "/%s.json" % called(), {"version": version(), "number": number}.merged(_state()), called())
	var path := folder + "/journal.jsonl"
	_journal = FileAccess.open(path, FileAccess.WRITE if ok else FileAccess.READ_WRITE)
	if _journal == null:
		broken = true
		return false
	_journal.seek_end()
	_bytes = _journal.get_length()
	return ok


## Makes a change: on the disk first, then here. False leaves all as it was.
func commit(rows: Array) -> bool:
	if broken:
		return false
	if folder != "":
		var line := JSON.stringify([number + 1, rows])
		_journal.store_line(line)
		_journal.flush()
		if _journal.get_error() != OK:
			broken = true
			push_error("The journal of %s could not be written; no more changes are taken" % called())
			return false
		_bytes += line.length()
	number += 1
	_apply(rows)
	if _bytes > JOURNAL_MOST:
		write_out()
	return true


func close() -> void:
	if folder != "" and not broken:
		write_out()
	if _journal:
		_journal.close()
		_journal = null


func _replay(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var json := JSON.new()
		var v: Variant = json.data if json.parse(line) == OK else null
		if not _line_ok(v):
			dropped += 1
			continue
		if int(v[0]) > number:
			number = int(v[0])
			_apply(v[1])


func _line_ok(v: Variant) -> bool:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != 2 or typeof(v[0]) != TYPE_FLOAT or typeof(v[1]) != TYPE_ARRAY:
		return false
	return (v[1] as Array).all(func(r: Variant) -> bool:
		return typeof(r) == TYPE_ARRAY and (r as Array).size() >= 2 and typeof(r[0]) == TYPE_STRING and _row_ok(r))


func _parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or int(v.get("version", 0)) != version() or typeof(v.get("number")) != TYPE_FLOAT:
		return {}
	return v if _tables().all(func(k: String) -> bool: return typeof(v.get(k)) == TYPE_DICTIONARY) else {}


static func _put(into: Dictionary, id: String, v: Variant) -> void:
	if v == null:
		into.erase(id)
	else:
		into[id] = v
