extends TestCase
## The export presets for players (docs/LAUNCH.md): they carry no "testing"
## feature, so the performance test stays out of a build for players (F32),
## and they keep the same identity and settings as the owner's test presets.

const PRESETS := "res://export_presets.cfg"


func _presets() -> Dictionary:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(PRESETS), OK, "export_presets.cfg loads")
	var by_name := {}
	for section: String in cfg.get_sections():
		if section.count(".") == 1:   # "preset.N", not "preset.N.options"
			by_name[str(cfg.get_value(section, "name"))] = section
	return {"cfg": cfg, "by_name": by_name}


func test_player_presets_exist_without_the_testing_feature() -> void:
	var p := _presets()
	var cfg: ConfigFile = p.cfg
	for preset_name: String in ["Android (players)", "Windows Desktop (players)"]:
		assert_true(p.by_name.has(preset_name), "%s exists" % preset_name)
		var features := str(cfg.get_value(p.by_name[preset_name], "custom_features", ""))
		assert_false("testing" in features, "%s has no testing feature" % preset_name)


func test_player_presets_match_the_test_presets() -> void:
	var p := _presets()
	var cfg: ConfigFile = p.cfg
	for pair: Array in [["Android", "Android (players)"], ["Windows Desktop", "Windows Desktop (players)"]]:
		var a: String = p.by_name[pair[0]] + ".options"
		var b: String = p.by_name[pair[1]] + ".options"
		for key: String in cfg.get_section_keys(a):
			assert_eq(cfg.get_value(b, key), cfg.get_value(a, key), "%s: %s" % [pair[1], key])
