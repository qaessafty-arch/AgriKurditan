extends Node
## How high the boots' soles stand in each clip (m; less than 0 is in the
## ground), for Footing's tables: the lowest and the middle over the clip of
## the lower sole.
##   godot --headless --path game res://tests/tools/sole_height.tscn [-- --woman]


func _ready() -> void:
	var m := CharacterModel.new()
	m.outfit = "peshmerga"
	if "--woman" in OS.get_cmdline_user_args():
		m.outfit_variant = "2"
	m.merge = false
	add_child(m)
	await get_tree().process_frame
	var sk := m.skeleton
	var boots := (sk.get_node("Boots") if sk.has_node("Boots") else sk.get_node("W_Boots")) as MeshInstance3D
	var a := boots.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var lowest: Array[int] = []      # the sole's corners are enough
	for i in v.size():
		if v[i].y < 0.06:
			lowest.append(i)
	for n in m.anim_player.get_animation_list():
		m.anim_player.play(n)
		var all := PackedFloat32Array()
		var long := m.anim_player.get_animation(n).length
		for s in 12:
			m.anim_player.seek(long * s / 12.0, true)
			var at: Array[Transform3D] = []
			for k in boots.skin.get_bind_count():
				at.append(sk.get_bone_global_pose(sk.find_bone(boots.skin.get_bind_name(k))) * boots.skin.get_bind_pose(k))
			var low := 9.0
			for i in lowest:
				var p := Vector3.ZERO
				for k in 4:
					p += at[b[i * 4 + k]] * v[i] * w[i * 4 + k]
				low = minf(low, p.y)
			all.append(low)
		all.sort()
		print("SOLE %-24s low %.3f mid %.3f high %.3f" % [n, all[0], all[6], all[11]])
	get_tree().quit()
