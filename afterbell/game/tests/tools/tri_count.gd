extends Node
## Triangles of one fighter, part by part.
func _ready() -> void:
	Settings.set_value("graphics/quality", "medium", false)
	for whole in [false, true]:
		var m := CharacterModel.new()
		m.outfit = "peshmerga"
		m.outfit_variant = "0"
		m.merge = whole
		add_child(m)
		var all := 0
		for mi in m.meshes():
			var t := 0
			for s in mi.mesh.get_surface_count():
				t += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			all += t
			print("TRI ", mi.name, " ", t)
		print("TRI all ", all)
	get_tree().quit()
