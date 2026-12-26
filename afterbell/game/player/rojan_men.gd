class_name RojanMen
extends RefCounted
## Men for Rojan: the project's only full CC0 body is a woman's, so a man is
## that rig with a man's head and neck (assets/characters/men, made from
## MakeHuman's CC0 data by tools/assets/build_heads.py), and
## PeopleKit's clothes and hands, which are cut for a man. Skin, eyes, brows
## and beard share one texture, so a man is two draws: cloth and skin.

const HEADS := "res://assets/characters/men/men_heads.glb"
## The heads' skins with the hands' below them (tools/assets/build_people.py).
const SKIN := "res://assets/characters/people/T_Men.png"
const RELIEF := "res://assets/characters/people/T_Men_Normal.png"
const ROUGH := "res://assets/characters/people/T_Men_Rough.png"
const HEADS_SHARE := 2.0 / 3.0      ## of the texture's height; the hands have the rest
const NAMES := ["adult", "young", "bearded", "elder", "woman", "matron"]
const WOMEN := ["woman", "matron"]
const BONES := ["Head", "neck_01", "spine_03"]
## The library's skeleton is a woman's. A man's shoulders are further apart
## and his hips closer (m, each side). The clips only turn these bones, so
## they play as before. tools/assets/people_body.py cuts his clothes to the
## same two numbers.
const SHOULDER := 0.024
const HIP := -0.014

static var _meshes := {}
static var _skin: StandardMaterial3D


static func skin_material() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.albedo_texture = load(SKIN)
		_skin.normal_enabled = true
		_skin.normal_texture = load(RELIEF)
		_skin.roughness = 1.0
		_skin.roughness_texture = load(ROUGH)
		_skin.metallic_specular = 0.4
	return _skin


## Gives a skeleton a man's shoulders and hips. Doing it twice changes nothing.
static func frame(sk: Skeleton3D) -> void:
	if sk.has_meta(&"man"):
		return
	sk.set_meta(&"man", true)
	for joint: Array in [["upperarm_l", SHOULDER], ["upperarm_r", -SHOULDER], ["thigh_l", HIP], ["thigh_r", -HIP]]:
		var i := sk.find_bone(joint[0])
		var over := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.inverse()
		var rest := sk.get_bone_rest(i)
		rest.origin += over * Vector3(joint[1], 0.0, 0.0)
		sk.set_bone_rest(i, rest)
		sk.set_bone_pose_position(i, rest.origin)


## Swaps the base body for the person `who`: their head and hands.
static func wear_head(sk: Skeleton3D, who: String) -> void:
	for part in ["Eyes", "Eyebrows"]:
		var p := sk.get_node_or_null(part)
		if p:
			sk.remove_child(p)
			p.free()
	var body := sk.get_node_or_null("Superhero_Female") as MeshInstance3D
	if body:
		sk.remove_child(body)
		body.free()
	PeopleKit.hands(sk, NAMES.find(who), NAMES.size(), WOMEN.has(who), skin_material())
	add_head(sk, who)


## The head alone, with the bones it hangs on.
static func add_head(sk: Skeleton3D, who: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Man"
	mi.mesh = _head(who)
	var skin := Skin.new()
	for b: String in BONES:
		skin.add_named_bind(b, sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
	mi.skin = skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## The head's mesh with its bone weights read back from UV2.
static func _head(who: String) -> ArrayMesh:
	if _meshes.has(who):
		return _meshes[who]
	var root := (load(HEADS) as PackedScene).instantiate()
	var src := (root.get_node(who) as MeshInstance3D).mesh
	var a := src.surface_get_arrays(0)
	var shapes := src.surface_get_blend_shape_arrays(0)
	root.free()
	var w: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for p in w:
		bones.append_array([0, 1, 2, 0])
		weights.append_array([p.x, p.y, maxf(0.0, 1.0 - p.x - p.y), 0.0])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_INDEX]:
		out[ch] = a[ch]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i].y *= HEADS_SHARE
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	var im := ImporterMesh.new()
	# what the face can do (PersonFace)
	var moves: Array[Array] = []
	im.set_blend_shape_mode(src.blend_shape_mode)
	for i in shapes.size():
		im.add_blend_shape(src.get_blend_shape_name(i))
		var to := []
		to.resize(Mesh.ARRAY_MAX)
		for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT]:
			to[ch] = shapes[i][ch]
		moves.append(to)
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out, moves, {}, skin_material())
	im.generate_lods(60.0, 25.0, [])
	var m := im.get_mesh()
	_meshes[who] = m
	return m
