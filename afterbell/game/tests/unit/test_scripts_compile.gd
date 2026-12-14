extends TestCase
## Every script in the project loads and compiles. Catches parse errors in
## files no other test happens to touch (menus, rarely used powers).


func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "addons" or (dir == "res://" and d == "tests"):
			continue
		_collect(dir.path_join(d), out)


func test_every_script_compiles() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	assert_true(files.size() > 50, "found the project's scripts")
	var bad: Array[String] = []
	for f in files:
		var s := load(f) as GDScript
		if s == null or not s.can_instantiate():
			bad.append(f)
	assert_eq(bad, [] as Array[String], "scripts that fail to compile")
