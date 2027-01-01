class_name EraLedges
extends RojanCragMesh
## The Cliff Country's beds of rock (RojanCragMesh, F117) laid over the walls
## of a history chapter's gorge: the same ledges, asked of an EraLand instead
## of Rojan's own ground. `room` says where none may be: a road, a bridge.
##
## Built once behind the loading screen, in squares: shaped ones near by,
## flat ones from there to `FAR`; a phone draws only the flat ones.

const SIDE := 48.0
const NEAR := 120.0
const FAR := 760.0
const PHONE_FAR := 330.0
const WALL := Vector2(0.72, 0.58)


## All of the ledges over `area` (x, z), under one node. `room`: (Vector2) ->
## 0 for none to 1 for whole.
static func over(land: EraLand, area: Rect2, room_at: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "Ledges"
	RojanBeds.ready()
	var mat := RojanCrags.rock_material()
	mat.set_shader_parameter("relief", null)            # Rojan's own shading picture
	var afar := ShaderMaterial.new()
	afar.shader = load("res://world/history/era_ledge_far.gdshader")
	RojanBeds.dress(afar)
	for part: String in ["cliff_alb", "noise_map"]:
		afar.set_shader_parameter(part, mat.get_shader_parameter(part))
	var squares: Array[Vector2] = []
	var x := snappedf(area.position.x, land.STEP)
	while x < area.end.x:
		var z := snappedf(area.position.y, land.STEP)
		while z < area.end.y:
			squares.append(Vector2(x, z))
			z += SIDE
		x += SIDE
	var kinds: Array = [false] if Settings.as_phone else [true, false]
	var made: Array = []
	made.resize(squares.size() * kinds.size())
	var work := func(i: int) -> void:
		var one := EraLedges.new()
		var c: Vector2 = squares[i / kinds.size()]
		one._corner = c
		one._centre = Vector3(c.x + SIDE * 0.5, 0.0, c.y + SIDE * 0.5)
		one._side = SIDE
		one._fine = kinds[i % kinds.size()]
		if one._look(land, room_at):
			one._lay()
		made[i] = one
	var task := WorkerThreadPool.add_group_task(work, made.size())
	while not WorkerThreadPool.is_group_task_completed(task):
		await LoadPacer.breathe()
		if not LoadPacer.on:
			break
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in made.size():
		var one: EraLedges = made[i]
		var arr := one.arrays()
		if arr.is_empty():
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, mat if kinds[i % kinds.size()] else afar)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = one._centre
		var fine: bool = kinds[i % kinds.size()]
		if fine:
			mi.visibility_range_end = NEAR
		else:
			mi.visibility_range_begin = 0.0 if Settings.as_phone else NEAR
			mi.visibility_range_end = PHONE_FAR if Settings.as_phone else FAR
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


## Heights, steepness and downhill, from an EraLand. A gorge is all wall, so
## ledges begin on easier ground than in Rojan; a crumb of rock by itself on a
## slope is left out.
func _look(land: EraLand, room_at: Callable) -> bool:
	const M := 3
	_n = int(_side / COARSE) + 1
	var w := _n + 2 * M
	var g := PackedFloat32Array()
	g.resize(w * w)
	for j in w:
		for i in w:
			g[j * w + i] = land.height(_corner.x + (i - M) * COARSE, _corner.y + (j - M) * COARSE)
	var all := PackedFloat32Array()
	all.resize(w * w)
	for j in range(1, w - 1):
		for i in range(1, w - 1):
			var k := j * w + i
			var d := Vector2(g[k + 1] - g[k - 1], g[k + w] - g[k - w]) / (2.0 * COARSE)
			var keep := smoothstep(WALL.x, WALL.y, 1.0 / sqrt(1.0 + d.length_squared()))
			# no post of rock on a crest; the rim of a gorge is none, it falls one way
			keep *= 1.0 - smoothstep(-0.8, 0.6, g[k] - maxf(maxf(g[k - 1], g[k + 1]), maxf(g[k - w], g[k + w])))
			if keep > 0.0:
				keep *= float(room_at.call(_corner + Vector2(i - M, j - M) * COARSE))
			all[k] = keep
	var any := false
	for j in _n:
		for i in _n:
			var k := (j + M) * w + i + M
			var about := 0
			for q: int in [1, -1, w, -w, w + 1, w - 1, -w + 1, -w - 1]:
				about += int(all[k + q] > 0.45)
			var d := Vector2(g[k + 1] - g[k - 1], g[k + w] - g[k - w])
			var keep := smoothstep(0.35, 0.8, all[k]) if about >= 3 else 0.0
			_h.append(g[k])
			_keep.append(keep)
			_down.append(-d.normalized())
			any = any or keep > 0.0
	return any
