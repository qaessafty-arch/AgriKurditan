extends TestCase
## Detailed set pieces (EnvProps): the temple, the lighthouse, the ruins
## and the outskirts' cliffs stand where they should, can be walked on or
## bumped into, keep off roads and named places, and stay within a phone's
## budget of triangles and texture memory.

var _holder: Node3D


func after_each() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()
	await frames(2)


func _build(id: String) -> RegionBuilder:
	_holder = Node3D.new()
	add_child(_holder)
	var b := RegionBuilder.new(RegionData.region(id))
	for st: Callable in b.build_steps(_holder, false):
		st.call()
	return b


func _props(b: RegionBuilder) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c in b.root.get_children():
		if c is Node3D and String(c.name).begins_with("Prop_"):
			out.append(c)
	return out


func _down(at: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 30.0, at + Vector3.DOWN * 30.0, 1)
	return _holder.get_world_3d().direct_space_state.intersect_ray(q)


func test_the_temple_stands_and_its_floor_and_steps_can_be_walked() -> void:
	var b := _build("greece")
	await physics_frames(2)
	var t := b.root.get_node_or_null("Prop_temple") as Node3D
	assert_true(t != null, "the detailed temple is built")
	var size: Vector3 = t.get_meta("size")
	assert_near(size.y, 11.3, 0.05, "temple height")
	assert_true(size.z > size.x and size.z > 12.0 and size.z < 16.0, "long axis north-south, ~14 m (%s)" % size)
	var c: Vector3 = b.ground(b.data.temple)
	var floor_hit := _down(c + Vector3(0, 0, -2.0))
	assert_false(floor_hit.is_empty(), "the temple floor is solid")
	var floor_y: float = (floor_hit.position as Vector3).y
	assert_true(floor_y > c.y + 0.6, "the floor is raised on its platform (%.2f over %.2f)" % [floor_y, c.y])
	# the ramp over the front steps rises from the ground to the floor
	var front := c.z + size.z * 0.5
	var low := _down(Vector3(c.x, 0, front - 0.4))
	var mid := _down(Vector3(c.x, 0, front - 1.6))
	assert_false(low.is_empty() or mid.is_empty(), "the steps are solid")
	var ly: float = (low.position as Vector3).y
	var my: float = (mid.position as Vector3).y
	assert_true(ly < my and my < floor_y + 0.05, "the steps climb (%.2f, %.2f, %.2f)" % [ly, my, floor_y])
	var slope := rad_to_deg(atan2(floor_y - c.y, 3.2))
	assert_true(slope < 40.0, "walkable slope (%.0f deg)" % slope)


func test_the_lighthouse_and_the_ruins_are_the_detailed_pieces() -> void:
	var b := _build("echo")
	var lh := b.root.get_node_or_null("Prop_lighthouse") as Node3D
	assert_true(lh != null, "the lighthouse")
	var beacon := b.root.get_node("Beacon") as Node3D
	assert_true(beacon.position.y > lh.position.y + 12.0, "the beacon sits in its lantern")
	_holder.queue_free()
	await frames(2)
	b = _build("greece")
	assert_true(b.root.get_node_or_null("Prop_doric") != null, "Doric columns at the ruins")
	assert_true(b.root.get_node_or_null("Prop_ruin_shrine") != null, "the ruined shrine")
	_holder.queue_free()
	await frames(2)
	b = _build("greywood")
	var tower := false
	for p in _props(b):
		tower = tower or String(p.name).begins_with("Prop_tower")
	assert_true(tower, "a ruined tower at the wild ruin")


func test_outskirts_rock_keeps_off_roads_places_and_the_sea() -> void:
	for id: String in ["greece", "ash", "frost", "greywood", "whitepine", "fading_fen", "sunheath"]:
		var b := _build(id)
		assert_true(b.prop_spots.size() >= 2, "%s has outskirts rock (%d)" % [id, b.prop_spots.size()])
		for ps: Array in b.prop_spots:
			var p: Vector2 = ps[0]
			var r: float = ps[1]
			assert_true(b.path_distance(p) >= r + 3.9 or p.distance_to(b.data.get("temple", Vector2.INF)) < 0.1 \
					or p.distance_to(b.data.get("lighthouse", Vector2.INF)) < 0.1,
					"%s: rock at %s clear of the roads" % [id, p])
			assert_true(b.height_at(p.x, p.y) > RegionBuilder.SEA_LEVEL, "%s: on land" % id)
		for nm: String in b.data.areas:
			var a: Dictionary = b.data.areas[nm]
			for ps: Array in b.prop_spots:
				if (ps[0] as Vector2).distance_to(b.data.get("temple", Vector2.INF)) < 0.1:
					continue
				assert_true((ps[0] as Vector2).distance_to(a.center) > float(a.radius) + float(ps[1]),
						"%s: rock keeps out of %s" % [id, nm])
		_holder.queue_free()
		await frames(2)


func test_set_pieces_fit_a_phone_budget() -> void:
	var b := _build("greece")
	var tris := 0
	var textures := {}
	for p in _props(b):
		for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			assert_true(m.visibility_range_end > 0.0, "%s is culled with distance" % p.name)
			var mesh := m.mesh
			for s in mesh.get_surface_count():
				var n: int = mesh.surface_get_array_index_len(s)
				tris += n / 3 if n > 0 else mesh.surface_get_array_len(s) / 3
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				if mat and mat.albedo_texture:
					textures[mat.albedo_texture.resource_path] = mat.albedo_texture
				if mat and mat.normal_texture:
					textures[mat.normal_texture.resource_path] = mat.normal_texture
	print("    greece set pieces: %d triangles, %d textures" % [tris, textures.size()])
	assert_true(tris < 160000, "set pieces under 160k triangles (%d)" % tris)
	for path: String in textures:
		var tex := textures[path] as Texture2D
		var limit := 1024 if path.contains("/temple/") else 512
		assert_true(tex.get_width() <= limit and tex.get_height() <= limit, "%s within %d px (%dx%d)" % [path.get_file(), limit, tex.get_width(), tex.get_height()])
		assert_true(tex.get_image().is_compressed(), "%s is VRAM-compressed" % path.get_file())
