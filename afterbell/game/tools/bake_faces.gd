extends SceneTree
## Packs the numbers tools/assets/build_faces.py wrote into the two resources
## the game loads (man.res, woman.res):
##   godot --headless --path game -s res://tools/bake_faces.gd -- WORK_DIR

const OUT := "res://assets/characters/faces/"


func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0].path_join("")
	for sex in ["man", "woman"]:
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + sex + "/data.json"))
		var raw := FileAccess.get_file_as_bytes(dir + sex + "/data.bin")
		var get_ := func(key: String) -> Variant:
			var e: Array = info.arrays[key]
			var part := raw.slice(int(e[0]), int(e[0]) + int(e[1]) * 4)
			return part.to_float32_array() if str(e[2]).ends_with("f4") else part.to_int32_array()
		var f := FaceShapes.new()
		f.base = _v3(get_.call("base"))
		f.weights = _v2(get_.call("weights"))
		f.v_point = get_.call("v_point")
		f.v_uv = _v2(get_.call("v_uv"))
		f.index = get_.call("index")
		f.covered = int(info.covered)
		f.lip = get_.call("mouth")
		for k: String in info.arrays:
			if k.begins_with("grow_"):
				f.grown[k.trim_prefix("grow_")] = get_.call(k)
		f.names = PackedStringArray(info.shapes)
		for i in f.names.size():
			f.at.append(get_.call("s%d_i" % i))
			f.by.append(_v3(get_.call("s%d_d" % i)))
		var hung: Dictionary = info.hair
		var all := {"eyes": info.eyes}
		for k: String in hung:
			all["hair_" + k] = hung[k]
		for k: String in all:
			f.worn[k.trim_prefix("hair_")] = {"ref": get_.call(k + "_ref"), "w": get_.call(k + "_w"), "off": _v3(get_.call(k + "_off")),
				"uv": _v2(get_.call(k + "_uv")), "ix": get_.call(k + "_ix"), "size": all[k]}
		print(sex, " ", f.base.size(), " points, ", f.names.size(), " shapes, saved: ", error_string(ResourceSaver.save(f, OUT + sex + ".res", ResourceSaver.FLAG_COMPRESS)))
	quit()


static func _v3(a: PackedFloat32Array) -> PackedVector3Array:
	return a.to_byte_array().to_vector3_array()


static func _v2(a: PackedFloat32Array) -> PackedVector2Array:
	return a.to_byte_array().to_vector2_array()
