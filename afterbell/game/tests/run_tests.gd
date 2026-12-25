extends Node
## Headless test runner. Exit code 0 = all passed.
##   godot --headless res://tests/run_tests.tscn [-- --filter=name] [--seed=N] [--part=i/n]
##
## Every test starts from the same random seed (--seed, else TEST_SEED,
## else 1), so a run repeats exactly when the clock is fixed too
## (tools/run_tests.sh). Pass other seeds to look for luck in a test.

const DIR := "res://tests/unit/"


## A script error ends the test it happens in at once, with every check
## before it passed: it has to count, or a crash reads as a pass.
class Crashes extends Logger:
	var seen: PackedStringArray = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			lock.lock()
			seen.append("script error: %s (%s, %s:%d)" % [rationale if rationale != "" else code, function, file.get_file(), line])
			lock.unlock()

	func take() -> PackedStringArray:
		lock.lock()
		var out := seen.duplicate()
		seen.clear()
		lock.unlock()
		return out


func _ready() -> void:
	# Every test run uses a scratch save, so tests that start the real game
	# can never overwrite a player's progress.
	GameState.save_path = "user://test_afterbell_save.json"
	GameState.delete_save()
	Campaign.save_path = "user://test_afterbell_campaign.json"
	Campaign.autosave_enabled = false
	RojanSave.path = "user://test_rojan_save.json"
	Campaign.new_campaign()
	var filter := ""
	var part := 0
	var parts := 1
	var base_seed := int(OS.get_environment("TEST_SEED")) if OS.get_environment("TEST_SEED").is_valid_int() else 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--filter="):
			filter = a.trim_prefix("--filter=")
		elif a.begins_with("--seed=") and a.trim_prefix("--seed=").is_valid_int():
			base_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--part="):          # --part=2/4: every fourth file
			var bits := a.trim_prefix("--part=").split("/")
			part = int(bits[0]) - 1
			parts = maxi(1, int(bits[1]) if bits.size() > 1 else 1)
	print("seed %d" % base_seed)
	var files: PackedStringArray = []
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	var total := 0
	var failed := 0
	var all_failures: PackedStringArray = []
	var started := Time.get_ticks_msec()
	var crashes := Crashes.new()
	OS.add_logger(crashes)
	for i in files.size():
		var f := files[i]
		if i % parts != part:
			continue
		var script: GDScript = load(DIR + f)
		if script == null or not script.can_instantiate():
			print("  FAIL %s does not load" % f)
			all_failures.append("%s: failed to load" % f)
			failed += 1
			continue
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			var mname: String = m["name"]
			if mname.begins_with("test_") and not methods.has(mname) and (filter == "" or (f + ":" + mname).contains(filter)):
				methods.append(mname)
		for mname in methods:
			var tc: TestCase = script.new()
			tc.name = f.get_basename()
			add_child(tc)
			tc.current_test = "%s:%s" % [f.get_basename(), mname]
			seed(base_seed)
			await tc.before_each()
			await tc.call(mname)
			await tc.after_each()
			total += 1
			tc.failures.append_array(crashes.take())
			if tc.failures.is_empty():
				print("  PASS ", tc.current_test)
			else:
				failed += 1
				print("  FAIL ", tc.current_test)
				for msg in tc.failures:
					print("       ", msg)
				all_failures.append_array(tc.failures)
			tc.queue_free()
			await get_tree().process_frame
	print("\n%d tests, %d failed (%.1fs)" % [total, failed, (Time.get_ticks_msec() - started) / 1000.0])
	GameState.delete_save()
	get_tree().quit(0 if failed == 0 else 1)
