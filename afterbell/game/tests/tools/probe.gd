extends SceneTree
func _init() -> void:
	for p in ["res://assets/characters/body/Superhero_Female_FullBody.gltf", "res://assets/characters/outfit_ranger/Female_Ranger.gltf", "res://assets/characters/hair/Hair_Long.gltf", "res://assets/characters/anim/UAL1_Standard.glb", "res://assets/nature/CommonTree_1.gltf"]:
		var s: PackedScene = load(p)
		var n := s.instantiate()
		print("== ", p)
		_dump(n, 0)
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			var a := ap.get_animation(ap.get_animation_list()[1])
			print("  anim ", ap.get_animation_list().size(), " track0 ", a.track_get_path(0), " len ", a.length)
		n.free()
	quit()
func _dump(n: Node, d: int) -> void:
	if d > 4: return
	var extra := ""
	if n is MeshInstance3D:
		var m := n as MeshInstance3D
		extra = " surf=%d aabb=%s skin=%s" % [m.mesh.get_surface_count(), m.get_aabb().size, m.skin != null]
	print("  ".repeat(d), n.name, " <", n.get_class(), ">", extra)
	for c in n.get_children():
		_dump(c, d + 1)
