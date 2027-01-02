class_name EraBeast
extends Node3D
## The animals of a history chapter that are nobody's flock: a mule with or
## without its pack, a rider's horse at its rope, the shepherd's dog, a hen. The mule is the game's horse
## made smaller and longer in the ear; the dog is the wolf's body in a
## shepherd dog's coat; the hen is made here. They stand about and keep to
## their place: nothing in a chapter depends on them.

const HORSE := "res://assets/mounts/horse"
const BARE := HORSE + "/bare.res"        ## the horse without its saddle and bridle (tools/bake_bare_horse.gd)
const WOLF := "res://assets/creatures/Wolf_UAA.glb"
const KINDS := ["mule", "horse", "dog", "hen"]
## Hens' colours: back, breast, tail.
const HENS := [[Color("6f4527"), Color("8c5f35"), Color("2a2320")], [Color("b5ab98"), Color("c4bca9"), Color("8d8475")], [Color("35302c"), Color("4a3f35"), Color("1c1a19")]]
const COMB := Color("8a2c24")
const LEG := Color("a08245")

var kind := ""
var seen := 90.0
var _pose: HorsePose
var _body: Node3D
var _head: Node3D
var _home := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()
var _floor := Callable()

static var _hide: StandardMaterial3D
static var _mane: StandardMaterial3D
static var _coats := {}
static var _dog_mesh: ArrayMesh
static var _fur: ShaderMaterial
static var _hens := {}
static var _feather: StandardMaterial3D


func setup(p_kind: String, at: Vector3, yaw: float, number: int, laden := false, floor_at := Callable()) -> EraBeast:
	kind = p_kind
	name = kind.capitalize()
	position = at
	rotation.y = yaw
	_home = at
	_to = at
	_floor = floor_at
	_rng.seed = 1609 + number
	_t = _rng.randf() * 10.0
	_wait = _rng.randf_range(1.0, 5.0)
	match kind:
		"mule": _mule(number, laden)
		"horse": _horse(number, laden)
		"dog": _dog()
		"hen": _hen(number)
	return self


# --- the mule -----------------------------------------------------------------

