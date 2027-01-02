extends Node3D
## Outside models in a row to judge before importing: --files=a.glb,b.glb (each scaled to 1.6 m long).
func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(9.5, "clear")
	var files := str(args.files).split(",")
	for i in files.size():
		var d := GLTFDocument.new()
		var st := GLTFState.new()
		if d.append_from_file(files[i], st) != OK:
			continue
		var n := d.generate_scene(st) as Node3D
		add_child(n)
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			var l: PackedStringArray = (ap[0] as AnimationPlayer).get_animation_list()
			print("ROW ", files[i].get_file(), " ", l)
			(ap[0] as AnimationPlayer).play(l[0])
			(ap[0] as AnimationPlayer).seek(0.3, true)
		var b := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var t := m.global_transform * m.get_aabb()
			b = t if b.size == Vector3.ZERO else b.merge(t)
		var s := 1.5 / maxf(b.size.x, maxf(b.size.y, b.size.z))
		n.scale *= s
		n.position = Vector3((i % 4 - 1.5) * 1.9, -(i / 4) * 1.7, 0) - b.get_center() * s
		var h := Node3D.new()
		add_child(h)
		h.position = Vector3((i % 4 - 1.5) * 1.9, 0, 0)
		n.reparent(h)
		h.rotation.y = 0.6
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(0, -1.5, 8.2), Vector3(0, -1.7, 0))
	cam.make_current()
