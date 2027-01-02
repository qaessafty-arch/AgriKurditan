class_name RojanMen
extends RefCounted
## A person's head on the game's skeleton, and the skeleton's own lengths for a
## man (the library's is a woman's). Men's heads are RealMen's; women's are made
## from MakeHuman's CC0 data by tools/assets/build_heads.py. Skin, eyes and brows
## share one texture, so a person is two draws: cloth and skin.

const HEADS := "res://assets/characters/men/men_heads.glb"
## The heads' skins with the hands' below them (tools/assets/build_people.py).
const SKIN := "res://assets/characters/people/T_Men.png"
const RELIEF := "res://assets/characters/people/T_Men_Normal.png"
const ROUGH := "res://assets/characters/people/T_Men_Rough.png"
const HEADS_SHARE := 2.0 / 3.0      ## of the texture's height; the hands have the rest
const NAMES := ["adult", "young", "bearded", "elder", "woman", "matron"]
const WOMEN := ["woman", "matron", "widow"]
const BONES := ["Head", "neck_01", "spine_03"]
## The base body's skeleton is a slight woman's, and not the one the clips were
## recorded on: its hips lie 5 cm further back, its shoulders are 8 cm closer. A
## man gets the clips' own skeleton with a real man's lengths, as it stands in
## real_men.glb (tools/assets/real_men/rocketbox_rig.py, F152).
##
## The older clothes (people.glb, FieldClothes' folds, hair) were cut to the
## base body with these steps added to its joints (m, his left: +X; the right
## mirrors it). They hang by where that body had its joints (`cut_rest`) and so
## come along to the real ones.
const FRAME := {
	"spine_01": Vector3(0.0, 0.0072, 0.0),
	"spine_02": Vector3(0.0, 0.0144, 0.0),
	"spine_03": Vector3(0.0, 0.0227, 0.0),
	"neck_01": Vector3(0.0, 0.0354, 0.0),
	"Head": Vector3(0.0, 0.0354, 0.0),
	"clavicle": Vector3(0.0, 0.0318, 0.0),
	"upperarm": Vector3(0.0354, 0.031, 0.0),
	"lowerarm": Vector3(0.0791, 0.031, 0.0),
	"hand": Vector3(0.0999, 0.031, 0.0),
	"thigh": Vector3(-0.0164, 0.0, 0.0),
	"calf": Vector3(-0.0164, 0.0, 0.0),
	"foot": Vector3(-0.0164, 0.0, 0.0),
}

static var _meshes := {}
static var _skin: StandardMaterial3D


static func files() -> Array:
	return [HEADS, SKIN, RELIEF, ROUGH] + RealMen.files()


## The skin the women share, head and hands.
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


## How far a man's `bone` was from the base body's when the older clothes were cut.
static func moved(bone: String) -> Vector3:
	if FRAME.has(bone):
		return FRAME[bone]
	var by: Vector3 = FRAME.get(bone.trim_suffix("_l").trim_suffix("_r"), Vector3.ZERO)
	return Vector3(-by.x, by.y, by.z) if bone.ends_with("_r") else by


## Gives a skeleton a man's or a woman's real bones. Doing it twice changes nothing.
static func frame(sk: Skeleton3D, woman := false) -> void:
	if is_real(sk):
		return
	if _cut.is_empty():
		_measure(sk)
	sk.set_meta(&"woman" if woman else &"man", true)
	var real: Dictionary = _hers if woman else _real
	var at := {}
	for i in sk.get_bone_count():      # parents come before their children
		var bone := sk.get_bone_name(i)
		var up := sk.get_bone_parent(i)
		var over: Transform3D = at[up] if up >= 0 else Transform3D.IDENTITY
		var own: Transform3D = over.affine_inverse() * (real[bone] as Transform3D) if real.has(bone) else sk.get_bone_rest(i)
		at[i] = over * own
		sk.set_bone_rest(i, own)
		sk.set_bone_pose_position(i, own.origin)
		sk.set_bone_pose_rotation(i, own.basis.get_rotation_quaternion())


## Where `bone` rests in the body the older clothes were cut on (skeleton space).
static func cut_rest(sk: Skeleton3D, bone: String) -> Transform3D:
	if is_real(sk):
		return _cut[bone] if is_man(sk) else _cut_hers[bone]
	return sk.get_bone_global_rest(sk.find_bone(bone))


static func _measure(sk: Skeleton3D) -> void:
	for i in sk.get_bone_count():
		var b := i      # fingers go with the hand, toes with the foot
		while b >= 0 and moved(sk.get_bone_name(b)) == Vector3.ZERO:
			b = sk.get_bone_parent(b)
		var t := sk.get_bone_global_rest(i)
		_cut_hers[sk.get_bone_name(i)] = t
		t.origin += moved(sk.get_bone_name(b)) if b >= 0 else Vector3.ZERO
		_cut[sk.get_bone_name(i)] = t
	for of: Array in [[RealMen.SCENE, _real], [RealMen.WOMENS, _hers]]:
		var root := (load(of[0]) as PackedScene).instantiate()
		var theirs := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for i in theirs.get_bone_count():
			of[1][theirs.get_bone_name(i)] = theirs.get_bone_global_rest(i)
		root.free()


static var _cut := {}            ## where the older clothes' body had a man's joints, and a woman's
static var _cut_hers := {}
static var _real := {}
static var _hers := {}


static func is_man(sk: Skeleton3D) -> bool:
	return sk.has_meta(&"man")


## Whether it has a real person's bones, for which clips play as recorded.
static func is_real(sk: Skeleton3D) -> bool:
	return is_man(sk) or sk.has_meta(&"woman")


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
	if RealMen.has(who):
		RealMen.hands(sk, RealMen.WOMENS_TONES[who] if RealMen.is_woman(who) else RealMen.TONES[who], RealMen.is_woman(who))
	else:
		var cell := 1.0 / NAMES.size()
		PeopleKit.hands(sk, Rect2(0.0, HEADS_SHARE, cell, 1.0 - HEADS_SHARE), Rect2(NAMES.find(who) * cell, HEADS_SHARE, cell, 1.0 - HEADS_SHARE), true, skin_material())
	add_head(sk, who)


## The head alone, with the bones it hangs on.
static func add_head(sk: Skeleton3D, who: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Man"
	mi.mesh = _head(who)
	var skin := RealMen.skin_of("Head_" + who) if RealMen.has(who) else Skin.new()
	for b: String in BONES if not RealMen.has(who) else []:
		skin.add_named_bind(b, cut_rest(sk, b).affine_inverse())
	mi.skin = skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


static func _lift(w: Vector2) -> Vector3:
	return moved("Head") * w.x + moved("neck_01") * w.y + moved("spine_03") * maxf(0.0, 1.0 - w.x - w.y)


## The head's mesh with its bone weights read back from UV2.
static func _head(who: String) -> ArrayMesh:
	if RealMen.has(who):
		return RealMen.head(who)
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