func _mule(number: int, laden: bool) -> void:
	var model := (load(HORSE + "/horse.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3(0.90, 0.88, 0.86) * (1.0 + 0.03 * (number % 3 - 1))
	add_child(model)
	_body = model
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	_mule_hide()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _mane if String(mi.name).begins_with("Hair") else _hide
		if mi.name == "Horse":
			mi.mesh = load(BARE)
		mi.visibility_range_end = float(Settings.phone_value(120.0, 220.0))
		mi.lod_bias = float(Settings.phone_value(0.15, 1.0))
		mi.extra_cull_margin = 1.0
	for e in ["earL", "earR"]:
		sk.set_bone_pose_scale(sk.find_bone(e), Vector3(1.25, 1.85, 1.25))
	_stand(sk, number)
	if laden:
		_strap(sk, "mule_pack", "spine1", Vector3(0.0, 1.44, -0.06))


## The coat without shine and the mane, made once for all of them.
static func _mule_hide() -> void:
	if _hide != null:
		return
	_hide = StandardMaterial3D.new()
	_hide.albedo_texture = load(HORSE + "/T_Horse_Grey.webp")
	_hide.albedo_color = Color(0.50, 0.40, 0.31)       # dun brown, no shine
	_hide.normal_enabled = true
	_hide.normal_texture = load(HORSE + "/T_Horse_Normal.webp")
	_hide.roughness = 1.0
	_hide.metallic_specular = 0.2
	_mane = StandardMaterial3D.new()
	_mane.albedo_texture = load(HORSE + "/T_Horse_Hair.webp")
	_mane.albedo_color = Color(0.7, 0.7, 0.72)
	_mane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_mane.alpha_scissor_threshold = 0.32
	_mane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mane.roughness = 0.8


func _stand(sk: Skeleton3D, number: int) -> void:
	_pose = HorsePose.new()
	_pose.setup(sk, 77 + number)
	_pose.neck = 0.12
	_pose.step(0.016, 0.0, 0.0, Callable(), 0.0)
	_strap(sk, "halter", "head", Vector3.ZERO)


## A rider's horse that waits at a rope, no two in a row of one colour.
func _horse(number: int, saddled: bool) -> void:
	var model := (load(HORSE + "/horse.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * (0.97 + 0.02 * (number % 4))
	add_child(model)
	_body = model
	_mule_hide()
	var hue: Color = [Color(0.62, 0.42, 0.28), Color(0.86, 0.84, 0.80), Color(0.34, 0.25, 0.20), Color(0.70, 0.52, 0.36)][number % 4]
	if not _coats.has(number % 4):
		_coats[number % 4] = _hide.duplicate()
		(_coats[number % 4] as StandardMaterial3D).albedo_color = hue
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _mane if String(mi.name).begins_with("Hair") else _coats[number % 4]
		if mi.name == "Horse":
			mi.mesh = load(BARE)
		mi.visibility_range_end = float(Settings.phone_value(90.0, 220.0))
		mi.lod_bias = float(Settings.phone_value(0.15, 1.0))
		mi.extra_cull_margin = 1.0
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	_stand(sk, number)
	if saddled:
		_strap(sk, "high_saddle", "spine1", Vector3(0.0, 1.44, -0.02))


## Something tied to a bone, placed as the animal stands at rest.
static func _strap(sk: Skeleton3D, thing: String, bone: String, at: Vector3) -> void:
	var tie := BoneAttachment3D.new()
	tie.bone_name = bone
	sk.add_child(tie)
	var mi := EraThings.make(thing, 90.0)
	mi.transform = RojanMen.cut_rest(sk, bone).affine_inverse() * Transform3D(Basis.IDENTITY, at)
	tie.add_child(mi)


## Takes the game's working saddle and bridle off a horse and puts on what
## belongs to the chapter's time: a high wooden saddle over a red felt, a
## rope halter, bags behind.
static func harness(horse: RojanHorse) -> void:
	(horse.model.find_child("Horse", true, false) as MeshInstance3D).mesh = load(BARE)
	_strap(horse.skeleton, "halter", "head", Vector3.ZERO)
	_strap(horse.skeleton, "high_saddle", "spine1", Vector3(0.0, 1.44, -0.02))


# --- the dog ------------------------------------------------------------------

func _dog() -> void:
	var model := (load(WOLF) as PackedScene).instantiate() as Node3D
	model.scale = Vector3(0.36, 0.35, 0.33)
	add_child(model)
	_body = model
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if _dog_mesh == null:
			_dog_mesh = _coated(mi.mesh)
		mi.mesh = _dog_mesh
		mi.visibility_range_end = 90.0
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var an: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var clip := an.get_animation(&"Idle_2_HeadLow")
	clip.loop_mode = Animation.LOOP_LINEAR
	an.play(&"Idle_2_HeadLow")
	an.speed_scale = 0.7
	# a shepherd dog's ears are cropped short, where the wolf's stand tall
	an.mixer_applied.connect(func() -> void:
		for e in ["Ear1.L", "Ear1.R"]:
			sk.set_bone_pose_scale(sk.find_bone(e), Vector3(0.9, 0.42, 0.9)))


## The wolf's body rounded off (its faces are flat as made) and coloured as
## a sheep dog of the mountains: tan, paler below, the mask and ears dark.
static func _coated(was: Mesh) -> ArrayMesh:
	var sum := {}
	var box := was.get_aabb()
	var key := func(p: Vector3) -> Vector3i: return Vector3i(((p - box.position) / box.get_longest_axis_size() * 4000.0).round())
	for s in was.get_surface_count():
		var a := was.surface_get_arrays(s)
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var k: Vector3i = key.call(a[Mesh.ARRAY_VERTEX][i])
			sum[k] = sum.get(k, Vector3.ZERO) + a[Mesh.ARRAY_NORMAL][i]
	var out := ArrayMesh.new()
	for s in was.get_surface_count():
		var a := was.surface_get_arrays(s)
		var stem := was.surface_get_material(s).resource_name
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var cols := PackedColorArray()
		var lie := PackedVector2Array()
		var high := PackedVector2Array()
		var real := box.size / box.size.y * 1.35             # m, the dog as it stands
		for i in v.size():
			n[i] = (sum[key.call(v[i])] as Vector3).normalized()
			var t := (v[i] - box.position) / box.size          # x across, y nose to tail, z up
			var c := Color("94784e").lerp(Color("94845f"), smoothstep(0.62, 0.40, t.z))
			c = c.lerp(Color("2b231c"), maxf(smoothstep(0.14, 0.05, t.y), smoothstep(0.88, 0.96, t.z) * smoothstep(0.32, 0.26, t.y)))
			if not stem.begins_with("Main"):
				c = Color("17120e")
			# darker along the back, in shade under the belly and between the legs
			c = c.darkened(0.30 * smoothstep(0.60, 0.80, t.z) * smoothstep(0.20, 0.36, t.y) + 0.34 * smoothstep(0.1, -0.8, n[i].z) * smoothstep(0.2, 0.5, t.z))
			cols.append(c.srgb_to_linear())
			lie.append(Vector2(t.x * real.x, t.y * real.y))
			high.append(Vector2(t.z * real.z, smoothstep(0.50, 0.38, t.z)))
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_TEX_UV] = lie
		a[Mesh.ARRAY_TEX_UV2] = high
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if _fur == null:
			_fur = ShaderMaterial.new()
			_fur.shader = preload("res://world/history/era_fur.gdshader")
		out.surface_set_material(s, _fur)
	return out


static func _feathers() -> StandardMaterial3D:
	if _feather == null:
		_feather = StandardMaterial3D.new()
		_feather.vertex_color_use_as_albedo = true
		_feather.vertex_color_is_srgb = true
		_feather.roughness = 0.95
		_feather.metallic_specular = 0.25
	return _feather


# --- the hen ------------------------------------------------------------------

func _hen(number: int) -> void:
	seen = 45.0
	var coat := number % HENS.size()
	if not _hens.has(coat):
		_hens[coat] = [_hen_body(HENS[coat]), _hen_head(HENS[coat])]
	_body = Node3D.new()
	add_child(_body)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.235, 0.075)
	_body.add_child(_head)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _hens[coat][i]
		mi.visibility_range_end = seen
		(_body if i == 0 else _head).add_child(mi)


static func _shape(parts: Array) -> ArrayMesh:
	var g := MeshGather.new()
	for p: Array in parts:
		var arr: Array
		if p[0] == "cone":                        # from, to, radius, radius, colour
			var cm := CylinderMesh.new()
			cm.radial_segments = 8
			cm.rings = 0
			cm.bottom_radius = p[3]
			cm.top_radius = p[4]
			cm.height = (p[1] as Vector3).distance_to(p[2])
			arr = cm.get_mesh_arrays()
			var up: Vector3 = (p[2] - p[1]).normalized()
			var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
			arr[Mesh.ARRAY_COLOR] = _dyed(arr, p[5])
			g.add(arr, Transform3D(Basis(side, up, side.cross(up)), (p[1] + p[2]) * 0.5))
		else:                                      # middle, half sizes, turn, colour
			var sm := SphereMesh.new()
			sm.radial_segments = 12
			sm.rings = 7
			sm.radius = 1.0
			sm.height = 2.0
			arr = sm.get_mesh_arrays()
			arr[Mesh.ARRAY_COLOR] = _dyed(arr, p[4])
			g.add(arr, Transform3D(Basis.from_euler(p[3]) * Basis.from_scale(p[2]), p[1]))
	var mesh := ArrayMesh.new()
	g.commit(mesh)
	mesh.surface_set_material(0, _feathers())
	return mesh


## Darker underneath and mottled, as feathers are.
static func _dyed(arr: Array, c: Color) -> PackedColorArray:
	var out := PackedColorArray()
	var i := 0
	for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		var k := 0.86 + 0.14 * sin(i * 2.39) + 0.08 * signf(p.y)
		out.append(Color(c.r * k, c.g * k, c.b * k))
		i += 1
	return out


static func _hen_body(c: Array) -> ArrayMesh:
	var parts := [
		["ball", Vector3(0, 0.185, -0.005), Vector3(0.068, 0.066, 0.105), Vector3(-0.22, 0, 0), c[0]],
		["ball", Vector3(0, 0.175, 0.050), Vector3(0.060, 0.064, 0.066), Vector3.ZERO, c[1]],
		["cone", Vector3(0, 0.195, 0.055), Vector3(0, 0.262, 0.088), 0.048, 0.024, c[1]]]
	for s: float in [-1.0, 1.0]:
		parts.append(["ball", Vector3(s * 0.058, 0.192, -0.022), Vector3(0.018, 0.046, 0.085), Vector3(-0.30, 0, 0), c[0] * 0.86])
		parts.append(["cone", Vector3(s * 0.028, 0.0, 0.012), Vector3(s * 0.030, 0.125, 0.0), 0.0055, 0.008, LEG])
		for t: float in [-0.45, 0.0, 0.45]:
			parts.append(["cone", Vector3(s * 0.028, 0.006, 0.010), Vector3(s * 0.028 + sin(t) * 0.045, 0.004, 0.010 + cos(t) * 0.045), 0.005, 0.002, LEG])
	for i in 5:
		var a := (i - 2) * 0.24
		parts.append(["ball", Vector3(sin(a) * 0.030, 0.262 - absf(a) * 0.04, -0.118), Vector3(0.010, 0.066, 0.026), Vector3(-0.62, a * 0.5, a), c[2]])
	return _shape(parts)


static func _hen_head(c: Array) -> ArrayMesh:
	return _shape([
		["cone", Vector3(0, 0.0, 0.0), Vector3(0, 0.060, 0.018), 0.031, 0.021, c[1]],
		["ball", Vector3(0, 0.074, 0.026), Vector3(0.020, 0.021, 0.026), Vector3.ZERO, c[1]],
		["cone", Vector3(0, 0.071, 0.046), Vector3(0, 0.066, 0.070), 0.0075, 0.001, LEG],
		["ball", Vector3(0, 0.100, 0.022), Vector3(0.004, 0.014, 0.022), Vector3.ZERO, COMB],
		["ball", Vector3(0, 0.052, 0.046), Vector3(0.005, 0.012, 0.007), Vector3.ZERO, COMB],
		["ball", Vector3(0.0175, 0.079, 0.034), Vector3(0.003, 0.004, 0.004), Vector3.ZERO, Color("120f0d")],
		["ball", Vector3(-0.0175, 0.079, 0.034), Vector3(0.003, 0.004, 0.004), Vector3.ZERO, Color("120f0d")]])


# --- what they do -------------------------------------------------------------

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > seen:
		return
	_t += delta
	match kind:
		"mule", "horse":
			_pose.look = Vector2(sin(_t * 0.23) * 0.22, 0.0)
			_pose.neck = 0.12 + 0.10 * sin(_t * 0.17)
			_pose.step(delta, 0.0, 0.0, Callable(), 0.0)
		"hen":
			_scratch(delta)


## Pecks, looks up, walks a few steps, never far from where it was put.
func _scratch(delta: float) -> void:
	var way := _to - position
	way.y = 0.0
	if way.length() > 0.04:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(1.0, delta * 7.0))
		position += way.limit_length(delta * 0.42)
		if _floor.is_valid():
			position.y = _floor.call(position.x, position.z)
		_body.rotation.z = sin(_t * 13.0) * 0.05
		_head.position.z = 0.075 + 0.014 * sin(_t * 13.0)
		_head.rotation.x = 0.0
		return
	_body.rotation.z = 0.0
	_wait -= delta
	var peck := fmod(_t, 4.2)
	var down := 0.0
	if peck < 1.8:
		down = 0.72 + 0.28 * maxf(0.0, sin(_t * 11.0))
	_head.rotation.x = lerpf(_head.rotation.x, down * 1.5, minf(1.0, delta * 14.0))
	_body.rotation.x = _head.rotation.x * 0.38
	if _wait <= 0.0:
		_wait = _rng.randf_range(3.0, 8.0)
		var a := _rng.randf() * TAU
		_to = _home + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.3, 1.7)
