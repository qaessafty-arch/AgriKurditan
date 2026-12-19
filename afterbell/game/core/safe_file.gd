class_name SafeFile
extends RefCounted
## Atomic JSON saves shared by every save file (Campaign, GameState).
##
## A save is written beside the old one (.tmp) and renamed over it only once
## complete; the previous good save is kept as .bak. A crash or a full disk
## mid-write can then never leave a half-written save as the only copy.


## Writes `data` as JSON to `path`. Returns false, keeping the previous save,
## if anything fails.
static func write_json(path: String, data: Variant, label := "save") -> bool:
	var tmp := ProjectSettings.globalize_path(path + ".tmp")
	var main := ProjectSettings.globalize_path(path)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write %s (%s)" % [label, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		push_warning("%s write failed; the previous save is kept" % label.capitalize())
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(main):
		var bak := main + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(main, bak)
	if DirAccess.rename_absolute(tmp, main) != OK:
		push_warning("Could not move the new %s into place" % label)
		return false
	return true


## The first of `path` and its backup that `parse` accepts (parse returns
## {} for invalid data). {} if neither can be used.
static func read_json(path: String, parse: Callable, label := "save") -> Dictionary:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var v: Dictionary = parse.call(JSON.parse_string(FileAccess.get_file_as_string(p)))
		if not v.is_empty():
			if p != path:
				push_warning("%s was invalid; restored the backup" % label.capitalize())
			return v
		push_warning("%s %s is invalid and was ignored" % [label.capitalize(), p.get_file()])
	return {}


## True when the save or its backup exists.
static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


## Removes the save, its backup and any half-written file.
static func remove(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
