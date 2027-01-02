extends Node
## Photographs each thing in the backpack from its own model, on a clear
## ground, for the page's places: tests/tools/pack_pictures.tscn -- --out=DIR
## Run again when a model changes, then import.

const SIZE := 192
const BRASS := Color("b08a45")
const LEAD := Color("9a6a4a")

var _vp: SubViewport


func _ready() -> void:
	var out := "res://assets/ui/pack"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE) * 3
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("c9ccd2")
	we.environment.ambient_light_energy = 0.55
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment.tonemap_white = 2.5
	_vp.add_child(we)
	for l: Array in [[Vector3(-40, -35, 0), 1.9, Color("fff1dc")], [Vector3(-15, 140, 0), 0.9, Color("cfdcf0")]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(cam)
	var jobs := {"rounds_rifle": [_rounds(0.0062, 0.056, 7), 28.0, 22.0], "rounds_pistol": [_rounds(0.0055, 0.03, 9), 28.0, 26.0], "shells": [_shells(), 28.0, 24.0],
		"dressing": [_scan("medical_tape"), 30.0, 28.0], "painkillers": [_bottle(), 20.0, 12.0], "first_aid": [_scan("medical_box"), 28.0, 24.0],
		"tea": [_scan("plastic_thermos"), 25.0, 10.0], "torch": [_scan("signal_flashlight"), 35.0, 14.0], "grenade": [_grenade(), 30.0, 12.0],
		"binoculars": [_scan("binoculars"), 150.0, 35.0], "field_book": [_scan("binder_notebook"), 20.0, 50.0], "field_cloak": [_mesh(PackModel.cloak()), 32.0, 24.0]}
	for i in PackItems.PACKS.size():
		jobs["pack_%d" % i] = [_mesh(PackModel.mesh(i)), 205.0, 12.0]
	for id: String in jobs:
		if only != "" and not id in only.split(","):
			(jobs[id][0] as Node3D).free()
			continue
		var node: Node3D = jobs[id][0]
		_vp.add_child(node)
		var turn := Basis.from_euler(Vector3(deg_to_rad(-jobs[id][2]), deg_to_rad(jobs[id][1]), 0))
		cam.basis = turn
		var box := _bounds(node, turn)
		cam.size = maxf(box.size.x, box.size.y) * 1.1
		cam.near = 0.01
		cam.far = 20.0
		cam.position = turn * (box.get_center() + Vector3(0, 0, 5))
		for k in 5:
			await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s.png" % [out, id])
		print("PICTURE ", id, " ", box.size)
		node.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Its box as the camera sees it.
func _bounds(node: Node3D, turn: Basis) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for v in m.mesh.get_faces():
			var p := turn.inverse() * (m.transform * v)
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
	return box


func _mesh(m: Mesh, xf := Transform3D.IDENTITY, col: Variant = null, metal := 0.0, rough := 0.6) -> Node3D:
	var root := Node3D.new()
	_put(root, m, xf, col, metal, rough)
	return root


func _put(root: Node3D, m: Mesh, xf: Transform3D, col: Variant = null, metal := 0.0, rough := 0.6) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	if col != null:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.metallic = metal
		mat.roughness = rough
		mi.material_override = mat
	root.add_child(mi)


func _scan(asset: String) -> Node3D:
	return _mesh(load(HomesteadThings.SCAN % [asset, asset]))


func _tube(root: Node3D, at: Vector3, r0: float, r1: float, h: float, col: Color, metal := 0.0, rough := 0.5) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = 28
	_put(root, c, Transform3D(Basis.IDENTITY, at + Vector3.UP * h * 0.5), col, metal, rough)


func _rounds(r: float, tall: float, n: int) -> Node3D:
	var root := Node3D.new()
	for i in n:
		var row := i % 3
		var at := Vector3((row - 1) * r * 2.35 + (0.4 if (i / 3) % 2 else 0.0) * r, 0, (i / 3) * r * 2.2)
		_tube(root, at, r * 1.03, r * 1.03, tall * 0.03, BRASS.darkened(0.25), 0.7, 0.4)
		_tube(root, at + Vector3.UP * tall * 0.03, r, r * 0.97, tall * 0.62, BRASS, 0.7, 0.32)
		_tube(root, at + Vector3.UP * tall * 0.65, r * 0.97, r * 0.72, tall * 0.07, BRASS, 0.7, 0.32)
		_tube(root, at + Vector3.UP * tall * 0.72, r * 0.68, r * 0.5, tall * 0.18, LEAD, 0.6, 0.35)
		_tube(root, at + Vector3.UP * tall * 0.9, r * 0.5, r * 0.12, tall * 0.1, LEAD, 0.6, 0.35)
	return root


func _shells() -> Node3D:
	var root := Node3D.new()
	for i in 5:
		var at := Vector3(((i % 3) - 1) * 0.0225 + (0.011 if i > 2 else 0.0), 0, (i / 3) * 0.021)
		_tube(root, at, 0.0102, 0.0102, 0.014, BRASS, 0.7, 0.35)
		_tube(root, at + Vector3.UP * 0.014, 0.0098, 0.0098, 0.046, Color("8e2a20"), 0.0, 0.45)
		_tube(root, at + Vector3.UP * 0.06, 0.0098, 0.0075, 0.003, Color("742019"), 0.0, 0.5)
	return root


func _bottle() -> Node3D:
	var root := Node3D.new()
	_tube(root, Vector3.ZERO, 0.024, 0.024, 0.058, Color("b5631f"), 0.0, 0.22)
	_tube(root, Vector3.UP * 0.012, 0.0246, 0.0246, 0.034, Color("e6e1d3"), 0.0, 0.7)
	_tube(root, Vector3.UP * 0.02, 0.0248, 0.0248, 0.008, Color("4b6a50"), 0.0, 0.7)
	_tube(root, Vector3.UP * 0.058, 0.024, 0.018, 0.006, Color("b5631f"), 0.0, 0.22)
	_tube(root, Vector3.UP * 0.063, 0.0215, 0.0215, 0.016, Color("ece8dc"), 0.0, 0.5)
	return root


func _grenade() -> Node3D:
	return _mesh(Grenade.mesh())
