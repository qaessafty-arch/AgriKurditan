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
## Heads with a texture of their own, which holds that person's hands too
## (`hands`: where in it, as a part of its size). The hero's is Quaternius' male
## face and beard with the game's neck and expressions, made by
## tools/assets/build_hero_head.py.
const OWN := {
	"hero": {
		"scene": "res://assets/characters/men/hero_head.glb",
		"skin": "res://assets/characters/men/T_Hero.png",
		"relief": "res://assets/characters/men/T_Hero_Normal.png",
		"rough": "res://assets/characters/men/T_Hero_Rough.png",
		"hands": Rect2(2.0 / 3.0, 0.5, 1.0 / 3.0, 0.5),
	},
}
const BONES := ["Head", "neck_01", "spine_03"]
## The library's skeleton is a woman's. How far each joint of a grown man is
## from hers, in the rest pose (m, his left side: +X; the right mirrors it):
## wider shoulders, closer hips, longer arms and trunk. The legs keep their
## lengths, or the crouching clips would hold his feet off the ground. The clips
## only turn these bones, so they play as before. tools/assets/fit_men.py cuts
## his clothes to the same joints and a test holds the two together.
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
static var _skins := {}


static func files() -> Array:
	var out := [HEADS, SKIN, RELIEF, ROUGH]
	for who: String in OWN:
		for part in ["scene", "skin", "relief", "rough"]:
			out.append(OWN[who][part])
	return out


## The skin of `who`, head and hands; most share one.
static func skin_material(who := "") -> StandardMaterial3D:
	var own: Dictionary = OWN.get(who, {})
	var key := who if OWN.has(who) else ""
	if not _skins.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(own.get("skin", SKIN))
		m.normal_enabled = true
		m.normal_texture = load(own.get("relief", RELIEF))
		m.roughness = 1.0
		m.roughness_texture = load(own.get("rough", ROUGH))
		m.metallic_specular = 0.4
		_skins[key] = m
	return _skins[key]


## How far a man's `bone` is from the library's (skeleton space).
static func moved(bone: String) -> Vector3:
	if FRAME.has(bone):
		return FRAME[bone]
	var by: Vector3 = FRAME.get(bone.trim_suffix("_l").trim_suffix("_r"), Vector3.ZERO)
	return Vector3(-by.x, by.y, by.z) if bone.ends_with("_r") else by


## Gives a skeleton a man's lengths. Doing it twice changes nothing.
static func frame(sk: Skeleton3D) -> void:
	if is_man(sk):
		return
	var turn := {}      # taken first: moving a joint does not turn it
	for bone: String in _joints():
		turn[bone] = sk.get_bone_global_rest(sk.get_bone_parent(sk.find_bone(bone))).basis.inverse()
	sk.set_meta(&"man", true)
	for bone: String in turn:
		var i := sk.find_bone(bone)
		var rest := sk.get_bone_rest(i)
		rest.origin += (turn[bone] as Basis) * (moved(bone) - moved(sk.get_bone_name(sk.get_bone_parent(i))))
		sk.set_bone_rest(i, rest)
		sk.set_bone_pose_position(i, rest.origin)


static func is_man(sk: Skeleton3D) -> bool:
	return sk.has_meta(&"man")


static func _joints() -> Array[String]:
	var out: Array[String] = []
	for k: String in FRAME:
		if k.begins_with("spine") or k == "neck_01" or k == "Head":
			out.append(k)
		else:
			out.append(k + "_l")
			out.append(k + "_r")
	return out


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
	var cell := 1.0 / NAMES.size()
	var at: Rect2 = OWN[who].hands if OWN.has(who) else Rect2(NAMES.find(who) * cell, HEADS_SHARE, cell, 1.0 - HEADS_SHARE)
	PeopleKit.hands(sk, Rect2(0.0, HEADS_SHARE, cell, 1.0 - HEADS_SHARE), at, WOMEN.has(who), skin_material(who))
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


static func _lift(w: Vector2) -> Vector3:
	return moved("Head") * w.x + moved("neck_01") * w.y + moved("spine_03") * maxf(0.0, 1.0 - w.x - w.y)


## The head's mesh with its bone weights read back from UV2.
static func _head(who: String) -> ArrayMesh:
	if _meshes.has(who):
		return _meshes[who]
	var root := (load(OWN[who].scene if OWN.has(who) else HEADS) as PackedScene).instantiate()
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
	if not WOMEN.has(who):      # the heads are made at the library's height
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] += _lift(w[i])
		a[Mesh.ARRAY_VERTEX] = v
		for s in shapes if src.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED else []:      # whole shapes, not steps
			var to_v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
			for i in to_v.size():
				to_v[i] += _lift(w[i])
			s[Mesh.ARRAY_VERTEX] = to_v
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_INDEX]:
		out[ch] = a[ch]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	if not OWN.has(who):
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
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out, moves, {}, skin_material(who))
	if not OWN.has(who):      # a lighter copy would drop the points that only a blink needs
		im.generate_lods(60.0, 25.0, [])
	var m := im.get_mesh()
	_meshes[who] = m
	return m
