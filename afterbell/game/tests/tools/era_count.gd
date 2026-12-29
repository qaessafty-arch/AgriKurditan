extends Node
## Where a chapter's triangles are: every mesh under its place, summed by part.
func _ready() -> void:
	var land := DimdimLand.new()
	add_child(land)
	land.survey()
	land.material = EraLand.ground_material()
	var t := Time.get_ticks_msec()
	var fort := DimdimFort.new(land)
	add_child(fort)
	await fort.build()
	print("fort ms ", Time.get_ticks_msec() - t)
	var c := DimdimCountry.new(land)
	add_child(c)
	t = Time.get_ticks_msec()
	c.village = Node3D.new()
	c.add_child(c.village)
	c._village()
	print("village ms ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	c.siege = Node3D.new()
	c.add_child(c.siege)
	c._camp()
	c._works()
	print("siege ms ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	c.green = EraGreen.new(land)
	c.add_child(c.green)
	c._plants()
	print("plants ms ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	await c.green.grass(c._grassy, c._walked)
	print("grass ms ", Time.get_ticks_msec() - t)
	for top: Node in [fort, c]:
		for part in top.get_children():
			var sum := 0
			var n := 0
			for m: Node in part.find_children("*", "GeometryInstance3D", true, false) + ([part] if part is GeometryInstance3D else []):
				var mesh: Mesh = null
				var k := 1
				if m is MeshInstance3D:
					mesh = m.mesh
				elif m is MultiMeshInstance3D:
					mesh = m.multimesh.mesh
					k = m.multimesh.instance_count
				if mesh:
					n += 1
					for s in mesh.get_surface_count():
						sum += k * mesh.surface_get_array_index_len(s) / 3 if mesh is ArrayMesh else 0
			if sum > 8000:
				print("%s/%s %d tris in %d" % [top.name, part.name, sum, n])
	get_tree().quit()
