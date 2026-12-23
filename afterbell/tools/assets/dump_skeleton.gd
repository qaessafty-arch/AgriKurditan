extends SceneTree
## Writes the game skeleton's rest pose for build_people.py:
##   godot --headless --path game -s ../tools/assets/dump_skeleton.gd -- OUT.json


func _init() -> void:
	var n := (load("res://assets/characters/body/Superhero_Female_FullBody.gltf") as PackedScene).instantiate()
	var sk: Skeleton3D = n.get_node("Armature/Skeleton3D")
	var out := {}
	for i in sk.get_bone_count():
		var t := sk.get_bone_global_rest(i)
		var b := t.basis
		out[sk.get_bone_name(i)] = {"p": [t.origin.x, t.origin.y, t.origin.z],
			"b": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z],
			"parent": sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else ""}
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out, " "))
	n.free()
	quit()
