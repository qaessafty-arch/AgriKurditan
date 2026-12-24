class_name ClanStore
extends RefCounted
## The clan server's file: accounts, clans, their chat and reports.
##
## Every change is one line at the end of a journal, written and flushed
## before it counts, holding all the rows it touches: a change is either
## whole on the disk or it never happened. A line cut short by a crash is
## dropped at the next start. Now and then the whole state is written out
## (SafeFile, with a backup) and the journal begun again; each line carries a
## number, so one already in the state is never applied twice.
##
## Rows: ["a", id, account] ["c", id, clan] (null removes) ["m", clan, line]
## ["r", report].

const VERSION := 1
const JOURNAL_MOST := 4_000_000          ## bytes before the state is written out
const CHAT_KEPT := 60
const REPORTS_KEPT := 500

var accounts := {}
var clans := {}
var chat := {}                           ## clan id -> its last lines
var reports: Array = []
var folder := ""                         ## "" keeps everything in memory only
var number := 0                          ## of the last change
var dropped := 0                         ## lines not understood at the start
var broken := false                      ## the disk refused: nothing more is taken

var _journal: FileAccess
var _bytes := 0


func open(p_folder: String) -> bool:
	folder = p_folder
	if folder == "":
		return true
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		return false
	var state := folder + "/clans.json"
	if SafeFile.exists(state):
		var d := SafeFile.read_json(state, _parse, "clan state")
		if d.is_empty():
			return false                  # never start empty over a state that cannot be read
		accounts = d.accounts
		clans = d.clans
		chat = d.chat
		reports = d.reports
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
	var ok := SafeFile.write_json(folder + "/clans.json", {"version": VERSION, "number": number,
		"accounts": accounts, "clans": clans, "chat": chat, "reports": reports}, "clan state")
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
			push_error("Clan journal could not be written; no more changes are taken")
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


func _apply(rows: Array) -> void:
	for r: Array in rows:
		match r[0]:
			"a":
				_put(accounts, r[1], r[2])
			"c":
				_put(clans, r[1], r[2])
				if r[2] == null:
					chat.erase(r[1])
			"m":
				var lines: Array = chat.get_or_add(r[1], [])
				lines.append(r[2])
				while lines.size() > CHAT_KEPT:
					lines.pop_front()
			"r":
				reports.append(r[1])
				while reports.size() > REPORTS_KEPT:
					reports.pop_front()


static func _put(into: Dictionary, id: String, v: Variant) -> void:
	if v == null:
		into.erase(id)
	else:
		into[id] = v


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


static func _line_ok(v: Variant) -> bool:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != 2 or typeof(v[0]) != TYPE_FLOAT or typeof(v[1]) != TYPE_ARRAY:
		return false
	for r: Variant in v[1]:
		if typeof(r) != TYPE_ARRAY or (r as Array).size() < 2:
			return false
		if r[0] in ["a", "c"]:
			if r.size() != 3 or typeof(r[1]) != TYPE_STRING or not (r[2] == null or typeof(r[2]) == TYPE_DICTIONARY):
				return false
		elif r[0] == "m":
			if r.size() != 3 or typeof(r[1]) != TYPE_STRING or typeof(r[2]) != TYPE_DICTIONARY:
				return false
		elif r[0] != "r" or typeof(r[1]) != TYPE_DICTIONARY:
			return false
	return true


static func _parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or int(v.get("version", 0)) != VERSION or typeof(v.get("number")) != TYPE_FLOAT:
		return {}
	for k: String in ["accounts", "clans", "chat"]:
		if typeof(v.get(k)) != TYPE_DICTIONARY:
			return {}
	return v if typeof(v.get("reports")) == TYPE_ARRAY else {}
