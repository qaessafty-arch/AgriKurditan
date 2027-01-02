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
## On easier ground a thick bed reaches metres out into the air: a loose slab.
const WALL := Vector2(0.56, 0.42)
const CRUMB := 24                  ## points of the ground, 16 square metres each


var _high := PackedFloat32Array()        ## the highest ground about: no bed stands over the rim


## All of the ledges over `area` (x, z), under one node. `room`: (Vector2) ->
## 0 for none to 1 for whole. `lava` 1: black basalt, not limestone.
static func over(land: EraLand, area: Rect2, room_at: Callable, lava := 0.0) -> Node3D:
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
	for m: ShaderMaterial in [mat, afar]:
		m.set_shader_parameter("lava", lava)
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
## ledges keep to what is really steep; a crumb of rock by itself on a
## slope is left out.
func _look(land: EraLand, room_at: Callable) -> bool:
	const M := 7                      # so far past its own edge a patch is measured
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
	var whole := PackedFloat32Array()
	whole.resize(w * w)
	for j in range(1, w - 1):
		for i in range(1, w - 1):
			var k := j * w + i
			var about := 0
			for q: int in [1, -1, w, -w, w + 1, w - 1, -w + 1, -w - 1]:
				about += int(all[k + q] > 0.45)
			whole[k] = smoothstep(0.35, 0.8, all[k]) if about >= 4 else 0.0
	_drop_crumbs(whole, w)
	var any := false
	for j in _n:
		for i in _n:
			var k := (j + M) * w + i + M
			var d := Vector2(g[k + 1] - g[k - 1], g[k + w] - g[k - w])
			var keep := whole[k]
			_h.append(g[k])
			var high := g[k]
			for q: int in [1, -1, w, -w, w + 1, w - 1, -w + 1, -w - 1]:
				high = maxf(high, g[k + q])
			_high.append(high + 0.5)
			_keep.append(keep)
			_down.append(-d.normalized())
			any = any or keep > 0.0
	return any


## A patch of fewer than `CRUMB` points by itself hung in a smooth wall like a
## picture. One that goes on past what is seen here is not small.
static func _drop_crumbs(keep: PackedFloat32Array, w: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * w)
	for start in w * w:
		if seen[start] or keep[start] <= 0.0:
			continue
		var patch: Array[int] = [start]
		seen[start] = 1
		var goes_on := false
		var n := 0
		while n < patch.size():
			var k := patch[n]
			n += 1
			var i := k % w
			var j := k / w
			goes_on = goes_on or i < 2 or j < 2 or i > w - 3 or j > w - 3
			for q: int in [1, -1, w, -w]:
				if k + q >= 0 and k + q < w * w and not seen[k + q] and keep[k + q] > 0.0:
					seen[k + q] = 1
					patch.append(k + q)
		if not goes_on and patch.size() < CRUMB:
			for k in patch:
				keep[k] = 0.0


## A face looks away from its own bed. Downhill is the same thing on a long
## wall, but where the rock ends beside a road or a bridge it ends in a block,
## and the sides of that looked inwards: one saw through to a slab on two legs.
func _outward(part: Array, a: Array, b: Array) -> Vector2:
	var mid := Vector2.ZERO
	for p: Array in part:
		mid += p[0]
	return ((a[0] as Vector2) + (b[0] as Vector2)) * 0.5 - mid / part.size()


func _crest(at_k: PackedInt32Array, share: PackedFloat32Array) -> float:
	var high := 0.0
	for q in 4:
		high += _high[at_k[q]] * share[q]
	return high
